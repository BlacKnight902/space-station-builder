## Deterministic direct-solar illumination and array-power model.
## Inputs are boundary-condition state in one body-centred inertial frame.
## Integer-only; no scene tree, engine vectors, wall clock or RNG.
extends RefCounted

const SCALE := 1000000
const AU_M := 149597870700
const NOMINAL_TSI_W_M2 := 1361
const GRID_RADIUS := 5
const SAMPLE_COUNT := 81
const MIN_SUN_DISTANCE_M := AU_M / 10
const MAX_SUN_DISTANCE_M := AU_M * 10
const MAX_ARRAY_AREA_M2 := 1000000


## Evaluate direct sunlight at a station and the resulting photovoltaic output.
##
## Required input:
## station_position_m: [x,y,z] from central-body centre, metres.
## sun_direction_q: unit direction from central body toward Sun, Q1e6.
## array_normal_q: outward array normal in same frame, Q1e6.
## body_radius_m: spherical occulting-body radius, metres.
## sun_distance_m: central-body-to-Sun distance, metres.
## solar_radius_ratio_ppm: solar physical radius / sun_distance * 1e6.
## array_area_m2: active panel area, square metres.
## array_efficiency_permille: conversion efficiency, 0..1000.
##
## Returns an error dictionary for invalid/out-of-envelope inputs. Visibility is
## a deterministic 9x9 equal-weight disk sample (81 rays), not an exact integral.
static func evaluate(input: Dictionary) -> Dictionary:
	for key in ["station_position_m", "sun_direction_q", "array_normal_q", "frame_id", "epoch_tdb_seconds", "body_radius_m", "sun_distance_m", "solar_radius_ratio_ppm", "array_area_m2", "array_efficiency_permille"]:
		if not input.has(key):
			return _error("missing-" + key)

	var position = _vector3_int(input.station_position_m)
	var sun_raw = _vector3_int(input.sun_direction_q)
	var normal_raw = _vector3_int(input.array_normal_q)
	if position.is_empty() or sun_raw.is_empty() or normal_raw.is_empty():
		return _error("vectors-must-be-three-integers")

	for key in ["body_radius_m", "sun_distance_m", "solar_radius_ratio_ppm", "array_area_m2", "array_efficiency_permille"]:
		if typeof(input[key]) != TYPE_INT:
			return _error("scalar-inputs-must-be-integers")
	if typeof(input.frame_id) != TYPE_STRING or String(input.frame_id).strip_edges().is_empty():
		return _error("missing-frame-id")
	if typeof(input.epoch_tdb_seconds) != TYPE_INT:
		return _error("epoch-must-be-integer-tdb-seconds")
	var body_radius := int(input.body_radius_m)
	var sun_distance := int(input.sun_distance_m)
	var solar_ratio := int(input.solar_radius_ratio_ppm)
	var area := int(input.array_area_m2)
	var efficiency := int(input.array_efficiency_permille)
	if body_radius <= 0 or body_radius > 100000000:
		return _error("body-radius-outside-envelope")
	for component in position:
		if absi(component) > 100000000:
			return _error("station-position-outside-envelope")
	if sun_distance < MIN_SUN_DISTANCE_M or sun_distance > MAX_SUN_DISTANCE_M:
		return _error("sun-distance-outside-0.1-to-10-au-envelope")
	if solar_ratio <= 0 or solar_ratio > 100000:
		return _error("invalid-solar-radius-ratio")
	if area < 0 or area > MAX_ARRAY_AREA_M2:
		return _error("array-area-outside-envelope")
	if efficiency < 0 or efficiency > 1000:
		return _error("efficiency-outside-0-to-1000-permille")

	var sun := _normalize_q(sun_raw)
	var normal := _normalize_q(normal_raw)
	if sun.is_empty() or normal.is_empty():
		return _error("zero-direction-vector")

	var radius_squared := body_radius * body_radius
	var position_squared: int = position[0] * position[0] + position[1] * position[1] + position[2] * position[2]
	if position_squared <= radius_squared:
		return _error("station-not-outside-occulting-body")

	var basis := _tangent_basis(sun)
	if basis.is_empty():
		return _error("cannot-construct-solar-disc-basis")
	var visible := 0
	for gx in range(-GRID_RADIUS, GRID_RADIUS + 1):
		for gy in range(-GRID_RADIUS, GRID_RADIUS + 1):
			if gx * gx + gy * gy > GRID_RADIUS * GRID_RADIUS:
				continue
			var offset_x := _sample_offset(basis[0], solar_ratio, gx)
			var offset_y := _sample_offset(basis[1], solar_ratio, gy)
			var ray := _normalize_q([
				sun[0] + offset_x[0] + offset_y[0],
				sun[1] + offset_x[1] + offset_y[1],
				sun[2] + offset_x[2] + offset_y[2],
			])
			if not _ray_intersects_sphere(position, ray, radius_squared):
				visible += 1

	var visibility_permille := int(visible * 1000 / SAMPLE_COUNT)
	var normal_dot := _dot_q(normal, sun)
	var incidence_q := clampi(int(normal_dot / SCALE), 0, SCALE)
	var incidence_permille := int(incidence_q * 1000 / SCALE)
	var distance_ratio_ppm := int(AU_M * SCALE / sun_distance)
	var irradiance := int(NOMINAL_TSI_W_M2 * distance_ratio_ppm * distance_ratio_ppm / 1000000000000)
	var power := irradiance * area
	power = int(power * efficiency / 1000)
	power = int(power * incidence_permille / 1000)
	power = int(power * visible / SAMPLE_COUNT)

	return {
		"ok": true,
		"direct_solar_irradiance_w_m2": irradiance,
		"visibility_samples_visible": visible,
		"visibility_samples_total": SAMPLE_COUNT,
		"visibility_permille": visibility_permille,
		"incidence_permille": incidence_permille,
		"array_power_w": power,
		"method": "integer_ray_sphere_81_sample_solar_disc",
		"frame_id": input.frame_id,
		"epoch_tdb_seconds": int(input.epoch_tdb_seconds),
	}


