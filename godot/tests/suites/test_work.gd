## Tests for the domain-neutral work exchange contract.
extends RefCounted

const Work = preload("res://sim/contracts/work.gd")
const Snapshot = preload("res://sim/contracts/snapshot.gd")

var fast := false
var completed := false


func run(t) -> void:
	t.begin("task lifecycle")
	t.check(Work.can_transition("open", "offered"), "open task can be offered")
	t.check(Work.can_transition("in_progress", "interrupted"), "active task can be interrupted")
	t.check(Work.can_transition("in_progress", "open"), "task can be released for reassignment")
	t.check(Work.can_transition("interrupted", "open"), "interrupted task can be released when its worker leaves")
	t.check(Work.can_transition("partial", "open"), "partially completed task can be reassigned")
	t.check(not Work.can_transition("completed", "open"), "completed task is terminal")
	t.check(not Work.can_transition("unknown", "open"), "unknown state rejected")

	var task := {"id": "T-0001", "revision": 1, "state": "open", "assignment_id": null, "location": "C1", "target": {"required_capability": "maintenance"}, "applied_results": []}
	var worker := {"id": "P-0001", "status": "active", "available": true, "location": "C1", "capabilities": ["maintenance"]}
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
	var unqualified := worker.duplicate(true)
	unqualified.capabilities = []
	t.eq(Work.validate_offer(offer, task, unqualified, 12).reason, "worker-not-qualified", "unqualified worker rejected")
	var wrong_location := worker.duplicate(true)
	wrong_location.location = "C2"
	t.eq(Work.validate_offer(offer, task, wrong_location, 12).reason, "worker-not-at-task", "worker at another location rejected")

	t.begin("assignment validation")
	var assignment := {"id": "A-0001", "offer_id": "O-0001", "task_id": "T-0001", "worker_id": "P-0001", "authorized_by": "player", "assigned_tick": 12, "task_revision": 1, "state": "assigned", "effort_limit": 8}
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
	var result := {"id": "R-0001", "assignment_id": "A-0001", "task_id": "T-0001", "worker_id": "P-0001", "tick": 13, "outcome": "progress", "effort": 4, "progress_delta": 4, "physical": {"condition_delta": 1}, "causes": []}
	t.check(Work.validate_result(result, assignment, task, 13).ok, "valid physical result accepted")
	var excessive_effort := result.duplicate(true)
	excessive_effort.effort = 9
	excessive_effort.progress_delta = 9
	t.eq(Work.validate_result(excessive_effort, assignment, task, 13).reason, "result-exceeds-assigned-effort", "result cannot exceed authorized effort")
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

	t.begin("deterministic result order")
	var later := {"tick": 20, "task_id": "T-2", "assignment_id": "A-1", "id": "R-1"}
	var earlier := {"tick": 19, "task_id": "T-9", "assignment_id": "A-9", "id": "R-9"}
	t.check(Work.result_order(earlier, later), "earlier tick sorts first")
	var same_tick_a := {"tick": 20, "task_id": "T-1", "assignment_id": "A-2", "id": "R-2"}
	var same_tick_b := {"tick": 20, "task_id": "T-2", "assignment_id": "A-1", "id": "R-1"}
	t.check(Work.result_order(same_tick_a, same_tick_b), "task id breaks same-tick ties")
	completed = true
