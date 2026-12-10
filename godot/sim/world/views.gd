## Read-only views for presentation. Two perspectives, kept apart on purpose:
## - Mission Control sees the ground truth (conditions, everyone, the full record).
## - A crew member sees only what they have learned, when they learned it, and how sure they are.
## Views are deep copies; changing one changes nothing in the world.
extends RefCounted

const Env = preload("res://sim/environment/environment.gd")
const EventLog = preload("res://sim/history/event_log.gd")
const Causality = preload("res://sim/history/causality.gd")


static func mission(w: Dictionary) -> Dictionary:
	var cond := Env.conditions(w.environment)
	var ids: Array = w.civilization.persons.keys()
	ids.sort()
	var people := []
	for id in ids:
		var p: Dictionary = w.civilization.persons[id]
		people.append({"id": id, "name": p.name, "role": p.role, "location": p.location, "status": p.status, "health": p.health, "frozen": p.freezeUntil > w.foundation.tick})
	var offices := []
	var iids: Array = w.civilization.institutions.keys()
	iids.sort()
	for iid in iids:
		var inst: Dictionary = w.civilization.institutions[iid]
		for oid in inst.offices:
			offices.append({"institution": inst.name, "office": oid, "title": inst.offices[oid].title, "holder": inst.offices[oid].holder})
	return {"tick": w.foundation.tick, "conditions": cond, "layout": Env.layout(w.environment), "people": people, "offices": offices}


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
	return {"id": person_id, "name": p.name, "role": p.role, "location": p.location, "status": p.status, "health": p.health, "memories": mems, "relationships": rel}
