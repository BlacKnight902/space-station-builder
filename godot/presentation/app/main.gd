## The game (0.4.0): a 2D station overview and 3D room interiors over one Session.
## Mission Control (overview, alerts, orders, causes) and Crew Operations (rooms,
## following a person) are two ways of looking at the same world with one shared
## selection; neither has rules of its own. Everything shown comes from read models
## or committed events; every action is a command through the session.
##   godot --path godot                    the lunar station (0.4.0 slice)
##   godot --path godot -- --orbital       the orbital station
##   godot --path godot -- --breach        the breach slice
##   godot --path godot -- --tick=600      start later in the day
extends Node

const Session = preload("res://sim/world/session.gd")
const Foundation = preload("res://sim/foundation/foundation.gd")
const SimClock = preload("res://presentation/app/sim_clock.gd")
const SaveStore = preload("res://presentation/app/save_store.gd")
const Version = preload("res://presentation/app/version.gd")
const Layouts = preload("res://presentation/app/layouts.gd")
const PlaceRef = preload("res://presentation/app/place_ref.gd")
const Hud = preload("res://presentation/app/hud.gd")
const EventCues = preload("res://presentation/cues/event_cues.gd")
const Audio = preload("res://presentation/cues/audio.gd")
const Overview = preload("res://presentation/cutaway/overview.gd")
const RoomView = preload("res://presentation/rooms/room_view.gd")

const SAVE_PATH := "user://station_slot1.json"
const SCENARIOS := {"lunar": ["lunar", "res://data/founding_lunar_station.json"], "orbital": ["station", "res://data/founding_station.json"], "breach": ["slice-1", ""], "month": ["month", "res://data/founding_ordinary_month.json"]}

var session: RefCounted
var clock: Node
var cues: Node
var audio: Node
var hud: Control
var overview: Control
var interior: Node3D
var layout: Dictionary = {}
var station: Dictionary = {}
var rooms: Dictionary = {}
var placing: Dictionary = {}
var room_views: Dictionary = {}  # place -> RoomView, built on first visit and kept
var current_place := ""  # "" = the overview
var selection := {}  # {kind: person|equipment|place, id}
var following := false
var arrivals: Dictionary = {}  # person -> place they last came from (from person.moved events)
var last_transition_ms := 0.0
var names: Dictionary = {}
var place_names: Dictionary = {}
var _dragging := false
var _profile := ""


func _ready() -> void:
	var which := "lunar"
	var start_tick := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and SCENARIOS.has(a.substr(2)):
			which = a.substr(2)
		if a.begins_with("--tick="):
			start_tick = int(a.substr(7))
	clock = SimClock.new()
	clock.name = "SimClock"
	add_child(clock)
	cues = EventCues.new()
	cues.name = "EventCues"
	add_child(cues)
	audio = Audio.new()
	audio.name = "Audio"
	add_child(audio)
	audio.setup()
	interior = Node3D.new()
	interior.name = "Interior"
	add_child(interior)
	var layer := CanvasLayer.new()
	add_child(layer)
	overview = Overview.new()
	overview.name = "Overview"
	overview.set_anchors_preset(Control.PRESET_FULL_RECT)
	overview.offset_top = 44
	overview.offset_right = -360
	layer.add_child(overview)
	hud = Hud.new()
	hud.name = "HUD"
	layer.add_child(hud)
	hud.setup()
	clock.advanced.connect(func(_n): _on_time())
	cues.cue.connect(_on_cue)
	hud.action.connect(_on_action)
	overview.room_clicked.connect(func(p, _d): open_room(p))
	overview.person_clicked.connect(_on_person_clicked)
	overview.door_clicked.connect(func(id): toggle_door(id))
	var sc: Array = SCENARIOS[which]
	start(Session.create(sc[0], sc[1]))
	if start_tick > 0:
		session.run_to(start_tick)
		cues.reset()
		refresh()


## Adopt a session (new game or loaded game).
func start(s: RefCounted) -> void:
	session = s
	clock.session = s
	clock.paused = true
	cues.session = s
	cues.reset()
	arrivals.clear()
	following = false
	selection = {}
	refresh()


