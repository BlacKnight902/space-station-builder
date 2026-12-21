## Deterministic integer electrical bus, load allocation and battery ledger.
## Power is mW, energy is mJ, time is seconds. Load delivery is load-side power.
extends RefCounted

const MAX_POWER_MW := 1000000000
const MAX_ENERGY_MJ := 1000000000000000
const MAX_STEP_SECONDS := 86400


static func _failure(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}


## battery: energy_mj, capacity_mj, max_charge_mw, max_discharge_mw,
## charge_efficiency_permille, discharge_efficiency_permille.
## loads[id]: requested_mw, priority, connected, path_capacity_mw,
## path_efficiency_permille, minimum_mw.
static func step(generation_mw: int, loads: Dictionary, battery: Dictionary, delta_seconds: int) -> Dictionary:
	if generation_mw < 0 or generation_mw > MAX_POWER_MW:
		return _failure("generation-out-of-range")
	if delta_seconds <= 0 or delta_seconds > MAX_STEP_SECONDS:
		return _failure("step-duration-out-of-range")
	var state: Dictionary = battery.duplicate(true)
	var energy := int(state.get("energy_mj", 0))
	var capacity := int(state.get("capacity_mj", 0))
	var max_charge := int(state.get("max_charge_mw", 0))
	var max_discharge := int(state.get("max_discharge_mw", 0))
	var charge_eff := int(state.get("charge_efficiency_permille", 1000))
	var discharge_eff := int(state.get("discharge_efficiency_permille", 1000))
	if energy < 0 or capacity < 0 or capacity > MAX_ENERGY_MJ or energy > capacity:
		return _failure("battery-energy-out-of-range")
	if max_charge < 0 or max_charge > MAX_POWER_MW or max_discharge < 0 or max_discharge > MAX_POWER_MW:
		return _failure("battery-power-limit-out-of-range")
	if charge_eff <= 0 or charge_eff > 1000 or discharge_eff <= 0 or discharge_eff > 1000:
		return _failure("battery-efficiency-out-of-range")
	var ids: Array = loads.keys()
	ids.sort()
	for i in range(ids.size()):
		for j in range(i + 1, ids.size()):
			var left: Dictionary = loads[ids[i]]
			var right: Dictionary = loads[ids[j]]
			if int(right.get("priority", 0)) > int(left.get("priority", 0)):
				var swap = ids[i]
				ids[i] = ids[j]
				ids[j] = swap
	for id in ids:
		var load: Dictionary = loads[id]
		var requested := int(load.get("requested_mw", -1))
		var minimum := int(load.get("minimum_mw", 0))
		var path_capacity := int(load.get("path_capacity_mw", requested))
		var path_efficiency := int(load.get("path_efficiency_permille", 1000))
		if requested < 0 or requested > MAX_POWER_MW or minimum < 0 or minimum > requested:
			return _failure("load-request-out-of-range:" + str(id))
		if path_capacity < 0 or path_capacity > MAX_POWER_MW or path_efficiency <= 0 or path_efficiency > 1000:
			return _failure("load-path-out-of-range:" + str(id))
	var energy_limited_discharge := 0
	if energy > 0:
		energy_limited_discharge = int((energy * discharge_eff) / (delta_seconds * 1000))
	var available_bus_mw := generation_mw + mini(max_discharge, energy_limited_discharge)
	var delivered_loads := {}
	var total_requested_mw := 0
	var total_delivered_mw := 0
	var total_bus_used_mw := 0
	for id in ids:
		var load: Dictionary = loads[id]
		var requested := int(load.get("requested_mw", 0))
		var minimum := int(load.get("minimum_mw", 0))
		var path_capacity := int(load.get("path_capacity_mw", requested))
		var efficiency := int(load.get("path_efficiency_permille", 1000))
		total_requested_mw += requested
		var delivered := 0
		var bus_input := 0
		if bool(load.get("connected", true)):
			var path_limited := mini(requested, path_capacity)
			var available_delivery := int((available_bus_mw * efficiency) / 1000)
			delivered = mini(path_limited, available_delivery)
			if delivered < minimum:
				delivered = 0
			if delivered > 0:
				bus_input = int((delivered * 1000 + efficiency - 1) / efficiency)
				available_bus_mw -= bus_input
		total_delivered_mw += delivered
		total_bus_used_mw += bus_input
		delivered_loads[id] = {
			"requested_mw": requested,
			"delivered_mw": delivered,
			"unmet_mw": requested - delivered,
			"bus_input_mw": bus_input,
		}
	var generation_to_bus_mw := mini(generation_mw, total_bus_used_mw)
	var battery_discharge_mw := total_bus_used_mw - generation_to_bus_mw
	var generation_surplus_mw := generation_mw - generation_to_bus_mw
	var remaining_capacity_mj := capacity - energy
	var energy_limited_charge := 0
	if remaining_capacity_mj > 0:
		energy_limited_charge = int((remaining_capacity_mj * 1000) / (delta_seconds * charge_eff))
	var battery_charge_input_mw := mini(generation_surplus_mw, mini(max_charge, energy_limited_charge))
	var battery_charge_input_mj := battery_charge_input_mw * delta_seconds
	var battery_charge_stored_mj := int((battery_charge_input_mj * charge_eff) / 1000)
	var battery_charge_loss_mj := battery_charge_input_mj - battery_charge_stored_mj
	var battery_discharge_bus_mj := battery_discharge_mw * delta_seconds
	var battery_discharge_internal_mj := 0
	if battery_discharge_bus_mj > 0:
		battery_discharge_internal_mj = int((battery_discharge_bus_mj * 1000 + discharge_eff - 1) / discharge_eff)
	var battery_discharge_loss_mj := battery_discharge_internal_mj - battery_discharge_bus_mj
	var new_energy := energy + battery_charge_stored_mj - battery_discharge_internal_mj
	if new_energy < 0 or new_energy > capacity:
		return _failure("battery-energy-balance-out-of-range")
	state["energy_mj"] = new_energy
	var curtailed_mw := generation_surplus_mw - battery_charge_input_mw
	var distribution_loss_mw := total_bus_used_mw - total_delivered_mw
	return {
		"ok": true,
		"battery": state,
		"loads": delivered_loads,
		"generation_mw": generation_mw,
		"generation_to_bus_mw": generation_to_bus_mw,
		"battery_charge_input_mw": battery_charge_input_mw,
		"battery_charge_stored_mj": battery_charge_stored_mj,
		"battery_charge_loss_mj": battery_charge_loss_mj,
		"battery_discharge_mw": battery_discharge_mw,
		"battery_discharge_internal_mj": battery_discharge_internal_mj,
		"battery_discharge_loss_mj": battery_discharge_loss_mj,
		"distribution_loss_mw": distribution_loss_mw,
		"curtailed_mw": curtailed_mw,
		"total_requested_mw": total_requested_mw,
		"total_delivered_mw": total_delivered_mw,
		"unmet_load_mw": total_requested_mw - total_delivered_mw,
		"delta_seconds": delta_seconds,
	}
