## Read-only views for presentation. Two perspectives, kept apart on purpose:
## - Mission Control sees the ground truth (conditions, everyone, the full record).
## - A crew member sees only what they have learned, when they learned it, and how sure they are.
## Views are deep copies; changing one changes nothing in the world.
extends RefCounted

const Env = preload("res://sim/environment/environment.gd")
const EventLog = preload("res://sim/history/event_log.gd")
const Causality = preload("res://sim/history/causality.gd")
const Needs = preload("res://sim/individual/needs.gd")


static func mission(w: Dictionary) -> Dictionary:
	var cond := Env.conditions(w.environment)
	var ids: Array = w.civilization.persons.keys()
	ids.sort()
	var people := []
	for id in ids:
		var p: Dictionary = w.civilization.persons[id]
		var row := {"id": id, "name": p.name, "role": p.role, "location": p.location, "status": p.status, "health": p.health, "frozen": p.freezeUntil > w.foundation.tick}
		_life_fields(w, p, row)
		people.append(row)
	var offices := []
	var iids: Array = w.civilization.institutions.keys()
	iids.sort()
	for iid in iids:
		var inst: Dictionary = w.civilization.institutions[iid]
		for oid in inst.offices:
			offices.append({"institution": inst.name, "office": oid, "title": inst.offices[oid].title, "holder": inst.offices[oid].holder})
	var out := {"tick": w.foundation.tick, "conditions": cond, "layout": Env.layout(w.environment), "people": people, "offices": offices}
	if w.civilization.has("life"):
		var total := 0
		var n := 0
		for row in people:
			if row.status == "active" and row.has("mood"):
				total += int(row.mood)
				n += 1
		out["morale"] = total / n if n > 0 else 0
	return out


## Needs, mood, activity and the one-line reason, for people with daily life.
static func _life_fields(w: Dictionary, p: Dictionary, row: Dictionary) -> void:
	if not p.has("needs"):
		return
	row["needs"] = p.needs.duplicate()
	row["mood"] = Needs.mood(p)
	row["activity"] = p.activity.kind if p.location == p.activity.place else "travelling to " + str(p.activity.kind)
	row["reason"] = reason(w, p)


## One line of why: the lowest need, its band, and the root of its cause chain.
static func reason(w: Dictionary, p: Dictionary) -> String:
	var k := Needs.lowest(p)
	var b := Needs.band(int(p.needs[k]))
	var line := "%s %s" % [k.capitalize(), Needs.BAND_NAMES[b]]
	if b <= 1 and p.needEvent.has(k):
		var root = Causality.trace(w.foundation, p.needEvent[k]).root
		if root != null and root.id != p.needEvent[k]:
			line += ": because of %s on day %d" % [root.type, root.tick / 1440 + 1]
	return line


## The most recent `limit` events (person.moved excluded), newest first.
static func record(w: Dictionary, limit: int) -> Array:
	var out := []
	var log: Array = w.foundation.log
	var i := log.size() - 1
	while i >= 0 and out.size() < limit:
		if log[i].type != "person.moved":
			out.append(log[i].duplicate(true))
		i -= 1
	return out


## "Because": the chain of causes behind an event, oldest last.
static func because(w: Dictionary, event_id: String) -> Array:
	var out := []
	for id in Causality.trace(w.foundation, event_id).chain:
		var e = EventLog.find(w.foundation, id)
		out.append({"id": id, "tick": e.tick, "type": e.type, "place": e.place})
	return out


## What one person knows: their memories, each with the event as they learned it.
static func crew_member(w: Dictionary, person_id: String) -> Dictionary:
	var p = w.civilization.persons.get(person_id, null)
	if p == null:
		return {}
	var mems := []
	for m in p.memory:
		var e = EventLog.find(w.foundation, m.event)
		if e != null:
			mems.append({"event": m.event, "type": e.type, "place": e.place, "happened": e.tick, "learned": m.at, "confidence": m.confidence})
	var rel := []
	var keys: Array = p.rel.keys()
	keys.sort()
	for k in keys:
		var other = w.civilization.persons.get(k, null)
		rel.append({"id": k, "name": other.name if other != null else k, "value": p.rel[k]})
	var out := {"id": person_id, "name": p.name, "role": p.role, "location": p.location, "status": p.status, "health": p.health, "memories": mems, "relationships": rel}
	_life_fields(w, p, out)
	return out
