## Atmosphere species inventory, transfer conservation and ideal-gas pressure tests.
extends RefCounted

const Atmosphere = preload("res://sim/environment/atmosphere_model.gd")

var fast := false
var completed := false


func run(t) -> void:
	t.begin("ideal gas pressure and partial pressure")
	var cabin := {
		"volume_l": 1000,
		"temperature_mk": 300000,
		"species_umol": {"N2": 790000, "O2": 210000},
	}
	var pressure := Atmosphere.pressures(cabin)
	t.check(pressure.ok, "valid compartment pressure is calculated")
	t.eq(pressure.partial_pressure_mpa.O2, 523782, "oxygen partial pressure uses its species inventory")
	t.eq(pressure.total_pressure_mpa, 2494200, "total pressure uses the sum of gas species")
	t.check(not Atmosphere.pressures({"volume_l": 0, "temperature_mk": 300000, "species_umol": {"O2": 1}}).ok, "zero volume rejected")
	t.check(not Atmosphere.pressures({"volume_l": 1, "temperature_mk": 300000, "species_umol": {"O2": -1}}).ok, "negative species inventory rejected")

	t.begin("simultaneous transfer conserves each species")
	var compartments := {
		"a": {"species_umol": {"O2": 1000, "N2": 500}},
		"b": {"species_umol": {"O2": 0, "N2": 0}},
		"c": {"species_umol": {"O2": 0, "N2": 0}},
	}
	var moved := Atmosphere.transfer(compartments, [
		{"from": "a", "to": "b", "species": "O2", "amount_umol": 300},
		{"from": "a", "to": "c", "species": "O2", "amount_umol": 200},
		{"from": "a", "to": "b", "species": "N2", "amount_umol": 100},
	])
	t.check(moved.ok, "valid transfer batch accepted")
	t.eq(moved.compartments.a.species_umol.O2 + moved.compartments.b.species_umol.O2 + moved.compartments.c.species_umol.O2, 1000, "oxygen conserved across compartments")
	t.eq(moved.compartments.a.species_umol.N2 + moved.compartments.b.species_umol.N2 + moved.compartments.c.species_umol.N2, 500, "nitrogen conserved across compartments")
	t.eq(moved.compartments.a.species_umol.O2, 500, "source loses total outgoing oxygen")

	t.begin("overdraw and invalid routes rejected without mutation")
	var before := compartments.duplicate(true)
	var overdraw := Atmosphere.transfer(compartments, [
		{"from": "a", "to": "b", "species": "O2", "amount_umol": 700},
		{"from": "a", "to": "c", "species": "O2", "amount_umol": 400},
	])
	t.check(not overdraw.ok, "aggregate overdraw rejected")
	t.eq(compartments, before, "failed transfer leaves source state unchanged")
	t.check(not Atmosphere.transfer(compartments, [{"from": "a", "to": "missing", "species": "O2", "amount_umol": 1}]).ok, "unknown compartment rejected")
	completed = true
