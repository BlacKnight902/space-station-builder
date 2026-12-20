## Environment: owns places, doors, air, pressure, power, structure and hazards.
## It never stores or reads people. It receives an occupancy snapshot (headcounts)
## each tick and publishes a conditions snapshot.
extends RefCounted

const Profiles = preload("res://sim/environment/profiles.gd")
const EventLog = preload("res://sim/history/event_log.gd")
const Systems = preload("res://sim/environment/systems.gd")


## Air below this (with no breach) is a life-support hazard; it clears at AIR_RESTORED.
const AIR_LOW := 7000
const AIR_RESTORED := 8000


static func create(profile_id: String) -> Dictionary:
	var p: Dictionary = Profiles.get_profile(profile_id)
	var env := {
		"profile": profile_id, "gravity": p.gravity, "places": {}, "doors": {},
		"scrubber": {"place": p.scrubber, "capacity": 15, "on": true},
		"power": {"place": p.power, "supply": 20, "demand": 6},
		"dock": p.dock, "repairs": [], "scheduled": [],
	}
	for pl in p.places:
		env.places[pl.id] = {"id": pl.id, "name": pl.name, "kind": pl.kind, "pressure": 1000, "air": 10000, "breach": null}
	for d in p.doors:
		env.doors[d.id] = {"id": d.id, "a": d.a, "b": d.b, "open": true}
	return env


static func sorted_keys(d: Dictionary) -> Array:
	var k := d.keys()
	k.sort()
	return k


static func door_between(env: Dictionary, a, b) -> Variant:
	for id in sorted_keys(env.doors):
		var d: Dictionary = env.doors[id]
		if (d.a == a and d.b == b) or (d.a == b and d.b == a):
			return d
	return null


## Places reachable from `start` through open doors, in discovery order.
static func region(env: Dictionary, start: String) -> Array:
	var seen := [start]
	var queue := [start]
	var door_ids := sorted_keys(env.doors)
	while not queue.is_empty():
		var cur = queue.pop_front()
		for id in door_ids:
			var d: Dictionary = env.doors[id]
			if not d.open:
				continue
			var nxt = d.b if d.a == cur else (d.a if d.b == cur else null)
			if nxt != null and not seen.has(nxt):
				seen.append(nxt)
				queue.append(nxt)
	return seen


static func _no(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}


## actor: {kind: "player"} or {kind: "person", id, location}
static func validate(env: Dictionary, cmd: Dictionary, actor: Dictionary) -> Dictionary:
	var a: Dictionary = cmd.get("args", {})
	match cmd.type:
		"door":
			var d = env.doors.get(a.get("door"), null)
			if d == null:
				return _no("unknown-door")
			var want := bool(a.get("open", false))
			if d.open == want:
				return _no("door-already-open" if want else "door-already-closed")
			if actor.kind == "person" and actor.location != d.a and actor.location != d.b:
				return _no("not-at-door")
			return {"ok": true}
		"move":
			if not env.places.has(a.get("to")):
				return _no("unknown-place")
			var d = door_between(env, actor.get("location"), a.to)
			if d == null:
				return _no("not-adjacent")
			if not d.open:
				return _no("door-closed")
			if env.places[a.to].pressure < 600:
				return _no("place-not-enterable")
			return {"ok": true}
		"carry":
			if actor.location == a.targetAt:
				return {"ok": true}
			var d = door_between(env, actor.location, a.targetAt)
			if d == null:
				return _no("not-adjacent")
			if not d.open:
				return _no("door-closed")
			return {"ok": true}
		"repair":
			var pl = env.places.get(a.get("place"), null)
			if pl == null:
				return _no("unknown-place")
			if pl.breach == null:
				return _no("no-breach")
			if pl.breach.patching:
				return _no("repair-in-progress")
			if actor.kind != "person":
				return _no("needs-crew")
			var d = door_between(env, actor.location, a.place)
			if d == null:
				return _no("not-adjacent")
			if d.open:
				return _no("door-open")
			if env.has("systems") and int(env.systems.stocks.get("spares", 0)) < 1:
				return _no("no-spares")
			return {"ok": true}
	return _no("unknown-command")


static func apply(env: Dictionary, cmd: Dictionary, actor: Dictionary, f: Dictionary) -> Variant:
	var a: Dictionary = cmd.get("args", {})
	if cmd.type == "door":
		env.doors[a.door].open = bool(a.open)
		return null
	if cmd.type == "repair":
		var pl: Dictionary = env.places[a.place]
		pl.breach.patching = true
		if env.has("systems"):
			env.systems.stocks.spares -= 1
		var id := EventLog.emit(f, {"type": "repair.started", "place": a.place, "subjects": [actor.id], "causes": [pl.breach.event], "truth": {"by": actor.id, "ticks": 600}})
		env.repairs.append({"place": a.place, "by": actor.id, "progress": 0, "needed": 600, "event": id})
		return id
	return null


## Apply a physical result only after World has validated and ordered it.
static func commit_work_result(env: Dictionary, result: Dictionary, f: Dictionary) -> Variant:
	if not env.has("systems") or not env.systems.has("work"):
		return null
	return Systems.apply_work_result(env, result, f)


