## Needs: what every person must keep topped up (ADR-0009, owner decision D1).
## Integers from 0 to 1000; one rate table; bands; mood is derived, never stored (D2).
## Inert unless the founding data switches daily life on: people without a
## `needs` record are skipped, so the reference scenarios are untouched.
extends RefCounted

const Foundation = preload("res://sim/foundation/foundation.gd")
const EventLog = preload("res://sim/history/event_log.gd")

const NAMES := ["rest", "food", "safety", "belonging", "purpose", "privacy", "fitness"]
const MAX := 1000
const COMFORTABLE := 600
const FINE := 350
const STRAINED := 150
const BAND_NAMES := ["critical", "strained", "fine", "comfortable"]
const THRESHOLDS := [0, STRAINED, FINE, COMFORTABLE]
const HYSTERESIS := 50
## Gravity is in thousandths of g; below this, fitness has to be worked for.
const LOW_G := 500
const MEAL := 300
## Activities chosen in free time (the rest come from the rota or a critical need).
const FREE := ["social", "exercise", "private"]
## Activities done in company: anyone else doing one of these in the same place counts.
const SHARED := ["social", "exercise", "meal"]
const KINDS := ["sleep", "meal", "work", "social", "exercise", "private"]
## How long a person keeps an order as the explanation for a strained need, in days.
const ORDER_MEMORY_DAYS := 4


static func initial() -> Dictionary:
	return {"rest": 900, "food": 800, "safety": 1000, "belonging": 800, "purpose": 800, "privacy": 900, "fitness": 800}


## Gives a person a needs record and a first activity.
static func attach(p: Dictionary, kind: String, place: String, tick: int) -> void:
	p["needs"] = initial()
	p["band"] = {}
	for k in NAMES:
		p.band[k] = band(int(p.needs[k]))
	p["needEvent"] = {}
	p["activity"] = {"kind": kind, "place": place, "since": tick}
	p["decideAt"] = tick
	p["meals"] = 0
	p["mealDay"] = tick / Foundation.DAY
	p["ateFor"] = -1
	p["overtime"] = null


static func band(v: int) -> int:
	if v >= COMFORTABLE:
		return 3
	if v >= FINE:
		return 2
	if v >= STRAINED:
		return 1
	return 0


## The lowest need (first in NAMES order on a tie).
static func lowest(p: Dictionary) -> String:
	var best := ""
	var lo := MAX + 1
	for k in NAMES:
		var v := int(p.needs[k])
		if v < lo:
			lo = v
			best = k
	return best


## Mood: the average of the needs with the lowest counted three times.
static func mood(p: Dictionary) -> int:
	var total := 0
	var lo := MAX
	for k in NAMES:
		var v := int(p.needs[k])
		total += v
		lo = mini(lo, v)
	return (total + 2 * lo) / (NAMES.size() + 2)


## The orders and hazards that explain why `need` is falling for this person.
static func causes(civ: Dictionary, p: Dictionary, need: String, tick: int) -> Array:
	var out := []
	var day := tick / Foundation.DAY
	var ot = p.overtime
	if (need == "rest" or need == "belonging") and ot != null and day >= ot.from and day < ot.to + ORDER_MEMORY_DAYS:
		out.append(ot.event)
	if need == "food" and civ.life.rationEvent != null:
		out.append(civ.life.rationEvent)
	if need == "safety" and p.exposedBy != null:
		out.append(p.exposedBy)
	if p.needEvent.has(need):
		out.append(p.needEvent[need])
	return out


