## Water mass, contaminant transfer and treatment residual accounting tests.
extends RefCounted

const Water = preload("res://sim/environment/water_model.gd")

var fast := false
var completed := false


func run(t) -> void:
	t.begin("water and contaminant transfer")
	var tanks := {
		"source": {"water_mg": 1000000, "capacity_mg": 2000000, "contaminants_mg": {"salt": 1000, "organic": 500}},
		"target": {"water_mg": 0, "capacity_mg": 500000, "contaminants_mg": {}},
	}
	var moved := Water.transfer(tanks, "source", "target", 400000, {"salt": 300, "organic": 200})
	t.check(moved.ok, "valid quality-bearing transfer accepted")
	t.eq(moved.tanks.source.water_mg + moved.tanks.target.water_mg, 1000000, "water mass conserved")
	t.eq(moved.tanks.source.contaminants_mg.salt + moved.tanks.target.contaminants_mg.salt, 1000, "salt mass conserved")
	t.eq(moved.tanks.source.contaminants_mg.organic + moved.tanks.target.contaminants_mg.organic, 500, "organic contaminant mass conserved")

	t.begin("treatment creates product and explicit reject")
	var lot := {"water_mg": 1000000, "contaminants_mg": {"salt": 1000, "organic": 500}}
	var treated := Water.treat(lot, 900, {"salt": 800, "organic": 600})
	t.check(treated.ok, "valid treatment accepted")
	t.eq(treated.product.water_mg + treated.reject.water_mg, 1000000, "water recovery and reject close the water balance")
	t.eq(treated.product.contaminants_mg.salt + treated.reject.contaminants_mg.salt, 1000, "salt removal is transferred to reject")
	t.eq(treated.product.contaminants_mg.organic + treated.reject.contaminants_mg.organic, 500, "organic removal is transferred to reject")
	t.eq(treated.product.water_mg, 900000, "configured recovery fraction applied")

	t.begin("capacity and invalid treatment rejected")
	t.check(not Water.transfer(tanks, "source", "target", 600000, {}).ok, "tank capacity overflow rejected")
	t.check(not Water.transfer(tanks, "source", "target", 1000001, {}).ok, "transfer beyond source inventory rejected")
	var full_contaminant_target := {
		"source": {"water_mg": 1000, "capacity_mg": 1000, "contaminants_mg": {"salt": 10}},
		"target": {"water_mg": 0, "capacity_mg": 1000, "contaminants_mg": {"salt": Water.MAX_MASS_MG}},
	}
	var rejected_contaminant := Water.transfer(full_contaminant_target, "source", "target", 1, {"salt": 1})
	t.check(not rejected_contaminant.ok, "target contaminant inventory cannot exceed its declared maximum")
	t.eq(rejected_contaminant.reason, "target-contaminant-capacity-exceeded", "contaminant overflow has an explicit failure reason")
	t.eq(full_contaminant_target.target.contaminants_mg.salt, Water.MAX_MASS_MG, "failed transfer leaves the original target inventory unchanged")
	t.check(not Water.treat(lot, 1001, {}).ok, "recovery above 100 percent rejected")
	t.check(not Water.treat(lot, 900, {"salt": 1001}).ok, "contaminant removal above 100 percent rejected")
	completed = true