## One physical step. occ = {count: {place: n}, ids: {place: [person ids]}}; only counts are used.
static func step(env: Dictionary, occ: Dictionary, f: Dictionary) -> void:
	var t: int = f.tick
	for s in env.scheduled:
		if s.tick == t and s.type == "breach" and env.places.has(s.place):
			var id := EventLog.emit(f, {"type": "hull.breach", "place": s.place, "truth": {"rate": s.rate, "cause": "debris strike", "scripted": true}})
			env.places[s.place].breach = {"rate": s.rate, "patching": false, "event": id, "lowEvent": null}
	var ids := sorted_keys(env.places)
	if env.has("systems"):
		Systems.step(env, occ, f)
	# Leaks through hull breaches
	for id in ids:
		var pl: Dictionary = env.places[id]
		if pl.breach == null or pl.pressure <= 0:
			continue
		var rate: int = (pl.breach.rate * 2) / 5 if pl.breach.patching else pl.breach.rate
		pl.pressure = maxi(0, pl.pressure - (pl.pressure * rate) / 10000 - 1)
	# Pressure and air equalise through open doors (integer division truncates toward zero, as Math.trunc)
	for did in sorted_keys(env.doors):
		var d: Dictionary = env.doors[did]
		if not d.open:
			continue
		var A: Dictionary = env.places[d.a]
		var B: Dictionary = env.places[d.b]
		var dp: int = (A.pressure - B.pressure) / 4
		A.pressure -= dp
		B.pressure += dp
		var da: int = (A.air - B.air) / 8
		A.air -= da
		B.air += da
	# Life support repressurises any sealed region with no breach
	var powered: bool = Systems.power_supply(env) >= env.power.demand
	var done := []
	for id in ids:
		if done.has(id):
			continue
		var reg := region(env, id)
		done.append_array(reg)
		if not powered:
			continue
		var breached := false
		for r in reg:
			if env.places[r].breach != null:
				breached = true
		if breached:
			continue
		for r in reg:
			env.places[r].pressure = mini(1000, env.places[r].pressure + 2)
	# Breathing
	for id in ids:
		env.places[id].air = maxi(0, env.places[id].air - 3 * int(occ.count.get(id, 0)))
	# Scrubbing
	if powered and env.scrubber.on and env.places[env.scrubber.place].pressure >= 500:
		var reg := []
		for r in region(env, env.scrubber.place):
			if env.places[r].pressure >= 500:
				reg.append(r)
		var add: int = (Systems.scrub_capacity(env) * 4) / reg.size()
		for r in reg:
			env.places[r].air = mini(10000, env.places[r].air + add)
	# Derived hazard events
	for id in ids:
		var pl: Dictionary = env.places[id]
		if pl.breach != null and pl.breach.lowEvent == null and pl.pressure < 800:
			pl.breach.lowEvent = EventLog.emit(f, {"type": "pressure.low", "place": id, "causes": [pl.breach.event], "truth": {"pressure": pl.pressure}})
	# Life-support overload: air falling with no breach to blame. The event is the
	# root cause of any harm that follows. The place carries "airLow" only while
	# the hazard lasts, so states that never reach it are unchanged (format 1).
	for id in ids:
		var pl: Dictionary = env.places[id]
		if not pl.has("airLow") and pl.air < AIR_LOW:
			var occupants := 0
			for r in region(env, id):
				occupants += int(occ.count.get(r, 0))
			var why := Systems.air_causes(env)
			pl["airLow"] = EventLog.emit(f, {"type": "air.low", "place": id, "causes": why, "truth": {"air": pl.air, "cause": "life support over capacity" if why.is_empty() else "life support equipment not running normally", "occupantsInRegion": occupants, "scrubberCapacity": Systems.scrub_capacity(env)}})
		elif pl.has("airLow") and pl.air >= AIR_RESTORED:
			EventLog.emit(f, {"type": "air.restored", "place": id, "causes": [pl.airLow], "truth": {"air": pl.air}})
			pl.erase("airLow")
	# Repairs
	for r in env.repairs.duplicate():
		r.progress += 1
		if r.progress >= r.needed:
			EventLog.emit(f, {"type": "breach.repaired", "place": r.place, "subjects": [r.by], "causes": [r.event], "truth": {"by": r.by}})
			env.places[r.place].breach = null
			for i in env.repairs.size():
				if is_same(env.repairs[i], r):
					env.repairs.remove_at(i)
					break


static func conditions(env: Dictionary) -> Dictionary:
	var places := {}
	var alarm := false
	for id in sorted_keys(env.places):
		var p: Dictionary = env.places[id]
		var br = p.breach
		places[id] = {
			"id": id, "name": p.name, "kind": p.kind, "pressure": p.pressure, "air": p.air, "gravity": env.gravity,
			"enterable": p.pressure >= 600, "breach": br != null, "repairing": br != null and br.patching,
			"hazardEvent": (br.lowEvent if br.lowEvent != null else br.event) if br != null else p.get("airLow", null),
		}
		if br != null:
			alarm = true
	var doors := {}
	for id in sorted_keys(env.doors):
		var d: Dictionary = env.doors[id]
		doors[id] = {"id": id, "a": d.a, "b": d.b, "open": d.open}
	var prof: Dictionary = Profiles.get_profile(env.profile)
	var out := {"profile": env.profile, "profileName": prof.name, "gravity": env.gravity, "dock": env.dock, "places": places, "doors": doors, "alarm": alarm}
	if env.has("systems"):
		out["systems"] = Systems.summary(env)
	return out


## Place ids of the active profile, in layout order (for presentation).
static func layout(env: Dictionary) -> Array:
	var out := []
	for pl in Profiles.get_profile(env.profile).places:
		out.append(pl.id)
	return out
