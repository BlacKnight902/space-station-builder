## Read models for presentation (ADR-0011): narrow, built on request after a tick,
## sized to what a view shows. Each call returns fresh data; changing it changes
## nothing in the world. Places, people and equipment are keyed by simulation id.
## Mission Control currently sees ground truth here (ADR-0006, owner decision O4).
extends RefCounted

const Env = preload("res://sim/environment/environment.gd")
const Needs = preload("res://sim/individual/needs.gd")


## The station at a glance: places in layout order with conditions, headcount
## and equipment; doors; equipment; stocks; alerts. O(places + people + equipment).
static func station(w: Dictionary) -> Dictionary:
	var cond := Env.conditions(w.environment)
	var counts := {}
	for id in _sorted(w.civilization.persons):
		var p: Dictionary = w.civilization.persons[id]
		if p.status != "dead":
			counts[p.location] = int(counts.get(p.location, 0)) + 1
	var eq := _equipment_rows(cond)
	var places := []
	for pid in Env.layout(w.environment):
		var row: Dictionary = cond.places[pid].duplicate(true)
		row["headcount"] = int(counts.get(pid, 0))
		row["equipment"] = _equipment_in(eq, pid)
		places.append(row)
	var doors := []
	for did in _sorted(cond.doors):
		doors.append(cond.doors[did].duplicate())
	var out := {
		"tick": w.foundation.tick,
		"profile": cond.profile, "profileName": cond.profileName, "gravity": cond.gravity, "dock": cond.dock,
		"alarm": cond.alarm, "places": places, "doors": doors, "equipment": eq,
		"stocks": cond.systems.stocks.duplicate() if cond.has("systems") else {},
		"alerts": _alerts(cond, eq),
	}
	return out


## One place: conditions, the people in it (with activity and where they are heading),
## the equipment in it and the doors that touch it. Empty if the place does not exist.
static func room(w: Dictionary, place: String) -> Dictionary:
	var cond := Env.conditions(w.environment)
	if not cond.places.has(place):
		return {}
	var out: Dictionary = cond.places[place].duplicate(true)
	out["tick"] = w.foundation.tick
	var occupants := []
	for id in _sorted(w.civilization.persons):
		var p: Dictionary = w.civilization.persons[id]
		if p.location != place or p.status == "dead":
			continue
		var row := {"id": id, "name": p.name, "role": p.role, "status": p.status, "health": p.health,
			"lastMove": int(p.nextMove) - 5 if int(p.nextMove) > 0 else null}
		if p.has("activity"):
			row["activity"] = p.activity.kind
			row["target"] = p.activity.place
			row["travelling"] = p.activity.place != place
			row["mood"] = Needs.mood(p)
		occupants.append(row)
	out["occupants"] = occupants
	out["equipment"] = _equipment_in(_equipment_rows(cond), place)
	var doors := []
	for did in _sorted(cond.doors):
		var d: Dictionary = cond.doors[did]
		if d.a == place or d.b == place:
			doors.append(d.duplicate())
	out["doors"] = doors
	return out


## One piece of equipment, or {} if there is none with that id.
static func equipment(w: Dictionary, id: String) -> Dictionary:
	var cond := Env.conditions(w.environment)
	if not cond.has("systems") or not cond.systems.equipment.has(id):
		return {}
	var e: Dictionary = cond.systems.equipment[id].duplicate(true)
	e["band"] = _band(e)
	return e


static func _equipment_rows(cond: Dictionary) -> Array:
	var out := []
	if not cond.has("systems"):
		return out
	for id in _sorted(cond.systems.equipment):
		var e: Dictionary = cond.systems.equipment[id].duplicate(true)
		e["band"] = _band(e)
		out.append(e)
	return out


static func _equipment_in(rows: Array, place: String) -> Array:
	var out := []
	for e in rows:
		if e.place == place:
			out.append(e.id)
	return out


## Presentation band: "ok", "worn" (ok but below 60%), "degraded" or "failed".
static func _band(e: Dictionary) -> String:
	if e.state != "ok":
		return e.state
	return "worn" if int(e.condition) < 600 else "ok"


static func _alerts(cond: Dictionary, eq: Array) -> Array:
	var out := []
	for pid in _sorted(cond.places):
		var pl: Dictionary = cond.places[pid]
		if pl.breach:
			out.append({"kind": "breach", "place": pid, "event": pl.hazardEvent})
		elif pl.hazardEvent != null:
			out.append({"kind": "air", "place": pid, "event": pl.hazardEvent})
	for e in eq:
		if e.state != "ok":
			out.append({"kind": "equipment", "place": e.place, "unit": e.id, "state": e.state, "event": e.event})
	if cond.has("systems"):
		for k in _sorted(cond.systems.stockEvents):
			if cond.systems.stockEvents[k] != null:
				out.append({"kind": "stock", "stock": k, "event": cond.systems.stockEvents[k]})
	return out


static func _sorted(d: Dictionary) -> Array:
	var k := d.keys()
	k.sort()
	return k