# ---------------------------------------------------------------- time and refresh

func _on_time() -> void:
	for e in cues.poll():
		if e.type == "person.moved":
			arrivals[e.subjects[0]] = e.truth.get("from")
	refresh()


## Rebuild every view from fresh read models.
func refresh() -> void:
	station = session.station()
	if station.profile != _profile:
		_profile = station.profile
		layout = Layouts.for_station(station)
		for p in room_views:
			room_views[p].queue_free()
		room_views.clear()
		if current_place != "":
			current_place = ""
			_show_overview()
	rooms.clear()
	placing.clear()
	place_names.clear()
	for pl in station.places:
		rooms[pl.id] = session.room(pl.id)
		place_names[pl.id] = pl.name
		placing[pl.id] = Layouts.assign(rooms[pl.id], layout.places[pl.id], Layouts.routes_from(station, pl.id))
		for o in rooms[pl.id].occupants:
			names[o.id] = o.name
	if following and selection.get("kind") == "person":
		var where := where_is(selection.id)
		if where != "" and where != current_place:
			open_room(where)
	overview.set_models(station, rooms, layout, placing, selection)
	if current_place != "" and room_views.has(current_place):
		var rv = room_views[current_place]
		rv.sync(rooms[current_place], station, placing[current_place], arrivals)
		for id in rv.figures:
			rv.figures[id].set_selected(selection.get("kind") == "person" and selection.get("id") == id)
			if following and selection.get("id") == id:
				rv.camera.focus(rv.figures[id].target + Vector3(0, 1.1, 0))
	_update_hud()
	_update_audio()


func where_is(person: String) -> String:
	for pid in rooms:
		for o in rooms[pid].occupants:
			if o.id == person:
				return pid
	return ""


func _update_hud() -> void:
	var t: int = session.tick()
	var clock_text := "Day %d · %02d:%02d · %s" % [t / Foundation.DAY + 1, (t % Foundation.DAY) / 60, t % 60, ("in " + str(place_names.get(current_place, current_place))) if current_place != "" else "station overview"]
	hud.show_clock(clock_text, clock.paused, clock.speed_index, current_place != "", following)
	var m: Dictionary = session.mission()
	var alive := 0
	for p in m.people:
		if p.status != "dead":
			alive += 1
	var parts := ["Crew %d" % alive]
	if m.has("morale"):
		parts.append("morale %d%%" % (int(m.morale) / 10))
	var st: Dictionary = station.stocks
	if not st.is_empty():
		parts.append("food %d · water %d · spares %d" % [st.food, st.water, st.spares])
		if st.has("maintenance_kits"):
			parts.append("maintenance kits %d" % int(st.maintenance_kits))
	hud.stats_label.text = " · ".join(parts)
	var rows := []
	for a in station.alerts:
		var text := ""
		match a.kind:
			"breach": text = "Hull breach in %s" % place_names.get(a.place, a.place)
			"air": text = "Air quality low in %s" % place_names.get(a.place, a.place)
			"equipment": text = "%s %s" % [str(a.unit).capitalize(), a.state]
			"stock": text = "%s stock low" % str(a.stock).capitalize()
		rows.append({"text": text, "severe": a.kind == "breach" or a.get("state", "") == "failed", "link": "event:" + str(a.event) if a.event != null else ""})
	hud.show_alerts(rows)
	var orders := []
	for d in station.doors:
		orders.append({"label": ("Close " if d.open else "Open ") + d.id, "action": "door", "arg": d.id})
	var work: Dictionary = session.work()
	var tasks_by_id := {}
	for task in work.get("tasks", []):
		tasks_by_id[String(task.id)] = task
	for offer in work.get("offers", []):
		var task: Dictionary = tasks_by_id.get(String(offer.task_id), {})
		if task.is_empty():
			continue
		var worker: Dictionary = session.person(String(offer.worker_id))
		var equipment: Dictionary = session.equipment(String(task.equipment_id))
		var worker_name := String(worker.get("name", offer.worker_id))
		var equipment_name := String(equipment.get("name", task.equipment_id))
		orders.append({"label": "Assign %s → %s" % [worker_name, equipment_name], "action": "work-assign", "arg": String(offer.id)})
	if m.has("morale"):
		orders.append({"label": "Engineers: 3 double shifts", "action": "order", "arg": ["overtime", {"role": "engineer", "days": 3}]})
		orders.append({"label": "Ration to 2 meals", "action": "order", "arg": ["ration", {"meals": 2}]})
		orders.append({"label": "Lift rationing", "action": "order", "arg": ["ration", {"meals": 3}]})
	hud.set_orders(orders)
	hud.inspector.text = inspector_text()


