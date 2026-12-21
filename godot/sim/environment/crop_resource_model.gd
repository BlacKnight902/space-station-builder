## Crop biomass resource-balance kernel.
## Potential growth is supplied by a calibrated species/environment response model.
## This kernel limits growth by carbon, water and nutrient availability.
extends RefCounted

const MAX_MASS_MG := 1000000000000
const MAX_CO2_UMOL := 1000000000


static func step(batch: Dictionary, potential_growth_mg: int, profile: Dictionary) -> Dictionary:
	if potential_growth_mg < 0 or potential_growth_mg > MAX_MASS_MG:
		return {"ok": false, "reason": "invalid-potential-growth"}
	var biomass: int = int(batch.get("dry_biomass_mg", -1))
	var co2: int = int(batch.get("co2_umol", -1))
	var water: int = int(batch.get("water_mg", -1))
	var nutrients: Dictionary = batch.get("nutrients_mg", {})
	var carbon_fraction: int = int(profile.get("carbon_fraction_permille", -1))
	var water_ratio: int = int(profile.get("water_mg_per_biomass_mg", -1))
	var nutrient_ratios: Dictionary = profile.get("nutrient_requirement_permille", {})
	if biomass < 0 or biomass > MAX_MASS_MG or co2 < 0 or co2 > MAX_CO2_UMOL or water < 0 or water > MAX_MASS_MG:
		return {"ok": false, "reason": "invalid-batch-inventory"}
	if carbon_fraction <= 0 or carbon_fraction > 1000 or water_ratio < 0 or water_ratio > 1000000:
		return {"ok": false, "reason": "invalid-crop-profile"}
	var growth := potential_growth_mg
	var co2_limited := int((co2 * 12) / carbon_fraction)
	growth = mini(growth, co2_limited)
	if water_ratio > 0:
		growth = mini(growth, int(water / water_ratio))
	for nutrient_id in nutrient_ratios:
		if typeof(nutrient_ratios[nutrient_id]) != TYPE_INT or typeof(nutrients.get(nutrient_id, 0)) != TYPE_INT:
			return {"ok": false, "reason": "non-integer-nutrient-state"}
		var ratio: int = int(nutrient_ratios[nutrient_id])
		if ratio < 0 or ratio > 1000000 or int(nutrients.get(nutrient_id, 0)) < 0 or int(nutrients.get(nutrient_id, 0)) > MAX_MASS_MG:
			return {"ok": false, "reason": "invalid-nutrient-profile-or-inventory"}
		if ratio > 0:
			growth = mini(growth, int((int(nutrients.get(nutrient_id, 0)) * 1000) / ratio))
	if biomass + growth > MAX_MASS_MG:
		return {"ok": false, "reason": "biomass-overflow"}
	var co2_used := int((growth * carbon_fraction + 11) / 12)
	var water_used := growth * water_ratio
	var nutrient_used := {}
	for nutrient_id in nutrient_ratios:
		var ratio: int = int(nutrient_ratios[nutrient_id])
		nutrient_used[nutrient_id] = int((growth * ratio + 999) / 1000)
	var next := batch.duplicate(true)
	next.dry_biomass_mg = biomass + growth
	next.co2_umol = co2 - co2_used
	next.water_mg = water - water_used
	if not next.has("nutrients_mg"):
		next["nutrients_mg"] = {}
	for nutrient_id in nutrient_used:
		next.nutrients_mg[nutrient_id] = int(nutrients.get(nutrient_id, 0)) - int(nutrient_used[nutrient_id])
	return {
		"ok": true,
		"batch": next,
		"growth_mg": growth,
		"co2_consumed_umol": co2_used,
		"water_consumed_mg": water_used,
		"nutrients_consumed_mg": nutrient_used,
		"resource_limited": growth < potential_growth_mg,
	}
