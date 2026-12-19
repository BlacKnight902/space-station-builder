## One 3D room (ADR-0013): built from the parts kit by the place's layout, then kept
## in step with read models. It shows the simulation; it decides nothing.
extends Node3D

const Parts = preload("res://presentation/rooms/parts.gd")
const EquipmentSlot = preload("res://presentation/rooms/equipment_slot.gd")
const CrewFigure = preload("res://presentation/crew/crew_figure.gd")
const RailCamera = preload("res://presentation/rooms/rail_camera.gd")
const Layouts = preload("res://presentation/app/layouts.gd")

var place_id := ""
var room_type := ""
var length := 8.0
var width := 4.4
var height := 3.0
var gravity := 165
var layout_place: Dictionary = {}
var hatches: Dictionary = {}  # door id -> Node3D
var slots: Dictionary = {}  # equipment id -> EquipmentSlot
var figures: Dictionary = {}  # person id -> CrewFigure
var camera: Camera3D
var lights: Array = []
var light_energy := 1.0
var emergency: OmniLight3D
var _flash := 0.0
var _flash_color := Color.RED


func build(place: String, place_layout: Dictionary, dims: Dictionary, station: Dictionary) -> void:
	place_id = place
	name = "Room_" + place
	layout_place = place_layout
	room_type = str(place_layout.get("room", "generic"))
	length = float(dims.get("length", 8.0))
	width = float(dims.get("width", 4.4))
	height = float(dims.get("height", 3.0))
	gravity = int(station.gravity)
	_shell(station)
	match room_type:
		"farm": _farm()
		"workshop": _workshop()
		"common": _common()
		"habitat": _habitat()
		_: _generic()
	Parts.ceiling_runs(self, length, width, height)
	for e in station.equipment:
		if e.place == place:
			var slot = EquipmentSlot.new()
			add_child(slot)
			slot.build(e.id, e.kind, e.name)
			var at: Array = place_layout.get("equipment", {}).get(e.id, [0.0, -2.5])
			slot.position = Vector3(at[0], 0, at[1])
			slot.rotation.y = -PI / 2 if at[0] > 0.5 else (PI / 2 if at[0] < -0.5 else 0.0)
			slots[e.id] = slot
	_lighting()
	camera = RailCamera.new()
	var rail := []
	for p in place_layout.get("rail", [[0, 1.6, -3.6], [0, 1.6, 3.4]]):
		rail.append(Vector3(p[0], p[1], p[2]))
	camera.setup(rail, gravity)
	add_child(camera)


func _shell(station: Dictionary) -> void:
	var floor_m := Parts.mat("floor") if gravity >= 100 else Parts.mat("hull")
	Parts.box(self, Vector3(0, -0.05, 0), Vector3(width, 0.1, length), floor_m)
	Parts.box(self, Vector3(0, height + 0.05, 0), Vector3(width, 0.1, length), Parts.mat("hull"))
	for x in [-width / 2 - 0.05, width / 2 + 0.05]:
		Parts.box(self, Vector3(x, height / 2, 0), Vector3(0.1, height, length), Parts.mat("hull"))
	if gravity >= 100:
		Parts.hazard_strips(self, length, width)
	var doors := {}
	for d in station.doors:
		doors[d.id] = d
	var ends := {"west": -length / 2, "east": length / 2}
	var used := {}
	for did in place_layout_hatches():
		var side: String = place_layout_hatches()[did]
		used[side] = true
		var z: float = ends[side]
		_end_wall(z, true)
		hatches[did] = Parts.hatch(self, z * 0.985, bool(doors.get(did, {}).get("open", true)), did)
	for side in ends:
		if not used.has(side):
			_end_wall(ends[side], false)


func place_layout_hatches() -> Dictionary:
	return layout_place.get("hatches", {})


func _end_wall(z: float, with_hatch: bool) -> void:
	var m := Parts.mat("hull")
	var t := 0.1
	if with_hatch:
		var side_w := (width - 1.24) / 2
		Parts.box(self, Vector3(-width / 2 + side_w / 2, height / 2, z), Vector3(side_w, height, t), m)
		Parts.box(self, Vector3(width / 2 - side_w / 2, height / 2, z), Vector3(side_w, height, t), m)
		Parts.box(self, Vector3(0, (height + 2.2) / 2, z), Vector3(1.24, height - 2.2, t), m)
		# the corridor glimpsed through an open hatch
		Parts.box(self, Vector3(0, 1.1, z + signf(z) * 0.9), Vector3(1.6, 2.4, 0.05), Parts.mat("hull_dark"))
	else:
		Parts.box(self, Vector3(0, height / 2, z), Vector3(width, height, t), m)
		var window := Parts.cyl(self, Vector3(0, 1.6, z - signf(z) * 0.06), 0.42, 0.04, Parts.mat("hull_dark"), "z")
		window.name = "Porthole"
		Parts.cyl(self, Vector3(0, 1.6, z - signf(z) * 0.08), 0.36, 0.02, Parts.glow(Parts.PALETTE.moon_sky, 0.2), "z")
		Parts.sphere(self, Vector3(0.12, 1.7, z - signf(z) * 0.05), 0.12, Parts.glow(Parts.PALETTE.earth, 1.4))


