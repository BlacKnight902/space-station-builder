## Challenges the slice's built-in assumptions: the simulation must not depend on
## eight people, three rooms, one office id or one scenario being hard-coded.
## These are Godot-only (the JavaScript reference hard-codes all four).
extends RefCounted

const H = preload("res://tests/harness.gd")
const World = preload("res://sim/world/world.gd")
const Scenarios = preload("res://sim/scenarios/scenarios.gd")
const Causality = preload("res://sim/history/causality.gd")
const Persistence = preload("res://sim/persistence/persistence.gd")

var fast := false
var completed := false


func run(t) -> void:
	_large_crew(t)
	_lunar_founding(t)
	_other_warden(t)
	completed = true

## 60 founders, 6 households' worth of relationships, and a determinism re-run.
func _large_crew(t) -> void:
	t.begin("large founding crew")
	var fd := Scenarios.founding()
	var roles := ["engineer", "technician", "botanist", "scientist", "medic"]
	var work := {"engineer": "work-eng", "technician": "work-bio", "botanist": "work-bio", "scientist": "work-eng", "medic": "home"}
	fd.crew = []
	for i in 60:
		var r: String = roles[i % roles.size()]
		fd.crew.append({"name": "Founder %d" % (i + 1), "role": r, "work": work[r]})
	fd.relationships = []
	for i in range(0, 60, 2):
		fd.relationships.append([i, i + 1, 25])
		fd.relationships.append([i + 1, i, 25])
	var a := World.run(World.create("crowd", fd.duplicate(true)), 1200)
	var b := World.run(World.create("crowd", fd.duplicate(true)), 1200)
	t.eq(a.civilization.persons.size(), 60, "60 individuals simulated")
	t.eq(World.full_hash(a), World.full_hash(b), "deterministic with 60 people")
	# 60 people breathe faster than one scrubber cleans: the harm that follows must
	# trace back to a recorded root cause, not appear from nowhere.
	var hurt := 0
	var rooted := 0
	var roots := {}
	for e in a.foundation.log:
		if e.type in ["person.exposed", "person.died"]:
			hurt += 1
			var c := Causality.trace(a.foundation, e.id)
			if c.root != null and c.root.type in ["hull.breach", "air.low"]:
				rooted += 1
				roots[c.root.type] = true
	t.check(hurt > 0, "overcrowding causes harm", str(hurt))
	t.eq(rooted, hurt, "every harm event traces to a hull breach or a life-support hazard")
	t.check(roots.has("air.low"), "life-support overload is recorded as a cause")


## Found the society on the 4-compartment lunar profile with a hazard there.
func _lunar_founding(t) -> void:
	t.begin("lunar founding")
	var fd := Scenarios.founding()
	fd.profile = "lunar-habitat"
	fd.hazards = [{"tick": 500, "type": "breach", "place": "L1", "rate": 150}]
	# L1 is a through-compartment (L2-L1-L3), so it has two doors to seal. One
	# warden per door; a single warden cannot reach both sides (see
	# docs/reports/IMPLEMENTATION_READINESS.md, open question Q3).
	fd.institutions[0].offices = [
		{"id": "warden-LD1", "title": "Door warden, LD1", "door": "LD1", "guards": "L1", "holder": 1},
		{"id": "warden-LD2", "title": "Door warden, LD2", "door": "LD2", "guards": "L1", "holder": 3},
	]
	var w := World.run(World.create("moon", fd), 2000)
	var types := {}
	for e in w.foundation.log:
		types[e.type] = true
	t.check(types.has("hull.breach") and types.has("breach.repaired"), "breach happens and is repaired on a 4-compartment profile")
	var closed := {}
	var deaths := 0
	for e in w.foundation.log:
		if e.type == "door.closed" and e.truth.by != "player":
			closed[e.truth.door] = e.truth.by
		if e.type == "person.died":
			deaths += 1
	t.eq(closed, {"LD1": "P-0002", "LD2": "P-0004"}, "each warden seals their own door (no hard-coded warden-D1)")
	# Sealing LD1 strands the workshop (L2) away from the only scrubber (L4) for the
	# whole repair. The deaths that follow are emergent; what the foundation must
	# guarantee is that each one is explained by a recorded cause.
	var rooted := 0
	for e in w.foundation.log:
		if e.type == "person.died":
			var c := Causality.trace(w.foundation, e.id)
			if c.root != null and c.root.type in ["hull.breach", "air.low"]:
				rooted += 1
	t.eq(rooted, deaths, "every death traces to a breach or a life-support hazard")
	var re: Dictionary = Persistence.load_text(Persistence.save(w)).world
	t.eq(World.full_hash(re), World.full_hash(w), "lunar world survives save/load")


## A second office on D2, assigned by command, is used by the agent who holds it.
func _other_warden(t) -> void:
	t.begin("second warden office")
	var fd := Scenarios.founding()
	fd.hazards = [{"tick": 500, "type": "breach", "place": "C3", "rate": 150}]
	fd.institutions[0].offices.append({"id": "warden-D2", "title": "Door warden, D2", "door": "D2", "guards": "C3", "holder": 2})
	var w := World.run(World.create("d2", fd), 1500)
	var by := ""
	for e in w.foundation.log:
		if e.type == "door.closed" and e.truth.door == "D2":
			by = e.truth.by
			break
	t.eq(by, "P-0003", "the D2 warden (P-0003) sealed D2 when C3 was breached")
