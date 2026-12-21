## Deterministic manufacturing process ledger with explicit qualification gates.
## This is a generic material-routing primitive, not a universal process recipe.
extends RefCounted

const MAX_MASS_MG := 1000000000000


static func process(feedstock_mg: Dictionary, specification: Dictionary) -> Dictionary:
	if not bool(specification.get("process_qualified", false)) or not bool(specification.get("machine_operational", false)) or not bool(specification.get("operator_qualified", false)) or not bool(specification.get("parameters_in_range", false)):
		return {"ok": false, "reason": "process-not-qualified-or-operable"}
	var routes: Dictionary = specification.get("routes", {})
	var products := {}
	var emissions := {}
	var scrap := {}
	var input_total := 0
	var output_total := 0
	for feedstock_id in feedstock_mg:
		if typeof(feedstock_mg[feedstock_id]) != TYPE_INT:
			return {"ok": false, "reason": "non-integer-feedstock"}
		var mass: int = int(feedstock_mg[feedstock_id])
		if mass < 0 or mass > MAX_MASS_MG or not routes.has(feedstock_id):
			return {"ok": false, "reason": "invalid-feedstock-or-missing-route"}
		var route: Dictionary = routes[feedstock_id]
		var product_id: String = str(route.get("product_id", ""))
		var emission_id: String = str(route.get("emission_id", ""))
		var scrap_id: String = str(route.get("scrap_id", ""))
		var product_rate: int = int(route.get("product_permille", -1))
		var emission_rate: int = int(route.get("emission_permille", -1))
		if product_id.is_empty() or emission_id.is_empty() or scrap_id.is_empty() or product_rate < 0 or emission_rate < 0 or product_rate + emission_rate > 1000:
			return {"ok": false, "reason": "invalid-process-route"}
		var product_mass: int = int((mass * product_rate) / 1000)
		var emission_mass: int = int((mass * emission_rate) / 1000)
		var scrap_mass: int = mass - product_mass - emission_mass
		products[product_id] = int(products.get(product_id, 0)) + product_mass
		emissions[emission_id] = int(emissions.get(emission_id, 0)) + emission_mass
		scrap[scrap_id] = int(scrap.get(scrap_id, 0)) + scrap_mass
		input_total += mass
		output_total += product_mass + emission_mass + scrap_mass
	if input_total != output_total:
		return {"ok": false, "reason": "mass-balance-failed"}
	var inspection: String = str(specification.get("inspection_result", "pending"))
	var part_status := "awaiting_inspection"
	if inspection == "passed":
		part_status = "accepted"
	elif inspection == "failed":
		part_status = "rejected"
	elif inspection != "pending":
		return {"ok": false, "reason": "invalid-inspection-result"}
	return {
		"ok": true,
		"products_mg": products,
		"emissions_mg": emissions,
		"scrap_mg": scrap,
		"input_mass_mg": input_total,
		"output_mass_mg": output_total,
		"part_status": part_status,
		"traceability_id": str(specification.get("traceability_id", "")),
	}
