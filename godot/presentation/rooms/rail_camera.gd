## Interior rail camera (Room Visual Bible): a steady dolly along the room's rail,
## at most about 0.5 m/s with smoothing, looking about 20 degrees either side, no roll,
## no head bob. Eye height 1.65 m with gravity, 1.45 m weightless, blended over ~3 s.
## Reduced motion cuts instead of dollying.
extends Camera3D

const MAX_SPEED := 0.5  # metres per second
const YAW_LIMIT := deg_to_rad(20.0)
const PITCH_LIMIT := deg_to_rad(12.0)
const GRAVITY_BLEND_S := 3.0

var rail: Array = []  # Vector3 points
var u := 0.0  # 0..1 along the rail
var target_u := 0.0
var yaw := 0.0
var pitch := -0.06
var target_yaw := 0.0
var target_pitch := -0.06
var eye := 1.65
var target_eye := 1.65
var reduced_motion := false
var _len := 1.0


func setup(points: Array, gravity_milli_g: int) -> void:
	rail = points
	_len = 0.0
	for i in range(1, rail.size()):
		_len += rail[i - 1].distance_to(rail[i])
	_len = maxf(_len, 0.01)
	target_eye = 1.65 if gravity_milli_g >= 100 else 1.45
	eye = target_eye
	fov = 68.0
	u = 0.0
	target_u = 0.0
	_apply()


## Move along the rail by metres (positive = forward).
func dolly(metres: float) -> void:
	target_u = clampf(target_u + metres / _len, 0.0, 1.0)


## Look by radians, within the limits.
func look(d_yaw: float, d_pitch: float) -> void:
	target_yaw = clampf(target_yaw + d_yaw, -YAW_LIMIT, YAW_LIMIT)
	target_pitch = clampf(target_pitch + d_pitch, -PITCH_LIMIT, PITCH_LIMIT)


## Frame a point: move to the nearest rail position a little before it and turn
## toward it as far as the limits allow.
func focus(p: Vector3) -> void:
	var best := 0.0
	var best_d := INF
	for i in 41:
		var cand := float(i) / 40.0
		var at := point_at(cand)
		var d := absf(at.z - (p.z + 2.2 * _dir_sign()))
		if d < best_d:
			best_d = d
			best = cand
	target_u = best
	var from := point_at(best)
	var to := p - from
	target_yaw = clampf(atan2(-to.x, absf(to.z) + 0.001) * _dir_sign(), -YAW_LIMIT, YAW_LIMIT)
	target_pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -PITCH_LIMIT, PITCH_LIMIT)
	if reduced_motion:
		u = target_u
		yaw = target_yaw
		pitch = target_pitch


func _dir_sign() -> float:
	return 1.0 if rail.back().z < rail[0].z else -1.0


func point_at(v: float) -> Vector3:
	if rail.size() < 2:
		return Vector3(0, eye, 0)
	var want := v * _len
	for i in range(1, rail.size()):
		var seg: float = rail[i - 1].distance_to(rail[i])
		if want <= seg or i == rail.size() - 1:
			var p: Vector3 = rail[i - 1].lerp(rail[i], clampf(want / maxf(seg, 0.001), 0.0, 1.0))
			return Vector3(p.x, eye, p.z)
		want -= seg
	return rail.back()


func _process(delta: float) -> void:
	if reduced_motion:
		u = target_u
	else:
		var max_du := MAX_SPEED * delta / _len
		var du := (target_u - u) * minf(1.0, delta * 2.0)
		u += clampf(du, -max_du, max_du)
	yaw = lerpf(yaw, target_yaw, minf(1.0, delta * 3.0))
	pitch = lerpf(pitch, target_pitch, minf(1.0, delta * 3.0))
	eye = move_toward(eye, target_eye, absf(1.65 - 1.45) * delta / GRAVITY_BLEND_S)
	_apply()


func _apply() -> void:
	if rail.size() < 2:
		return
	position = point_at(u)
	var forward_yaw := 0.0 if _dir_sign() > 0 else PI
	rotation = Vector3(pitch, forward_yaw + yaw, 0.0)  # no roll, ever
