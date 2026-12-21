## Integer electrical-bus, load-allocation and battery-accounting tests.
extends RefCounted

const Power = preload("res://sim/environment/electrical_power.gd")

var fast := false
var completed := false


func _battery(energy: int = 0, capacity: int = 1000000, charge_eff: int = 1000, discharge_eff: int = 1000) -> Dictionary:
	return {
		"energy_mj": energy,
		"capacity_mj": capacity,
		"max_charge_mw": 1000000,
		"max_discharge_mw": 1000000,
		"charge_efficiency_permille": charge_eff,
		"discharge_efficiency_permille": discharge_eff,
	}


func run(t) -> void:
	t.begin("deterministic priority allocation")
	var loads := {
		"low": {"requested_mw": 600, "priority": 1},
		"high": {"requested_mw": 600, "priority": 2},
	}
	var result := Power.step(1000, loads, _battery(), 60)
	t.check(result.ok, "valid bus allocation accepted")
	t.eq(result.loads.high.delivered_mw, 600, "higher priority load served first")
	t.eq(result.loads.low.delivered_mw, 400, "remaining bus power serves lower priority load")
	t.eq(result.unmet_load_mw, 200, "unserved load is reported")
	var reordered := {"high": loads.high, "low": loads.low}
	var again := Power.step(1000, reordered, _battery(), 60)
	t.eq(again.loads, result.loads, "allocation independent of dictionary insertion order")

	t.begin("connection, capacity and minimum-service constraints")
	var constrained := {
		"isolated": {"requested_mw": 100, "priority": 3, "connected": false},
		"limited": {"requested_mw": 600, "priority": 2, "path_capacity_mw": 300},
		"minimum": {"requested_mw": 500, "priority": 1, "minimum_mw": 400},
	}
	var constrained_result := Power.step(500, constrained, _battery(), 60)
	t.eq(constrained_result.loads.isolated.delivered_mw, 0, "disconnected load receives no power")
	t.eq(constrained_result.loads.limited.delivered_mw, 300, "path capacity limits delivery")
	t.eq(constrained_result.loads.minimum.delivered_mw, 0, "minimum service prevents unusable partial delivery")
	t.eq(constrained_result.distribution_loss_mw, 0, "ideal paths have no distribution loss")

	t.begin("battery discharge and efficiency")
	var discharge_load := {"life_support": {"requested_mw": 1000, "priority": 10}}
	var battery_result := Power.step(400, discharge_load, _battery(100000, 100000, 1000, 900), 60)
	t.check(battery_result.ok, "battery supplies a power deficit")
	t.eq(battery_result.loads.life_support.delivered_mw, 1000, "load receives generation plus battery output")
	t.eq(battery_result.battery_discharge_mw, 600, "battery supplies the exact bus deficit")
	t.eq(battery_result.battery_discharge_internal_mj, 40000, "90 percent discharge efficiency draws 40 kJ")
	t.eq(battery_result.battery_discharge_loss_mj, 4000, "battery discharge loss is accounted")
	t.eq(battery_result.battery.energy_mj, 60000, "battery state reconciles after discharge")

	t.begin("battery charging and capacity limit")
	var charge_load := {"habitat": {"requested_mw": 400, "priority": 10}}
	var charge_result := Power.step(1000, charge_load, _battery(0, 100000, 900, 900), 60)
	t.eq(charge_result.battery_charge_input_mw, 600, "surplus generation charges battery")
	t.eq(charge_result.battery_charge_stored_mj, 32400, "90 percent charge efficiency stored energy")
	t.eq(charge_result.battery_charge_loss_mj, 3600, "charge loss is accounted")
	var near_full := Power.step(1000, charge_load, _battery(99000, 100000, 900, 900), 60)
	t.eq(near_full.battery.energy_mj <= 100000, true, "battery never exceeds capacity")
	t.eq(near_full.battery_charge_stored_mj, 972, "capacity-limited charging stores only available energy")


	var lossy_path := {"instrument": {"requested_mw": 900, "priority": 1, "path_efficiency_permille": 900}}
	var lossy := Power.step(1000, lossy_path, _battery(), 60)
	t.eq(lossy.loads.instrument.delivered_mw, 900, "path efficiency determines load-side delivery")
	t.eq(lossy.distribution_loss_mw, 100, "distribution loss is explicitly accounted")
	var nearly_empty := Power.step(0, discharge_load, _battery(1000, 1000, 1000, 900), 60)
	t.eq(nearly_empty.battery_discharge_mw, 15, "stored energy limits discharge power")
	t.eq(nearly_empty.battery.energy_mj, 0, "battery cannot discharge below zero energy")

	t.begin("energy accounting and invalid inputs")
	var balanced := Power.step(1000, charge_load, _battery(100000, 1000000, 900, 900), 60)
	var left := 1000 * 60 + 100000
	var right: int = int(balanced.total_delivered_mw) * 60 + int(balanced.distribution_loss_mw) * 60 + int(balanced.curtailed_mw) * 60 + int(balanced.battery.energy_mj) + int(balanced.battery_charge_loss_mj) + int(balanced.battery_discharge_loss_mj)
	t.eq(left, right, "generation plus opening storage equals loads, losses, curtailment and closing storage")
	t.check(not Power.step(-1, {}, _battery(), 60).ok, "negative generation rejected")
	t.check(not Power.step(1, {}, _battery(), 0).ok, "zero-duration step rejected")
	t.check(not Power.step(1, {}, {"energy_mj": 10, "capacity_mj": 5}, 60).ok, "battery over-capacity input rejected")
	t.check(not Power.step(1, {"bad": {"requested_mw": 100, "path_efficiency_permille": 0}}, _battery(), 60).ok, "zero path efficiency rejected")
	completed = true
