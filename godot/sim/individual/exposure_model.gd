## Deterministic absorbed/equivalent radiation exposure accumulator.
## This accounts dose only; it does not predict clinical health effects.
## equivalent_remainder is a numerator over 3,600,000 (seconds/hour * QF permille).
extends RefCounted

const MAX_DOSE_NGY := 1000000000000000
const MAX_RATE_NGY_PER_HOUR := 1000000000000
const MAX_QUALITY_FACTOR_PERMILLE := 100000
const EQUIVALENT_REMAINDER_DENOMINATOR := 3600000


static func step(state: Dictionary, rate_nGy_per_hour: int, quality_factor_permille: int, duration_s: int) -> Dictionary:
	if rate_nGy_per_hour < 0 or rate_nGy_per_hour > MAX_RATE_NGY_PER_HOUR or quality_factor_permille < 0 or quality_factor_permille > MAX_QUALITY_FACTOR_PERMILLE or duration_s <= 0 or duration_s > 86400:
		return {"ok": false, "reason": "invalid-exposure-input"}
	var absorbed: int = int(state.get("absorbed_dose_nGy", 0))
	var equivalent: int = int(state.get("equivalent_dose_nSv", 0))
	var absorbed_remainder: int = int(state.get("absorbed_remainder", 0))
	var equivalent_remainder: int = int(state.get("equivalent_remainder", 0))
	if absorbed < 0 or absorbed > MAX_DOSE_NGY or equivalent < 0 or equivalent > MAX_DOSE_NGY or absorbed_remainder < 0 or absorbed_remainder >= 3600 or equivalent_remainder < 0 or equivalent_remainder >= EQUIVALENT_REMAINDER_DENOMINATOR:
		return {"ok": false, "reason": "invalid-exposure-state"}

	# rate * duration is bounded below signed 64-bit maximum by the input envelope.
	# Keep absorbed-dose carry separate: a prior interval's fractional dose must
	# retain its original quality factor rather than being reweighted now.
	var interval_numerator: int = rate_nGy_per_hour * duration_s
	var absorbed_numerator: int = interval_numerator + absorbed_remainder
	var added_absorbed: int = int(absorbed_numerator / 3600)
	var next_absorbed_remainder: int = absorbed_numerator % 3600

	# Split before multiplying to keep the largest product within signed 64-bit:
	# floor(interval/3600) * QF <= 2.4e18 for the declared input envelope.
	var whole_interval_nGy: int = int(interval_numerator / 3600)
	var fractional_interval_numerator: int = interval_numerator % 3600
	var weighted_whole_numerator: int = whole_interval_nGy * quality_factor_permille
	var whole_equivalent: int = int(weighted_whole_numerator / 1000)
	var fractional_equivalent_numerator: int = (weighted_whole_numerator % 1000) * 3600
	fractional_equivalent_numerator += fractional_interval_numerator * quality_factor_permille
	fractional_equivalent_numerator += equivalent_remainder
	var added_equivalent: int = whole_equivalent + int(fractional_equivalent_numerator / EQUIVALENT_REMAINDER_DENOMINATOR)
	var next_equivalent_remainder: int = fractional_equivalent_numerator % EQUIVALENT_REMAINDER_DENOMINATOR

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
