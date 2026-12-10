## A connected station: people's work keeps equipment and stocks going, and
## equipment and stocks feed back into people's needs and health. Every
## shortage and failure must trace to a recorded cause. Godot-only.
extends RefCounted

const World = preload("res://sim/world/world.gd")
const Scenarios = preload("res://sim/scenarios/scenarios.gd")
const Persistence = preload("res://sim/persistence/persistence.gd")
const Causality = preload("res://sim/history/causality.gd")
const Needs = preload("res://sim/individual/needs.gd")
const Life = preload("res://tests/suites/test_life.gd")
const Systems = preload("res://sim/environment/systems.gd")

const STATION := "res://data/founding_station.json"
const DAY := 1440

var fast := false
var completed := false


static func founding() -> Dictionary:
	return Scenarios.founding(STATION)


static func roots_of(w: Dictionary, type: String) -> Array:
	var out := []
	for e in Life.events_of(w, type):
		var r = Causality.trace(w.foundation, e.id).root
		out.append(r.type if r != null else "none")
	return out


func run(t) -> void:
	_reference_has_no_systems(t)
	_connected_quarter(t)
	_neglected_equipment(t)
	_no_spares_until_the_ship(t)
	_supply_cut(t)
	_crowding(t)
	_healing_and_effort(t)
	_relocation_and_saves(t)
	completed = true


func _reference_has_no_systems(t) -> void:
	t.begin("reference and stage 1 have no station systems")
	t.check(not World.create("slice-1").environment.has("systems"), "breach slice")
	t.check(not World.create("m", Scenarios.founding(Life.MONTH)).environment.has("systems"), "ordinary month")


func _connected_quarter(t) -> void:
	var days := 30 if fast else 90
	t.begin("a connected station, %d days" % days)
	var w := World.create("station", founding())
	var tr := {}
	var worst_eq := 1000
	var lowest_food := 100000
	var work_on_rest_day := 0
	var d := 0
	while d < days:
		Life.run_tracking(w, (d + 1) * DAY, tr)
		var sys: Dictionary = w.environment.systems
		for id in sys.equipment:
			worst_eq = mini(worst_eq, int(sys.equipment[id].condition))
		lowest_food = mini(lowest_food, int(sys.stocks.food))
		d += 1
	# The rest day: day 7 of each week has no work block.
	var w2 := World.create("station", founding())
	World.run(w2, 6 * DAY)
	for i in DAY:
		World.tick(w2)
		for id in w2.civilization.persons:
			if w2.civilization.persons[id].activity.kind == "work":
				work_on_rest_day += 1
	var worst := {}
	for id in tr:
		for k in Needs.NAMES:
			var m: int = tr[id][k].slice(1).min()
			worst[k] = mini(worst.get(k, Needs.MAX), m)
	for k in Needs.NAMES:
		t.check(worst[k] >= Needs.FINE, "%s stays fine or better" % k, "lowest %d" % worst[k])
	t.eq(Life.events_of(w, "person.died").size(), 0, "nobody dies")
	t.check(worst_eq >= Systems.DEGRADED, "maintenance keeps every unit above degraded", "lowest condition %d" % worst_eq)
	t.eq(Life.events_of(w, "equipment.degraded").size(), 0, "no unit degrades")
	t.check(lowest_food > 0, "food never runs out", "lowest stock %d" % lowest_food)
	t.eq(Life.events_of(w, "supply.arrived").size(), days / 30 - (1 if days % 30 == 0 else 0), "a supply ship every 30 days")
	t.check(int(w.environment.systems.grown) >= days * 4, "the greenhouse grows food", "%d meals grown" % w.environment.systems.grown)
	t.check(int(w.environment.systems.stocks.water) > 1000, "water recycling holds the water stock", str(w.environment.systems.stocks.water))
	t.eq(work_on_rest_day, 0, "nobody works on the rest day")
	t.eq(World.full_hash(World.run(World.create("station", founding()), 2 * DAY)), World.full_hash(World.run(World.create("station", founding()), 2 * DAY)), "deterministic")


func _neglected_equipment(t) -> void:
	t.begin("equipment nobody maintains")
	var fd := founding()
	for c in fd.crew:
		if c.role == "engineer":
			c.role = "scientist"
	var w := World.create("neglect", fd)
	World.run(w, 20 * DAY)
	var degraded := Life.events_of(w, "equipment.degraded")
	var failed := Life.events_of(w, "equipment.failed")
	t.check(not degraded.is_empty() and not failed.is_empty(), "units degrade, then fail", "%d degraded, %d failed" % [degraded.size(), failed.size()])
	var air := Life.events_of(w, "air.low")
	t.check(not air.is_empty(), "bad air follows a failed scrubber or power unit")
	var air_roots := roots_of(w, "air.low")
	t.check(not air_roots.is_empty() and air_roots.all(func(r): return r == "equipment.degraded"), "bad air traces to neglected equipment", str(air_roots))
	var harm_roots := roots_of(w, "person.exposed")
	t.check(harm_roots.all(func(r): return r == "equipment.degraded"), "every exposure traces to neglected equipment", "%d exposures" % harm_roots.size())


