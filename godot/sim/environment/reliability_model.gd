## Deterministic service capability from component state and dependency topology.
## This is not a calibrated probabilistic reliability model.
extends RefCounted


static func service_state(components: Dictionary, specification: Dictionary, common_causes: Dictionary = {}) -> Dictionary:
	var failed := []
	var required_ok := true
	var groups_ok := true
	var active_required := []
	for component_id in specification.get("required", []):
		if not components.has(component_id):
			return {"ok": false, "reason": "unknown-required-component"}
		if not _available(components[component_id], common_causes):
			failed.append(component_id)
			required_ok = false
		else:
			active_required.append(component_id)
	var active_alternatives := {}
	for group_id in specification.get("alternative_groups", {}):
		var available := []
		for component_id in specification.alternative_groups[group_id]:
			if not components.has(component_id):
				return {"ok": false, "reason": "unknown-alternative-component"}
			if _available(components[component_id], common_causes):
				available.append(component_id)
			else:
				failed.append(component_id)
		active_alternatives[group_id] = available
		if available.is_empty():
			failed.append("group:" + str(group_id))
			groups_ok = false
	return {
		"ok": true,
		"available": required_ok and groups_ok,
		"failed_dependencies": failed,
		"active_required": active_required,
		"active_alternatives": active_alternatives,
	}


static func _available(component: Dictionary, common_causes: Dictionary) -> bool:
	var state: String = str(component.get("state", "unknown"))
	if state != "operational" and state != "degraded":
		return false
	var cause_id: String = str(component.get("common_cause_id", ""))
	if not cause_id.is_empty() and bool(common_causes.get(cause_id, false)):
		return false
	return true
