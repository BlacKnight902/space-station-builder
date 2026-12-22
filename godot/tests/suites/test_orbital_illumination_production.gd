## Production-kernel checks plus differential comparison with the double-precision oracle.
## These are deterministic software/reference checks, not empirical validation.
extends RefCounted

const Model = preload("res://sim/environment/orbital_illumination.gd")
const Reference = preload("res://tests/reference/orbital_illumination_reference.gd")
const AU := 149597870700

var fast := false
var completed := false


static func input_base() -> Dictionary:
	return {
		"station_position_m": [7000000, 0, 0],
		"frame_id": "EARTH_CENTERED_J2000",
		"epoch_tdb_seconds": 850000000,
		"sun_direction_q": [1000000, 0, 0],
		"array_normal_q": [1000000, 0, 0],
		"body_radius_m": 6378100,
		"sun_distance_m": AU,
		"solar_radius_ratio_ppm": 4650,
		"array_area_m2": 10,
		"array_efficiency_permille": 200,
	}


func run(t) -> void:
	var base := input_base()
	t.begin("nominal solar irradiance and array conversion")
	var full := Model.evaluate(base)
	t.check(full.ok, "valid one-AU input is accepted", str(full))
	t.eq(full.direct_solar_irradiance_w_m2, 1361, "nominal one-AU irradiance is 1361 W/m2")
	t.eq(full.visibility_samples_visible, 81, "unocculted solar disc is fully visible")
	t.eq(full.incidence_permille, 1000, "normal incidence is 1000 permille")
	t.eq(full.array_power_w, 2722, "10 m2 at 20 percent produces 2722 W")

	t.begin("inverse-square irradiance")
	var half_au := base.duplicate(true)
	half_au.sun_distance_m = int(AU / 2)
	half_au.solar_radius_ratio_ppm = 9300
	var near_sun := Model.evaluate(half_au)
	t.eq(near_sun.direct_solar_irradiance_w_m2, 5444, "half distance gives four times nominal irradiance")
	t.eq(near_sun.array_power_w, 10888, "array output scales with irradiance")

	t.begin("occultation geometry")
	var eclipse := base.duplicate(true)
	eclipse.station_position_m = [-7000000, 0, 0]
	var dark := Model.evaluate(eclipse)
	t.eq(dark.visibility_samples_visible, 0, "central umbra blocks the sampled solar disc")
	t.eq(dark.array_power_w, 0, "no direct sunlight means no direct photovoltaic output")
	var penumbra := base.duplicate(true)
	penumbra.station_position_m = [-7000000, 6400000, 0]
	var partial := Model.evaluate(penumbra)
	t.check(partial.visibility_samples_visible > 0 and partial.visibility_samples_visible < 81, "finite solar disc resolves a partial eclipse")
	t.check(partial.array_power_w > 0 and partial.array_power_w < full.array_power_w, "partial eclipse reduces direct array output")

	t.begin("array orientation")
	var away := base.duplicate(true)
	away.array_normal_q = [-1000000, 0, 0]
	var back_facing := Model.evaluate(away)
	t.eq(back_facing.incidence_permille, 0, "back-facing array has no direct incidence")
	t.eq(back_facing.array_power_w, 0, "back-facing array produces no direct power")

	t.begin("frame and epoch provenance")
	t.eq(full.frame_id, "EARTH_CENTERED_J2000", "result preserves the input frame identifier")
	t.eq(full.epoch_tdb_seconds, 850000000, "result preserves the input TDB epoch")
	var missing_frame := base.duplicate(true)
	missing_frame.frame_id = ""
	t.eq(Model.evaluate(missing_frame).reason, "missing-frame-id", "empty frame identifier is rejected")
	var bad_epoch := base.duplicate(true)
	bad_epoch.epoch_tdb_seconds = "J2000"
	t.eq(Model.evaluate(bad_epoch).reason, "epoch-must-be-integer-tdb-seconds", "non-numeric epoch is rejected")

	t.begin("input envelope and invalid states")
	var inside := base.duplicate(true)
	inside.station_position_m = [0, 0, 0]
	t.eq(Model.evaluate(inside).reason, "station-not-outside-occulting-body", "station inside body is rejected")
	var bad_efficiency := base.duplicate(true)
	bad_efficiency.array_efficiency_permille = 1001
	t.eq(Model.evaluate(bad_efficiency).reason, "efficiency-outside-0-to-1000-permille", "efficiency above 100 percent is rejected")
	var zero_direction := base.duplicate(true)
	zero_direction.sun_direction_q = [0, 0, 0]
	t.eq(Model.evaluate(zero_direction).reason, "zero-direction-vector", "zero solar direction is rejected")
	var bad_position := base.duplicate(true)
	bad_position.station_position_m = [100000001, 0, 0]
	t.eq(Model.evaluate(bad_position).reason, "station-position-outside-envelope", "position beyond numerical envelope is rejected")
	var bad_distance := base.duplicate(true)
	bad_distance.sun_distance_m = 0
	t.eq(Model.evaluate(bad_distance).reason, "sun-distance-outside-0.1-to-10-au-envelope", "invalid solar distance is rejected")

	t.begin("differential eclipse comparison with double-precision oracle")
	var sun_position := PackedFloat64Array([float(AU), 0.0, 0.0])
	for offset_y in [6378137, 6380000, 6385000, 6390000, 6395000, 6400000, 6405000, 6410000, 6415000]:
		var position := PackedFloat64Array([-7000000.0, float(offset_y), 0.0])
		var candidate_input := base.duplicate(true)
		candidate_input.station_position_m = [-7000000, offset_y, 0]
		var candidate := Model.evaluate(candidate_input)
		var reference_visible := Reference.sunlight_fraction(position, sun_position, 6378137.0)
		t.check(candidate.ok, "candidate accepts differential case at y=%d" % offset_y)
		t.check(absf(float(candidate.visibility_permille) / 1000.0 - reference_visible) <= 0.07, "81-ray visibility stays within 7 percentage points of analytic reference at y=%d" % offset_y, "candidate %.3f reference %.6f" % [float(candidate.visibility_permille) / 1000.0, reference_visible])

	t.begin("determinism and bounded output")
	var repeat := Model.evaluate(penumbra)
	t.eq(repeat, partial, "same physical inputs return identical output")
	t.check(full.array_power_w <= full.direct_solar_irradiance_w_m2 * base.array_area_m2, "conversion cannot exceed incident power on active area")
	completed = true
