## The individual: identity, body, memory, knowledge and relationships.
## Persons are the only owners of identity. Records are never deleted.
extends RefCounted

const EventLog = preload("res://sim/history/event_log.gd")
const Rng = preload("res://sim/foundation/rng.gd")
const Navigation = preload("res://sim/contracts/navigation.gd")

## Events everyone eventually hears about; others reach only the same and adjacent places.
const MAJOR := ["hull.breach", "person.died", "door.closed", "breach.repaired", "society.relocated", "crew.arrived", "office.assigned"]


static func new_person(id: String, name: String, role: String, work: String, household: String, location: String) -> Dictionary:
	return {
		"id": id, "name": name, "role": role, "work": work, "home": "home", "household": household,
		"location": location, "status": "active", "health": 100, "freezeUntil": 0, "nextMove": 0,
		"exposedBy": null, "exposedEvent": null, "memory": [], "rel": {}, "aware": {},
	}


static func able(p: Dictionary) -> bool:
	return p.status == "active" and p.health >= 30


static func bump(p: Dictionary, other: String, v: int) -> void:
	p.rel[other] = clampi(int(p.rel.get(other, 0)) + v, -100, 100)


## Perception: decide who learns of an event, how late and how surely.
static func perceive(civ: Dictionary, ev: Dictionary, cond: Dictionary, f: Dictionary) -> void:
	if ev.type == "person.moved":
		return
	var major: bool = MAJOR.has(ev.type)
	var near := []
	if ev.place != null:
		for n in Navigation.neighbours(cond, ev.place):
			near.append(n.place)
	var ids: Array = civ.persons.keys()
	ids.sort()
	for id in ids:
		var p: Dictionary = civ.persons[id]
		if p.status != "active":
			continue
		if ev.type == "person.died" and ev.subjects.has(id):
			continue
		var delay: int
		var conf: int
		if ev.place == null or p.location == ev.place or ev.subjects.has(id):
			delay = 0
			conf = 100
		elif near.has(p.location):
			delay = 2 + Rng.next(f, "civ.perception", 5)
			conf = 80
		elif major:
			delay = 8 + Rng.next(f, "civ.perception", 5)
			conf = 60
		else:
			continue
		ev.observers.append({"person": id, "delay": delay, "confidence": conf})
		civ.inbox.append({"person": id, "event": ev.id, "at": ev.tick + delay, "confidence": conf})


## Memory: a person learns of an event; knowledge, panic and trust follow from it.
static func remember(p: Dictionary, item: Dictionary, ev: Dictionary, f: Dictionary, tick: int) -> void:
	p.memory.append({"event": ev.id, "at": item.at, "confidence": item.confidence})
	match ev.type:
		"hull.breach":
			p.aware[ev.id] = tick
			if p.has("needs"):
				p.needs.safety = maxi(0, int(p.needs.safety) - 4 * int(item.confidence))
			if item.confidence == 100 and Rng.next(f, "civ.panic", 100) < 30:
				p.freezeUntil = tick + 15 + Rng.next(f, "civ.panic", 46)
				EventLog.emit(f, {"type": "person.froze", "place": p.location, "subjects": [p.id], "causes": [ev.id], "truth": {"until": p.freezeUntil}})
		"door.closed":
			var by = ev.truth.get("by", null)
			if by != null and by != p.id:
				var left: Array = ev.truth.get("occupants", [])
				var friend_inside := false
				for l in left:
					if int(p.rel.get(l, 0)) >= 20:
						friend_inside = true
				if not ev.truth.get("breach", false):
					pass  # routine door use changes nothing
				elif left.has(p.id):
					bump(p, by, -30)
				elif friend_inside:
					bump(p, by, -20)
				elif left.is_empty():
					bump(p, by, 8)
				else:
					bump(p, by, -3)
		"person.died":
			if p.has("needs") and int(p.rel.get(ev.subjects[0], 0)) >= 20:
				p.needs.safety = maxi(0, int(p.needs.safety) - 300)
		"person.carried":
			var carrier: String = ev.subjects[0]
			var target: String = ev.subjects[1]
			if p.id == target:
				bump(p, carrier, 40)
			elif p.id != carrier:
				bump(p, carrier, 5)


## Event ids this person knows of that happened at `place`, in id order.
static func known_at(p: Dictionary, f: Dictionary, place) -> Array:
	var out := []
	var keys: Array = p.aware.keys()
	keys.sort()
	for e in keys:
		var ev = EventLog.find(f, e)
		if ev != null and ev.place == place:
			out.append(e)
	return out