## One minute of needs for everyone with daily life.
static func step(civ: Dictionary, cond: Dictionary, f: Dictionary, ids: Array) -> void:
	var tick: int = f.tick
	var here := {}
	var company := {}
	var working := {}
	for id in ids:
		var p: Dictionary = civ.persons[id]
		if p.status != "active" or not p.has("needs"):
			continue
		here[p.location] = int(here.get(p.location, 0)) + 1
		if p.activity.place == p.location:
			if SHARED.has(p.activity.kind):
				company[p.location] = int(company.get(p.location, 0)) + 1
			elif p.activity.kind == "work":
				working[p.location] = int(working.get(p.location, 0)) + 1
	var capacity: int = civ.life.capacity
	var meals: int = civ.life.meals
	var day := tick / Foundation.DAY
	for id in ids:
		var p: Dictionary = civ.persons[id]
		if p.status != "active" or not p.has("needs"):
			continue
		var n: Dictionary = p.needs
		var c = cond.places.get(p.location, null)
		var at: bool = p.activity.place == p.location
		var kind: String = p.activity.kind if at else "travel"
		var together: bool = at and int((company if SHARED.has(kind) else working).get(p.location, 0)) > 1
		# Rest: 5 per 8 minutes awake, 11 per 8 minutes asleep.
		if tick % 8 == 0:
			n.rest += 11 if kind == "sleep" else -5
		# Food: 1 per 2 minutes; a meal restores 300, up to the day's ration.
		if tick % 2 == 0:
			n.food -= 1
		if p.mealDay != day:
			p.mealDay = day
			p.meals = 0
		if kind == "meal" and p.ateFor != p.activity.since:
			p.ateFor = p.activity.since
			if p.meals < meals:
				p.meals += 1
				n.food += MEAL
		# Safety: falls while in a hazard, recovers slowly elsewhere.
		var unsafe: bool = c != null and (c.breach or (c.pressure * c.air) / 10000 < 800)
		n.safety += -2 if unsafe else 1
		# Belonging: 1 per 4 minutes; company restores it.
		if tick % 4 == 0:
			n.belonging -= 1
		if together:
			if kind == "social":
				n.belonging += 2
			elif kind == "meal" or (kind == "exercise" and tick % 2 == 0):
				n.belonging += 1
			elif kind == "work" and tick % 4 == 0:
				n.belonging += 1
		# Purpose: 1 per 3 minutes awake; working in their own role restores it.
		if tick % 3 == 0 and kind != "sleep":
			n.purpose -= 1
		if kind == "work":
			n.purpose += 1
		# Privacy: crowding costs 2 a minute; sleep and time alone restore it.
		if int(here.get(p.location, 0)) > capacity:
			n.privacy -= 2
		elif kind == "sleep" or kind == "private":
			n.privacy += 1
		# Fitness: only low gravity wears it down; exercise rebuilds it.
		# Deconditioning is slow: 120 a day, so missing a few days strains nobody.
		if c != null and c.gravity < LOW_G:
			if tick % 12 == 0:
				n.fitness -= 1
			if kind == "exercise":
				n.fitness += 1
		elif tick % 12 == 0:
			n.fitness += 1
		for k in NAMES:
			n[k] = clampi(int(n[k]), 0, MAX)
		_bands(civ, p, f, tick)
		if n.food == 0 and tick % 60 == 0:
			_starve(p, f)


static func _bands(civ: Dictionary, p: Dictionary, f: Dictionary, tick: int) -> void:
	for k in NAMES:
		var b := band(int(p.needs[k]))
		var old: int = p.band[k]
		# A need climbs a band only once it is HYSTERESIS clear of the line, so one
		# meal does not flip a strained need back and forth.
		if b > old and int(p.needs[k]) < THRESHOLDS[b] + HYSTERESIS:
			b = old
		if b == old:
			continue
		p.band[k] = b
		if b < old and b <= 1:
			p.needEvent[k] = EventLog.emit(f, {"type": "need.critical" if b == 0 else "need.strained", "place": p.location, "subjects": [p.id], "causes": causes(civ, p, k, tick), "truth": {"need": k, "value": p.needs[k]}})
		elif b >= 2 and old <= 1:
			EventLog.emit(f, {"type": "need.recovered", "place": p.location, "subjects": [p.id], "causes": [p.needEvent[k]] if p.needEvent.has(k) else [], "truth": {"need": k, "value": p.needs[k]}})
			p.needEvent.erase(k)


static func _starve(p: Dictionary, f: Dictionary) -> void:
	p.health = maxi(0, p.health - 1)
	if p.health == 0:
		p.status = "dead"
		EventLog.emit(f, {"type": "person.died", "place": p.location, "subjects": [p.id], "causes": [p.needEvent["food"]] if p.needEvent.has("food") else [], "truth": {"cause": "starvation"}})
