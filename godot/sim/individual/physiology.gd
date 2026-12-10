## Bodies: exposure to the conditions where each person is.
extends RefCounted

const EventLog = preload("res://sim/history/event_log.gd")


static func step(civ: Dictionary, cond: Dictionary, f: Dictionary, ids: Array) -> void:
	var tick: int = f.tick
	var clinics := _clinics(civ, ids)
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
			if p.has("needs"):
				_heal(p, clinics, tick)
			continue
		if p.exposedBy != c.hazardEvent or p.exposedEvent == null:
			p.exposedBy = c.hazardEvent
			p.exposedEvent = EventLog.emit(f, {"type": "person.exposed", "place": p.location, "subjects": [id], "causes": [c.hazardEvent] if c.hazardEvent != null else [], "truth": {"pressure": c.pressure, "air": c.air}})
		p.health = maxi(0, p.health - dmg)
		if p.health == 0:
			p.status = "dead"
			EventLog.emit(f, {"type": "person.died", "place": p.location, "subjects": [id], "causes": [p.exposedEvent], "truth": {"cause": "hypoxia"}})


## Places where an able medic is at work this minute (daily life only).
static func _clinics(civ: Dictionary, ids: Array) -> Dictionary:
	var out := {}
	for id in ids:
		var p: Dictionary = civ.persons[id]
		if p.role == "medic" and p.status == "active" and p.health >= 30 and p.has("needs") and p.activity.kind == "work" and p.location == p.activity.place:
			out[p.location] = true
	return out


## Healing: 1 health every 10 minutes under a medic's care, every hour asleep, else every 4 hours.
static func _heal(p: Dictionary, clinics: Dictionary, tick: int) -> void:
	if p.health >= 100:
		return
	var every := 240
	if clinics.has(p.location):
		every = 10
	elif (p.activity.kind == "sleep" or p.activity.kind == "treatment") and p.location == p.activity.place:
		every = 60
	if tick % every == 0:
		p.health += 1
