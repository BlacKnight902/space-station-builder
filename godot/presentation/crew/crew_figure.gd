## One crew member in a room. Identity lives in the simulation: person_id is the only
## link, so figures can be created and freed freely. Looks (suit colour, hair, height)
## come from a hash of the id, so the same person always looks the same. The figure
## is an articulated stand-in (separate parts on pivots, animated in code), not a
## skinned mesh; owner decision O8 expects a rigged figure once art exists.
## Clips are chosen from the person's simulation activity; nothing here reports back.
extends Node3D

const Parts = preload("res://presentation/rooms/parts.gd")
const ROLE_COLORS := {"commander": Color("2b4c7e"), "engineer": Color("d9822b"), "medic": Color("e8e8ea"), "botanist": Color("4f9a3a"), "scientist": Color("5a8fd6"), "technician": Color("c9b13a")}
const SKIN := [Color("f1c9a5"), Color("d9a77c"), Color("b07c55"), Color("8a5a3b"), Color("5e3b26")]
const HAIR := [Color("1d1a17"), Color("4a3222"), Color("8a6239"), Color("c9a86a"), Color("9a9a9a")]
const WALK_SPEED := 1.1  # metres per second, visual only

var person_id := ""
var person_name := ""
var role := ""
var clip := "idle"
var target := Vector3.ZERO
var gravity := 165  # thousandths of g, from the simulation
var selected := false

var _t := 0.0
var _phase := 0.0
var _root: Node3D
var _torso: Node3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _label: Label3D
var _ring: MeshInstance3D
var _hurt := false


func build(id: String, display_name: String, person_role: String) -> void:
	person_id = id
	person_name = display_name
	role = person_role
	name = "Crew_" + id
	var h := absi(id.hash())
	_phase = float(h % 1000) / 1000.0 * TAU
	var suit := StandardMaterial3D.new()
	suit.albedo_color = ROLE_COLORS.get(role, Color("777d85")).lerp(Color.WHITE, float(h % 7) / 40.0)
	suit.roughness = 0.6
	var skin := StandardMaterial3D.new()
	skin.albedo_color = SKIN[h % SKIN.size()]
	var hair := StandardMaterial3D.new()
	hair.albedo_color = HAIR[(h / 7) % HAIR.size()]
	var scale_h := 0.92 + float((h / 13) % 10) / 60.0
	_root = Node3D.new()
	_root.scale = Vector3.ONE * scale_h
	add_child(_root)
	_torso = _pivot(_root, Vector3(0, 0.95, 0))
	_capsule(_torso, Vector3(0, 0.3, 0), 0.2, 0.62, suit)
	Parts.box(_torso, Vector3(0.1, 0.42, 0.19), Vector3(0.1, 0.06, 0.02), Parts.glow(ROLE_COLORS.get(role, Color.GRAY).lightened(0.3), 0.8))
	_head = _pivot(_torso, Vector3(0, 0.66, 0))
	Parts.sphere(_head, Vector3(0, 0.12, 0), 0.12, skin)
	if (h / 3) % 4 != 0:
		var top := Parts.sphere(_head, Vector3(0, 0.17, -0.01), 0.125, hair)
		top.scale = Vector3(1, 0.62, 1)
	_arm_l = _pivot(_torso, Vector3(-0.25, 0.52, 0))
	_capsule(_arm_l, Vector3(0, -0.27, 0), 0.06, 0.55, suit)
	_arm_r = _pivot(_torso, Vector3(0.25, 0.52, 0))
	_capsule(_arm_r, Vector3(0, -0.27, 0), 0.06, 0.55, suit)
	_leg_l = _pivot(_root, Vector3(-0.1, 0.95, 0))
	_capsule(_leg_l, Vector3(0, -0.46, 0), 0.08, 0.92, suit)
	_leg_r = _pivot(_root, Vector3(0.1, 0.95, 0))
	_capsule(_leg_r, Vector3(0, -0.46, 0), 0.08, 0.92, suit)
	_label = Label3D.new()
	_label.text = display_name
	_label.font_size = 36
	_label.pixel_size = 0.004
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position = Vector3(0, 2.05, 0)
	_label.no_depth_test = true
	_label.outline_size = 6
	add_child(_label)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.32
	torus.outer_radius = 0.38
	_ring.mesh = torus
	_ring.material_override = Parts.glow(Color("ffd34d"), 2.0)
	_ring.position = Vector3(0, 0.03, 0)
	_ring.visible = false
	add_child(_ring)


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _capsule(parent: Node3D, pos: Vector3, r: float, h: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 8
	c.rings = 2
	mi.mesh = c
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)


