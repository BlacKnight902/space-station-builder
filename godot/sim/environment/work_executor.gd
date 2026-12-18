## Environment physical work executor.
## Consumes immutable physical, task, worker and authorized-assignment snapshots.
## It emits proposals only: it never mutates equipment, people, tasks or history.
extends RefCounted


const MAINTENANCE_EFFORT_PER_CONDITION := 16


static func _assignment_order(a: Dictionary, b: Dictionary) -> bool:
	if String(a.get("task_id", "")) != String(b.get("task_id", "")):
		return String(a.get("task_id", "")) < String(b.get("task_id", ""))
	return String(a.get("id", "")) < String(b.get("id", ""))


## Environment owns its output freezing so it does not depend on the
## shared contract/World validation layer.
static func _freeze_value(value: Variant) -> Variant:
	if typeof(value) == TYPE_DICTIONARY:
		var frozen: Dictionary = {}
		for key in value:
			frozen[key] = _freeze_value(value[key])
		frozen.make_read_only()
		return frozen
	if typeof(value) == TYPE_ARRAY:
		var frozen_array: Array = []
		for item in value:
			frozen_array.append(_freeze_value(item))
		frozen_array.make_read_only()
		return frozen_array
	return value


static func _freeze_results(items: Array) -> Array:
	var frozen: Array = []
	for item in items:
		frozen.append(_freeze_value(item))
	frozen.make_read_only()
	return frozen


## Returns frozen result proposals for the current tick.
## Task shape: {id, revision, state, assignment_id, progress, target_condition,
## target: {kind, equipment_id, required_capability}, causes}.
## Assignment shape is the authorized WorkAssignment contract.
## Worker shape is Civilization.worker_snapshots(), never an Individual record.
static func execute(physical: Dictionary, tasks: Array, workers: Array, assignments: Array, tick: int) -> Array:
	var worker_by_id := {}
	for worker in workers:
		worker_by_id[String(worker.get("id", ""))] = worker
	var task_by_id := {}
	for task in tasks:
		task_by_id[String(task.get("id", ""))] = task
	var ordered := assignments.duplicate(true)
	ordered.sort_custom(_assignment_order)
	var proposals := []
	var proposed_tasks := {}
	for assignment in ordered:
		var task_id := String(assignment.get("task_id", ""))
		if proposed_tasks.has(task_id):
			continue
		var task = task_by_id.get(task_id, null)
		if task == null:
			continue
		if task.get("state", "") not in ["assigned", "in_progress", "interrupted", "partial"]:
			continue
		if task.get("assignment_id", null) != assignment.get("id", null):
			continue
		if int(task.get("revision", -1)) != int(assignment.get("task_revision", -2)):
			continue
		if int(assignment.get("assigned_tick", tick + 1)) > tick:
			continue
		var worker_id := String(assignment.get("worker_id", ""))
		var worker = worker_by_id.get(worker_id, null)
		if worker == null or worker.get("status", "") != "active" or worker.get("available", false) != true:
			continue
		var target: Dictionary = task.get("target", {})
		var capability := String(target.get("required_capability", ""))
		if capability.is_empty() or not worker.get("capabilities", []).has(capability):
			continue
		var equipment_id := String(target.get("equipment_id", ""))
		var equipment = physical.get("systems", {}).get("equipment", {}).get(equipment_id, null)
		if equipment == null or String(equipment.get("place", "")) != String(worker.get("location", "")):
			continue
		if String(target.get("kind", "")) != "equipment-maintenance":
			continue
		var target_condition := int(target.get("target_condition", 1000))
		var progress := int(task.get("progress", 0))
		var required_tool := String(target.get("required_tool", ""))
		if not required_tool.is_empty() and int(physical.get("systems", {}).get("stocks", {}).get(required_tool, 0)) <= 0:
			var tool_block_id := "R:%s:%s:%d" % [task_id, String(assignment.id), tick]
			proposals.append({
				"id": tool_block_id,
				"assignment_id": String(assignment.id),
				"task_id": task_id,
				"worker_id": worker_id,
				"tick": tick,
				"outcome": "blocked",
				"effort": 0,
				"progress_delta": 0,
				"physical": {"kind": "equipment-maintenance", "equipment_id": equipment_id, "condition_delta": 0, "progress_remainder": progress, "block_reason": "missing-tool:" + required_tool},
				"causes": task.get("causes", []).duplicate(),
			})
			proposed_tasks[task_id] = true
			continue
		if String(equipment.get("state", "")) == "failed":
			var spares := int(physical.get("systems", {}).get("stocks", {}).get("spares", 0))
			var recovery_id := "R:%s:%s:%d" % [task_id, String(assignment.id), tick]
			var recovery_outcome := "partial" if spares > 0 else "blocked"
			proposals.append({
				"id": recovery_id,
				"assignment_id": String(assignment.id),
				"task_id": task_id,
				"worker_id": worker_id,
				"tick": tick,
				"outcome": recovery_outcome,
				"effort": 0,
				"progress_delta": 0,
				"physical": {
					"kind": "equipment-maintenance",
					"equipment_id": equipment_id,
					"condition_delta": 0,
					"condition_set": 100 if spares > 0 else null,
					"spares_delta": -1 if spares > 0 else 0,
					"progress_remainder": 0 if spares > 0 else progress,
					"spare_used": spares > 0,
					"block_reason": "" if spares > 0 else "no-spares",
				},
				"causes": task.get("causes", []).duplicate(),
			})
			proposed_tasks[task_id] = true
			continue
		if task.get("state", "") in ["assigned", "in_progress", "partial", "interrupted"] and int(equipment.get("condition", 0)) >= target_condition and String(equipment.get("state", "")) == "ok":
			var verification_id := "R:%s:%s:%d" % [task_id, String(assignment.id), tick]
			proposals.append({
				"id": verification_id,
				"assignment_id": String(assignment.id),
				"task_id": task_id,
				"worker_id": worker_id,
				"tick": tick,
				"outcome": "completed",
				"effort": 0,
				"progress_delta": 0,
				"physical": {"kind": "equipment-maintenance", "equipment_id": equipment_id, "condition_delta": 0, "progress_remainder": progress, "verified": true},
				"causes": task.get("causes", []).duplicate(),
			})
			proposed_tasks[task_id] = true
			continue
		var capacity := int(worker.get("effort_capacity", 0))
		var limit := int(assignment.get("effort_limit", 0))
		var effort := mini(capacity, limit)
		if effort <= 0:
			continue
		var total_effort := progress + effort
		var condition_delta := total_effort / MAINTENANCE_EFFORT_PER_CONDITION
		var progress_remainder := total_effort % MAINTENANCE_EFFORT_PER_CONDITION
		var target_condition := int(target.get("target_condition", 1000))
		var outcome := "partial" if int(equipment.get("condition", 0)) + condition_delta >= target_condition else "progress"
		var result_id := "R:%s:%s:%d" % [task_id, String(assignment.id), tick]
		proposals.append({
			"id": result_id,
			"assignment_id": String(assignment.id),
			"task_id": task_id,
			"worker_id": worker_id,
			"tick": tick,
			"outcome": outcome,
			"effort": effort,
			"progress_delta": effort,
			"physical": {
				"kind": "equipment-maintenance",
				"equipment_id": equipment_id,
				"effort_delta": effort,
				"condition_delta": condition_delta,
				"progress_remainder": progress_remainder,
			},
			"causes": task.get("causes", []).duplicate(),
		})
		proposed_tasks[task_id] = true
	return _freeze_results(proposals)
