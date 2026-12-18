## End-to-end work exchange slice: task creation, offer, command assignment,
## physical execution, exactly-once commit and save/load continuity.
extends RefCounted

const World = preload("res://sim/world/world.gd")
const Scenarios = preload("res://sim/scenarios/scenarios.gd")
const Persistence = preload("res://sim/persistence/persistence.gd")
const WorkCoordinator = preload("res://sim/world/work_coordinator.gd")

var fast := false
var completed := false



func _spare_recovery(t) -> void:
	t.begin("failed equipment blocks without spares and reopens when stock returns")
	var founding := Scenarios.founding("res://data/founding_station.json")
	founding.station["workSystem"] = {"migratedEquipment": ["recycler"], "triggerCondition": 800, "repairMargin": 50}
	founding.station.stocks["maintenance_kits"] = 1
	founding.station.resupply.everyDays = 0
	for equipment_spec in founding.station.equipment:
		if equipment_spec.id == "recycler":
			equipment_spec.placeKind = "work-eng"
	founding.station.stocks.spares = 0
	var world := World.create("work-spare-recovery", founding)
	world.environment.systems.equipment.recycler.condition = 0
	world.environment.systems.equipment.recycler.state = "failed"
	var work_place := String(world.environment.systems.equipment.recycler.place)
	for id in world.civilization.persons:
		var person: Dictionary = world.civilization.persons[id]
		if person.role == "engineer":
			person.location = work_place
			person.activity = {"kind": "work", "place": work_place, "since": 0}
			person.decideAt = 1000
	world.foundation.tick = 499
	World.tick(world)
	var task_ids: Array = world.environment.systems.work.tasks.keys()
	t.eq(task_ids.size(), 1, "failed equipment still creates one maintenance task")
	if task_ids.is_empty():
		return
	var task_id := String(task_ids[0])
	var offer_ids: Array = world.civilization.workOffers.keys()
	offer_ids.sort()
	if offer_ids.is_empty():
		t.check(false, "failed equipment receives a recovery offer")
		return
	var maintained_before_block: Variant = world.environment.systems.equipment.recycler.maintainedAt
	World.issue(world, "work-assign", {"offer_id": String(offer_ids[0])})
	World.tick(world)
	var task: Dictionary = world.environment.systems.work.tasks[task_id]
	t.eq(task.state, "blocked", "no spare blocks physical recovery")
	t.eq(world.environment.systems.equipment.recycler.maintainedAt, maintained_before_block, "blocked work does not alter maintenance timestamp")
	t.eq(task.assignment_id, null, "blocked task releases its assignment")
	t.eq(int(world.environment.systems.stocks.spares), 0, "no spare is consumed when none exists")
	world.environment.systems.stocks.spares = 1
	World.tick(world)
	t.eq(task.state, "offered", "task returns to the offer pool when spare stock returns")
	t.check(task.causes.size() >= 4, "resource recovery is retained in the task causal chain")
	t.check(not world.civilization.workOffers.is_empty(), "qualified worker receives a renewed offer")
	var renewed_ids: Array = world.civilization.workOffers.keys()
	renewed_ids.sort()
	if renewed_ids.is_empty():
		t.check(false, "recovered spare stock produces a renewed offer")
		return
	World.issue(world, "work-assign", {"offer_id": String(renewed_ids[0])})
	World.tick(world)
	t.eq(task.state, "partial", "spare-backed recovery restores the unit to a serviceable repair state")
	t.eq(int(world.environment.systems.equipment.recycler.condition), 100, "spare recovery sets the minimum restart condition")
	t.eq(int(world.environment.systems.stocks.spares), 0, "exactly one spare is consumed")
	t.eq(world.environment.systems.equipment.recycler.state, "degraded", "unit requires normal maintenance after spare recovery")


