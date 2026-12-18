## World-owned work lifecycle coordination.
## Tasks are persisted beside station systems; Civilization owns offers and
## assignments; Environment commits only validated physical result payloads.
extends RefCounted

const Ids = preload("res://sim/foundation/ids.gd")
const EventLog = preload("res://sim/history/event_log.gd")
const Work = preload("res://sim/contracts/work.gd")
const Snapshot = preload("res://sim/contracts/snapshot.gd")
const Env = preload("res://sim/environment/environment.gd")
const Civilization = preload("res://sim/civilization/civilization.gd")
const Systems = preload("res://sim/environment/systems.gd")


static func enabled(env: Dictionary) -> bool:
	return env.has("systems") and env.systems.has("work")


## Create one task per migrated equipment unit once it reaches its maintenance
## trigger. A task remains open until accepted work restores the configured margin.
static func refresh_tasks(env: Dictionary, f: Dictionary) -> void:
	if not enabled(env):
		return
	var work: Dictionary = env.systems.work
	for existing_id in work.tasks:
		var existing_task: Dictionary = work.tasks[existing_id]
		if existing_task.get("state", "") == "blocked":
			var blocked_equipment = env.systems.equipment.get(existing_task.get("equipment_id", ""), null)
			var block_reason := String(existing_task.get("block_reason", ""))
			var can_resume := false
			if block_reason == "no-spares":
				can_resume = blocked_equipment != null and blocked_equipment.state == "failed" and int(env.systems.stocks.get("spares", 0)) > 0
			elif block_reason.begins_with("missing-tool:"):
				var tool_id := block_reason.substr("missing-tool:".length())
				can_resume = int(env.systems.stocks.get(tool_id, 0)) > 0
			if can_resume and Work.can_transition("blocked", "open"):
				existing_task.state = "open"
				existing_task.block_reason = ""
				existing_task.assignment_id = null
				existing_task.revision = int(existing_task.revision) + 1
				var reopen_event_id = EventLog.emit(f, {"type": "work.task.reopened", "place": existing_task.get("location", null), "subjects": [], "causes": existing_task.get("causes", []).duplicate(), "truth": {"task": existing_task.id, "reason": block_reason}})
				existing_task.causes.append(String(reopen_event_id))
	var equipment_ids: Array = work.get("migrated_equipment", []).duplicate()
	equipment_ids.sort()
	for equipment_id in equipment_ids:
		var equipment = env.systems.equipment.get(equipment_id, null)
		if equipment == null:
			continue
		var active := false
		for task_id in work.tasks:
			var existing: Dictionary = work.tasks[task_id]
			if existing.get("equipment_id", "") == equipment_id and existing.get("state", "") not in ["completed", "cancelled", "failed"]:
				active = true
				break
		if active or int(equipment.condition) > int(work.get("trigger_condition", 800)):
			continue
		var task_id := Ids.mint(f, "T")
		var causes := [equipment.event] if equipment.event != null else []
		var target_condition := mini(1000, maxi(int(equipment.condition) + int(work.get("repair_margin", 50)), maxi(int(work.get("trigger_condition", 800)) + int(work.get("repair_margin", 50)), Systems.DEGRADED + Systems.MARGIN)))
		var event_id := EventLog.emit(f, {
			"type": "work.task.created",
			"place": equipment.place,
			"causes": causes,
			"truth": {"task": task_id, "equipment": equipment_id, "condition": equipment.condition, "targetCondition": target_condition},
		})
		work.tasks[task_id] = {
			"id": task_id,
			"revision": 1,
			"state": "open",
			"assignment_id": null,
			"equipment_id": equipment_id,
			"location": equipment.place,
			"target": {
				"kind": "equipment-maintenance",
				"equipment_id": equipment_id,
				"required_capability": "maintenance",
				"required_tool": "maintenance_kits",
				"target_condition": target_condition,
			},
			"progress": 0,
			"applied_results": [],
			"causes": [event_id],
			"created_tick": f.tick,
		}


## Stable, immutable task view for Civilization and Environment.
static func task_snapshots(env: Dictionary) -> Array:
	var out := []
	if not enabled(env):
		return Snapshot.frozen(out)
	var ids: Array = env.systems.work.tasks.keys()
	ids.sort()
	for id in ids:
		var task: Dictionary = env.systems.work.tasks[id]
		if task.get("state", "") not in ["completed", "cancelled", "failed"]:
			out.append(task)
	return Snapshot.frozen(out)


