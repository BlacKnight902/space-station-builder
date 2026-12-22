## Analytical and geometric tests for SCI-ORB-001.
extends RefCounted

const Orbit = preload("res://tests/reference/orbital_illumination_reference.gd")
const EARTH_MU := 3.986004418e14
const EARTH_RADIUS := 6378137.0
const AU := 149597870700.0

var fast := false
var completed := false


func _orbit(eccentricity: float = 0.0) -> Dictionary:
	return {
		"mu_m3_s2": EARTH_MU,
		"semi_major_axis_m": EARTH_RADIUS + 400000.0,
		"eccentricity": eccentricity,
		"inclination_rad": 0.0,
		"raan_rad": 0.0,
		"argument_of_periapsis_rad": 0.0,
		"mean_anomaly_epoch_rad": 0.0,
		"epoch_seconds": 0.0,
	}


func _distance(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	var dx := a[0] - b[0]
	var dy := a[1] - b[1]
	var dz := a[2] - b[2]
	return sqrt(dx * dx + dy * dy + dz * dz)


func _near(t, got: float, want: float, tolerance: float, label: String) -> void:
	t.check(absf(got - want) <= tolerance, label, "got " + str(got) + " want " + str(want) + " tolerance " + str(tolerance))


func run(t) -> void:
	var orbit := _orbit()
	var state := Orbit.propagate(orbit, 0.0)
	t.begin("circular orbit propagation")
	t.check(state.ok, "valid circular orbit propagates")
	_near(t, state.position_m[0], orbit.semi_major_axis_m, 0.0001, "epoch position x")
	_near(t, state.position_m[1], 0.0, 0.0001, "epoch position y")
	_near(t, state.position_m[2], 0.0, 0.0001, "epoch position z")
	_near(t, state.velocity_m_s[0], 0.0, 1.0e-10, "epoch velocity x")
	_near(t, state.velocity_m_s[1], sqrt(EARTH_MU / orbit.semi_major_axis_m), 1.0e-10, "epoch circular velocity y")
	var quarter := Orbit.propagate(orbit, state.period_seconds / 4.0)
	_near(t, quarter.position_m[0], 0.0, 0.0001, "quarter-period x")
	_near(t, quarter.position_m[1], orbit.semi_major_axis_m, 0.0001, "quarter-period y")
	_near(t, quarter.velocity_m_s[0], -sqrt(EARTH_MU / orbit.semi_major_axis_m), 1.0e-10, "quarter-period velocity x")
	_near(t, quarter.velocity_m_s[1], 0.0, 1.0e-10, "quarter-period velocity y")
	var full := Orbit.propagate(orbit, state.period_seconds)
	_near(t, _distance(full.position_m, state.position_m), 0.0, 0.0001, "one-period position return")
	_near(t, _distance(full.velocity_m_s, state.velocity_m_s), 0.0, 1.0e-10, "one-period velocity return")
	_near(t, state.period_seconds, TAU * sqrt(pow(orbit.semi_major_axis_m, 3.0) / EARTH_MU), 1.0e-8, "Kepler period")

	t.begin("elliptical orbit")
	var ellipse := Orbit.propagate(_orbit(0.2), 0.0)
	_near(t, _distance(ellipse.position_m, PackedFloat64Array([0.0, 0.0, 0.0])), orbit.semi_major_axis_m * 0.8, 0.0001, "periapsis radius")
	var ellipse_half := Orbit.propagate(_orbit(0.2), ellipse.period_seconds / 2.0)
	_near(t, _distance(ellipse_half.position_m, PackedFloat64Array([0.0, 0.0, 0.0])), orbit.semi_major_axis_m * 1.2, 0.0001, "apoapsis radius")

	t.begin("solar inverse-square law and array incidence")
	_near(t, Orbit.solar_irradiance_w_m2(AU), 1361.6, 1.0e-9, "reference irradiance at one AU")
	_near(t, Orbit.solar_irradiance_w_m2(2.0 * AU), 340.4, 1.0e-9, "quarter irradiance at two AU")
	var face := Orbit.array_power_w(1361.6, 10.0, 0.3, PackedFloat64Array([1.0, 0.0, 0.0]), PackedFloat64Array([1.0, 0.0, 0.0]))
	_near(t, face.electrical_power_w, 4084.8, 1.0e-9, "sun-facing ideal array output")
	var back := Orbit.array_power_w(1361.6, 10.0, 0.3, PackedFloat64Array([-1.0, 0.0, 0.0]), PackedFloat64Array([1.0, 0.0, 0.0]))
	_near(t, back.electrical_power_w, 0.0, 1.0e-9, "back-facing array output")

	t.begin("finite solar-disc occultation")
	var sun := PackedFloat64Array([AU, 0.0, 0.0])
	var lit_position := PackedFloat64Array([7000000.0, 0.0, 0.0])
	_near(t, Orbit.sunlight_fraction(lit_position, sun, EARTH_RADIUS), 1.0, 1.0e-12, "sunlit-side full disc")
	var shadow_position := PackedFloat64Array([-7000000.0, 0.0, 0.0])
	_near(t, Orbit.sunlight_fraction(shadow_position, sun, EARTH_RADIUS), 0.0, 1.0e-12, "central-body total eclipse")
	var partial_position := PackedFloat64Array([0.0, 0.0, -100000.0])
	var partial_sun := PackedFloat64Array([0.0, 0.0, AU])
	var partial := Orbit.sunlight_fraction(partial_position, partial_sun, 100.0)
	var expected_partial := 1.0 - pow(asin(100.0 / 100000.0) / asin(Orbit.SOLAR_RADIUS_M / (AU + 100000.0)), 2.0)
	_near(t, partial, expected_partial, 1.0e-8, "occultor inside solar disc leaves annular fraction")
	var limb_position := PackedFloat64Array([0.0, 0.0, -100000.0])
	var limb_angle := 0.0023252435661480133
	var limb_sun := PackedFloat64Array([AU * sin(limb_angle), 0.0, AU * cos(limb_angle)])
	var limb_fraction := Orbit.sunlight_fraction(limb_position, limb_sun, 465.0)
	_near(t, limb_fraction, 0.31505, 0.001, "partial penumbra overlap matches independent circle-overlap reference")
	_near(t, Orbit.sunlight_fraction(lit_position, PackedFloat64Array([AU, 0.0, 0.0]), EARTH_RADIUS), 1.0, 1.0e-12, "body behind spacecraft cannot occult Sun")

	t.begin("explicit invalid input handling")
	var bad_mu := _orbit()
	bad_mu["mu_m3_s2"] = -1.0
	t.check(not Orbit.propagate(bad_mu, 0.0).ok, "negative gravitational parameter rejected")
	t.check(not Orbit.propagate(_orbit(1.0), 0.0).ok, "parabolic boundary rejected by elliptic solver")
	t.check(not Orbit.propagate({"mu_m3_s2": EARTH_MU, "semi_major_axis_m": 1.0, "eccentricity": 0.0}, 0.0).ok, "missing orbital elements rejected")
	t.check(not Orbit.array_power_w(100.0, 1.0, 1.2, PackedFloat64Array([1.0, 0.0, 0.0]), PackedFloat64Array([1.0, 0.0, 0.0])).ok, "efficiency above one rejected")
	t.check(not Orbit.array_power_w(100.0, 1.0, 0.2, PackedFloat64Array([0.0, 0.0, 0.0]), PackedFloat64Array([1.0, 0.0, 0.0])).ok, "zero panel normal rejected")
	var evaluation := Orbit.evaluate(orbit, 0.0, PackedFloat64Array([AU, 0.0, 0.0]), EARTH_RADIUS, 10.0, 0.3, PackedFloat64Array([1.0, 0.0, 0.0]))
	t.check(evaluation.ok, "integrated orbit/eclipse/array evaluation succeeds")
	t.check(evaluation.has("sunlight_fraction") and evaluation.has("array"), "integrated result exposes physical outputs")
	t.check(not Orbit.evaluate(orbit, 0.0, PackedFloat64Array([AU, 0.0, 0.0]), 0.0, 10.0, 0.3, PackedFloat64Array([1.0, 0.0, 0.0])).ok, "non-positive central-body radius rejected")
	var intersecting_orbit := Orbit.evaluate(_orbit(0.2), 0.0, PackedFloat64Array([AU, 0.0, 0.0]), EARTH_RADIUS, 10.0, 0.3, PackedFloat64Array([1.0, 0.0, 0.0]))
	t.check(not intersecting_orbit.ok, "integrated evaluator rejects an orbit whose periapsis intersects Earth")
	t.eq(intersecting_orbit.reason, "orbit-intersects-central-body", "intersecting-orbit failure is explicit")
	var oversized_body := Orbit.evaluate(orbit, 0.0, PackedFloat64Array([AU, 0.0, 0.0]), orbit.semi_major_axis_m + 1.0, 10.0, 0.3, PackedFloat64Array([1.0, 0.0, 0.0]))
	t.check(not oversized_body.ok, "integrated evaluator rejects a station orbit inside the supplied body")
	t.eq(oversized_body.reason, "orbit-intersects-central-body", "body intersection is detected before illumination")
	completed = true