func _tool_recovery(t) -> void:
	t.begin("missing maintenance tools block work and reopen when returned")
	var founding := Scenarios.founding("res://data/founding_station.json")
	founding.station["workSystem"] = {"migratedEquipment": ["recycler"], "triggerCondition": 800, "repairMargin": 50}
	founding.station.stocks["maintenance_kits"] = 0
	founding.station.stocks.spares = 1
	founding.station.resupply.everyDays = 0
	for equipment_spec in founding.station.equipment:
		if equipment_spec.id == "recycler":
			equipment_spec.placeKind = "work-eng"
	var world := World.create("work-tool-recovery", founding)
	world.environment.systems.equipment.recycler.condition = 800
	world.environment.systems.equipment.recycler.state = "ok"
	var work_place := String(world.environment.systems.equipment.recycler.place)
	for id in world.civilization.persons:
		var person: Dictionary = world.civilization.persons[id]
		if person.role == "engineer":
			person.location = work_place
			person.activity = {"kind": "work", "place": work_place, "since": 0}
			person.decideAt = 1000
	world.foundation.tick = 499
	World.tick(world)
	var task_ids: Array = world.environment.systems.work.tasks.keys()
	t.eq(task_ids.size(), 1, "one maintenance task is created")
	if task_ids.is_empty():
		return
	var task_id := String(task_ids[0])
	var offer_ids: Array = world.civilization.workOffers.keys()
	offer_ids.sort()
	if offer_ids.is_empty():
		t.check(false, "tool-blocked task receives an initial offer")
		return
	World.issue(world, "work-assign", {"offer_id": String(offer_ids[0])})
	World.tick(world)
	var task: Dictionary = world.environment.systems.work.tasks[task_id]
	t.eq(task.state, "blocked", "missing maintenance kit blocks the assigned task")
	t.eq(task.block_reason, "missing-tool:maintenance_kits", "task records the exact missing tool")
	world.environment.systems.stocks["maintenance_kits"] = 1
	World.tick(world)
	t.eq(task.state, "offered", "task returns to the offer pool when the kit is restored")
	t.check(not world.civilization.workOffers.is_empty(), "qualified workers receive a renewed offer")

