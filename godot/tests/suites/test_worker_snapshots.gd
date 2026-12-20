## Live Civilization worker snapshots: privacy, availability and deterministic ordering.
extends RefCounted

const World = preload("res://sim/world/world.gd")
const Scenarios = preload("res://sim/scenarios/scenarios.gd")
const Civilization = preload("res://sim/civilization/civilization.gd")

var fast := false
var completed := false


func run(t) -> void:
	var founding := Scenarios.founding("res://data/founding_station.json")
	var world := World.create("worker-snapshots", founding)
	var civ: Dictionary = world.civilization
	for id in civ.persons:
		var person: Dictionary = civ.persons[id]
		person.activity = {"kind": "work", "place": person.location, "since": 0}

	t.begin("live privacy-minimized worker view")
	var live: Array = Civilization.worker_snapshots(civ, 500)
	t.check(live.is_read_only(), "worker collection is immutable")
	var previous_id := ""
	var engineer_id := ""
	var engineer_view := {}
	for view in live:
		t.check(previous_id == "" or previous_id < view.id, "workers are sorted by stable identity")
		previous_id = view.id
		t.check(not view.has("needs") and not view.has("mood") and not view.has("health") and not view.has("memory") and not view.has("relationships") and not view.has("personality") and not view.has("activity"), "worker view excludes private person state", str(view.keys()))
		if view.role == "engineer":
			engineer_id = view.id
			engineer_view = view
	t.check(engineer_id != "", "engineer is represented in the live worker view")
	t.check(engineer_view.get("available", false), "qualified engineer is available during a work block")
	t.check(engineer_view.get("capabilities", []).has("maintenance"), "engineer exposes maintenance capability")
	t.check(int(engineer_view.get("effort_capacity", 0)) > 0, "available worker exposes bounded operational effort")

	t.begin("worker availability respects personal and institutional constraints")
	if engineer_id != "":
		civ.persons[engineer_id].freezeUntil = 501
		var frozen_person := Civilization.worker_snapshots(civ, 500)
		var unavailable_view := {}
		for view in frozen_person:
			if view.id == engineer_id:
				unavailable_view = view
		t.check(not unavailable_view.get("available", true), "panic freeze makes the worker unavailable")
	var rest_day := Civilization.worker_snapshots(civ, 6 * 1440 + 500)
	var available_on_rest_day := false
	for view in rest_day:
		available_on_rest_day = available_on_rest_day or bool(view.available)
	t.check(not available_on_rest_day, "rest-day rota prevents work assignment")

	completed = true
