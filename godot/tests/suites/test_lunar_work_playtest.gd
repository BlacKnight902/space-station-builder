## The actual lunar 0.4.0 founding scenario exposes and exercises the maintenance offer.
extends RefCounted

const World = preload("res://sim/world/world.gd")
const Scenarios = preload("res://sim/scenarios/scenarios.gd")
const WorkCoordinator = preload("res://sim/world/work_coordinator.gd")
const EnvModel = preload("res://sim/environment/environment.gd")

var fast := false
var completed := false


func run(t) -> void:
	var founding := Scenarios.founding("res://data/founding_lunar_station.json")
	var world := World.create("lunar-work-playtest", founding)
	t.begin("lunar founding scenario enables the physical maintenance slice")
	t.check(WorkCoordinator.enabled(world.environment), "work exchange is enabled in the actual playtest scenario")
	t.check(world.environment.systems.work.migrated_equipment.has("recycler"), "water recycler is explicitly migrated")
	t.eq(int(world.environment.systems.stocks.get("maintenance_kits", 0)), 2, "maintenance kits are stocked")
	t.check(not world.environment.systems.work.migrated_equipment.has("power"), "power remains on the legacy maintenance path")
	t.check(not world.environment.systems.work.migrated_equipment.has("scrubber"), "scrubber remains on the legacy maintenance path")

	var recycler: Dictionary = world.environment.systems.equipment.recycler
	recycler.condition = 800
	recycler.state = "ok"
	var conditions: Dictionary = World.conditions(world)
	var engineering_place_id := ""
	for place_id in conditions.places:
		if String(conditions.places[place_id].kind) == "work-eng":
			engineering_place_id = String(place_id)
			break
	t.check(not engineering_place_id.is_empty(), "founding profile contains an engineering workplace")
	var engineer_id := ""
	for id in world.civilization.persons:
		var person: Dictionary = world.civilization.persons[id]
		if person.role == "engineer" and engineer_id.is_empty():
			engineer_id = String(id)
			person.location = engineering_place_id
			person.activity = {"kind": "work", "place": engineering_place_id, "since": 0}
			person.decideAt = 0
			person.nextMove = 0
	t.check(not engineer_id.is_empty(), "founding crew includes an engineer")
	if engineer_id.is_empty():
		completed = true
		return

	world.foundation.tick = 499
	World.tick(world)
	t.eq(world.civilization.persons[engineer_id].location, engineering_place_id, "engineer starts at the normal engineering workplace")
	t.check(world.civilization.workOffers.is_empty(), "remote engineer is not offered a task before reaching the maintenance post")

	World.tick(world)
	t.eq(world.civilization.persons[engineer_id].activity.place, recycler.place, "engineer receives the equipment-specific work activity")
	t.eq(world.civilization.persons[engineer_id].location, engineering_place_id, "activity selection does not teleport the engineer")

	var previous_location := String(world.civilization.persons[engineer_id].location)
	var moved_steps := 0
	var reached_maintenance_post := false
	for _step in range(30):
		World.tick(world)
		var current_location := String(world.civilization.persons[engineer_id].location)
		if current_location != previous_location:
			var traversed_door: Variant = EnvModel.door_between(world.environment, previous_location, current_location)
			t.check(traversed_door != null and traversed_door.open, "each movement follows an adjacent open hatch")
			moved_steps += 1
			previous_location = current_location
		if current_location == recycler.place:
			reached_maintenance_post = true
			break
	t.check(moved_steps > 0, "engineer moves through the station rather than teleporting")
	t.check(reached_maintenance_post, "engineer reaches the recycler maintenance post")
	var work: Dictionary = World.conditions(world).get("work", {})
	t.check(not work.get("offers", []).is_empty(), "Mission Control receives an eligible maintenance offer")
	var offer_id := ""
	for offer in work.get("offers", []):
		if String(offer.worker_id) == engineer_id:
			offer_id = String(offer.id)
			break
	t.check(not offer_id.is_empty(), "offer belongs to the engineer at the maintenance post")
	if offer_id.is_empty():
		completed = true
		return

	World.issue(world, "work-assign", {"offer_id": offer_id})
	World.tick(world)
	var task_list: Array = World.conditions(world).get("work", {}).get("tasks", [])
	var assigned := false
	for task in task_list:
		if String(task.equipment_id) == "recycler":
			assigned = String(task.state) in ["assigned", "in_progress", "partial"]
			break
	t.check(assigned, "player authorization creates an active recycler maintenance assignment")
	t.check(world.civilization.persons[engineer_id].has("workHistory"), "physical work records person-facing history after commit")
	completed = true
