## Deterministic absorbed/equivalent radiation exposure accumulator.
## This accounts dose only; it does not predict clinical health effects.
extends RefCounted

const MAX_DOSE_NGY := 1000000000000000
const MAX_RATE_NGY_PER_HOUR := 1000000000000
const MAX_QUALITY_FACTOR_PERMILLE := 100000


static func step(state: Dictionary, rate_nGy_per_hour: int, quality_factor_permille: int, duration_s: int) -> Dictionary:
	if rate_nGy_per_hour < 0 or rate_nGy_per_hour > MAX_RATE_NGY_PER_HOUR or quality_factor_permille < 0 or quality_factor_permille > MAX_QUALITY_FACTOR_PERMILLE or duration_s <= 0 or duration_s > 86400:
		return {"ok": false, "reason": "invalid-exposure-input"}
	var absorbed: int = int(state.get("absorbed_dose_nGy", 0))
	var equivalent: int = int(state.get("equivalent_dose_nSv", 0))
	var absorbed_remainder: int = int(state.get("absorbed_remainder", 0))
	var equivalent_remainder: int = int(state.get("equivalent_remainder", 0))
	if absorbed < 0 or absorbed > MAX_DOSE_NGY or equivalent < 0 or equivalent > MAX_DOSE_NGY or absorbed_remainder < 0 or absorbed_remainder >= 3600 or equivalent_remainder < 0 or equivalent_remainder >= 1000:
		return {"ok": false, "reason": "invalid-exposure-state"}
	var absorbed_numerator: int = rate_nGy_per_hour * duration_s + absorbed_remainder
	var added_absorbed: int = int(absorbed_numerator / 3600)
	var next_absorbed_remainder: int = absorbed_numerator % 3600
	var equivalent_numerator: int = added_absorbed * quality_factor_permille + equivalent_remainder
	var added_equivalent: int = int(equivalent_numerator / 1000)
	var next_equivalent_remainder: int = equivalent_numerator % 1000
	if absorbed + added_absorbed > MAX_DOSE_NGY or equivalent + added_equivalent > MAX_DOSE_NGY:
		return {"ok": false, "reason": "dose-limit-overflow"}
	return {
		"ok": true,
		"state": {
			"absorbed_dose_nGy": absorbed + added_absorbed,
			"equivalent_dose_nSv": equivalent + added_equivalent,
			"absorbed_remainder": next_absorbed_remainder,
			"equivalent_remainder": next_equivalent_remainder,
		},
		"added_absorbed_nGy": added_absorbed,
		"added_equivalent_nSv": added_equivalent,
	}
