## Deterministic communications link budget and propagation-delay kernel.
## Path loss is an explicit geometry/frequency boundary input, not guessed here.
extends RefCounted

const SPEED_OF_LIGHT_M_PER_S := 299792458
const MAX_RANGE_M := 1000000000000
const MAX_LINK_RATE_BPS := 1000000000000
const MAX_DB_MILLI := 1000000000


static func evaluate(link: Dictionary) -> Dictionary:
	var tx_power: int = int(link.get("tx_power_mdBm", -1))
	var tx_gain: int = int(link.get("tx_gain_mdB", -1))
	var rx_gain: int = int(link.get("rx_gain_mdB", -1))
	var path_loss: int = int(link.get("path_loss_mdB", -1))
	var other_losses: int = int(link.get("other_losses_mdB", -1))
	var sensitivity: int = int(link.get("receiver_sensitivity_mdBm", 0))
	var required_margin: int = int(link.get("required_margin_mdB", 0))
	var range_m: int = int(link.get("range_m", -1))
	var data_rate: int = int(link.get("data_rate_bps", -1))
	if tx_power < -MAX_DB_MILLI or tx_power > MAX_DB_MILLI or abs(tx_gain) > MAX_DB_MILLI or abs(rx_gain) > MAX_DB_MILLI or path_loss < 0 or path_loss > MAX_DB_MILLI or other_losses < 0 or other_losses > MAX_DB_MILLI or abs(sensitivity) > MAX_DB_MILLI or required_margin < 0 or required_margin > MAX_DB_MILLI:
		return {"ok": false, "reason": "invalid-link-budget"}
	if range_m < 0 or range_m > MAX_RANGE_M or data_rate < 0 or data_rate > MAX_LINK_RATE_BPS:
		return {"ok": false, "reason": "invalid-link-geometry-or-rate"}
	var received_power: int = tx_power + tx_gain + rx_gain - path_loss - other_losses
	var margin: int = received_power - sensitivity
	var available: bool = bool(link.get("line_of_sight", false)) and bool(link.get("powered", false)) and margin >= required_margin and data_rate > 0
	var delay_us := int((range_m * 1000000) / SPEED_OF_LIGHT_M_PER_S)
	return {
		"ok": true,
		"available": available,
		"received_power_mdBm": received_power,
		"link_margin_mdB": margin,
		"data_rate_bps": data_rate if available else 0,
		"propagation_delay_us": delay_us,
	}