## Keep task lifecycle labels aligned with the live offer collection.
static func sync_offer_states(env: Dictionary, civ: Dictionary) -> void:
	if not enabled(env):
		return
	var offered_tasks := {}
	if civ.has("workOffers"):
		for offer_id in civ.workOffers:
			offered_tasks[String(civ.workOffers[offer_id].get("task_id", ""))] = true
	for task_id in env.systems.work.tasks:
		var task: Dictionary = env.systems.work.tasks[task_id]
		if task.get("state", "") == "open" and offered_tasks.has(String(task_id)):
			task.state = "offered"
		elif task.get("state", "") == "offered" and not offered_tasks.has(String(task_id)):
			task.state = "open"


## Interrupt an assignment when its worker is temporarily unavailable.
## A departed/dead worker releases the task for a new offer; a living worker
## resumes the same assignment when their rota/health/activity permits.
static func interrupt_unavailable(env: Dictionary, civ: Dictionary, workers: Array, f: Dictionary) -> void:
	if not enabled(env) or not civ.has("workAssignments"):
		return
	var worker_by_id := {}
	for worker in workers:
		worker_by_id[String(worker.get("id", ""))] = worker
	var assignment_ids: Array = civ.workAssignments.keys()
	assignment_ids.sort()
	for assignment_id in assignment_ids:
		var assignment: Dictionary = civ.workAssignments[assignment_id]
		if assignment.get("state", "") not in ["assigned", "in_progress", "interrupted"]:
			continue
		var task = env.systems.work.tasks.get(assignment.get("task_id", ""), null)
		if task == null:
			continue
		var worker = worker_by_id.get(String(assignment.get("worker_id", "")), null)
		if worker == null or worker.get("status", "") != "active":
			if not Work.can_transition(String(task.get("state", "")), "open"):
				continue
			task.state = "open"
			task.assignment_id = null
			task.revision = int(task.revision) + 1
			Civilization.update_assignment(civ, String(assignment_id), int(task.revision), "cancelled")
			var release_event_id = EventLog.emit(f, {"type": "work.assignment.released", "place": task.location, "subjects": [String(assignment.get("worker_id", ""))], "causes": task.get("causes", []).duplicate(), "truth": {"task": task.id, "assignment": assignment_id, "reason": "worker no longer active"}})
			if not task.causes.has(String(release_event_id)):
				task.causes.append(String(release_event_id))
		elif worker.get("available", false) != true and assignment.get("state", "") != "interrupted":
			task.state = "interrupted"
			task.revision = int(task.revision) + 1
			Civilization.update_assignment(civ, String(assignment_id), int(task.revision), "interrupted")
			var interruption_event_id = EventLog.emit(f, {"type": "work.assignment.interrupted", "place": task.location, "subjects": [String(assignment.worker_id)], "causes": task.get("causes", []).duplicate(), "truth": {"task": task.id, "assignment": assignment_id, "reason": "worker temporarily unavailable"}})
			if not task.causes.has(String(interruption_event_id)):
				task.causes.append(String(interruption_event_id))


## Validate the maintenance payload against the task's prior progress and
## current equipment state. A well-formed envelope alone must not permit a
## zero-effort result to mint condition, consume unearned stock or skip work.
static func _valid_maintenance_payload(result: Dictionary, task: Dictionary, equipment: Dictionary) -> bool:
	var physical: Dictionary = result.get("physical", {})
	if String(physical.get("kind", "")) != "equipment-maintenance":
		return false
	for key in ["condition_delta", "progress_remainder"]:
		if typeof(physical.get(key, null)) != TYPE_INT:
			return false
	if physical.has("spares_delta") and typeof(physical.spares_delta) != TYPE_INT:
		return false
	var effort := int(result.get("effort", -1))
	var outcome := String(result.get("outcome", ""))
	var condition_delta := int(physical.condition_delta)
	var remainder := int(physical.progress_remainder)
	var spares_delta := int(physical.get("spares_delta", 0))
	var prior_progress := int(task.get("progress", 0))
	var target_condition := int(task.get("target", {}).get("target_condition", 1000))
	if condition_delta < 0 or remainder < 0 or remainder >= Systems.MAINT_COST:
		return false
	if bool(physical.get("verified", false)):
		return outcome == "completed" and effort == 0 and condition_delta == 0 and spares_delta == 0 and remainder == prior_progress and int(equipment.get("condition", 0)) >= target_condition and String(equipment.get("state", "")) == "ok" and not physical.has("condition_set")
	if bool(physical.get("spare_used", false)):
		return outcome == "partial" and effort == 0 and condition_delta == 0 and remainder == 0 and spares_delta == -1 and int(physical.get("condition_set", -1)) == Systems.AFTER_SPARE and String(equipment.get("state", "")) == "failed"
	if physical.has("condition_set") and physical.get("condition_set") != null:
		return false
	if outcome == "blocked":
		return effort == 0 and condition_delta == 0 and spares_delta == 0 and remainder == prior_progress and not String(physical.get("block_reason", "")).is_empty()
	if outcome not in ["progress", "partial"] or effort <= 0 or spares_delta != 0:
		return false
	var total_effort := prior_progress + effort
	var expected_delta := int(total_effort / Systems.MAINT_COST)
	var expected_remainder := total_effort % Systems.MAINT_COST
	if condition_delta != expected_delta or remainder != expected_remainder:
		return false
	var reaches_target := int(equipment.get("condition", 0)) + expected_delta >= target_condition
	return (outcome == "partial") == reaches_target


