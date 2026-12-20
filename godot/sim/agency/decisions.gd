## Autonomous decision-making. Each able person evaluates what they know and
## proposes at most one command per tick. Proposals are validated next tick by
## the command pipeline; nothing here changes the world directly.
## Behaviours are tried in priority order; the first that proposes (or that
## deliberately holds) ends the person's turn.
extends RefCounted

const Foundation = preload("res://sim/foundation/foundation.gd")
const EventLog = preload("res://sim/history/event_log.gd")
const Individual = preload("res://sim/individual/individual.gd")
const Institutions = preload("res://sim/civilization/institutions.gd")
const Navigation = preload("res://sim/contracts/navigation.gd")
const Needs = preload("res://sim/individual/needs.gd")
const Rota = preload("res://sim/civilization/rota.gd")

const DONE := true
const NEXT := false


static func propose(civ: Dictionary, issuer: String, type: String, args: Dictionary) -> void:
	civ.proposals.append({"issuer": issuer, "type": type, "args": args, "seq": civ.propSeq})
	civ.propSeq += 1


static func decide(civ: Dictionary, cond: Dictionary, f: Dictionary, ids: Array) -> void:
	var tick: int = f.tick
	for id in ids:
		var p: Dictionary = civ.persons[id]
		if not Individual.able(p) or p.freezeUntil > tick:
			continue
		var here = cond.places.get(p.location, null)
		if here == null:
			continue
		var ctx := {
			"civ": civ, "cond": cond, "f": f, "ids": ids, "tick": tick, "p": p, "id": id, "here": here,
			"known": _known(p), "canMove": p.nextMove <= tick, "post": Institutions.warden_post(civ, id),
		}
		if _flee_breach(ctx): continue
		if _warden_duty(ctx): continue
		if _flee_low_pressure(ctx): continue
		if _repair(ctx): continue
		if _rescue(ctx): continue
		if p.has("needs"):
			_daily_life(ctx)
		else:
			_routine(ctx)


static func _known(p: Dictionary) -> Array:
	var k: Array = p.aware.keys()
	k.sort()
	return k


static func _knows_breach_at(ctx: Dictionary, place) -> bool:
	var pl = ctx.cond.places.get(place, null)
	if pl == null or not pl.breach:
		return false
	for e in ctx.known:
		var ev = EventLog.find(ctx.f, e)
		if ev != null and ev.place == place:
			return true
	return false


static func _flee(ctx: Dictionary) -> void:
	if not ctx.canMove:
		return
	var cond: Dictionary = ctx.cond
	var opts := []
	for n in Navigation.neighbours(cond, ctx.p.location):
		var pl: Dictionary = cond.places[n.place]
		if n.door.open and pl.enterable and not pl.breach:
			opts.append(n)
	opts.sort_custom(func(x, y):
		var px: int = cond.places[x.place].pressure
		var py: int = cond.places[y.place].pressure
		return px > py if px != py else x.place < y.place)
	if not opts.is_empty():
		propose(ctx.civ, ctx.id, "move", {"to": opts[0].place})


# 1. A known breach right here: flee to the safest open neighbour.
static func _flee_breach(ctx: Dictionary) -> bool:
	if ctx.here.breach and _knows_breach_at(ctx, ctx.p.location):
		_flee(ctx)
		return DONE
	return NEXT