## Place the figure: a target spot in room metres (x, z), a clip, and the person's status.
func show_state(pos: Vector2, new_clip: String, health: int, face_z: float) -> void:
	target = Vector3(pos.x, 0, pos.y)
	clip = new_clip
	_hurt = health < 70
	if clip in ["sleep", "lie"]:
		rotation.y = 0.0
	elif absf(face_z) > 0.01:
		rotation.y = 0.0 if face_z > 0 else PI


func set_selected(on: bool) -> void:
	selected = on
	_ring.visible = on
	_label.modulate = Color("ffd34d") if on else Color.WHITE


## Snap to the target (used when a room opens, so nobody walks in from the origin).
func snap() -> void:
	position = target


func _process(delta: float) -> void:
	_t += delta
	var to := target - position
	to.y = 0
	var moving := to.length() > 0.05
	if moving:
		var step := minf(to.length(), WALK_SPEED * delta * (0.6 if gravity < 300 else 1.0))
		position += to.normalized() * step
		rotation.y = atan2(to.x, to.z)
	_pose("walk" if moving else clip)


func _pose(c: String) -> void:
	var t := _t + _phase
	var low_g := gravity < 300
	var bob := 0.0
	_root.rotation = Vector3.ZERO
	_root.position = Vector3.ZERO
	for p in [_arm_l, _arm_r, _leg_l, _leg_r, _head, _torso]:
		p.rotation = Vector3.ZERO
	match c:
		"walk":
			var s := sin(t * (4.5 if low_g else 7.0))
			_leg_l.rotation.x = s * 0.5
			_leg_r.rotation.x = -s * 0.5
			_arm_l.rotation.x = -s * 0.4
			_arm_r.rotation.x = s * 0.4
			bob = absf(s) * (0.08 if low_g else 0.03)
			if _hurt:
				_leg_r.rotation.x *= 0.3
		"work":
			_arm_l.rotation.x = -1.1 + sin(t * 3.0) * 0.15
			_arm_r.rotation.x = -1.2 + sin(t * 3.0 + 1.3) * 0.2
			_torso.rotation.x = 0.15
			_head.rotation.x = 0.25
		"eat":
			_sit()
			_arm_r.rotation.x = -1.6 + maxf(0.0, sin(t * 1.6)) * 0.9
			_arm_l.rotation.x = -0.9
		"talk":
			_sit()
			_arm_r.rotation.x = -0.9 + sin(t * 2.2) * 0.35
			_head.rotation.y = sin(t * 0.7) * 0.4
		"sit":
			_sit()
			_head.rotation.x = 0.35
			_arm_l.rotation.x = -0.9
			_arm_r.rotation.x = -0.9
		"exercise":
			var e := sin(t * 3.0)
			_leg_l.rotation.x = e * 0.9
			_leg_r.rotation.x = -e * 0.9
			_arm_l.rotation.x = -e * 0.9
			_arm_r.rotation.x = e * 0.9
			bob = absf(e) * 0.12
		"sleep", "lie":
			_root.rotation.x = -PI / 2
			_root.position = Vector3(0, 0.62 if c == "sleep" else 0.75, -0.9)
			_head.rotation.y = 0.3
			_arm_l.rotation.z = 0.15
			_arm_r.rotation.z = -0.15
			_torso.scale = Vector3(1, 1, 1 + sin(t * 1.1) * 0.03)
			return
		_:
			_torso.scale = Vector3.ONE
			_torso.rotation.x = sin(t * 1.2) * 0.02
			_head.rotation.y = sin(t * 0.4) * 0.3
			_arm_l.rotation.z = 0.08
			_arm_r.rotation.z = -0.08
	if _hurt and c != "walk":
		_torso.rotation.x += 0.2
	_root.position.y = bob


func _sit() -> void:
	_root.position.y = -0.45
	_leg_l.rotation.x = -1.45
	_leg_r.rotation.x = -1.45
