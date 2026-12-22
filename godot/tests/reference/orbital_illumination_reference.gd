## Independent double-precision orbital, eclipse and ideal-array reference oracle.
## All vectors are PackedFloat64Array [x,y,z] in one body-centred inertial frame.
## This file is test-only and must not be used as authoritative simulation state.
extends RefCounted

const AU_M := 149597870700.0
const SOLAR_RADIUS_M := 695700000.0
const DEFAULT_TSI_W_M2 := 1361.6
const KEPLER_TOLERANCE := 1.0e-12
const KEPLER_MAX_ITERATIONS := 50


static func _failure(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}


static func _subtract(a: PackedFloat64Array, b: PackedFloat64Array) -> PackedFloat64Array:
	return PackedFloat64Array([a[0] - b[0], a[1] - b[1], a[2] - b[2]])


static func _dot(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


static func _length(a: PackedFloat64Array) -> float:
	return sqrt(_dot(a, a))


## Propagates a bound elliptic two-body orbit from classical elements.
## Required keys: mu_m3_s2, semi_major_axis_m, eccentricity, inclination_rad,
## raan_rad, argument_of_periapsis_rad, mean_anomaly_epoch_rad, epoch_seconds.
static func propagate(orbit: Dictionary, elapsed_seconds: float) -> Dictionary:
	for required_key in ["mu_m3_s2", "semi_major_axis_m", "eccentricity", "inclination_rad", "raan_rad", "argument_of_periapsis_rad", "mean_anomaly_epoch_rad", "epoch_seconds"]:
		if not orbit.has(required_key):
			return _failure("missing-orbit-element:" + required_key)
	var mu := float(orbit.get("mu_m3_s2", 0.0))
	var a := float(orbit.get("semi_major_axis_m", 0.0))
	var e := float(orbit.get("eccentricity", -1.0))
	if mu <= 0.0:
		return _failure("invalid-gravitational-parameter")
	if a <= 0.0:
		return _failure("invalid-semi-major-axis")
	if e < 0.0 or e >= 1.0:
		return _failure("eccentricity-outside-elliptic-domain")
	var n := sqrt(mu / (a * a * a))
	var epoch := float(orbit.get("epoch_seconds", 0.0))
	var mean_epoch := float(orbit.get("mean_anomaly_epoch_rad", 0.0))
	var mean_anomaly := fposmod(mean_epoch + n * (elapsed_seconds - epoch), TAU)
	var eccentric := _solve_kepler(mean_anomaly, e)
	if not eccentric.ok:
		return eccentric
	var E := float(eccentric.eccentric_anomaly_rad)
	var x := a * (cos(E) - e)
	var y := a * sqrt(1.0 - e * e) * sin(E)
	var node := float(orbit.get("raan_rad", 0.0))
	var inc := float(orbit.get("inclination_rad", 0.0))
	var peri := float(orbit.get("argument_of_periapsis_rad", 0.0))
	var cO := cos(node)
	var sO := sin(node)
	var ci := cos(inc)
	var si := sin(inc)
	var cw := cos(peri)
	var sw := sin(peri)
	var position := PackedFloat64Array([
		(cO * cw - sO * sw * ci) * x + (-cO * sw - sO * cw * ci) * y,
		(sO * cw + cO * sw * ci) * x + (-sO * sw + cO * cw * ci) * y,
		si * sw * x + si * cw * y
	])
	var radius := a * (1.0 - e * cos(E))
	var velocity_scale := sqrt(mu * a) / radius
	var vx := -velocity_scale * sin(E)
	var vy := velocity_scale * sqrt(1.0 - e * e) * cos(E)
	var velocity := PackedFloat64Array([
		(cO * cw - sO * sw * ci) * vx + (-cO * sw - sO * cw * ci) * vy,
		(sO * cw + cO * sw * ci) * vx + (-sO * sw + cO * cw * ci) * vy,
		si * sw * vx + si * cw * vy
	])
	return {
		"ok": true,
		"position_m": position,
		"velocity_m_s": velocity,
		"mean_motion_rad_s": n,
		"mean_anomaly_rad": mean_anomaly,
		"eccentric_anomaly_rad": E,
		"period_seconds": TAU / n,
	}


static func _solve_kepler(mean_anomaly: float, eccentricity: float) -> Dictionary:
	var E := mean_anomaly if eccentricity < 0.8 else PI
	for iteration in KEPLER_MAX_ITERATIONS:
		var denominator := 1.0 - eccentricity * cos(E)
		if denominator <= 0.0:
			return _failure("kepler-solver-singular")
		var correction := (E - eccentricity * sin(E) - mean_anomaly) / denominator
		E -= correction
		if absf(correction) <= KEPLER_TOLERANCE:
			return {"ok": true, "eccentric_anomaly_rad": E, "iterations": iteration + 1}
	return _failure("kepler-solver-no-convergence")


## Fraction of the apparent solar disc not occulted by the central body.
## Sun and spacecraft positions are both measured from the central-body origin.
static func sunlight_fraction(spacecraft_position_m: PackedFloat64Array, sun_position_m: PackedFloat64Array, body_radius_m: float, sun_radius_m: float = SOLAR_RADIUS_M) -> float:
	var sun_from_spacecraft := _subtract(sun_position_m, spacecraft_position_m)
	var body_from_spacecraft := PackedFloat64Array([-spacecraft_position_m[0], -spacecraft_position_m[1], -spacecraft_position_m[2]])
	var sun_distance := _length(sun_from_spacecraft)
	var body_distance := _length(body_from_spacecraft)
	if sun_distance <= sun_radius_m or body_distance <= body_radius_m or body_distance >= sun_distance:
		return 1.0 if body_distance >= sun_distance else 0.0
	var sun_angle := asin(clampf(sun_radius_m / sun_distance, 0.0, 1.0))
	var body_angle := asin(clampf(body_radius_m / body_distance, 0.0, 1.0))
	var cosine := clampf(_dot(sun_from_spacecraft, body_from_spacecraft) / (sun_distance * body_distance), -1.0, 1.0)
	var separation := acos(cosine)
	var overlap := _circle_overlap_area(sun_angle, body_angle, separation)
	var solar_area := PI * sun_angle * sun_angle
	return clampf(1.0 - overlap / solar_area, 0.0, 1.0)


static func _circle_overlap_area(r1: float, r2: float, distance: float) -> float:
	if distance >= r1 + r2:
		return 0.0
	if distance <= absf(r1 - r2):
		var smaller := minf(r1, r2)
		return PI * smaller * smaller
	var d2 := distance * distance
	var r12 := r1 * r1
	var r22 := r2 * r2
	var alpha := acos(clampf((d2 + r12 - r22) / (2.0 * distance * r1), -1.0, 1.0))
	var beta := acos(clampf((d2 + r22 - r12) / (2.0 * distance * r2), -1.0, 1.0))
	var radicand := maxf(0.0, (-distance + r1 + r2) * (distance + r1 - r2) * (distance - r1 + r2) * (distance + r1 + r2))
	return r12 * alpha + r22 * beta - 0.5 * sqrt(radicand)


static func solar_irradiance_w_m2(distance_from_sun_m: float, reference_tsi_w_m2: float = DEFAULT_TSI_W_M2, reference_distance_m: float = AU_M) -> float:
	if distance_from_sun_m <= 0.0 or reference_distance_m <= 0.0 or reference_tsi_w_m2 < 0.0:
		return -1.0
	return reference_tsi_w_m2 * pow(reference_distance_m / distance_from_sun_m, 2.0)


## Ideal array output; panel normal and sun direction are double-precision inertial vectors.
static func array_power_w(irradiance_w_m2: float, active_area_m2: float, efficiency: float, panel_normal: PackedFloat64Array, sun_direction: PackedFloat64Array, visible_fraction: float = 1.0) -> Dictionary:
	if irradiance_w_m2 < 0.0 or active_area_m2 < 0.0:
		return _failure("negative-irradiance-or-area")
	if efficiency < 0.0 or efficiency > 1.0:
		return _failure("efficiency-outside-zero-to-one")
	if visible_fraction < 0.0 or visible_fraction > 1.0:
		return _failure("visible-fraction-outside-zero-to-one")
	var panel_length := _length(panel_normal)
	var sun_length := _length(sun_direction)
	if panel_length <= 0.0 or sun_length <= 0.0:
		return _failure("zero-direction-vector")
	var incidence := maxf(0.0, _dot(panel_normal, sun_direction) / (panel_length * sun_length))
	var power := irradiance_w_m2 * active_area_m2 * efficiency * incidence * visible_fraction
	return {"ok": true, "incidence_cosine": incidence, "incident_plane_irradiance_w_m2": irradiance_w_m2 * incidence * visible_fraction, "electrical_power_w": power}


## Evaluates orbital position/velocity, occultation and ideal array output.
## sun_position_m is a time-tagged external ephemeris boundary in the same frame.
static func evaluate(orbit: Dictionary, elapsed_seconds: float, sun_position_m: PackedFloat64Array, body_radius_m: float, active_area_m2: float, efficiency: float, panel_normal: PackedFloat64Array, reference_tsi_w_m2: float = DEFAULT_TSI_W_M2) -> Dictionary:
	if body_radius_m <= 0.0:
		return _failure("invalid-central-body-radius")
	var state := propagate(orbit, elapsed_seconds)
	if not state.ok:
		return state
	var periapsis_radius := float(orbit.semi_major_axis_m) * (1.0 - float(orbit.eccentricity))
	if periapsis_radius <= body_radius_m:
		return _failure("orbit-intersects-central-body")
	var spacecraft_position: PackedFloat64Array = state.position_m
	if _length(spacecraft_position) <= body_radius_m:
		return _failure("spacecraft-inside-central-body")
	var sun_vector := _subtract(sun_position_m, spacecraft_position)
	var sun_distance := _length(sun_vector)
	if sun_distance <= 0.0:
		return _failure("invalid-sun-distance")
	var visible := sunlight_fraction(spacecraft_position, sun_position_m, body_radius_m)
	var irradiance := solar_irradiance_w_m2(sun_distance, reference_tsi_w_m2)
	if irradiance < 0.0:
		return _failure("invalid-solar-irradiance-input")
	var array := array_power_w(irradiance, active_area_m2, efficiency, panel_normal, sun_vector, visible)
	if not array.ok:
		return array
	var result = state.duplicate()
	result["sun_distance_m"] = sun_distance
	result["sunlight_fraction"] = visible
	result["solar_irradiance_w_m2"] = irradiance
	result["array"] = array
	return result