# 2. A door warden follows the rota's rules and holds the post.
static func _warden_duty(ctx: Dictionary) -> bool:
	if ctx.post == null:
		return NEXT
	var office: Dictionary = ctx.post.office
	var rules: Dictionary = ctx.post.institution.rules
	var cond: Dictionary = ctx.cond
	var d = cond.doors.get(office.door, null)
	var g = cond.places.get(office.guards, null) if d != null else null
	if d == null or g == null:
		return NEXT
	var safe_side = d.b if d.a == office.guards else d.a
	if g.breach and _knows_breach_at(ctx, office.guards):
		if d.open:
			if ctx.p.location == safe_side:
				var occ := 0
				for o in ctx.ids:
					var q: Dictionary = ctx.civ.persons[o]
					if q.location == office.guards and Individual.able(q):
						occ += 1
				var first_knew := -1
				for e in Individual.known_at(ctx.p, ctx.f, office.guards):
					var at: int = ctx.p.aware[e]
					if first_knew < 0 or at < first_knew:
						first_knew = at
				if occ == 0 or g.pressure < rules.closeBelowPressure or ctx.tick - first_knew >= rules.maxWaitTicks:
					propose(ctx.civ, ctx.id, "door", {"door": office.door, "open": false})
				return DONE
			if ctx.canMove:
				var hop = Navigation.next_hop(cond, ctx.p.location, safe_side, true)
				if hop != null:
					propose(ctx.civ, ctx.id, "move", {"to": hop})
					return DONE
	elif not d.open and not g.breach and g.pressure >= rules.reopenAbovePressure and (ctx.p.location == d.a or ctx.p.location == d.b):
		propose(ctx.civ, ctx.id, "door", {"door": office.door, "open": true})
		return DONE
	return NEXT


# 3. Low pressure during a known alarm: move somewhere safer.
static func _flee_low_pressure(ctx: Dictionary) -> bool:
	if ctx.cond.alarm and ctx.here.pressure < 800 and not ctx.known.is_empty():
		_flee(ctx)
		return DONE
	return NEXT


# 4. Engineers patch a contained breach from the safe side.
static func _repair(ctx: Dictionary) -> bool:
	if ctx.p.role != "engineer" or ctx.post != null:
		return NEXT
	var cond: Dictionary = ctx.cond
	var target = null
	var pids: Array = cond.places.keys()
	pids.sort()
	for pid in pids:
		var pl: Dictionary = cond.places[pid]
		if pl.breach and not pl.repairing and _knows_breach_at(ctx, pid):
			target = pl
			break
	if target == null:
		return NEXT
	var n = null
	for x in Navigation.neighbours(cond, target.id):
		if not x.door.open:
			n = x
			break
	if n != null and ctx.p.location == n.place:
		propose(ctx.civ, ctx.id, "repair", {"place": target.id})
		return DONE
	if n != null and ctx.canMove:
		var hop = Navigation.next_hop(cond, ctx.p.location, n.place, true)
		if hop != null:
			propose(ctx.civ, ctx.id, "move", {"to": hop})
			return DONE
	return NEXT


# 5. Rescue an incapacitated colleague through an open door.
static func _rescue(ctx: Dictionary) -> bool:
	var p: Dictionary = ctx.p
	if ctx.known.is_empty() or not ctx.canMove:
		return NEXT
	var cares: bool = p.role == "medic"
	if not cares:
		for o in ctx.ids:
			if int(p.rel.get(o, 0)) >= 20:
				cares = true
				break
	if not cares:
		return NEXT
	for o in ctx.ids:
		var v: Dictionary = ctx.civ.persons[o]
		if v.status != "active" or v.health >= 30 or o == ctx.id:
			continue
		if p.role != "medic" and int(p.rel.get(o, 0)) < 20:
			continue
		for x in Navigation.neighbours(ctx.cond, p.location):
			if x.place == v.location and x.door.open:
				propose(ctx.civ, ctx.id, "carry", {"target": o})
				return DONE
	return NEXT


# 6. Routine: work by day, home at night; shelter in place during a known alarm.
static func _routine(ctx: Dictionary) -> void:
	if ctx.cond.alarm and not ctx.known.is_empty():
		return
	if not ctx.canMove:
		return
	var tod: int = ctx.tick % Foundation.DAY
	var kind: String = ctx.p.work if tod >= 480 and tod < 960 else ctx.p.home
	var dest = _first_of_kind(ctx.cond, kind)
	if dest == null:
		dest = _first_of_kind(ctx.cond, "home")
	var hop = Navigation.next_hop(ctx.cond, ctx.p.location, dest.id, true)
	if hop != null:
		propose(ctx.civ, ctx.id, "move", {"to": hop})


static func _first_of_kind(cond: Dictionary, kind: String) -> Variant:
	var pids: Array = cond.places.keys()
	pids.sort()
	for pid in pids:
		if cond.places[pid].kind == kind:
			return cond.places[pid]
	return null


