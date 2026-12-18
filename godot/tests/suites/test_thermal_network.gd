## Integer thermal-node, radiation and conduction tests.
extends RefCounted

const Thermal = preload("res://sim/environment/thermal_network.gd")

var fast := false
var completed := false


func _node(temperature_mk: int, capacity_mj_per_k: int = 1000000) -> Dictionary:
	return {
		"thermal_energy_mj": int((capacity_mj_per_k * temperature_mk) / 1000),
		"capacity_mj_per_k": capacity_mj_per_k,
		"absorbed_solar_mw": 0,
		"absorbed_albedo_mw": 0,
		"absorbed_planet_ir_mw": 0,
		"internal_heat_mw": 0,
		"heater_mw": 0,
		"active_cooling_mw": 0,
		"radiator_area_cm2": 0,
		"emissivity_permille": 0,
		"radiator_view_factor_permille": 0,
		"sink_temperature_mk": 3000,
	}


func run(t) -> void:
	t.begin("thermal energy storage and external heating")
	var warm := _node(300000)
	warm.absorbed_solar_mw = 100000
	var warmed := Thermal.step({"habitat": warm}, {}, 60)
	t.check(warmed.ok, "valid thermal node advances")
	t.eq(warmed.nodes.habitat.thermal_energy_mj, warm.thermal_energy_mj + 6000000, "absorbed heat enters thermal energy ledger")
	t.eq(warmed.nodes.habitat.temperature_mk, 306000, "thermal capacitance converts energy to six kelvin rise")

	t.begin("radiative heat rejection")
	var radiator := _node(300000)
	radiator.radiator_area_cm2 = 10000
	radiator.emissivity_permille = 900
	radiator.radiator_view_factor_permille = 1000
	radiator.sink_temperature_mk = 3000
	var radiation := Thermal.radiation_power_mw(radiator, 300000)
	t.check(radiation > 413000 and radiation < 414000, "one square metre at 300 K radiates approximately 413 W at emissivity 0.9", str(radiation))
	var hot := Thermal.radiation_power_mw(radiator, 400000)
	t.check(hot > radiation, "radiative rejection rises with absolute temperature")
	var shaded := radiator.duplicate(true)
	shaded.radiator_view_factor_permille = 0
	t.eq(Thermal.radiation_power_mw(shaded, 300000), 0, "zero space view factor blocks radiator rejection")


	var radiating_node := radiator.duplicate(true)
	var before_energy := int(radiating_node.thermal_energy_mj)
	var radiating_step := Thermal.step({"radiator": radiating_node}, {}, 60)
	t.check(radiating_step.ok, "radiative node advances within explicit stability bound")
	t.eq(radiating_step.nodes.radiator.thermal_energy_mj, before_energy - radiation * 60, "radiated heat leaves the thermal energy ledger")

	t.begin("conduction conserves internal energy")
	var cold := _node(200000)
	var hot_node := _node(300000)
	var pair := {"cold": cold, "hot": hot_node}
	var before := int(cold.thermal_energy_mj) + int(hot_node.thermal_energy_mj)
	var conducted := Thermal.step(pair, {"link": {"a": "cold", "b": "hot", "conductance_mw_per_k": 100}}, 60)
	t.check(conducted.ok, "two-node conduction step accepted")
	t.eq(conducted.nodes.cold.thermal_energy_mj, cold.thermal_energy_mj + 600000, "cold node receives conducted heat")
	t.eq(conducted.nodes.hot.thermal_energy_mj, hot_node.thermal_energy_mj - 600000, "hot node loses the same conducted heat")
	t.eq(conducted.nodes.cold.thermal_energy_mj + conducted.nodes.hot.thermal_energy_mj, before, "internal conduction conserves total thermal energy")

	t.begin("thermal limits and invalid states")
	var limited := _node(300000)
	limited.max_temperature_mk = 305000
	limited.absorbed_solar_mw = 100000
	var over := Thermal.step({"equipment": limited}, {}, 60)
	t.check(over.ok, "thermal excursion remains represented rather than clipped")
	t.eq(over.nodes.equipment.within_operating_limits, false, "operating limit violation is explicit")
	t.check(not Thermal.step({"bad": {"thermal_energy_mj": -1, "capacity_mj_per_k": 1000}}, {}, 60).ok, "negative thermal energy rejected")
	t.check(not Thermal.step({"bad": _node(300000)}, {"broken": {"a": "bad", "b": "missing", "conductance_mw_per_k": 1}}, 60).ok, "invalid thermal network edge rejected")
	t.check(not Thermal.step({"bad": _node(300000)}, {}, 0).ok, "zero-duration thermal step rejected")
	var invalid_limits := _node(300000)
	invalid_limits.min_temperature_mk = 310000
	invalid_limits.max_temperature_mk = 300000
	t.check(not Thermal.step({"bad_limits": invalid_limits}, {}, 60).ok, "inverted operating temperature limits rejected")
	var stiff_a := _node(300000)
	var stiff_b := _node(200000)
	t.check(not Thermal.step({"a": stiff_a, "b": stiff_b}, {"stiff": {"a": "a", "b": "b", "conductance_mw_per_k": 1000000}}, 60).ok, "unstable explicit thermal timestep rejected")

	completed = true
