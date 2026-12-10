## The parts kit (ADR-0013): every room is assembled from these shared pieces, so
## rooms share one palette and one look ("lit vector": flat-shaded, clean, strongly
## lit). Materials are cached; meshes are simple primitives until art exists.
extends RefCounted

const PALETTE := {
	"hull": Color("c9ccd1"), "hull_dark": Color("8d939b"), "floor": Color("4a5058"), "hazard": Color("e0b02a"),
	"rack": Color("6c737c"), "steel": Color("9aa1a9"), "pipe": Color("b7bcc2"), "pipe_dark": Color("5d646c"),
	"cable_red": Color("b8433a"), "cable_blue": Color("3a6fb8"), "cable_black": Color("2a2d31"),
	"plant": Color("4f9a3a"), "plant_dark": Color("2f6b26"), "soil": Color("5a4434"), "tray": Color("e7e9ec"),
	"wood": Color("8a6a4a"), "fabric": Color("4d6a8a"), "fabric_warm": Color("a0704d"), "white": Color("f1f2f4"),
	"screen": Color("1f2a33"), "label": Color("f4f1e6"), "glass": Color("6aa7d6"), "earth": Color("3f7fc4"),
	"moon_sky": Color("05070b"), "regolith": Color("8f8c86"), "tank": Color("8fb3c9"), "battery": Color("39414a"),
}

static var _mats := {}


static func mat(name: String) -> StandardMaterial3D:
	if _mats.has(name):
		return _mats[name]
	var m := StandardMaterial3D.new()
	m.albedo_color = PALETTE.get(name, Color.MAGENTA)
	m.roughness = 0.75 if name in ["floor", "fabric", "fabric_warm", "soil", "regolith"] else 0.45
	m.metallic = 0.35 if name in ["steel", "pipe", "rack", "pipe_dark", "battery"] else 0.0
	_mats[name] = m
	return m


## Emissive material (lamps, LEDs, screens). Not cached per colour+energy pair
## because rooms change their own lamps.
static func glow(c: Color, energy: float = 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


static func box(parent: Node3D, pos: Vector3, size: Vector3, m: Material, name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	if name != "":
		mi.name = name
	parent.add_child(mi)
	return mi


static func cyl(parent: Node3D, pos: Vector3, radius: float, height: float, m: Material, axis: String = "y") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 12
	mi.mesh = c
	mi.material_override = m
	mi.position = pos
	if axis == "x":
		mi.rotation_degrees = Vector3(0, 0, 90)
	elif axis == "z":
		mi.rotation_degrees = Vector3(90, 0, 0)
	parent.add_child(mi)
	return mi


static func sphere(parent: Node3D, pos: Vector3, radius: float, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 12
	s.rings = 6
	mi.mesh = s
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


static func label(parent: Node3D, pos: Vector3, text: String, size: int = 24) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = Color("1b1f24")
	l.outline_size = 0
	l.position = pos
	parent.add_child(l)
	return l


## A run of pipes along the ceiling, with cable bundles.
static func ceiling_runs(parent: Node3D, length: float, width: float, height: float) -> void:
	for i in 3:
		cyl(parent, Vector3(-width * 0.3 + i * 0.18, height - 0.15, 0), 0.05, length, mat("pipe" if i != 1 else "pipe_dark"), "z")
	for i in 3:
		cyl(parent, Vector3(width * 0.28 + i * 0.07, height - 0.12, 0), 0.025, length, mat(["cable_red", "cable_blue", "cable_black"][i]), "z")
	for z in range(-int(length / 2) + 1, int(length / 2), 2):
		box(parent, Vector3(0, height - 0.06, z), Vector3(width * 0.9, 0.04, 0.08), mat("steel"))


## A hatch frame in an end wall, with its door leaf (open = slid aside).
static func hatch(parent: Node3D, z: float, open: bool, door_id: String) -> Node3D:
	var h := Node3D.new()
	h.name = "Hatch_" + door_id
	h.position = Vector3(0, 0, z)
	parent.add_child(h)
	var frame := mat("hull_dark")
	box(h, Vector3(-0.62, 1.05, 0), Vector3(0.14, 2.1, 0.2), frame)
	box(h, Vector3(0.62, 1.05, 0), Vector3(0.14, 2.1, 0.2), frame)
	box(h, Vector3(0, 2.14, 0), Vector3(1.38, 0.14, 0.2), frame)
	var leaf := box(h, Vector3(1.0 if open else 0.0, 1.0, 0.05 * signf(-z)), Vector3(1.1, 2.0, 0.06), mat("steel"), "Leaf")
	leaf.set_meta("open", open)
	var lamp := sphere(h, Vector3(0.75, 2.3, 0.08 * signf(-z)), 0.05, glow(Color("3fd26b") if open else Color("e5534b"), 3.0))
	lamp.name = "Lamp"
	label(h, Vector3(0, 2.38, 0.12 * signf(-z)), door_id, 28).rotation_degrees = Vector3(0, 0 if z < 0 else 180, 0)
	return h


## Yellow-black hazard strips at the base of the walls (only with gravity: a floor exists).
static func hazard_strips(parent: Node3D, length: float, width: float) -> void:
	for x in [-width / 2 + 0.06, width / 2 - 0.06]:
		box(parent, Vector3(x, 0.03, 0), Vector3(0.1, 0.02, length - 0.4), mat("hazard"))
