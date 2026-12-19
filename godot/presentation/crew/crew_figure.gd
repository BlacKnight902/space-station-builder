## Skeletal crew figure. Identity and activity remain simulation-owned; this node
## only renders a stable person id with a reusable procedural Skeleton3D rig.
## Geometry is attached to bones so the first rig needs no external art assets.
extends Node3D

const Parts = preload("res://presentation/rooms/parts.gd")
const ROLE_COLORS := {"commander": Color("2b4c7e"), "engineer": Color("d9822b"), "medic": Color("e8e8ea"), "botanist": Color("4f9a3a"), "scientist": Color("5a8fd6"), "technician": Color("c9b13a")}
const SKIN := [Color("f1c9a5"), Color("d9a77c"), Color("b07c55"), Color("8a5a3b"), Color("5e3b26")]
const HAIR := [Color("1d1a17"), Color("4a3222"), Color("8a6239"), Color("c9a86a"), Color("9a9a9a")]
const WALK_SPEED := 1.1

var person_id := ""
var person_name := ""
var role := ""
var clip := "idle"
var target := Vector3.ZERO
var gravity := 165
var selected := false

var _t := 0.0
var _phase := 0.0
var _rig: Node3D
var _skeleton: Skeleton3D
var _bones: Dictionary = {}
var _label: Label3D
var _ring: MeshInstance3D
var _hurt := false
var _bed_y := 0.72
var _bed_yaw := 0.0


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

	_rig = Node3D.new()
	_rig.name = "Rig"
	_rig.scale = Vector3.ONE * (0.92 + float((h / 13) % 10) / 60.0)
	add_child(_rig)
	_skeleton = Skeleton3D.new()
	_skeleton.name = "Skeleton"
	_rig.add_child(_skeleton)
	_build_skeleton()
	_build_bone_meshes(suit, skin, hair, h)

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


func _add_bone(bone_name: String, parent_name: String, rest_position: Vector3) -> void:
	var index := _skeleton.add_bone(bone_name)
	_bones[bone_name] = index
	if parent_name != "":
		_skeleton.set_bone_parent(index, int(_bones[parent_name]))
	_skeleton.set_bone_rest(index, Transform3D(Basis.IDENTITY, rest_position))


func _build_skeleton() -> void:
	_add_bone("root", "", Vector3(0, 0.95, 0))
	_add_bone("spine", "root", Vector3.ZERO)
	_add_bone("head", "spine", Vector3(0, 0.66, 0))
	_add_bone("arm_l", "spine", Vector3(-0.25, 0.52, 0))
	_add_bone("arm_r", "spine", Vector3(0.25, 0.52, 0))
	_add_bone("forearm_l", "arm_l", Vector3(0, -0.5, 0))
	_add_bone("forearm_r", "arm_r", Vector3(0, -0.5, 0))
	_add_bone("leg_l", "root", Vector3(-0.1, 0, 0))
	_add_bone("leg_r", "root", Vector3(0.1, 0, 0))
	_add_bone("shin_l", "leg_l", Vector3(0, -0.5, 0))
	_add_bone("shin_r", "leg_r", Vector3(0, -0.5, 0))


func _attachment(bone_name: String) -> BoneAttachment3D:
	var attachment := BoneAttachment3D.new()
	attachment.name = "Attach_" + bone_name
	attachment.bone_name = bone_name
	_skeleton.add_child(attachment)
	return attachment


func _capsule(parent: Node3D, pos: Vector3, radius: float, height: float, material: Material) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 3
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	parent.add_child(instance)


func _build_bone_meshes(suit: Material, skin: Material, hair: Material, hash_value: int) -> void:
	var torso := _attachment("spine")
	_capsule(torso, Vector3(0, 0.3, 0), 0.2, 0.62, suit)
	Parts.box(torso, Vector3(0.1, 0.42, 0.19), Vector3(0.1, 0.06, 0.02), Parts.glow(ROLE_COLORS.get(role, Color.GRAY).lightened(0.3), 0.8))

	var head := _attachment("head")
	Parts.sphere(head, Vector3(0, 0.12, 0), 0.12, skin)
	if (hash_value / 3) % 4 != 0:
		var top := Parts.sphere(head, Vector3(0, 0.17, -0.01), 0.125, hair)
		top.scale = Vector3(1, 0.62, 1)

	for side in ["l", "r"]:
		var arm := _attachment("arm_" + side)
		_capsule(arm, Vector3(0, -0.24, 0), 0.06, 0.5, suit)
		var forearm := _attachment("forearm_" + side)
		_capsule(forearm, Vector3(0, -0.22, 0), 0.055, 0.46, suit)
		Parts.sphere(forearm, Vector3(0, -0.43, 0), 0.065, skin)

		var leg := _attachment("leg_" + side)
		_capsule(leg, Vector3(0, -0.24, 0), 0.08, 0.5, suit)
		var shin := _attachment("shin_" + side)
		_capsule(shin, Vector3(0, -0.22, 0), 0.07, 0.46, suit)
		Parts.box(shin, Vector3(0, -0.45, 0.04), Vector3(0.15, 0.12, 0.28), Parts.mat("battery"))