func _no_spares_until_the_ship(t) -> void:
	t.begin("a failed unit waits for a spare")
	var fd := founding()
	fd.station.stocks.spares = 0
	fd.station.resupply = {"everyDays": 3, "at": 720, "food": 0, "water": 0, "spares": 1}
	for e in fd.station.equipment:
		if e.kind == "recycler":
			e.condition = 2
			e.wearEvery = 20
	var w := World.create("spares", fd)
	World.run(w, 4 * DAY)
	var types := []
	for e in w.foundation.log:
		if e.type in ["equipment.failed", "supply.arrived", "equipment.repaired"]:
			types.append(e.type)
	t.eq(types.slice(0, 3), ["equipment.failed", "supply.arrived", "equipment.repaired"], "fails, waits for the ship, then is fixed with its spare")
	t.eq(int(w.environment.systems.stocks.spares), 0, "the spare is used")
	var rep := Life.events_of(w, "equipment.repaired")
	t.check(not rep.is_empty() and Causality.trace(w.foundation, rep[0].id).root.type == "equipment.degraded", "the repair traces back through the failure")


func _supply_cut(t) -> void:
	t.begin("no supply ship")
	var fd := founding()
	fd.station.stocks.food = 60
	fd.station.resupply.everyDays = 0
	var w := World.create("cut", fd)
	World.run(w, 8 * DAY)
	t.check(not Life.events_of(w, "stock.low").is_empty() and not Life.events_of(w, "stock.empty").is_empty(), "food runs low, then out")
	var missed := Life.events_of(w, "meal.missed")
	t.check(not missed.is_empty(), "meals are missed", "%d missed" % missed.size())
	var food_roots := []
	for e in Life.events_of(w, "need.strained"):
		if e.truth.need == "food":
			food_roots.append(Causality.trace(w.foundation, e.id).root.type)
	t.check(not food_roots.is_empty() and food_roots.all(func(r): return r == "stock.low"), "hunger traces to the low food stock", str(food_roots))
	t.check(int(w.environment.systems.grown) > 0, "the greenhouse still grows a little")


func _crowding(t) -> void:
	t.begin("more people than beds")
	var w := World.create("crowd", founding())
	w.foundation.commandLog.append({"tick": 30, "issuer": "player", "type": "arrival", "args": {"pool": "earth", "count": 4}, "seq": 0})
	World.run(w, 3 * DAY)
	var roots := []
	for e in Life.events_of(w, "need.strained"):
		if e.truth.need == "privacy":
			roots.append(Causality.trace(w.foundation, e.id).root.type)
	t.check(not roots.is_empty() and roots.all(func(r): return r == "crew.arrived"), "crowded sleep strains privacy, traced to the arrival", str(roots))
	t.check(int(w.environment.systems.stocks.food) < int(World.run(World.create("crowd", founding()), 3 * DAY).environment.systems.stocks.food), "12 people eat more than 8")


func _healing_and_effort(t) -> void:
	t.begin("healing and effort")
	var w := World.create("heal", founding())
	var hurt: Dictionary = w.civilization.persons["P-0005"]
	hurt.health = 40
	World.run(w, 2 * DAY)
	t.check(int(hurt.health) >= Needs.DISCHARGE, "an injured person is treated until discharge within two days", "health %d" % hurt.health)
	t.check(Life.events_of(w, "need.strained").is_empty(), "treatment strains no need")
	var p := {"needs": Needs.initial()}
	t.eq(Needs.effort(p), 4, "full effort when rested")
	p.needs.rest = 200
	t.eq(Needs.effort(p), 3, "less when rest is strained")
	p.needs.rest = 100
	t.eq(Needs.effort(p), 1, "little when rest is critical")


func _relocation_and_saves(t) -> void:
	t.begin("relocation and saves keep the systems")
	var w := World.create("move", founding())
	w.foundation.commandLog.append({"tick": DAY, "issuer": "player", "type": "relocate", "args": {"profile": "lunar-habitat"}, "seq": 0})
	World.run(w, DAY + 10)
	var eq: Dictionary = w.environment.systems.equipment
	t.eq([eq.power.place, eq.recycler.place, eq.scrubber.place], ["L2", "L4", "L4"], "equipment moves with the station")
	var text := Persistence.save(w)
	var loaded: Dictionary = Persistence.load_text(text).world
	World.run(w, 3 * DAY)
	World.run(loaded, 3 * DAY)
	t.eq(World.full_hash(loaded), World.full_hash(w), "a loaded station continues identically")
	t.eq(Life.events_of(w, "person.died").size(), 0, "nobody dies after the move")