func _update_audio() -> void:
	audio.night = (session.tick() % Foundation.DAY) < 390 or (session.tick() % Foundation.DAY) >= 1350
	if current_place == "":
		audio.set_room("")
		return
	var worst := 1000
	for e in station.equipment:
		if e.place == current_place:
			worst = mini(worst, int(e.condition))
	audio.wear = 1.0 - worst / 1000.0
	if audio.room_type != room_views[current_place].room_type:
		audio.set_room(room_views[current_place].room_type)


func _on_cue(kind: String, value: String, e: Dictionary) -> void:
	match kind:
		"notice":
			hud.notice("D%d %02d:%02d  %s" % [e.tick / Foundation.DAY + 1, (e.tick % Foundation.DAY) / 60, e.tick % 60, EventCues.describe(e, names, place_names)], value)
		"sound":
			if current_place == "" or e.place == null or PlaceRef.same(e.place, current_place) or value in ["alarm", "toll"]:
				audio.play(value)
		"flash":
			if e.place != null and room_views.has(PlaceRef.key(e.place)):
				room_views[PlaceRef.key(e.place)].flash(value)


# ---------------------------------------------------------------- views

## Enter a room's 3D interior. Builds it on the first visit; later visits reuse it.
func open_room(place: String) -> void:
	if not layout.places.has(place):
		return
	var t0 := Time.get_ticks_usec()
	if not room_views.has(place):
		var rv = RoomView.new()
		interior.add_child(rv)
		rv.build(place, layout.places[place], layout.room, station)
		room_views[place] = rv
	for p in room_views:
		var on: bool = p == place
		room_views[p].visible = on
		room_views[p].process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	var rv = room_views[place]
	var first_figures: bool = current_place != place
	current_place = place
	rv.camera.make_current()
	overview.visible = false
	rv.sync(rooms[place], station, placing[place], {} if first_figures else arrivals)
	if first_figures:
		for id in rv.figures:
			rv.figures[id].snap()
	last_transition_ms = (Time.get_ticks_usec() - t0) / 1000.0
	refresh()


func close_room() -> void:
	current_place = ""
	following = false
	_show_overview()
	refresh()


func _show_overview() -> void:
	for p in room_views:
		room_views[p].visible = false
		room_views[p].process_mode = Node.PROCESS_MODE_DISABLED
	overview.visible = true


func select(kind: String, id: String) -> void:
	selection = {"kind": kind, "id": id}
	if kind != "person":
		following = false
	refresh()
	if current_place != "" and kind == "person" and room_views[current_place].figures.has(id):
		room_views[current_place].camera.focus(room_views[current_place].figures[id].target + Vector3(0, 1.1, 0))
	elif current_place != "" and kind == "equipment" and room_views[current_place].slots.has(id):
		room_views[current_place].camera.focus(room_views[current_place].slots[id].position + Vector3(0, 1.0, 0))


func _on_person_clicked(id: String, double: bool) -> void:
	select("person", id)
	if double:
		set_following(true)


func set_following(on: bool) -> void:
	following = on and selection.get("kind") == "person"
	refresh()


# ---------------------------------------------------------------- actions

