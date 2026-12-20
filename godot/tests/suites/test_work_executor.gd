## Environment executor tests: immutable inputs, deterministic proposals and physical bounds.
extends RefCounted

const Executor = preload("res://sim/environment/work_executor.gd")

var fast := false
var completed := false


static func _physical(state: String = "degraded") -> Dictionary:
	return {"systems": {"equipment": {"recycler": {"id": "recycler", "place": "C1", "condition": 300, "state": state}}, "stocks": {"spares": 0, "maintenance_kits": 1}}}


static func _task(progress: int = 14) -> Dictionary:
	return {
		"id": "T-0001",
		"revision": 1,
		"state": "assigned",
		"assignment_id": "A-0001",
		"progress": progress,
		
		"target": {"kind": "equipment-maintenance", "equipment_id": "recycler", "required_capability": "maintenance", "required_tool": "maintenance_kits", "target_condition": 301},
		"causes": ["E-0001"],
	}


static func _worker() -> Dictionary:
	return {"id": "P-0001", "status": "active", "available": true, "location": "C1", "role": "engineer", "capabilities": ["maintenance"], "effort_capacity": 4}


static func _assignment() -> Dictionary:
	return {"id": "A-0001", "task_id": "T-0001", "worker_id": "P-0001", "authorized_by": "player", "assigned_tick": 10, "task_revision": 1, "effort_limit": 4}


func run(t) -> void:
	t.begin("physical work proposal")
	var physical := _physical()
	var task := _task()
	var worker := _worker()
	var assignment := _assignment()
	var proposals: Array = Executor.execute(physical, [task], [worker], [assignment], 11)
	t.eq(proposals.size(), 1, "one eligible assignment produces one proposal")
	if not proposals.is_empty():
		var result: Dictionary = proposals[0]
		t.eq(result.id, "R:T-0001:A-0001:11", "result identity is deterministic")
		t.eq(result.outcome, "partial", "reaching the physical target awaits a separate verification result")
		t.eq(result.effort, 4, "effort is bounded by worker capacity and assignment limit")
		t.eq(result.progress_delta, 4, "progress delta equals accepted effort")
		t.eq(result.physical.equipment_id, "recycler", "proposal identifies the physical target")
		t.eq(result.physical.condition_delta, 1, "accumulated effort crosses exactly one condition point")
		t.eq(result.causes, ["E-0001"], "causal references are carried forward")
	t.check(proposals.is_read_only(), "result collection is immutable")
	if not proposals.is_empty():
		t.check(proposals[0].is_read_only() and proposals[0].physical.is_read_only(), "result and physical payload are deeply immutable")
	t.eq(int(physical.systems.equipment.recycler.condition), 300, "executor does not mutate physical state")

	t.begin("separate verification proposal")
	var verify_task := _task(0)
	verify_task.state = "partial"
	var verify_physical := _physical("ok")
	verify_physical.systems.equipment.recycler.condition = 301
	var verified: Array = Executor.execute(verify_physical, [verify_task], [worker], [assignment], 12)
	t.eq(verified.size(), 1, "reached target produces a verification proposal")
	if not verified.is_empty():
		t.eq(verified[0].outcome, "completed", "verification closes the task")
		t.check(verified[0].physical.verified, "verification is explicitly recorded")
		t.eq(verified[0].effort, 0, "verification does not consume maintenance effort")

	t.begin("assignment and capability guards")
	var unavailable := worker.duplicate(true)
	unavailable.available = false
	t.eq(Executor.execute(physical, [task], [unavailable], [assignment], 11).size(), 0, "unavailable worker cannot execute")
	var wrong_place := worker.duplicate(true)
	wrong_place.location = "C2"
	t.eq(Executor.execute(physical, [task], [wrong_place], [assignment], 11).size(), 0, "worker must be at the equipment")
	var unqualified := worker.duplicate(true)
	unqualified.capabilities = []
	t.eq(Executor.execute(physical, [task], [unqualified], [assignment], 11).size(), 0, "worker must have the required capability")
	var no_tools := _physical()
	no_tools.systems.stocks.maintenance_kits = 0
	var tool_block: Array = Executor.execute(no_tools, [task], [worker], [assignment], 11)
	t.eq(tool_block.size(), 1, "missing maintenance kit produces a blocked result")
	if not tool_block.is_empty():
		t.eq(tool_block[0].outcome, "blocked", "missing tools block work")
		t.eq(tool_block[0].physical.block_reason, "missing-tool:maintenance_kits", "tool blocker is explicit")
	var stale := assignment.duplicate(true)
	stale.task_revision = 2
	t.eq(Executor.execute(physical, [task], [worker], [stale], 11).size(), 0, "stale task revision cannot execute")
	var future := assignment.duplicate(true)
	future.assigned_tick = 12
	t.eq(Executor.execute(physical, [task], [worker], [future], 11).size(), 0, "future assignment cannot execute")
	var failed_physical := _physical("failed")
	var blocked: Array = Executor.execute(failed_physical, [task], [worker], [assignment], 11)
	t.eq(blocked.size(), 1, "failed unit produces a blocked proposal when no spare exists")
	if not blocked.is_empty():
		t.eq(blocked[0].outcome, "blocked", "no-spare result is explicitly blocked")
		t.eq(blocked[0].physical.block_reason, "no-spares", "blocker is recorded")
	var spare_physical := _physical("failed")
	spare_physical.systems.stocks.spares = 1
	var recovery: Array = Executor.execute(spare_physical, [task], [worker], [assignment], 11)
	t.eq(recovery.size(), 1, "failed unit can be recovered when a spare exists")
	if not recovery.is_empty():
		t.eq(recovery[0].outcome, "partial", "spare recovery returns the task to physical work")
		t.eq(recovery[0].physical.condition_set, 100, "spare restores the minimum serviceable condition")
		t.eq(recovery[0].physical.spares_delta, -1, "recovery consumes exactly one spare")

	completed = true
