## Civilization: people, households, institutions, offstage pools, knowledge.
## It never reads the environment; it receives a frozen conditions snapshot.
extends RefCounted

const Ids = preload("res://sim/foundation/ids.gd")
const EventLog = preload("res://sim/history/event_log.gd")
const Individual = preload("res://sim/individual/individual.gd")
const Population = preload("res://sim/civilization/population.gd")
const Institutions = preload("res://sim/civilization/institutions.gd")
const Physiology = preload("res://sim/individual/physiology.gd")
const Needs = preload("res://sim/individual/needs.gd")
const Rota = preload("res://sim/civilization/rota.gd")
const Foundation = preload("res://sim/foundation/foundation.gd")
const Snapshot = preload("res://sim/contracts/snapshot.gd")


## founding: see data/founding_breach_slice.json
static func create(f: Dictionary, cond: Dictionary, founding: Dictionary) -> Dictionary:
	var home := ""
	for pid in cond.places:
		if cond.places[pid].kind == "home":
			home = pid
			break
	var civ := {"persons": {}, "households": {}, "institutions": {}, "offstage": {}, "inbox": [], "proposals": [], "propSeq": 0}
	var hh := Ids.mint(f, "H")
	civ.households[hh] = {"id": hh, "name": founding.household.name, "members": []}
	var pids := []
	for c in founding.crew:
		var id := Ids.mint(f, "P")
		civ.persons[id] = Individual.new_person(id, c.name, c.role, c.work, hh, home)
		civ.households[hh].members.append(id)
		pids.append(id)
	for r in founding.relationships:
		civ.persons[pids[r[0]]].rel[pids[r[1]]] = r[2]
	for spec in founding.institutions:
		Institutions.create(civ, f, spec, pids)
	for pool_id in founding.offstage:
		var spec: Dictionary = founding.offstage[pool_id]
		civ.offstage[pool_id] = {"name": spec.name, "roles": spec.roles.duplicate(), "drawn": 0}
	if founding.has("life"):
		var life: Dictionary = founding.life
		civ["life"] = {"meals": int(life.get("meals", 3)), "rationEvent": null, "places": life.get("places", {}).duplicate(true), "capacity": int(life.get("capacity", 8)), "mealsTaken": 0}
		for id in pids:
			Needs.attach(civ.persons[id], "sleep", home, f.tick)
	return civ


static func _no(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}


## Build the live, privacy-minimized worker view consumed by World.
## Only operational identity, availability, location, role capability and a
## coarse work-effort value cross the domain boundary. Needs, mood, health,
## memory, relationships, personality and private activity are never copied.
static func worker_snapshots(civ: Dictionary, tick: int) -> Array:
	var out := []
	for id in Population.sorted_ids(civ):
		var p: Dictionary = civ.persons[id]
		var activity: Dictionary = p.get("activity", {})
		var location := String(p.get("location", ""))
		var role := String(p.get("role", ""))
		var capabilities := []
		if role == "engineer":
			capabilities.append("maintenance")
		var on_shift := false
		if civ.has("life"):
			on_shift = Rota.block(civ, p, tick).get("kind", "") == "work"
		var at_assigned_work: bool = bool(activity.get("kind", "") == "work" and activity.get("place", "") == location)
		var available: bool = Individual.able(p) and int(p.get("freezeUntil", 0)) <= tick and on_shift and at_assigned_work
		var effort_capacity := Needs.effort(p) if available and p.has("needs") else (4 if available else 0)
		out.append({
			"id": id,
			"status": String(p.get("status", "unknown")),
			"available": available,
			"location": location,
			"role": role,
			"capabilities": capabilities,
			"effort_capacity": effort_capacity,
		})
	return Snapshot.frozen(out)


## Checks the actor of a command: who they are and whether they can act now.
static func validate(civ: Dictionary, cmd: Dictionary, tick: int) -> Dictionary:
	var a: Dictionary = cmd.get("args", {})
	if cmd.type == "assign-office":
		if Institutions.find_office(civ, a.get("office")) == null:
			return _no("unknown-office")
		var h = civ.persons.get(a.get("holder"), null)
		if h == null:
			return _no("unknown-person")
		if not Individual.able(h):
			return _no("actor-dead" if h.status == "dead" else "actor-incapacitated")
		return {"ok": true, "actor": {"kind": "player"}}
	var pid = a.get("person") if cmd.issuer == "player" else cmd.issuer
	if pid == null and cmd.issuer == "player":
		return {"ok": true, "actor": {"kind": "player"}}
	var p = civ.persons.get(pid, null)
	if p == null:
		return _no("unknown-person")
	if p.status == "dead":
		return _no("actor-dead")
	if p.status != "active":
		return _no("actor-not-present")
	if p.health < 30:
		return _no("actor-incapacitated")
	if p.freezeUntil > tick:
		return _no("actor-frozen-in-panic")
	var actor := {"kind": "person", "id": pid, "location": p.location}
	if cmd.type == "activity":
		if not civ.has("life") or not p.has("needs"):
			return _no("no-daily-life")
		if not Needs.KINDS.has(a.get("kind")):
			return _no("unknown-activity")
	if cmd.type == "carry":
		var tg = civ.persons.get(a.get("target"), null)
		if tg == null or tg.status != "active" or tg.health >= 30:
			return _no("target-not-incapacitated")
		return {"ok": true, "actor": actor, "targetAt": tg.location}
	return {"ok": true, "actor": actor}