func run(t) -> void:
	var legacy_world := World.create("work-disabled-legacy", Scenarios.founding("res://data/founding_station.json"))
	t.begin("legacy scenario remains outside the work system")
	t.check(not legacy_world.civilization.has("workOffers") and not legacy_world.civilization.has("workAssignments"), "legacy scenarios do not acquire work persistence fields")
	t.check(not World.conditions(legacy_world).has("work"), "legacy read model remains unchanged")
	World.issue(legacy_world, "work-assign", {"offer_id": "O-0001"})
	var legacy_results := World.tick(legacy_world)
	if legacy_results.is_empty():
		t.check(false, "legacy work command returns a rejection result")
		completed = true
		return
	t.eq(legacy_results[0].result.reason, "work-system-disabled", "legacy scenarios reject work commands")
	var founding := Scenarios.founding("res://data/founding_station.json")
	founding.station["workSystem"] = {"migratedEquipment": ["recycler"], "triggerCondition": 800, "repairMargin": 1}
	founding.station.stocks["maintenance_kits"] = 1
	for equipment_spec in founding.station.equipment:
		if equipment_spec.id == "recycler":
			equipment_spec.placeKind = "work-eng"
	var world := World.create("work-maintenance-slice", founding)
	t.begin("work system is installed and migration is explicit")
	t.check(WorkCoordinator.enabled(world.environment), "founding station enables task maintenance")
	t.check(world.environment.systems.work.migrated_equipment.has("recycler"), "the recycler is migrated from aggregate maintenance")
	t.check(not world.environment.systems.work.migrated_equipment.has("power") and not world.environment.systems.work.migrated_equipment.has("scrubber"), "power and scrubber retain legacy aggregate maintenance")
	world.environment.systems.work.repair_margin = 1
	world.environment.systems.equipment.recycler.condition = 800
	world.environment.systems.equipment.recycler.state = "ok"
	var work_place := String(world.environment.systems.equipment.recycler.place)
	for id in world.civilization.persons:
		var person: Dictionary = world.civilization.persons[id]
		if person.role == "engineer":
			person.location = work_place
			person.activity = {"kind": "work", "place": work_place, "since": 0}
			person.decideAt = 1000

	world.foundation.tick = 499
	World.tick(world)
	var tasks := WorkCoordinator.task_snapshots(world.environment)
	t.eq(tasks.size(), 1, "degraded migrated equipment creates one persistent task")
	if tasks.is_empty():
		completed = true
		return
	t.eq(tasks[0].state, "offered", "task state reflects live worker offers")
	var task_id := String(tasks[0].id)
	var offers: Dictionary = world.civilization.workOffers
	t.check(not offers.is_empty(), "available qualified engineers receive offers")
	var offer_ids: Array = offers.keys()
	offer_ids.sort()
	if offer_ids.is_empty():
		completed = true
		return
	var offer_id := String(offer_ids[0])
	var worker_id := String(offers[offer_id].worker_id)
	t.check(not World.conditions(world).work.offers.is_empty(), "Mission Control read model exposes offers without personal data")
	var power: Dictionary = world.environment.systems.equipment.power
	power.place = work_place
	power.condition = 800
	power.state = "degraded"
	power.progress = 0
	for id in world.civilization.persons:
		var person: Dictionary = world.civilization.persons[id]
		if id != worker_id and person.role == "engineer":
			person.activity = {"kind": "private", "place": person.location, "since": 0}

	t.begin("validated command gateway assignment")
	World.issue(world, "work-assign", {"offer_id": offer_id})
	World.tick(world)
	var task: Dictionary = world.environment.systems.work.tasks[task_id]
	t.eq(task.state, "in_progress", "authorized assignment starts physical work")
	t.eq(int(power.progress), 0, "assigned worker effort is reserved from aggregate maintenance during the task")
	t.check(task.assignment_id != null, "task stores the accepted assignment")
	var accepted_assignment_id := String(task.assignment_id)
	t.eq(world.civilization.workAssignments[accepted_assignment_id].authorized_by, "player", "assignment records player authority")
	t.check(task.causes.size() >= 2, "assignment authorization is retained in the task causal chain")
	var recycler_before_wrong_target := int(world.environment.systems.equipment.recycler.condition)
	var power_before_wrong_target := int(world.environment.systems.equipment.power.condition)
	var history_before_wrong_target: int = world.civilization.persons[worker_id].workHistory.size()
	var wrong_target_effort := int(world.civilization.workAssignments[accepted_assignment_id].effort_limit)
	var wrong_target_result := {
		"id": "R:wrong-equipment",
		"assignment_id": accepted_assignment_id,
		"task_id": task_id,
		"worker_id": worker_id,
		"tick": world.foundation.tick,
		"outcome": "progress",
		"effort": wrong_target_effort,
		"progress_delta": wrong_target_effort,
		"physical": {"kind": "equipment-maintenance", "equipment_id": "power", "condition_delta": 0, "progress_remainder": 0},
		"causes": task.causes.duplicate(),
	}
	WorkCoordinator.commit_results(world.environment, world.civilization, [wrong_target_result], world.foundation)
	t.eq(int(world.environment.systems.equipment.recycler.condition), recycler_before_wrong_target, "misattributed result cannot change its assigned unit")
	t.eq(int(world.environment.systems.equipment.power.condition), power_before_wrong_target, "misattributed result cannot alter another unit")
	t.eq(world.civilization.persons[worker_id].workHistory.size(), history_before_wrong_target, "rejected result has no person-facing consequence")
	var forged_result := {
		"id": "R:forged-condition",
		"assignment_id": accepted_assignment_id,
		"task_id": task_id,
		"worker_id": worker_id,
		"tick": world.foundation.tick,
		"outcome": "progress",
		"effort": 0,
		"progress_delta": 0,
		"physical": {"kind": "equipment-maintenance", "equipment_id": "recycler", "condition_delta": 100, "progress_remainder": 0, "spares_delta": 0},
		"causes": task.causes.duplicate(),
	}
	WorkCoordinator.commit_results(world.environment, world.civilization, [forged_result], world.foundation)
	t.eq(int(world.environment.systems.equipment.recycler.condition), recycler_before_wrong_target, "zero-effort forged result cannot mint equipment condition")

	t.begin("Environment proposal, interruption, resumption and World commit")
	world.civilization.persons[worker_id].freezeUntil = 503
	World.tick(world)
	t.eq(task.state, "interrupted", "temporary worker unavailability interrupts the assignment")
	world.civilization.persons[worker_id].freezeUntil = 0
	World.tick(world)
	t.eq(task.state, "in_progress", "the same assignment resumes when the worker is available")
	var progress_ticks := 0
	while task.state != "partial" and progress_ticks < 20:
		World.tick(world)
		progress_ticks += 1
	t.check(progress_ticks > 0, "resumed work receives execution ticks")
	t.eq(task.state, "partial", "physical work reaches its target but awaits verification")
	World.tick(world)
	t.eq(task.state, "completed", "separate verification closes the maintenance task")
	World.tick(world)
	t.check(int(power.progress) > 0, "aggregate maintenance receives the worker again after task closure")
	t.eq(int(world.environment.systems.equipment.recycler.condition), 801, "validated physical result restores the equipment condition")
	t.check(task.applied_results.size() >= 1, "accepted results are recorded on the task")
	var person: Dictionary = world.civilization.persons[worker_id]
	t.eq(int(person.get("workCompleted", 0)), 1, "Civilization records completion only after World commit")
	t.check(not person.get("workHistory", []).is_empty(), "person-facing work history references committed events")

	t.begin("duplicate result cannot apply twice")
	var condition_before := int(world.environment.systems.equipment.recycler.condition)
	var history_before: int = person.workHistory.size()
	var assignment_id := accepted_assignment_id
	var duplicate := {
		"id": String(task.applied_results.back()),
		"assignment_id": assignment_id,
		"task_id": task_id,
		"worker_id": worker_id,
		"tick": world.foundation.tick,
		"outcome": "progress",
		"effort": 4,
		"progress_delta": 4,
		"physical": {"equipment_id": "recycler", "condition_delta": 1, "progress_remainder": 0},
		"causes": [],
	}
	WorkCoordinator.commit_results(world.environment, world.civilization, [duplicate], world.foundation)
	t.eq(int(world.environment.systems.equipment.recycler.condition), condition_before, "duplicate commit leaves physical condition unchanged")
	t.eq(person.workHistory.size(), history_before, "duplicate commit leaves person history unchanged")

	t.begin("task, assignment and result persistence")
	var unsupported_paths := _non_canonical_paths(World.state_of(world))
	t.check(unsupported_paths.is_empty(), "work-enabled state contains only canonical JSON types: " + ", ".join(unsupported_paths))
	var saved := Persistence.save(world)
	t.check(not saved.is_empty(), "work-enabled save payload is produced")
	var json_parser := JSON.new()
	var parse_status := json_parser.parse(saved)
	t.check(parse_status == OK, "work-enabled save JSON parses: line %d %s" % [json_parser.get_error_line(), json_parser.get_error_message()])
	if parse_status == OK:
		t.check(typeof(json_parser.data) == TYPE_DICTIONARY and json_parser.data.has("state"), "work-enabled save has the expected envelope")
	var loaded := Persistence.load_text(saved)
	t.check(loaded.ok, "work-enabled world save loads: " + String(loaded.get("error", "no error detail")))
	if loaded.ok:
		t.eq(World.full_hash(loaded.world), World.full_hash(world), "save/load preserves complete work state")
		World.tick(world)
		World.tick(loaded.world)
		t.eq(World.full_hash(loaded.world), World.full_hash(world), "post-load continuation is deterministic")

	_spare_recovery(t)
	_tool_recovery(t)
	completed = true


func _non_canonical_paths(value: Variant, path: String = "state") -> Array[String]:
	var out: Array[String] = []
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING, TYPE_STRING_NAME:
			pass
		TYPE_FLOAT:
			out.append(path + " (float)")
		TYPE_ARRAY:
			for index in range(value.size()):
				out.append_array(_non_canonical_paths(value[index], "%s[%d]" % [path, index]))
		TYPE_DICTIONARY:
			for key in value:
				if typeof(key) != TYPE_STRING:
					out.append(path + " (non-string dictionary key)")
				out.append_array(_non_canonical_paths(value[key], path + "." + String(key)))
		_:
			out.append(path + " (unsupported type %d)" % typeof(value))
	return out