func issue(type: String, args: Dictionary) -> void:
	session.issue(type, args)
	hud.status_label.text = "Order queued for %02d:%02d." % [((session.tick() + 1) % Foundation.DAY) / 60, (session.tick() + 1) % 60]
	if clock.paused:
		refresh()


func toggle_door(id: String) -> void:
	for d in station.doors:
		if d.id == id:
			issue("door", {"door": id, "open": not d.open})


func _on_action(name: String, arg: Variant) -> void:
	match name:
		"pause":
			clock.paused = not clock.paused
			refresh()
		"speed":
			clock.set_speed(int(arg))
			clock.paused = false
			refresh()
		"step":
			clock.advance(int(arg))
		"overview":
			close_room()
		"follow":
			set_following(not following)
		"order":
			issue(arg[0], arg[1])
		"door":
			toggle_door(str(arg))
		"work-assign":
			issue("work-assign", {"offer_id": str(arg)})
		"save":
			save_game(SAVE_PATH)
		"load":
			load_game(SAVE_PATH)
		"link":
			_follow_link(str(arg))


func _follow_link(link: String) -> void:
	if link.begins_with("event:"):
		selection = {"kind": "event", "id": link.substr(6)}
		refresh()
	elif link.begins_with("person:"):
		select("person", link.substr(7))
	elif link.begins_with("equipment:"):
		select("equipment", link.substr(10))
	elif link.begins_with("place:"):
		open_room(link.substr(6))


func save_game(path: String) -> Dictionary:
	var r := SaveStore.write(path, session.save_text(Version.GAME))
	hud.status_label.text = ("Saved at day %d %02d:%02d." % [session.tick() / Foundation.DAY + 1, (session.tick() % Foundation.DAY) / 60, session.tick() % 60]) if r.ok else r.error
	return r


func load_game(path: String) -> Dictionary:
	if not SaveStore.exists(path):
		hud.status_label.text = "No save yet."
		return {"ok": false, "error": "No save yet."}
	var r := SaveStore.load_session(path)
	if not r.ok:
		hud.status_label.text = r.error
		return r
	var keep := current_place
	start(r.session)
	if keep != "" and layout.places.has(keep):
		open_room(keep)
	hud.status_label.text = r.note if r.note != "" else "Loaded day %d %02d:%02d." % [session.tick() / Foundation.DAY + 1, (session.tick() % Foundation.DAY) / 60, session.tick() % 60]
	return r


# ---------------------------------------------------------------- inspector

func inspector_text() -> String:
	match selection.get("kind", ""):
		"person": return _person_text(selection.id)
		"equipment": return _equipment_text(selection.id)
		"place": return _place_text(selection.id)
		"event": return _event_text(selection.id)
	return "[color=#8b949e]Select a person, a piece of equipment or a room. Click an alert to see its causes.[/color]"


func _person_text(id: String) -> String:
	var p: Dictionary = session.person(id)
	if p.is_empty():
		return "Nobody with id %s." % id
	var lines := ["[b]%s[/b] · %s · %s · health %d" % [p.name, p.role, p.status, p.health]]
	lines.append("In [url=place:%s]%s[/url]" % [p.location, place_names.get(p.location, p.location)])
	if p.has("needs"):
		lines.append("%s · mood %d%%" % [str(p.activity).capitalize(), int(p.mood) / 10])
		lines.append("[i]%s[/i]" % p.reason)
		for k in ["rest", "food", "safety", "belonging", "purpose", "privacy", "fitness"]:
			var v := int(p.needs[k])
			var c := "#e5534b" if v < 150 else ("#e0b02a" if v < 350 else "#2ea39a")
			lines.append("[color=%s]%-9s %s %d%%[/color]" % [c, k, "▮".repeat(v / 100) + "▯".repeat(10 - v / 100), v / 10])
	lines.append("[b]What they know[/b] (latest)")
	var mems: Array = p.memories
	for mm in mems.slice(maxi(0, mems.size() - 5)):
		lines.append("· [url=event:%s]%s[/url] %s, learned +%d min, %d%% sure" % [mm.event, mm.type, place_names.get(mm.place, "") if mm.place != null else "", mm.learned - mm.happened, mm.confidence])
	if mems.is_empty():
		lines.append("· nothing notable yet")
	var rel: Array = p.relationships.duplicate()
	rel.sort_custom(func(a, b): return absi(a.value) > absi(b.value))
	if not rel.is_empty():
		lines.append("[b]Closest[/b] " + ", ".join(rel.slice(0, 3).map(func(r): return "[url=person:%s]%s[/url] %+d" % [r.id, r.name, r.value])))
	return "\n".join(lines)


