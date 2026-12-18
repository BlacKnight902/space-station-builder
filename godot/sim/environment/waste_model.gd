## Deterministic typed waste-stream partitioning kernel.
## Pure Environment primitive; process-specific recipes require qualification.
extends RefCounted

const MAX_MASS_MG := 1000000000000


## Each material mass is partitioned into product, emissions and residual.
## Fractions are permille; residual receives the integer remainder so the
## material ledger closes exactly. No material is destroyed by this helper.
static func process(feedstock_mg: Dictionary, recipe: Dictionary) -> Dictionary:
	var product := {}
	var emissions := {}
	var residual := {}
	for material_id in feedstock_mg:
		if typeof(feedstock_mg[material_id]) != TYPE_INT:
			return {"ok": false, "reason": "non-integer-feedstock"}
		var mass: int = int(feedstock_mg[material_id])
		if mass < 0 or mass > MAX_MASS_MG or not recipe.has(material_id):
			return {"ok": false, "reason": "missing-recipe-or-negative-feedstock"}
		var rule: Dictionary = recipe[material_id]
		var product_rate: int = int(rule.get("product_permille", -1))
		var emission_rate: int = int(rule.get("emission_permille", -1))
		if product_rate < 0 or emission_rate < 0 or product_rate + emission_rate > 1000:
			return {"ok": false, "reason": "invalid-recipe-fractions"}
		var product_mass: int = int((mass * product_rate) / 1000)
		var emission_mass: int = int((mass * emission_rate) / 1000)
		product[material_id] = product_mass
		emissions[material_id] = emission_mass
		residual[material_id] = mass - product_mass - emission_mass
	return {"ok": true, "product_mg": product, "emissions_mg": emissions, "residual_mg": residual}