func _farm() -> void:
	for side in [-1, 1]:
		for i in 4:
			var z := -2.8 + i * 1.75
			var x: float = side * (width / 2 - 0.45)
			Parts.box(self, Vector3(x, 1.1, z), Vector3(0.7, 2.2, 1.4), Parts.mat("rack"))
			for shelf in 3:
				var y := 0.45 + shelf * 0.62
				Parts.box(self, Vector3(x, y, z), Vector3(0.66, 0.06, 1.36), Parts.mat("tray"))
				for k in 4:
					var plant := Parts.sphere(self, Vector3(x + side * -0.05, y + 0.14, z - 0.5 + k * 0.33), 0.13, Parts.mat("plant" if (i + k + shelf) % 3 else "plant_dark"))
					plant.scale = Vector3(1, 0.8, 1)
				Parts.box(self, Vector3(x, y + 0.5, z), Vector3(0.5, 0.03, 1.3), Parts.glow(Color("ff3ad2"), 2.4))
	Parts.label(self, Vector3(-width / 2 + 0.85, 2.35, -2.8), "TRAY A1–A4", 22).rotation_degrees = Vector3(0, 90, 0)


func _workshop() -> void:
	Parts.box(self, Vector3(-width / 2 + 0.45, 0.45, -0.5), Vector3(0.8, 0.9, 3.0), Parts.mat("steel"))
	Parts.box(self, Vector3(-width / 2 + 0.45, 0.92, -0.5), Vector3(0.84, 0.05, 3.04), Parts.mat("wood"))
	Parts.box(self, Vector3(-width / 2 + 0.06, 1.6, -0.5), Vector3(0.04, 1.0, 3.0), Parts.mat("wood"))
	for i in 8:
		Parts.box(self, Vector3(-width / 2 + 0.1, 1.3 + (i % 3) * 0.25, -1.8 + i * 0.38), Vector3(0.04, 0.18, 0.06), Parts.mat(["cable_red", "steel", "cable_blue"][i % 3]))
	Parts.box(self, Vector3(width / 2 - 0.4, 0.6, 1.2), Vector3(0.7, 1.2, 2.2), Parts.mat("rack"))
	for i in 6:
		Parts.box(self, Vector3(width / 2 - 0.4, 0.25 + (i % 3) * 0.38, 0.5 + (i / 3) * 1.2), Vector3(0.66, 0.3, 1.0), Parts.mat(["fabric_warm", "steel", "tray"][i % 3]))
	Parts.box(self, Vector3(width / 2 - 0.45, 0.5, -2.2), Vector3(0.7, 1.0, 0.7), Parts.mat("hull_dark"))
	Parts.box(self, Vector3(width / 2 - 0.45, 1.05, -2.2), Vector3(0.5, 0.1, 0.5), Parts.glow(Color("ffb347"), 0.8))
	Parts.label(self, Vector3(width / 2 - 0.08, 1.9, 1.2), "SPARES", 28).rotation_degrees = Vector3(0, -90, 0)


func _common() -> void:
	Parts.box(self, Vector3(0, 0.74, -0.4), Vector3(1.1, 0.06, 3.4), Parts.mat("wood"))
	Parts.box(self, Vector3(0, 0.37, -0.4), Vector3(0.2, 0.74, 3.0), Parts.mat("steel"))
	for z in [-1.4, -0.4, 0.6]:
		for x in [-0.9, 0.9]:
			Parts.box(self, Vector3(x, 0.24, z), Vector3(0.4, 0.48, 0.4), Parts.mat("fabric"))
	Parts.box(self, Vector3(width / 2 - 0.35, 0.5, -2.7), Vector3(0.6, 1.0, 1.6), Parts.mat("steel"))
	Parts.box(self, Vector3(width / 2 - 0.35, 1.02, -2.7), Vector3(0.62, 0.04, 1.62), Parts.mat("white"))
	Parts.box(self, Vector3(-width / 2 + 0.06, 1.5, 2.3), Vector3(0.04, 0.9, 1.6), Parts.glow(Parts.PALETTE.earth.darkened(0.3), 0.6))
	for i in 5:
		Parts.box(self, Vector3(-width / 2 + 0.07, 1.4 + (i % 2) * 0.3, -1.6 + i * 0.4), Vector3(0.02, 0.2, 0.26), Parts.mat("label"))
	Parts.box(self, Vector3(1.2, 0.2, 2.4), Vector3(1.0, 0.4, 0.8), Parts.mat("fabric_warm"))


