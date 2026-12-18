## Typed waste process partitioning and mass-closure tests.
extends RefCounted

const Waste = preload("res://sim/environment/waste_model.gd")

var fast := false
var completed := false


func run(t) -> void:
	t.begin("waste process partitions feedstock")
	var feedstock := {"organic": 100000, "metal": 50000, "polymer": 25000}
	var recipe := {
		"organic": {"product_permille": 200, "emission_permille": 300},
		"metal": {"product_permille": 800, "emission_permille": 0},
		"polymer": {"product_permille": 100, "emission_permille": 500},
	}
	var result := Waste.process(feedstock, recipe)
	t.check(result.ok, "valid waste process recipe accepted")
	for material_id in feedstock:
		var total: int = result.product_mg[material_id] + result.emissions_mg[material_id] + result.residual_mg[material_id]
		t.eq(total, feedstock[material_id], "%s mass closes across product, emissions and residual" % material_id)

	t.begin("invalid feedstock and process fractions rejected")
	t.check(not Waste.process({"unknown": 100}, {}).ok, "missing material recipe rejected")
	t.check(not Waste.process({"metal": -1}, {"metal": {"product_permille": 100, "emission_permille": 0}}).ok, "negative feedstock rejected")
	t.check(not Waste.process({"metal": 100}, {"metal": {"product_permille": 800, "emission_permille": 300}}).ok, "process fractions above total mass rejected")
	completed = true
