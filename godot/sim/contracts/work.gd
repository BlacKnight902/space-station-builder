## Work exchange contracts.
## These validators are deliberately domain-neutral. Civilization creates worker
## snapshots and offers; Environment executes physical work; World commits results.
extends RefCounted

const TASK_STATES := ["open", "offered", "assigned", "in_progress", "interrupted", "blocked", "partial", "completed", "failed", "cancelled"]
const OUTCOMES := ["progress", "interrupted", "blocked", "partial", "completed", "failed"]

const TRANSITIONS := {
	"open": ["offered", "cancelled"],
	"offered": ["open", "assigned", "cancelled"],
	"assigned": ["open", "in_progress", "cancelled"],
	"in_progress": ["open", "interrupted", "blocked", "partial", "completed", "failed"],
	"interrupted": ["open", "assigned", "in_progress", "cancelled"],
	"blocked": ["open", "assigned", "cancelled"],
	"partial": ["open", "assigned", "completed", "cancelled"],
	"failed": ["open", "cancelled"],
	"completed": [],
	"cancelled": [],
}


static func _no(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}


static func _text(v: Variant) -> bool:
	return typeof(v) == TYPE_STRING and not String(v).is_empty()


static func _integer(v: Variant) -> bool:
	return typeof(v) == TYPE_INT


## Lifecycle transitions are explicit; terminal states cannot be reopened.
static func can_transition(from_state: String, to_state: String) -> bool:
	if not TRANSITIONS.has(from_state) or not TASK_STATES.has(to_state):
		return false
	return TRANSITIONS[from_state].has(to_state)


## Validate a Civilization-authored offer against the current task and worker
## snapshot. Worker snapshots are privacy-minimized and immutable at the boundary.
static func validate_offer(offer: Dictionary, task: Dictionary, worker: Dictionary, tick: int) -> Dictionary:
	for key in ["id", "task_id", "worker_id"]:
		if not _text(offer.get(key, null)):
			return _no("offer-missing-" + key)
	if offer.task_id != task.get("id", null):
		return _no("offer-task-mismatch")
	if offer.worker_id != worker.get("id", null):
		return _no("offer-worker-mismatch")
	if not _integer(offer.get("offered_tick", null)) or not _integer(offer.get("expires_tick", null)):
		return _no("offer-invalid-time")
	if offer.offered_tick > tick or offer.expires_tick < offer.offered_tick:
		return _no("offer-invalid-window")
	if tick > offer.expires_tick:
		return _no("offer-expired")
	if not _integer(offer.get("task_revision", null)) or offer.task_revision != task.get("revision", null):
		return _no("offer-stale-task")
	if task.get("state", "") not in ["open", "offered"]:
		return _no("task-not-assignable")
	var required_capability := String(task.get("target", {}).get("required_capability", ""))
	if not required_capability.is_empty() and not worker.get("capabilities", []).has(required_capability):
		return _no("worker-not-qualified")
	if not String(task.get("location", "")).is_empty() and worker.get("location", "") != task.location:
		return _no("worker-not-at-task")
	if worker.get("status", "") != "active" or worker.get("available", false) != true:
		return _no("worker-unavailable")
	if not _integer(offer.get("effort_limit", null)) or offer.effort_limit <= 0:
		return _no("offer-invalid-effort")
	return {"ok": true}


## An assignment is an authorized commitment derived from one valid offer.
static func validate_assignment(assignment: Dictionary, offer: Dictionary, tick: int) -> Dictionary:
	for key in ["id", "offer_id", "task_id", "worker_id", "authorized_by"]:
		if not _text(assignment.get(key, null)):
			return _no("assignment-missing-" + key)
	if assignment.offer_id != offer.get("id", null):
		return _no("assignment-offer-mismatch")
	if assignment.task_id != offer.get("task_id", null) or assignment.worker_id != offer.get("worker_id", null):
		return _no("assignment-subject-mismatch")
	if not _integer(assignment.get("assigned_tick", null)) or assignment.assigned_tick > tick:
		return _no("assignment-invalid-time")
	if assignment.assigned_tick < int(offer.get("offered_tick", tick)) or assignment.assigned_tick > int(offer.get("expires_tick", -1)):
		return _no("assignment-outside-offer-window")
	if assignment.get("task_revision", null) != offer.get("task_revision", null):
		return _no("assignment-stale-task")
	return {"ok": true}


## Environment results are proposals until World validates and commits them.
## This function rejects stale, misattributed, future-dated and duplicate results.
static func validate_result(result: Dictionary, assignment: Dictionary, task: Dictionary, tick: int) -> Dictionary:
	for key in ["id", "assignment_id", "task_id", "worker_id"]:
		if not _text(result.get(key, null)):
			return _no("result-missing-" + key)
	if result.assignment_id != assignment.get("id", null):
		return _no("result-assignment-mismatch")
	if result.task_id != assignment.get("task_id", null) or result.worker_id != assignment.get("worker_id", null):
		return _no("result-subject-mismatch")
	if task.get("id", null) != result.task_id:
		return _no("result-task-mismatch")
	if assignment.get("state", "") not in ["assigned", "in_progress", "interrupted"]:
		return _no("result-assignment-not-active")
	if task.get("state", "") not in ["assigned", "in_progress", "interrupted", "partial"]:
		return _no("result-task-not-active")
	if task.get("assignment_id", null) != assignment.get("id", null):
		return _no("result-stale-assignment")
	if task.get("revision", null) != assignment.get("task_revision", null):
		return _no("result-stale-task")
	if not _integer(result.get("tick", null)) or result.tick < assignment.get("assigned_tick", 0) or result.tick > tick:
		return _no("result-invalid-time")
	if not OUTCOMES.has(result.get("outcome", "")):
		return _no("result-invalid-outcome")
	if not _integer(result.get("effort", null)) or result.effort < 0:
		return _no("result-invalid-effort")
	if not _integer(result.get("progress_delta", null)) or result.progress_delta < 0:
		return _no("result-invalid-progress")
	if result.effort > int(assignment.get("effort_limit", 0)):
		return _no("result-exceeds-assigned-effort")
	if result.progress_delta != result.effort:
		return _no("result-effort-progress-mismatch")
	if typeof(result.get("physical", null)) != TYPE_DICTIONARY or typeof(result.get("causes", null)) != TYPE_ARRAY:
		return _no("result-invalid-payload")
	if task.get("applied_results", []).has(result.id):
		return _no("duplicate-result")
	return {"ok": true}


## Deterministic sort key for same-tick result proposals. World remains responsible
## for validating and applying them in this order.
static func result_order(a: Dictionary, b: Dictionary) -> bool:
	if int(a.get("tick", 0)) != int(b.get("tick", 0)):
		return int(a.get("tick", 0)) < int(b.get("tick", 0))
	if String(a.get("task_id", "")) != String(b.get("task_id", "")):
		return String(a.get("task_id", "")) < String(b.get("task_id", ""))
	if String(a.get("assignment_id", "")) != String(b.get("assignment_id", "")):
		return String(a.get("assignment_id", "")) < String(b.get("assignment_id", ""))
	return String(a.get("id", "")) < String(b.get("id", ""))
