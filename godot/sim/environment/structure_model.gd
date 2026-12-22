## Deterministic evaluation of a source-qualified structural capacity envelope.
## This does not calculate capacity from arbitrary geometry or material data.
extends RefCounted

const MAX_LOAD_N := 1000000000000


static func evaluate(elements: Dictionary) -> Dictionary:
	var results := {}
	var minimum_margin_permille: Variant = null
	for element_id in elements:
		var element: Dictionary = elements[element_id]
		var capacity: int = int(element.get("allowable_load_n", -1))
		var demand: int = int(element.get("applied_load_n", -1))
		if capacity <= 0 or capacity > MAX_LOAD_N or demand < 0 or demand > MAX_LOAD_N or not bool(element.get("qualified", false)):
			return {"ok": false, "reason": "unqualified-or-invalid-structural-envelope"}
		if demand == 0:
			results[element_id] = {"within_capacity": true, "margin_permille": null}
			continue
		var margin := int(((capacity - demand) * 1000) / demand)
		results[element_id] = {"within_capacity": demand <= capacity, "margin_permille": margin}
		if minimum_margin_permille == null or margin < int(minimum_margin_permille):
			minimum_margin_permille = margin
	return {
		"ok": true,
		"elements": results,
		"minimum_margin_permille": minimum_margin_permille,
		"within_capacity": _all_within_capacity(results),
	}


static func _all_within_capacity(results: Dictionary) -> bool:
	for element_id in results:
		if not bool(results[element_id].within_capacity):
			return false
	return true
