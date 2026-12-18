## Integer-only solar-array conversion from already incident irradiance.
## The orbital/eclipse/attitude boundary is supplied upstream in mW/m^2.
## Output is milliwatts; active area is cm^2 and efficiency is permille.
extends RefCounted

const DENOMINATOR := 10000000
const MAX_IRRADIANCE_MW_M2 := 10000000
const MAX_ACTIVE_AREA_CM2 := 100000000


static func output_mw(incident_irradiance_mw_m2: int, active_area_cm2: int, efficiency_permille: int, conversion_remainder: int = 0) -> Dictionary:
	if incident_irradiance_mw_m2 < 0 or incident_irradiance_mw_m2 > MAX_IRRADIANCE_MW_M2:
		return {"ok": false, "reason": "irradiance-out-of-range"}
	if active_area_cm2 < 0 or active_area_cm2 > MAX_ACTIVE_AREA_CM2:
		return {"ok": false, "reason": "active-area-out-of-range"}
	if efficiency_permille < 0 or efficiency_permille > 1000:
		return {"ok": false, "reason": "efficiency-out-of-range"}
	if conversion_remainder < 0 or conversion_remainder >= DENOMINATOR:
		return {"ok": false, "reason": "conversion-remainder-out-of-range"}
	var numerator: int = incident_irradiance_mw_m2 * active_area_cm2 * efficiency_permille + conversion_remainder
	var power_mw: int = numerator / DENOMINATOR
	return {
		"ok": true,
		"electrical_power_mw": power_mw,
		"conversion_remainder": numerator % DENOMINATOR,
	}