func _equipment_text(id: String) -> String:
	var e: Dictionary = session.equipment(id)
	if e.is_empty():
		return "No equipment %s." % id
	var lines := ["[b]%s[/b] · in [url=place:%s]%s[/url]" % [e.name, e.place, place_names.get(e.place, e.place)]]
	lines.append("Condition %d%% · %s" % [int(e.condition) / 10, str(e.state)])
	if e.event != null:
		lines.append("[b]Why[/b] [url=event:%s]%s[/url]" % [e.event, e.event])
		lines.append(_chain(str(e.event)))
	else:
		lines.append("Running normally.")
	var work: Dictionary = session.work()
	for task in work.get("tasks", []):
		if String(task.get("equipment_id", "")) != id:
			continue
		lines.append("[b]Maintenance task[/b] · %s · target %d%%" % [String(task.get("state", "unknown")).capitalize(), int(task.get("target_condition", 0)) / 10])
		if not String(task.get("block_reason", "")).is_empty():
			lines.append("Blocked: %s" % String(task.block_reason).replace("missing-tool:", "Missing tool: "))
	return "\n".join(lines)


func _place_text(id: String) -> String:
	var r: Dictionary = rooms.get(id, {})
	if r.is_empty():
		return "No place %s." % id
	var lines := ["[b]%s[/b] · pressure %d%% · air %d%%" % [r.name, int(r.pressure) / 10, int(r.air) / 100]]
	for o in r.occupants:
		lines.append("· [url=person:%s]%s[/url] %s" % [o.id, o.name, ("→ " + str(place_names.get(o.target, o.target))) if o.get("travelling", false) else str(o.get("activity", ""))])
	return "\n".join(lines)


func _event_text(id: String) -> String:
	return "[b]Because[/b]\n" + _chain(id)


func _chain(id: String) -> String:
	var lines := []
	for c in session.because(id):
		lines.append("· day %d %02d:%02d  %s %s" % [c.tick / Foundation.DAY + 1, (c.tick % Foundation.DAY) / 60, c.tick % 60, c.type, place_names.get(c.place, "") if c.place != null else ""])
	return "\n".join(lines) if not lines.is_empty() else "· (no recorded cause)"


# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				if current_place != "":
					close_room()
			KEY_SPACE:
				_on_action("pause", null)
			KEY_1, KEY_2, KEY_3, KEY_4:
				_on_action("speed", event.keycode - KEY_1)
			KEY_F:
				_on_action("follow", null)
	if current_place == "":
		return
	var cam = room_views[current_place].camera
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_UP, KEY_W: cam.dolly(0.8)
			KEY_DOWN, KEY_S: cam.dolly(-0.8)
			KEY_LEFT, KEY_A: cam.look(0.08, 0.0)
			KEY_RIGHT, KEY_D: cam.look(-0.08, 0.0)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: cam.dolly(0.6)
			MOUSE_BUTTON_WHEEL_DOWN: cam.dolly(-0.6)
			MOUSE_BUTTON_RIGHT: _dragging = true
			MOUSE_BUTTON_LEFT:
				var hit: Dictionary = room_views[current_place].pick(cam.project_ray_origin(event.position), cam.project_ray_normal(event.position))
				if not hit.is_empty():
					select(hit.kind, hit.id)
					if event.double_click and hit.kind == "person":
						set_following(true)
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_dragging = false
	elif event is InputEventMouseMotion and _dragging:
		cam.look(-event.relative.x * 0.004, -event.relative.y * 0.004)