func _habitat() -> void:
	var bunks: Array = layout_place.get("bunks", [])
	if bunks.is_empty():
		for side in [-1, 1]:
			for i in 4:
				var z := -0.6 + i * 1.0
				var x: float = side * (width / 2 - 0.45)
				for level in 2:
					Parts.box(self, Vector3(x, 0.25 + level * 1.05, z), Vector3(0.85, 0.12, 0.9), Parts.mat("steel"))
					Parts.box(self, Vector3(x, 0.36 + level * 1.05, z), Vector3(0.8, 0.1, 0.85), Parts.mat("fabric"))
				Parts.box(self, Vector3(x - side * 0.44, 1.2, z), Vector3(0.02, 2.0, 0.85), Parts.mat("fabric_warm"))
	else:
		for bunk in bunks:
			_bunk(bunk)
	Parts.box(self, Vector3(1.2, 0.5, 3.4), Vector3(0.9, 0.1, 1.8), Parts.mat("white"))
	Parts.box(self, Vector3(1.2, 0.25, 3.4), Vector3(0.6, 0.5, 1.4), Parts.mat("steel"))
	Parts.box(self, Vector3(-1.4, 0.9, 3.6), Vector3(0.9, 1.8, 0.5), Parts.mat("white"))
	Parts.label(self, Vector3(-1.4, 1.95, 3.34), "MEDBAY", 30)


func _bunk(data: Dictionary) -> void:
	var at: Array = data.get("pos", [0.0, 0.0])
	var level := int(data.get("level", 0))
	var base_y := 0.28 + level * 1.05
	var unit := Node3D.new()
	unit.name = "Berth_" + str(data.get("id", "unlabelled"))
	unit.position = Vector3(float(at[0]), 0, float(at[1]))
	unit.rotation.y = float(data.get("yaw", 0.0))
	add_child(unit)
	if level == 0:
		for side in [-1, 1]:
			for end in [-1, 1]:
				Parts.box(unit, Vector3(side * 0.4, 1.15, end * 0.88), Vector3(0.07, 2.2, 0.07), Parts.mat("steel"), "SupportPost")
	Parts.box(unit, Vector3(0, base_y, 0), Vector3(0.86, 0.16, 1.92), Parts.mat("steel"), "Frame")
	Parts.box(unit, Vector3(0, base_y + 0.16, 0), Vector3(0.8, 0.18, 1.84), Parts.mat("fabric"), "Mattress")
	Parts.box(unit, Vector3(0, base_y + 0.28, 0.66), Vector3(0.44, 0.08, 0.34), Parts.mat("fabric_warm"), "Pillow")
	for side in [-1, 1]:
		Parts.box(unit, Vector3(side * 0.4, base_y + 0.4, 0), Vector3(0.055, 0.34, 1.84), Parts.mat("steel"), "SafetyRail")
	Parts.box(unit, Vector3(0, base_y + 0.4, 0.92), Vector3(0.82, 0.34, 0.07), Parts.mat("steel"), "HeadGuard")
	Parts.label(unit, Vector3(0, base_y + 0.62, -0.78), str(data.get("id", "BERTH")), 16)


func _generic() -> void:
	for i in 3:
		Parts.box(self, Vector3(-1.4 + i * 1.4, 0.3, 2.6), Vector3(0.6, 0.6, 0.6), Parts.mat("fabric_warm" if i % 2 else "steel"))


