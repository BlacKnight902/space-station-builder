## Collective capability bottleneck and population ledger tests.
extends RefCounted

const Institution = preload("res://sim/civilization/institution_model.gd")

var fast := false
var completed := false


func run(t) -> void:
	t.begin("institutional task capacity")
	var limits := {
		"qualified_people_hours": 100,
		"equipment_capacity": 80,
		"materials_capacity": 70,
		"energy_capacity": 90,
		"information_capacity": 100,
		"authority_capacity": 60,
	}
	var result := Institution.task_capacity(limits)
	t.check(result.ok, "complete institutional capacity inputs accepted")
	t.eq(result.task_capacity, 60, "collective output is bounded by the narrowest real capability")
	var no_authority := limits.duplicate(true)
	no_authority.authority_capacity = 0
	t.eq(Institution.task_capacity(no_authority).task_capacity, 0, "no authority means no authorized task throughput")
	t.check(not Institution.task_capacity({"qualified_people_hours": 10}).ok, "missing capacity dimension rejected")

	t.begin("explicit population balance")
	var population := Institution.population_balance(10, 1, 2, 3, 1)
	t.eq(population.population, 11, "births deaths arrivals and departures are accounted explicitly")
	t.eq(population.change, 1, "population change is traceable")
	t.check(not Institution.population_balance(1, 0, 2, 0, 0).ok, "population cannot become negative")
	completed = true