# 6 with daily life on (ADR-0009): critical needs, then the rota, then free time.
# The person settles on an activity first, then walks to where it happens.
static func _daily_life(ctx: Dictionary) -> void:
	if ctx.cond.alarm and not ctx.known.is_empty():
		return
	var p: Dictionary = ctx.p
	var want := _life_choice(ctx)
	if want.kind != p.activity.kind or want.place != p.activity.place:
		propose(ctx.civ, ctx.id, "activity", want)
		return
	if p.location != want.place and ctx.canMove:
		var hop = Navigation.next_hop(ctx.cond, p.location, want.place, true)
		if hop != null:
			propose(ctx.civ, ctx.id, "move", {"to": hop})


static func _life_choice(ctx: Dictionary) -> Dictionary:
	var p: Dictionary = ctx.p
	var n: Dictionary = p.needs
	var tick: int = ctx.tick
	# 3. Injury, then a critical need, overrides the rota.
	if p.health < Needs.SEEK_CARE or (p.activity.kind == "treatment" and p.health < Needs.DISCHARGE):
		return _medbay(ctx)
	if n.rest < Needs.STRAINED:
		return _at(ctx, "sleep")
	var fed_today: bool = p.mealDay == tick / Foundation.DAY and p.meals >= ctx.civ.life.meals
	if n.food < Needs.STRAINED and not fed_today:
		return _at(ctx, "meal")
	# 4. The rota block.
	var b := Rota.block(ctx.civ, p, tick)
	if b.kind != "free":
		return _at(ctx, b.kind)
	# 5. Free time: keep the current choice for its hold, else serve the lowest need.
	if Needs.FREE.has(p.activity.kind) and tick < p.decideAt:
		return {"kind": p.activity.kind, "place": p.activity.place}
	var choice := "social"
	var lo: int = n.belonging
	var here = ctx.cond.places.get(p.location, null)
	if here != null and here.gravity < Needs.LOW_G and n.fitness < lo:
		choice = "exercise"
		lo = n.fitness
	if n.privacy < lo:
		choice = "private"
	return _at(ctx, choice)


## Where an activity happens: work at the person's workplace, sleep at home,
## the rest at the first place whose kind the founding data lists for it.
static func _at(ctx: Dictionary, kind: String) -> Dictionary:
	var dest = null
	if kind == "work":
		dest = _maintenance_post(ctx)
		if dest == null:
			dest = _first_of_kind(ctx.cond, ctx.p.work)
	elif kind != "sleep":
		for k in ctx.civ.life.places.get(kind, []):
			dest = _first_of_kind(ctx.cond, k)
			if dest != null:
				break
	if dest == null:
		dest = _first_of_kind(ctx.cond, ctx.p.home)
	return {"kind": kind, "place": dest.id}


## Engineers go where equipment needs them: they stay on a unit until it is back
## to 950, and start on the most worn unit once anything drops below 850.
static func _maintenance_post(ctx: Dictionary) -> Variant:
	if ctx.p.role != "engineer" or not ctx.cond.has("systems"):
		return null
	var eq: Dictionary = ctx.cond.systems.equipment
	var ids: Array = eq.keys()
	ids.sort()
	# An urgent remote fault takes priority over routine work at the current post.
	# Otherwise, the engineer remains with local equipment that needs attention.
	var worst = null
	for id in ids:
		if eq[id].condition < 850 and (worst == null or eq[id].condition < worst.condition):
			worst = eq[id]
	if worst != null:
		return ctx.cond.places.get(worst.place, null)
	var a: Dictionary = ctx.p.activity
	if a.kind == "work":
		for id in ids:
			if eq[id].place == a.place and eq[id].condition < 950:
				return ctx.cond.places.get(a.place, null)
	return null


## The injured lie down where the medic works (their home if there is no medic).
static func _medbay(ctx: Dictionary) -> Dictionary:
	for o in ctx.ids:
		var m: Dictionary = ctx.civ.persons[o]
		if m.role == "medic" and Individual.able(m) and o != ctx.id:
			var dest = _first_of_kind(ctx.cond, m.work)
			if dest != null:
				return {"kind": "treatment", "place": dest.id}
	return {"kind": "treatment", "place": _first_of_kind(ctx.cond, ctx.p.home).id}
