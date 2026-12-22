## Deterministic quality-bearing water inventory and treatment kernel.
## Pure Environment primitive; authoritative station integration is not yet wired.
extends RefCounted

const MAX_MASS_MG := 1000000000000


static func _valid_contaminants(contaminants: Dictionary) -> bool:
	for contaminant_id in contaminants:
		if typeof(contaminants[contaminant_id]) != TYPE_INT or int(contaminants[contaminant_id]) < 0 or int(contaminants[contaminant_id]) > MAX_MASS_MG:
			return false
	return true


static func transfer(tanks: Dictionary, source_id: String, target_id: String, water_mg: int, contaminants_mg: Dictionary = {}) -> Dictionary:
	if not tanks.has(source_id) or not tanks.has(target_id) or source_id == target_id:
		return {"ok": false, "reason": "invalid-tank-route"}
	if water_mg < 0 or water_mg > MAX_MASS_MG:
		return {"ok": false, "reason": "negative-water-transfer"}
	var source: Dictionary = tanks[source_id]
	var target: Dictionary = tanks[target_id]
	if not _valid_contaminants(source.get("contaminants_mg", {})) or not _valid_contaminants(target.get("contaminants_mg", {})):
		return {"ok": false, "reason": "invalid-contaminant-inventory"}
	var available: int = int(source.get("water_mg", -1))
	var capacity: int = int(target.get("capacity_mg", -1))
	var target_water: int = int(target.get("water_mg", -1))
	if available < 0 or available > MAX_MASS_MG or capacity < 0 or capacity > MAX_MASS_MG or target_water < 0 or target_water > MAX_MASS_MG or water_mg > available:
		return {"ok": false, "reason": "invalid-water-inventory"}
	if target_water + water_mg > capacity:
		return {"ok": false, "reason": "tank-capacity-exceeded"}
	var next := tanks.duplicate(true)
	for contaminant_id in contaminants_mg:
		if typeof(contaminants_mg[contaminant_id]) != TYPE_INT:
			return {"ok": false, "reason": "invalid-contaminant-transfer"}
		var amount: int = int(contaminants_mg[contaminant_id])
		var source_amount: int = int(source.get("contaminants_mg", {}).get(contaminant_id, 0))
		var target_amount: int = int(target.get("contaminants_mg", {}).get(contaminant_id, 0))
		if amount < 0 or amount > MAX_MASS_MG or source_amount < amount:
			return {"ok": false, "reason": "insufficient-contaminant-inventory"}
		if target_amount + amount > MAX_MASS_MG:
			return {"ok": false, "reason": "target-contaminant-capacity-exceeded"}
	next[source_id].water_mg -= water_mg
	next[target_id].water_mg += water_mg
	for contaminant_id in contaminants_mg:
		var amount: int = int(contaminants_mg[contaminant_id])
		if not next[source_id].has("contaminants_mg"):
			next[source_id]["contaminants_mg"] = {}
		if not next[target_id].has("contaminants_mg"):
			next[target_id]["contaminants_mg"] = {}
		next[source_id].contaminants_mg[contaminant_id] = int(next[source_id].contaminants_mg.get(contaminant_id, 0)) - amount
		next[target_id].contaminants_mg[contaminant_id] = int(next[target_id].contaminants_mg.get(contaminant_id, 0)) + amount
	return {"ok": true, "tanks": next}


## Split a water lot into treated product and reject. Removed contaminants are
## transferred to the explicit reject stream. All masses are milligrams.
static func treat(lot: Dictionary, water_recovery_permille: int, contaminant_removal_permille: Dictionary) -> Dictionary:
	var water: int = int(lot.get("water_mg", -1))
	var contaminants: Dictionary = lot.get("contaminants_mg", {})
	if water < 0 or water > MAX_MASS_MG or water_recovery_permille < 0 or water_recovery_permille > 1000 or not _valid_contaminants(contaminants):
		return {"ok": false, "reason": "invalid-treatment-input"}
	var product_water: int = int((water * water_recovery_permille) / 1000)
	var reject_water: int = water - product_water
	var product_contaminants := {}
	var reject_contaminants := {}
	for contaminant_id in contaminants:
		var amount: int = int(contaminants[contaminant_id])
		var removal: int = int(contaminant_removal_permille.get(contaminant_id, 0))
		if amount < 0 or amount > MAX_MASS_MG or removal < 0 or removal > 1000:
			return {"ok": false, "reason": "invalid-contaminant-treatment"}
		var removed: int = int((amount * removal) / 1000)
		product_contaminants[contaminant_id] = amount - removed
		reject_contaminants[contaminant_id] = removed
	return {
		"ok": true,
		"product": {"water_mg": product_water, "contaminants_mg": product_contaminants},
		"reject": {"water_mg": reject_water, "contaminants_mg": reject_contaminants},
	}
