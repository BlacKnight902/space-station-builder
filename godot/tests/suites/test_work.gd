## Tests for the domain-neutral work exchange contract.
extends RefCounted

const Work = preload("res://sim/contracts/work.gd")
const Snapshot = preload("res://sim/contracts/snapshot.gd")
const World = preload("res://sim/world/world.gd")
const Scenarios = preload("res://sim/scenarios/scenarios.gd")
const Civilization = preload("res://sim/civilization/civilization.gd")

var fast := false
var completed := false


func run(t) -> void:
	t.begin("task lifecycle")
	t.check(Work.can_transition("open", "offered"), "open task can be offered")
	t.check(Work.can_transition("in_progress", "interrupted"), "active task can be interrupted")
	t.check(not Work.can_transition("completed", "open"), "completed task is terminal")
	t.check(not Work.can_transition("unknown", "open"), "unknown state rejected")

	var task := {"id": "T-0001", "revision": 1, "state": "open", "assignment_id": null, "applied_results": []}
	var worker := {"id": "P-0001", "status": "active", "available": true, "location": "C1"}
	var offer := {"id": "O-0001", "task_id": "T-0001", "worker_id": "P-0001", "offered_tick": 10, "expires_tick": 20, "task_revision": 1, "effort_limit": 8}
	t.begin("offer validation")
	t.check(Work.validate_offer(offer, task, worker, 12).ok, "valid offer accepted")
	var expired := offer.duplicate(true)
	expired.expires_tick = 11
	t.eq(Work.validate_offer(expired, task, worker, 12).reason, "offer-expired", "expired offer rejected")
	var stale_offer := offer.duplicate(true)
	stale_offer.task_revision = 0
	t.eq(Work.validate_offer(stale_offer, task, worker, 12).reason, "offer-stale-task", "stale task offer rejected")
	var unavailable := worker.duplicate(true)
	unavailable.available = false
	t.eq(Work.validate_offer(offer, task, unavailable, 12).reason, "worker-unavailable", "unavailable worker rejected")
	var wrong_worker := worker.duplicate(true)
	wrong_worker.id = "P-0002"
	t.eq(Work.validate_offer(offer, task, wrong_worker, 12).reason, "offer-worker-mismatch", "misattributed offer rejected")

	t.begin("assignment validation")
	var assignment := {"id": "A-0001", "offer_id": "O-0001", "task_id": "T-0001", "worker_id": "P-0001", "authorized_by": "player", "assigned_tick": 12, "task_revision": 1}
	t.check(Work.validate_assignment(assignment, offer, 12).ok, "valid authorized assignment accepted")
	var wrong_authority := assignment.duplicate(true)
	wrong_authority.authorized_by = ""
	t.eq(Work.validate_assignment(wrong_authority, offer, 12).reason, "assignment-missing-authorized_by", "missing authority rejected")
	var late_assignment := assignment.duplicate(true)
	late_assignment.assigned_tick = 21
	t.eq(Work.validate_assignment(late_assignment, offer, 21).reason, "assignment-outside-offer-window", "assignment outside offer window rejected")

	t.begin("result validation")
	task.state = "in_progress"
	task.assignment_id = "A-0001"
	var result := {"id": "R-0001", "assignment_id": "A-0001", "task_id": "T-0001", "worker_id": "P-0001", "tick": 13, "outcome": "progress", "effort": 4, "progress_delta": 2, "physical": {"condition_delta": 1}, "causes": []}
	t.check(Work.validate_result(result, assignment, task, 13).ok, "valid physical result accepted")
	var duplicate_task := task.duplicate(true)
	duplicate_task.applied_results = ["R-0001"]
	t.eq(Work.validate_result(result, assignment, duplicate_task, 13).reason, "duplicate-result", "duplicate result rejected")
	var stale_task := task.duplicate(true)
	stale_task.revision = 2
	t.eq(Work.validate_result(result, assignment, stale_task, 13).reason, "result-stale-task", "stale task revision rejected")
	var wrong_actor := result.duplicate(true)
	wrong_actor.worker_id = "P-0002"
	t.eq(Work.validate_result(wrong_actor, assignment, task, 13).reason, "result-subject-mismatch", "wrong worker result rejected")
	var future := result.duplicate(true)
	future.tick = 14
	t.eq(Work.validate_result(future, assignment, task, 13).reason, "result-invalid-time", "future result rejected")

	t.begin("immutable worker snapshots")
	var frozen: Variant = Snapshot.frozen(worker)
	t.check(frozen.get("available", false), "snapshot preserves availability")
	t.check(not frozen is Dictionary or frozen.is_read_only(), "worker snapshot is read-only")

	t.begin("live Civilization worker snapshots")
	var founding := Scenarios.founding("res://data/founding_station.json")
	var world := World.create("worker-snapshots", founding)
	var civ: Dictionary = world.civilization
	for id in civ.persons:
		var person: Dictionary = civ.persons[id]
		person.activity = {"kind": "work", "place": person.location, "since": 0}
	var live: Array = Civilization.worker_snapshots(civ, 500)
	t.check(live.is_read_only(), "live worker collection is immutable")
	var engineer_id := ""
	var engineer_view := {}
	for view in live:
		t.check(not view.has("needs") and not view.has("mood") and not view.has("memory") and not view.has("relationships") and not view.has("personality"), "worker view excludes private person state", str(view.keys()))
		if view.role == "engineer":
			engineer_id = view.id
			engineer_view = view
	t.check(engineer_id != "", "engineer is represented in the live worker view")
	t.check(engineer_view.get("available", false), "qualified engineer is available during a work block")
	t.check(engineer_view.get("capabilities", []).has("maintenance"), "engineer exposes maintenance capability")
	t.check(int(engineer_view.get("effort_capacity", 0)) > 0, "available worker exposes bounded operational effort")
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

	t.begin("deterministic result order")
	var later := {"tick": 20, "task_id": "T-2", "assignment_id": "A-1", "id": "R-1"}
	var earlier := {"tick": 19, "task_id": "T-9", "assignment_id": "A-9", "id": "R-9"}
	t.check(Work.result_order(earlier, later), "earlier tick sorts first")
	var same_tick_a := {"tick": 20, "task_id": "T-1", "assignment_id": "A-2", "id": "R-2"}
	var same_tick_b := {"tick": 20, "task_id": "T-2", "assignment_id": "A-1", "id": "R-1"}
	t.check(Work.result_order(same_tick_a, same_tick_b), "task id breaks same-tick ties")
	completed = true