static func apply(civ: Dictionary, cmd: Dictionary, actor: Dictionary, tick: int) -> void:
	var a: Dictionary = cmd.get("args", {})
	match cmd.type:
		"move":
			var p: Dictionary = civ.persons[actor.id]
			p.location = a.to
			p.nextMove = tick + 5
		"carry":
			var p: Dictionary = civ.persons[actor.id]
			civ.persons[a.target].location = p.location
			p.nextMove = tick + 8
		"assign-office":
			Institutions.find_office(civ, a.office).office.holder = a.holder
		"activity":
			var p: Dictionary = civ.persons[actor.id]
			p.activity = {"kind": a.kind, "place": a.place, "since": tick}
			p.decideAt = tick + 60


## Remembers the latest arrival, the usual explanation for crowding.
static func note_arrival(civ: Dictionary, event_id: String) -> void:
	if civ.has("life"):
		civ.life["arrivalEvent"] = event_id


## Player order: everyone in `role` (or one `person`) works the overtime pattern
## for `days` days, starting today if before 07:00, else tomorrow.
static func order_overtime(civ: Dictionary, f: Dictionary, a: Dictionary) -> Dictionary:
	if not civ.has("life"):
		return _no("no-daily-life")
	var days := int(a.get("days", 0)) if typeof(a.get("days")) in [TYPE_INT, TYPE_FLOAT] else 0
	if days < 1 or days > 14:
		return _no("bad-days")
	var targets := []
	for id in Population.sorted_ids(civ):
		var p: Dictionary = civ.persons[id]
		if p.status == "active" and p.has("needs") and (p.role == a.get("role") or id == a.get("person")):
			targets.append(id)
	if targets.is_empty():
		return _no("nobody-to-order")
	var start: int = f.tick / Foundation.DAY + (0 if f.tick % Foundation.DAY < 420 else 1)
	var ev := EventLog.emit(f, {"type": "order.overtime", "subjects": targets, "truth": {"from": start, "to": start + days, "role": a.get("role"), "person": a.get("person")}})
	for id in targets:
		civ.persons[id].overtime = {"from": start, "to": start + days, "event": ev}
	return {"ok": true}


## Player order: meals per person per day (1 to 3). Three lifts rationing.
static func order_ration(civ: Dictionary, f: Dictionary, a: Dictionary) -> Dictionary:
	if not civ.has("life"):
		return _no("no-daily-life")
	var meals := int(a.get("meals", 0)) if typeof(a.get("meals")) in [TYPE_INT, TYPE_FLOAT] else 0
	if meals < 1 or meals > 3:
		return _no("bad-meals")
	var ev := EventLog.emit(f, {"type": "order.ration", "truth": {"meals": meals}})
	civ.life.meals = meals
	civ.life.rationEvent = ev if meals < 3 else null
	return {"ok": true}


## One step of society: knowledge arrives and bodies respond. Decisions are
## made afterwards by the agency layer, which the World calls.
static func step(civ: Dictionary, cond: Dictionary, f: Dictionary) -> void:
	var tick: int = f.tick
	var ids := Population.sorted_ids(civ)
	var due := []
	var later := []
	for item in civ.inbox:
		if item.at <= tick:
			due.append(item)
		else:
			later.append(item)
	civ.inbox = later
	for item in due:
		var p = civ.persons.get(item.person, null)
		var ev = EventLog.find(f, item.event)
		if p != null and ev != null and p.status == "active":
			Individual.remember(p, item, ev, f, tick)
	Physiology.step(civ, cond, f, ids)
	if civ.has("life"):
		Needs.step(civ, cond, f, ids)
		_meals_in_care(civ, cond, f, ids)


static func perceive(civ: Dictionary, ev: Dictionary, cond: Dictionary, f: Dictionary) -> void:
	Individual.perceive(civ, ev, cond, f)


## Patients in treatment are brought their meals at the rota's mealtimes.
static func _meals_in_care(civ: Dictionary, cond: Dictionary, f: Dictionary, ids: Array) -> void:
	for id in ids:
		var p: Dictionary = civ.persons[id]
		if p.status != "active" or not p.has("needs") or p.activity.kind != "treatment" or p.location != p.activity.place:
			continue
		var b := Rota.block(civ, p, f.tick)
		if b.kind == "meal" and p.ateFor != b.end:
			Needs.eat(civ, cond, f, p, b.end)
