## Link budget, margin, contact and propagation-delay tests.
extends RefCounted

const Communications = preload("res://sim/environment/communications_model.gd")

var fast := false
var completed := false


func run(t) -> void:
	t.begin("link budget and propagation delay")
	var link := {
		"tx_power_mdBm": 30000,
		"tx_gain_mdB": 10000,
		"rx_gain_mdB": 10000,
		"path_loss_mdB": 120000,
		"other_losses_mdB": 5000,
		"receiver_sensitivity_mdBm": -100000,
		"required_margin_mdB": 10000,
		"range_m": 1000000,
		"data_rate_bps": 1000000,
		"line_of_sight": true,
		"powered": true,
	}
	var result := Communications.evaluate(link)
	t.check(result.ok, "valid link budget evaluated")
	t.eq(result.received_power_mdBm, -75000, "received power sums gains and subtracts losses")
	t.eq(result.link_margin_mdB, 25000, "link margin compares received power to sensitivity")
	t.eq(result.available, true, "link with required margin and contact is available")
	t.eq(result.data_rate_bps, 1000000, "configured data rate is delivered")
	t.eq(result.propagation_delay_us, 3335, "one-way light-time uses range and speed of light")

	t.begin("outage and invalid link parameters")
	var obstructed := link.duplicate(true)
	obstructed.line_of_sight = false
	t.eq(Communications.evaluate(obstructed).available, false, "occulted link is unavailable")
	var weak := link.duplicate(true)
	weak.path_loss_mdB = 160000
	t.eq(Communications.evaluate(weak).available, false, "insufficient link margin blocks delivery")
	var invalid := link.duplicate(true)
	invalid.range_m = -1
	t.check(not Communications.evaluate(invalid).ok, "negative range rejected")
	completed = true