func _lighting() -> void:
	for i in 3:
		var l := OmniLight3D.new()
		l.position = Vector3(0, height - 0.35, -length / 3 + i * length / 3)
		l.omni_range = 4.5
		l.light_energy = 1.1
		l.light_color = Color("fff1dc") if room_type != "farm" else (Color("ff6ae0") if i != 1 else Color("fff1dc"))
		add_child(l)
		lights.append(l)
		Parts.box(self, Vector3(0, height - 0.02, l.position.z), Vector3(0.9, 0.03, 0.25), Parts.glow(l.light_color, 1.6))
	emergency = OmniLight3D.new()
	emergency.position = Vector3(0, height - 0.3, 0)
	emergency.light_color = Color("ff2a1a")
	emergency.omni_range = 6.0
	emergency.light_energy = 0.0
	add_child(emergency)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Parts.PALETTE.moon_sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("aab3c0")
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	env.set("environment", e)  # Godot WorldEnvironment property, not simulation state
	add_child(env)


## Bring the room in step with the simulation.
## room: read model room(place); station: read model station(); placing: Layouts.assign().
## names: {id: name}; arrivals: {id: place they came from} for people just arrived.
func sync(room: Dictionary, station: Dictionary, placing: Dictionary, arrivals: Dictionary) -> void:
	var doors := {}
	for d in station.doors:
		doors[d.id] = d
	for did in hatches:
		var open := bool(doors.get(did, {}).get("open", true))
		var leaf: MeshInstance3D = hatches[did].get_node("Leaf")
		leaf.position.x = 1.0 if open else 0.0
		leaf.set_meta("open", open)
		var lamp: MeshInstance3D = hatches[did].get_node("Lamp")
		var c := Color("3fd26b") if open else Color("e5534b")
		(lamp.material_override as StandardMaterial3D).albedo_color = c
		(lamp.material_override as StandardMaterial3D).emission = c
	var worst := 1000
	for e in station.equipment:
		if slots.has(e.id):
			slots[e.id].apply(e)
			worst = mini(worst, int(e.condition))
	var power_state := "ok"
	for e in station.equipment:
		if e.kind == "power":
			power_state = e.state
	light_energy = {"ok": 1.1, "degraded": 0.75, "failed": 0.35}.get(power_state, 1.1)
	for l in lights:
		l.light_energy = light_energy
	emergency.light_energy = 1.6 if (worst < 150 or bool(room.get("breach", false))) else 0.0
	var present := {}
	var routes := Layouts.routes_from(station, place_id)
	for o in room.occupants:
		present[o.id] = true
		var f = figures.get(o.id)
		var p: Dictionary = placing[o.id]
		var fresh := f == null
		if fresh:
			f = CrewFigure.new()
			add_child(f)
			f.build(o.id, o.name, o.role)
			f.gravity = gravity
			figures[o.id] = f
		f.show_state(Vector2(p.pos[0], p.pos[1]), p.clip, int(o.health), 0.0, float(p.get("bed_y", 0.69)), float(p.get("bed_yaw", 0.0)))
		if fresh:
			var from = arrivals.get(o.id)
			var door = routes.get(from) if from != null else null
			var side: String = layout_place.get("hatches", {}).get(door, "") if door != null else ""
			if side != "":
				f.position = Vector3(0, 0, (length / 2 - 0.4) * (1.0 if side == "east" else -1.0))
			else:
				f.snap()
	for id in figures.keys():
		if not present.has(id):
			figures[id].queue_free()
			figures.erase(id)


## A brief coloured pulse of the room lamps for an event here.
func flash(color_name: String) -> void:
	_flash = 1.2
	_flash_color = Color("ff2a1a") if color_name == "red" else Color("ffb020")


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		var on := fmod(_flash, 0.4) > 0.2
		for l in lights:
			l.light_color = _flash_color if on else Color("fff1dc")
		if _flash <= 0.0:
			for i in lights.size():
				lights[i].light_color = Color("fff1dc") if room_type != "farm" else (Color("ff6ae0") if i != 1 else Color("fff1dc"))


## Screen-space pick: the person or equipment nearest the ray, if any.
func pick(ray_from: Vector3, ray_dir: Vector3) -> Dictionary:
	var best := {}
	var best_d := 0.6
	for id in figures:
		var p: Vector3 = to_global(figures[id].position + Vector3(0, 1.0, 0))
		var d := _ray_dist(ray_from, ray_dir, p)
		if d < best_d:
			best_d = d
			best = {"kind": "person", "id": id}
	for id in slots:
		var p: Vector3 = to_global(slots[id].position + Vector3(0, 0.9, 0))
		var d := _ray_dist(ray_from, ray_dir, p) - 0.25
		if d < best_d:
			best_d = d
			best = {"kind": "equipment", "id": id}
	return best


static func _ray_dist(o: Vector3, dir: Vector3, p: Vector3) -> float:
	var t := maxf(0.0, (p - o).dot(dir))
	return (o + dir * t).distance_to(p)
