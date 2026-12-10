## The station overview (ADR-0013): a 2D cutaway drawn from read models and the
## layout. Rooms are coloured by pressure and outlined by alerts; doors show open or
## closed; equipment chips show their band; every person is a marker at the same
## spot the 3D room would draw them. Click a room to enter it, a person to select
## them (double-click to follow), a door to open or close it.
extends Control

signal room_clicked(place: String, double: bool)
signal person_clicked(id: String, double: bool)
signal door_clicked(id: String)

const Layouts = preload("res://presentation/app/layouts.gd")
const CrewFigure = preload("res://presentation/crew/crew_figure.gd")
const EquipmentSlot = preload("res://presentation/rooms/equipment_slot.gd")
const BG := Color("0b0f14")
const LINE := Color("30363d")
const TEXT := Color("d8dee6")
const DIM := Color("8b949e")

var station: Dictionary = {}
var rooms: Dictionary = {}  # place -> room read model
var layout: Dictionary = {}
var placing: Dictionary = {}  # place -> Layouts.assign result
var selected := {}  # {kind, id}
var markers: Dictionary = {}  # person id -> Vector2 (control coordinates), for picking and tests
var _rects: Dictionary = {}
var _doors: Dictionary = {}


func set_models(st: Dictionary, room_models: Dictionary, lay: Dictionary, place_assign: Dictionary, sel: Dictionary) -> void:
	station = st
	rooms = room_models
	layout = lay
	placing = place_assign
	selected = sel
	_layout_rects()
	queue_redraw()


func _layout_rects() -> void:
	_rects.clear()
	_doors.clear()
	markers.clear()
	if layout.is_empty():
		return
	var src: Array = layout.cutaway.get("size", [1000, 360])
	var k := minf(size.x / float(src[0]), size.y / float(src[1]))
	var off := (size - Vector2(src[0], src[1]) * k) / 2.0
	for pid in layout.places:
		var r: Array = layout.places[pid].cutaway
		_rects[pid] = Rect2(off + Vector2(r[0], r[1]) * k, Vector2(r[2], r[3]) * k)
	for d in station.get("doors", []):
		if _rects.has(d.a) and _rects.has(d.b):
			var ra: Rect2 = _rects[d.a]
			var rb: Rect2 = _rects[d.b]
			var left := ra if ra.position.x < rb.position.x else rb
			var right := rb if ra.position.x < rb.position.x else ra
			var y := (left.get_center().y + right.get_center().y) / 2.0
			_doors[d.id] = Rect2(Vector2(left.end.x, y - 14), Vector2(maxf(right.position.x - left.end.x, 6.0), 28))
	var room_len := float(layout.room.get("length", 8.0))
	var room_w := float(layout.room.get("width", 4.4))
	for pid in placing:
		if not _rects.has(pid):
			continue
		var rect: Rect2 = _rects[pid]
		var inner := rect.grow(-14)
		inner.position.y += 22
		inner.size.y -= 34
		for id in placing[pid]:
			var p: Array = placing[pid][id].pos
			markers[id] = Vector2(inner.position.x + (float(p[1]) / room_len + 0.5) * inner.size.x, inner.position.y + (float(p[0]) / room_w + 0.5) * inner.size.y)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_rects()
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	if station.is_empty():
		return
	var font := get_theme_default_font()
	draw_string(font, Vector2(16, 26), "%s · gravity %.3f g" % [station.profileName, station.gravity / 1000.0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, DIM)
	for did in _doors:
		var d: Dictionary = {}
		for x in station.doors:
			if x.id == did:
				d = x
		var r: Rect2 = _doors[did]
		draw_rect(r, Color("2ea39a") if d.get("open", true) else Color("e5534b"))
		draw_string(font, r.position + Vector2(0, -4), did, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
	for pl in station.places:
		var rect: Rect2 = _rects.get(pl.id, Rect2())
		if rect.size == Vector2.ZERO:
			continue
		var p := clampf(float(pl.pressure) / 1000.0, 0.0, 1.0)
		draw_rect(rect, Color("1c2733").lerp(Color("4a1612"), 1.0 - p))
		var alert := bool(pl.breach) or pl.hazardEvent != null
		var sel: bool = selected.get("kind") == "place" and selected.get("id") == pl.id
		draw_rect(rect, Color("ffd34d") if sel else (Color("e5534b") if alert else LINE), false, 3.0 if (sel or alert) else 1.5)
		var title := "%s · %d" % [pl.name, int(pl.headcount)]
		draw_string(font, rect.position + Vector2(8, 18), title, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 16, 14, TEXT)
		draw_string(font, rect.position + Vector2(8, rect.size.y - 8), "pressure %d%% · air %d%%" % [int(pl.pressure) / 10, int(pl.air) / 100], HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 16, 11, DIM)
		var ex := rect.end.x - 14
		for eid in pl.equipment:
			var e: Dictionary = {}
			for x in station.equipment:
				if x.id == eid:
					e = x
			var c: Color = EquipmentSlot.BAND_COLORS.get(e.get("band", "ok"), Color.GRAY)
			draw_rect(Rect2(Vector2(ex - 10, rect.position.y + 8), Vector2(10, 10)), c)
			ex -= 14
	for id in markers:
		var at: Vector2 = markers[id]
		var role := ""
		var who: String = id
		for pid in rooms:
			for o in rooms[pid].occupants:
				if o.id == id:
					role = o.role
					who = o.name
		var c: Color = CrewFigure.ROLE_COLORS.get(role, Color.GRAY)
		draw_circle(at, 7.5, c)
		draw_arc(at, 7.5, 0, TAU, 16, Color("0b0f14"), 1.5)
		if selected.get("kind") == "person" and selected.get("id") == id:
			draw_arc(at, 11.5, 0, TAU, 20, Color("ffd34d"), 2.5)
		var initials := ""
		for part in who.split(" "):
			if part != "":
				initials += part[0]
		draw_string(font, at + Vector2(-7, 20), initials.substr(0, 2), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, DIM)


## What is under a point: {kind: person|door|place, id} or {}.
func hit(at: Vector2) -> Dictionary:
	for id in markers:
		if at.distance_to(markers[id]) <= 10.0:
			return {"kind": "person", "id": id}
	for did in _doors:
		if _doors[did].has_point(at):
			return {"kind": "door", "id": did}
	for pid in _rects:
		if _rects[pid].has_point(at):
			return {"kind": "place", "id": pid}
	return {}


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var h := hit(event.position)
		match h.get("kind", ""):
			"person": person_clicked.emit(h.id, event.double_click)
			"door": door_clicked.emit(h.id)
			"place": room_clicked.emit(h.id, event.double_click)


func _get_tooltip(at: Vector2) -> String:
	var h := hit(at)
	match h.get("kind", ""):
		"person":
			for pid in rooms:
				for o in rooms[pid].occupants:
					if o.id == h.id:
						return "%s (%s)\n%s" % [o.name, o.role, ("heading to " + str(o.target)) if o.get("travelling", false) else str(o.get("activity", ""))]
		"door":
			return "Door %s: click to open or close" % h.id
		"place":
			return "Click to enter, double-click to enter and look around"
	return ""