## Place at a room-local foot-end point. For sleep, the supplied bed height and
## yaw orient the rig against its assigned bunk; treatment remains independent.
func show_state(pos: Vector2, new_clip: String, health: int, face_z: float, bed_y: float = 0.72, bed_yaw: float = 0.0) -> void:
	target = Vector3(pos.x, 0, pos.y)
	clip = new_clip
	_hurt = health < 70
	_bed_y = bed_y
	_bed_yaw = bed_yaw
	if absf(face_z) > 0.01 and clip not in ["sleep", "lie"]:
		rotation.y = 0.0 if face_z > 0 else PI


func set_selected(on: bool) -> void:
	selected = on
	_ring.visible = on
	_label.modulate = Color("ffd34d") if on else Color.WHITE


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


func _set_bone_rotation(bone_name: String, axis: Vector3, angle: float) -> void:
	_skeleton.set_bone_pose_rotation(int(_bones[bone_name]), Quaternion(axis, angle))


func _pose(current: String) -> void:
	var t := _t + _phase
	var low_g := gravity < 300
	for bone_name in _bones:
		_skeleton.set_bone_pose_rotation(int(_bones[bone_name]), Quaternion.IDENTITY)
	_rig.position = Vector3.ZERO
	_rig.rotation = Vector3.ZERO

	match current:
		"walk":
			var swing := sin(t * (4.5 if low_g else 7.0))
			_set_bone_rotation("leg_l", Vector3.RIGHT, swing * 0.5)
			_set_bone_rotation("leg_r", Vector3.RIGHT, -swing * 0.5)
			_set_bone_rotation("shin_l", Vector3.RIGHT, maxf(0.0, -swing) * 0.55)
			_set_bone_rotation("shin_r", Vector3.RIGHT, maxf(0.0, swing) * 0.55)
			_set_bone_rotation("arm_l", Vector3.RIGHT, -swing * 0.4)
			_set_bone_rotation("arm_r", Vector3.RIGHT, swing * 0.4)
			_set_bone_rotation("forearm_l", Vector3.RIGHT, -0.12)
			_set_bone_rotation("forearm_r", Vector3.RIGHT, -0.12)
		"work":
			_set_bone_rotation("arm_l", Vector3.RIGHT, -1.05)
			_set_bone_rotation("arm_r", Vector3.RIGHT, -1.15 + sin(t * 3.0) * 0.15)
			_set_bone_rotation("forearm_l", Vector3.RIGHT, -0.35)
			_set_bone_rotation("forearm_r", Vector3.RIGHT, -0.45 + sin(t * 3.0 + 1.3) * 0.15)
			_set_bone_rotation("spine", Vector3.RIGHT, 0.15)
			_set_bone_rotation("head", Vector3.RIGHT, 0.2)
		"eat":
			_rig.position.y = -0.45
			_set_bone_rotation("leg_l", Vector3.RIGHT, -1.45)
			_set_bone_rotation("leg_r", Vector3.RIGHT, -1.45)
			_set_bone_rotation("arm_r", Vector3.RIGHT, -1.6 + maxf(0.0, sin(t * 1.6)) * 0.9)
			_set_bone_rotation("arm_l", Vector3.RIGHT, -0.9)
		"talk", "sit":
			_rig.position.y = -0.45
			_set_bone_rotation("leg_l", Vector3.RIGHT, -1.45)
			_set_bone_rotation("leg_r", Vector3.RIGHT, -1.45)
			_set_bone_rotation("arm_l", Vector3.RIGHT, -0.9)
			_set_bone_rotation("arm_r", Vector3.RIGHT, -0.9 + (sin(t * 2.2) * 0.35 if current == "talk" else 0.0))
			_set_bone_rotation("head", Vector3.UP, sin(t * 0.7) * 0.4)
		"exercise":
			var effort := sin(t * 3.0)
			_set_bone_rotation("leg_l", Vector3.RIGHT, effort * 0.9)
			_set_bone_rotation("leg_r", Vector3.RIGHT, -effort * 0.9)
			_set_bone_rotation("arm_l", Vector3.RIGHT, -effort * 0.9)
			_set_bone_rotation("arm_r", Vector3.RIGHT, effort * 0.9)
		"sleep":
			_rig.rotation = Vector3(PI / 2, _bed_yaw, 0)
			_rig.position.y = _bed_y
			_set_bone_rotation("spine", Vector3.UP, sin(t * 1.1) * 0.025)
			_set_bone_rotation("head", Vector3.UP, 0.12)
			_set_bone_rotation("arm_l", Vector3.RIGHT, 0.12)
			_set_bone_rotation("arm_r", Vector3.RIGHT, -0.12)
		"lie":
			_rig.rotation.x = PI / 2
			_rig.position.y = 0.69
			_set_bone_rotation("head", Vector3.UP, 0.08)
		_:
			_set_bone_rotation("spine", Vector3.RIGHT, sin(t * 1.2) * 0.02)
			_set_bone_rotation("head", Vector3.UP, sin(t * 0.4) * 0.3)
			_set_bone_rotation("arm_l", Vector3.FORWARD, 0.08)
			_set_bone_rotation("arm_r", Vector3.FORWARD, -0.08)
	if _hurt and current not in ["walk", "sleep", "lie"]:
		_set_bone_rotation("spine", Vector3.RIGHT, 0.2)
