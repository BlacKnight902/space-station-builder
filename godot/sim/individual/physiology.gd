## Bodies: exposure to the conditions where each person is.
extends RefCounted

const EventLog = preload("res://sim/history/event_log.gd")


static func step(civ: Dictionary, cond: Dictionary, f: Dictionary, ids: Array) -> void:
	var tick: int = f.tick
	for id in ids:
		var p: Dictionary = civ.persons[id]
		if p.status != "active":
			continue
		var c = cond.places.get(p.location, null)
		if c == null:
			continue
		var eff: int = (c.pressure * c.air) / 10000
		var dmg := 1 if eff < 450 else (1 if eff < 650 and tick % 3 == 0 else 0)
		if dmg == 0:
			continue
		if p.exposedBy != c.hazardEvent or p.exposedEvent == null:
			p.exposedBy = c.hazardEvent
			p.exposedEvent = EventLog.emit(f, {"type": "person.exposed", "place": p.location, "subjects": [id], "causes": [c.hazardEvent] if c.hazardEvent != null else [], "truth": {"pressure": c.pressure, "air": c.air}})
		p.health = maxi(0, p.health - dmg)
		if p.health == 0:
			p.status = "dead"
			EventLog.emit(f, {"type": "person.died", "place": p.location, "subjects": [id], "causes": [p.exposedEvent], "truth": {"cause": "hypoxia"}})