static func _error(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}


static func _vector3_int(value: Variant) -> Array:
	if not value is Array or value.size() != 3:
		return []
	var out := []
	for component in value:
		if typeof(component) != TYPE_INT:
			return []
		out.append(int(component))
	return out


static func _dot_q(a: Array, b: Array) -> int:
	return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


static func _normalize_q(v: Array) -> Array:
	var length_squared := _dot_q(v, v)
	if length_squared <= 0:
		return []
	var length := _isqrt(length_squared)
	if length <= 0:
		return []
	return [
		int(v[0] * SCALE / length),
		int(v[1] * SCALE / length),
		int(v[2] * SCALE / length),
	]


static func _cross_q(a: Array, b: Array) -> Array:
	return [
		int((a[1] * b[2] - a[2] * b[1]) / SCALE),
		int((a[2] * b[0] - a[0] * b[2]) / SCALE),
		int((a[0] * b[1] - a[1] * b[0]) / SCALE),
	]


static func _tangent_basis(direction: Array) -> Array:
	var ax := absi(direction[0])
	var ay := absi(direction[1])
	var az := absi(direction[2])
	var helper := [SCALE, 0, 0] if ax <= ay and ax <= az else ([0, SCALE, 0] if ay <= az else [0, 0, SCALE])
	var first := _normalize_q(_cross_q(direction, helper))
	if first.is_empty():
		return []
	var second := _normalize_q(_cross_q(direction, first))
	if second.is_empty():
		return []
	return [first, second]


static func _sample_offset(basis: Array, solar_ratio_ppm: int, grid_coordinate: int) -> Array:
	var denominator := SCALE * GRID_RADIUS
	return [
		int(basis[0] * solar_ratio_ppm * grid_coordinate / denominator),
		int(basis[1] * solar_ratio_ppm * grid_coordinate / denominator),
		int(basis[2] * solar_ratio_ppm * grid_coordinate / denominator),
	]


## Ray direction is Q1e6. A positive ray/body intersection means the Sun is
## occulted. Position is metres from the body's centre.
static func _ray_intersects_sphere(position: Array, direction: Array, radius_squared: int) -> bool:
	var projection := int((position[0] * direction[0] + position[1] * direction[1] + position[2] * direction[2]) / SCALE)
	if projection >= 0:
		return false
	var position_squared: int = int(position[0]) * int(position[0]) + int(position[1]) * int(position[1]) + int(position[2]) * int(position[2])
	var discriminant: int = projection * projection - (position_squared - radius_squared)
	return discriminant >= 0


static func _isqrt(value: int) -> int:
	if value <= 0:
		return 0
	var x := value
	var y := int((x + 1) / 2)
	while y < x:
		x = y
		y = int((x + int(value / x)) / 2)
	return x
