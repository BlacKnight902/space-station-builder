## Deterministic integer thermal-node network.
## Temperature is mK, thermal energy mJ, heat/power mW, time seconds.
## External solar/albedo/planetary-IR terms are absorbed heat inputs at the node.
extends RefCounted

const MAX_TEMPERATURE_MK := 500000
const MAX_CAPACITY_MJ_PER_K := 1000000000000
const MAX_ENERGY_MJ := 1000000000000000
const MAX_POWER_MW := 1000000000
const MAX_AREA_CM2 := 1000000
const RADIATION_SCALE := 1000000000000
const RADIATION_DENOMINATOR := 10000000000


static func _failure(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}


## Integer Stefan-Boltzmann net exchange with an effective radiative sink.
## The declared envelope is 0..500 K and up to 100 m^2 per radiator node.
static func radiation_power_mw(node: Dictionary, temperature_mk: int) -> int:
	var area := int(node.get("radiator_area_cm2", 0))
	var emissivity := int(node.get("emissivity_permille", 0))
	var view_factor := int(node.get("radiator_view_factor_permille", 0))
	var sink := int(node.get("sink_temperature_mk", 3000))
	if area <= 0 or emissivity <= 0 or view_factor <= 0:
		return 0
	var temp10 := int(temperature_mk / 10)
	var sink10 := int(sink / 10)
	var temp2 := temp10 * temp10
	var sink2 := sink10 * sink10
	var delta_fourth := temp2 * temp2 - sink2 * sink2
	var scaled_fourth := int(delta_fourth / RADIATION_SCALE)
	var emissive_term := scaled_fourth * emissivity
	var area_term := emissive_term * area
	var power := int((area_term * 567) / RADIATION_DENOMINATOR)
	return int((power * view_factor) / 1000)


