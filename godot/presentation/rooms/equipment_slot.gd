## One piece of equipment in a room, drawn from the read model (never deciding
## anything). Its status lamp, panel darkening and patch plates follow the unit's
## condition and state from the simulation.
extends Node3D

const Parts = preload("res://presentation/rooms/parts.gd")
const BAND_COLORS := {"ok": Color("3fd26b"), "worn": Color("e0b02a"), "degraded": Color("f08a24"), "failed": Color("e5534b")}

var unit_id := ""
var kind := ""
var band := "ok"
var condition := 1000
var state := "ok"
var lamp: MeshInstance3D
var lamp_light: OmniLight3D
var _body_mat: StandardMaterial3D
var _patches: Array = []
var _t := 0.0


func build(id: String, unit_kind: String, unit_name: String) -> void:
	unit_id = id
	kind = unit_kind
	name = "Equipment_" + id
	_body_mat = Parts.mat("steel").duplicate()
	match kind:
		"scrubber":
			for i in 2:
				Parts.cyl(self, Vector3(-0.2 + i * 0.4, 0.75, 0), 0.17, 1.4, _body_mat)
			Parts.box(self, Vector3(0, 1.6, 0), Vector3(0.9, 0.3, 0.5), Parts.mat("hull_dark"))
			Parts.cyl(self, Vector3(0, 1.6, 0.26), 0.12, 0.04, Parts.mat("pipe_dark"), "z")
		"recycler":
			Parts.cyl(self, Vector3(0, 0.7, 0), 0.3, 1.3, Parts.mat("tank"))
			Parts.box(self, Vector3(0, 0.35, 0.05), Vector3(0.9, 0.7, 0.45), _body_mat)
			for i in 3:
				Parts.cyl(self, Vector3(-0.3 + i * 0.3, 1.6, 0), 0.03, 0.6, Parts.glow(Color("8fd3ff"), 0.6))
		"power":
			for i in 3:
				Parts.box(self, Vector3(-0.35 + i * 0.35, 0.8, 0), Vector3(0.3, 1.6, 0.5), Parts.mat("battery"))
			Parts.box(self, Vector3(0, 1.7, 0), Vector3(1.1, 0.12, 0.5), _body_mat)
			for i in 3:
				Parts.cyl(self, Vector3(-0.35 + i * 0.35, 1.85, 0), 0.03, 0.3, Parts.mat("cable_red"))
		_:
			Parts.box(self, Vector3(0, 0.6, 0), Vector3(0.8, 1.2, 0.5), _body_mat)
	Parts.box(self, Vector3(0, 1.15, 0.28), Vector3(0.36, 0.22, 0.02), Parts.mat("screen"))
	var l := Parts.label(self, Vector3(0, 1.38, 0.3), unit_name, 20)
	l.modulate = Color("e8e6dd")
	lamp = Parts.sphere(self, Vector3(0.3, 1.38, 0.28), 0.05, Parts.glow(BAND_COLORS.ok, 3.0))
	lamp_light = OmniLight3D.new()
	lamp_light.position = Vector3(0.3, 1.38, 0.45)
	lamp_light.omni_range = 1.2
	lamp_light.light_energy = 0.4
	lamp_light.light_color = BAND_COLORS.ok
	add_child(lamp_light)
	for i in 3:
		var p := Parts.box(self, Vector3(-0.3 + i * 0.28, 0.45 + 0.25 * (i % 2), 0.3), Vector3(0.18, 0.14, 0.02), Parts.mat("hull_dark"))
		p.visible = false
		_patches.append(p)


## Apply the equipment read model: {condition, state, band, ...}.
func apply(model: Dictionary) -> void:
	condition = int(model.condition)
	state = str(model.state)
	band = str(model.band)
	var c: Color = BAND_COLORS.get(band, BAND_COLORS.ok)
	(lamp.material_override as StandardMaterial3D).albedo_color = c
	(lamp.material_override as StandardMaterial3D).emission = c
	lamp_light.light_color = c
	var wear := 1.0 - clampf(condition / 1000.0, 0.0, 1.0)
	_body_mat.albedo_color = Parts.PALETTE.steel.darkened(wear * 0.55)
	for i in _patches.size():
		_patches[i].visible = wear > 0.25 + 0.2 * i


func _process(delta: float) -> void:
	_t += delta
	if state == "degraded":
		lamp.visible = fmod(_t, 1.0) < 0.6
	elif state == "failed":
		lamp.visible = fmod(_t, 0.4) < 0.2
	else:
		lamp.visible = true
