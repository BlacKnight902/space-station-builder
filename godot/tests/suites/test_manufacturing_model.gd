## Qualified process routing, mass closure and inspection-state tests.
extends RefCounted

const Manufacturing = preload("res://sim/environment/manufacturing_model.gd")

var fast := false
var completed := false


func run(t) -> void:
	t.begin("qualified manufacturing process and mass closure")
	var spec := {
		"process_qualified": true,
		"machine_operational": true,
		"operator_qualified": true,
		"parameters_in_range": true,
		"inspection_result": "passed",
		"traceability_id": "LOT-001",
		"routes": {
			"steel_stock": {"product_id": "steel_beam", "emission_id": "oxide", "scrap_id": "steel_scrap", "product_permille": 800, "emission_permille": 0},
			"polymer_feed": {"product_id": "polymer_panel", "emission_id": "volatile", "scrap_id": "polymer_scrap", "product_permille": 700, "emission_permille": 100},
		},
	}
	var result := Manufacturing.process({"steel_stock": 100000, "polymer_feed": 50000}, spec)
	t.check(result.ok, "qualified manufacturing route accepted")
	t.eq(result.input_mass_mg, result.output_mass_mg, "manufacturing material ledger closes")
	t.eq(result.products_mg.steel_beam, 80000, "steel stock becomes specified product mass")
	t.eq(result.scrap_mg.steel_scrap, 20000, "unconverted steel remains explicit scrap")
	t.eq(result.part_status, "accepted", "inspection pass is separate from process completion")
	t.eq(result.traceability_id, "LOT-001", "process provenance is retained")

	t.begin("qualification and inspection gates")
	var blocked := spec.duplicate(true)
	blocked.operator_qualified = false
	t.check(not Manufacturing.process({"steel_stock": 100}, blocked).ok, "unqualified operator blocks process")
	var pending := spec.duplicate(true)
	pending.inspection_result = "pending"
	t.eq(Manufacturing.process({"steel_stock": 100}, pending).part_status, "awaiting_inspection", "uninspected part is not accepted")
	var failed := spec.duplicate(true)
	failed.inspection_result = "failed"
	t.eq(Manufacturing.process({"steel_stock": 100}, failed).part_status, "rejected", "failed inspection rejects part")
	completed = true