## Validate, order and commit each physical result exactly once.
static func commit_results(env: Dictionary, civ: Dictionary, proposals: Array, f: Dictionary) -> Array:
	var ordered := proposals.duplicate(true)
	ordered.sort_custom(Work.result_order)
	var committed := []
	for result in ordered:
		var task = env.systems.work.tasks.get(result.get("task_id", ""), null)
		var assignment = civ.get("workAssignments", {}).get(result.get("assignment_id", ""), null)
		if task == null or assignment == null:
			continue
		var validation := Work.validate_result(result, assignment, task, f.tick)
		if not validation.ok:
			continue
		if String(result.physical.get("equipment_id", "")) != String(task.get("equipment_id", "")):
			continue
		var equipment: Dictionary = env.systems.equipment.get(task.get("equipment_id", ""), {})
		if equipment.is_empty() or not _valid_maintenance_payload(result, task, equipment):
			continue
		var event_id = Env.commit_work_result(env, result, f)
		if event_id == null:
			continue
		task.progress = int(result.physical.get("progress_remainder", 0))
		task.applied_results.append(String(result.id))
		if not task.causes.has(String(event_id)):
			task.causes.append(String(event_id))
		task.revision = int(task.revision) + 1
		if result.outcome == "completed":
			task.state = "completed"
			task.assignment_id = null
			Civilization.update_assignment(civ, String(assignment.id), int(task.revision), "completed")
		elif result.outcome == "blocked":
			task.state = "blocked"
			task.block_reason = String(result.physical.get("block_reason", "blocked"))
			task.assignment_id = null
			Civilization.update_assignment(civ, String(assignment.id), int(task.revision), "blocked")
		elif result.outcome == "partial":
			task.state = "partial"
			Civilization.update_assignment(civ, String(assignment.id), int(task.revision), "in_progress")
		else:
			task.state = "in_progress"
			Civilization.update_assignment(civ, String(assignment.id), int(task.revision), "in_progress")
		Civilization.apply_work_result(civ, result, String(event_id))
		committed.append(String(result.id))
	return committed


## Read model for Mission Control and presentation. It exposes work state, not
## the private person records behind worker snapshots.
static func summary(env: Dictionary, civ: Dictionary) -> Dictionary:
	var tasks := []
	var offers := []
	if enabled(env):
		var task_ids: Array = env.systems.work.tasks.keys()
		task_ids.sort()
		for id in task_ids:
			var task: Dictionary = env.systems.work.tasks[id]
			tasks.append({
				"id": task.id,
				"state": task.state,
				"equipment_id": task.equipment_id,
				"location": task.location,
				"target_condition": task.target.target_condition,
				"progress": task.progress,
				"assignment_id": task.assignment_id,
				"block_reason": task.get("block_reason", ""),
				"created_tick": task.created_tick,
			})
	if civ.has("workOffers"):
		var offer_ids: Array = civ.workOffers.keys()
		offer_ids.sort()
		for id in offer_ids:
			var offer: Dictionary = civ.workOffers[id]
			offers.append(offer.duplicate(true))
	var assignments := []
	if civ.has("workAssignments"):
		var assignment_ids: Array = civ.workAssignments.keys()
		assignment_ids.sort()
		for id in assignment_ids:
			var assignment: Dictionary = civ.workAssignments[id]
			assignments.append({
				"id": assignment.id,
				"task_id": assignment.task_id,
				"worker_id": assignment.worker_id,
				"state": assignment.state,
				"authorized_by": assignment.authorized_by,
				"assigned_tick": assignment.assigned_tick,
			})
	return {"tasks": tasks, "offers": offers, "assignments": assignments}