## nodes[id]: thermal_energy_mj, capacity_mj_per_k, absorbed_solar_mw,
## absorbed_albedo_mw, absorbed_planet_ir_mw, internal_heat_mw, heater_mw,
## active_cooling_mw, radiator_area_cm2, emissivity_permille,
## radiator_view_factor_permille, sink_temperature_mk, min_temperature_mk,
## max_temperature_mk.
## edges[id]: a, b, conductance_mw_per_k. Edge transfers are equal and opposite.
static func step(nodes: Dictionary, edges: Dictionary, delta_seconds: int) -> Dictionary:
	if delta_seconds <= 0 or delta_seconds > 86400:
		return _failure("step-duration-out-of-range")
	var ids: Array = nodes.keys()
	ids.sort()
	var states := {}
	var net_power := {}
	var total_conductance := {}
	for id in ids:
		var node: Dictionary = nodes[id].duplicate(true)
		var energy := int(node.get("thermal_energy_mj", -1))
		var capacity := int(node.get("capacity_mj_per_k", 0))
		if energy < 0 or energy > MAX_ENERGY_MJ or capacity <= 0 or capacity > MAX_CAPACITY_MJ_PER_K:
			return _failure("thermal-state-out-of-range:" + str(id))
		var temperature := int((energy * 1000) / capacity)
		if temperature <= 0 or temperature > MAX_TEMPERATURE_MK:
			return _failure("temperature-outside-model-envelope:" + str(id))
		var area := int(node.get("radiator_area_cm2", 0))
		var emissivity := int(node.get("emissivity_permille", 0))
		var view_factor := int(node.get("radiator_view_factor_permille", 0))
		var sink := int(node.get("sink_temperature_mk", 3000))
		var minimum_temperature := int(node.get("min_temperature_mk", 1))
		var maximum_temperature := int(node.get("max_temperature_mk", MAX_TEMPERATURE_MK))
		if minimum_temperature < 0 or maximum_temperature > MAX_TEMPERATURE_MK or minimum_temperature > maximum_temperature:
			return _failure("operating-temperature-limits-invalid:" + str(id))
		if area < 0 or area > MAX_AREA_CM2 or emissivity < 0 or emissivity > 1000 or view_factor < 0 or view_factor > 1000:
			return _failure("radiator-parameter-out-of-range:" + str(id))
		if sink < 0 or sink > MAX_TEMPERATURE_MK:
			return _failure("radiative-sink-out-of-range:" + str(id))
		for key in ["absorbed_solar_mw", "absorbed_albedo_mw", "absorbed_planet_ir_mw", "internal_heat_mw", "heater_mw", "active_cooling_mw"]:
			var power_input := int(node.get(key, 0))
			if power_input < 0 or power_input > MAX_POWER_MW:
				return _failure("heat-input-out-of-range:" + str(id) + ":" + key)
		var radiation := radiation_power_mw(node, temperature)
		var source_power := int(node.get("absorbed_solar_mw", 0)) + int(node.get("absorbed_albedo_mw", 0)) + int(node.get("absorbed_planet_ir_mw", 0)) + int(node.get("internal_heat_mw", 0)) + int(node.get("heater_mw", 0))
		var sink_power := int(node.get("active_cooling_mw", 0)) + radiation
		states[id] = node
		net_power[id] = source_power - sink_power
		var conductance := 0
		if area > 0 and emissivity > 0 and view_factor > 0 and temperature > 1000:
			conductance = maxi(0, radiation - radiation_power_mw(node, temperature - 1000))
		total_conductance[id] = conductance
	var edge_ids: Array = edges.keys()
	edge_ids.sort()
	for edge_id in edge_ids:
		var edge: Dictionary = edges[edge_id]
		var a = edge.get("a")
		var b = edge.get("b")
		var conductance := int(edge.get("conductance_mw_per_k", 0))
		if not states.has(a) or not states.has(b) or a == b or conductance <= 0 or conductance > MAX_POWER_MW:
			return _failure("invalid-thermal-edge:" + str(edge_id))
		total_conductance[a] = int(total_conductance[a]) + conductance
		total_conductance[b] = int(total_conductance[b]) + conductance
		if int(total_conductance[a]) > MAX_POWER_MW or int(total_conductance[b]) > MAX_POWER_MW:
			return _failure("thermal-conductance-out-of-range:" + str(edge_id))
	for edge_id in edge_ids:
		var edge: Dictionary = edges[edge_id]
		var a = edge.a
		var b = edge.b
		var conductance := int(edge.conductance_mw_per_k)
		var temp_a := int((int(states[a].thermal_energy_mj) * 1000) / int(states[a].capacity_mj_per_k))
		var temp_b := int((int(states[b].thermal_energy_mj) * 1000) / int(states[b].capacity_mj_per_k))
		var flow_mw := int((conductance * (temp_b - temp_a)) / 1000)
		net_power[a] = int(net_power[a]) + flow_mw
		net_power[b] = int(net_power[b]) - flow_mw
	for id in ids:
		if abs(int(net_power[id])) > MAX_POWER_MW:
			return _failure("net-thermal-power-out-of-range:" + str(id))
		var node: Dictionary = states[id]
		var capacity := int(node.capacity_mj_per_k)
		if delta_seconds * int(total_conductance[id]) * 2 > capacity:
			return _failure("thermal-step-exceeds-explicit-stability-limit:" + str(id))
		var old_energy := int(node.thermal_energy_mj)
		var new_energy := old_energy + int(net_power[id]) * delta_seconds
		if new_energy < 0 or new_energy > MAX_ENERGY_MJ:
			return _failure("thermal-energy-out-of-range:" + str(id))
		var new_temperature := int((new_energy * 1000) / capacity)
		if new_temperature <= 0 or new_temperature > MAX_TEMPERATURE_MK:
			return _failure("temperature-outside-model-envelope-after-step:" + str(id))
		node["thermal_energy_mj"] = new_energy
		node["temperature_mk"] = new_temperature
		node["net_heat_mw"] = int(net_power[id])
		node["radiative_exchange_mw"] = radiation_power_mw(states[id], int((old_energy * 1000) / capacity))
		node["within_operating_limits"] = new_temperature >= int(node.get("min_temperature_mk", 1)) and new_temperature <= int(node.get("max_temperature_mk", MAX_TEMPERATURE_MK))
		states[id] = node
	return {"ok": true, "nodes": states, "delta_seconds": delta_seconds}
