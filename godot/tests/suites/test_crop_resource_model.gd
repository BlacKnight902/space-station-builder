## Crop resource limitation and biomass carbon accounting tests.
extends RefCounted

const Crop = preload("res://sim/environment/crop_resource_model.gd")

var fast := false
var completed := false


func run(t) -> void:
	t.begin("growth limited by carbon water and nutrients")
	var batch := {
		"dry_biomass_mg": 100000,
		"co2_umol": 18750,
		"water_mg": 5000,
		"nutrients_mg": {"nitrogen": 5, "phosphorus": 20},
	}
	var profile := {
		"carbon_fraction_permille": 450,
		"water_mg_per_biomass_mg": 5,
		"nutrient_requirement_permille": {"nitrogen": 10, "phosphorus": 2},
	}
	var result := Crop.step(batch, 1000, profile)
	t.check(result.ok, "valid crop resource step accepted")
	t.eq(result.growth_mg, 500, "carbon and nutrient availability limit potential growth")
	t.eq(result.co2_consumed_umol, 18750, "carbon uptake is constrained by available CO2")
	t.eq(result.water_consumed_mg, 2500, "water uptake follows profile requirement")
	t.eq(result.nutrients_consumed_mg.nitrogen, 5, "limiting nutrient is consumed")
	t.eq(result.batch.dry_biomass_mg, 100500, "dry biomass increases by constrained growth")
	t.eq(result.batch.co2_umol, 0, "CO2 inventory never becomes negative")
	t.eq(result.batch.water_mg, 2500, "water inventory is reduced by uptake")

	t.begin("zero resources and invalid profile")
	var empty := batch.duplicate(true)
	empty.co2_umol = 0
	var no_growth := Crop.step(empty, 1000, profile)
	t.eq(no_growth.growth_mg, 0, "no carbon supply means no growth")
	t.check(not Crop.step(batch, 1000, {"carbon_fraction_permille": 1200, "water_mg_per_biomass_mg": 1}).ok, "invalid carbon fraction rejected")
	completed = true
