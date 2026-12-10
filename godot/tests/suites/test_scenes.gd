## The 0.4.0 app, headless (dummy renderer): the overview, 3D rooms, crew figures,
## equipment, transitions, follow mode, cues, inspector, saves and orders, checked
## against the read models (AC7, AC9–AC12). Visual quality is judged by eye; this
## suite proves the pictures show the simulation and cannot change it.
extends RefCounted

const H = preload("res://tests/harness.gd")
const Session = preload("res://sim/world/session.gd")
const EquipmentSlot = preload("res://presentation/rooms/equipment_slot.gd")
const EventCues = preload("res://presentation/cues/event_cues.gd")

const LUNAR := "res://data/founding_lunar_station.json"
const SAVE := "user://test_saves/scene_slot.json"

var fast := false
var completed := false
var tree: SceneTree


func _app():
	var m = load("res://presentation/app/main.tscn").instantiate()
	tree.root.add_child(m)
	if not m.is_node_ready():
		m._ready()
	return m


func _ids(a: Array) -> Array:
	var out := []
	for o in a:
		out.append(o.id)
	out.sort()
	return out


func run(t) -> void:
	var m = _app()
	t.begin("the app starts on the station overview")
	t.eq(m.session.tick(), 0, "a new lunar station at tick 0")
	t.eq(m.station.profile, "lunar-habitat", "the 0.4.0 slice is the lunar habitat")
	t.check(m.overview.visible and m.current_place == "", "the overview is showing")
	t.check(m.clock.paused, "time starts paused")
	t.eq(m.overview.markers.size(), 8, "eight crew markers on the cutaway")
	t.eq(m.layout.fallbacks, [], "every room has a layout")

	t.begin("figures match the simulation (AC9)")
	var samples := 4 if fast else 10
	var max_ms := 0.0
	var ok_rooms := 0
	var checks := 0
	for i in samples:
		m.clock.advance(97 + 61 * i)
		for pl in m.station.places:
			m.open_room(pl.id)
			max_ms = maxf(max_ms, m.last_transition_ms)
			var rv = m.room_views[pl.id]
			var want := _ids(m.session.room(pl.id).occupants)
			var have: Array = rv.figures.keys()
			have.sort()
			checks += 1
			if want == have:
				ok_rooms += 1
			else:
				t.check(false, "tick %d %s: figures %s vs occupants %s" % [m.session.tick(), pl.id, str(have), str(want)])
			for id in rv.figures:
				var p: Dictionary = m.placing[pl.id][id]
				var f = rv.figures[id]
				if f.clip != p.clip or not is_equal_approx(f.target.x, float(p.pos[0])) or not is_equal_approx(f.target.z, float(p.pos[1])):
					t.check(false, "%s drawn where and as the layout says" % id, "%s %s vs %s" % [f.clip, str(f.target), str(p)])
	t.eq(ok_rooms, checks, "in every room at %d sampled ticks, the figures are exactly the people the simulation puts there" % samples)
	t.check(max_ms < 300.0, "room transitions take under 300 ms headless (slowest %.1f ms)" % max_ms, str(max_ms))

	t.begin("equipment matches the simulation (AC10)")
	m.open_room("L4")
	var rv4 = m.room_views["L4"]
	t.eq(rv4.slots.keys().size(), 2, "the habitat shows the scrubber and the recycler")
	for e in m.station.equipment:
		if rv4.slots.has(e.id):
			var slot = rv4.slots[e.id]
			t.eq(slot.band, e.band, "%s band" % e.id)
			t.eq(slot.condition, int(e.condition), "%s condition" % e.id)
			t.eq((slot.lamp.material_override as StandardMaterial3D).albedo_color, EquipmentSlot.BAND_COLORS[e.band], "%s lamp colour shows its band" % e.id)
	var fake := {"id": "x", "condition": 120, "state": "degraded", "band": "degraded"}
	rv4.slots["scrubber"].apply(fake)
	t.eq((rv4.slots["scrubber"].lamp.material_override as StandardMaterial3D).albedo_color, EquipmentSlot.BAND_COLORS.degraded, "a degraded unit shows amber")
	t.check(rv4.slots["scrubber"]._patches[2].visible, "and heavy wear shows patch plates")
	m.refresh()
	t.eq(rv4.slots["scrubber"].band, m.session.equipment("scrubber").band, "and the next refresh restores the true state")

	t.begin("transitions keep context and change nothing (AC11)")
	m.select("person", "P-0002")
	m.clock.set_speed(2)
	m.clock.paused = true
	var h0: String = m.session.state_hash()
	for p in ["L1", "L2", "L3", "L4"]:
		m.open_room(p)
	m.close_room()
	t.eq(m.selection, {"kind": "person", "id": "P-0002"}, "the selection survives room changes")
	t.eq(m.clock.speed_index, 2, "so does the speed")
	t.check(m.clock.paused, "and the pause")
	t.eq(m.session.state_hash(), h0, "opening and closing rooms does not change the world")
	t.check(m.overview.visible, "Esc/Station returns to the overview")

	t.begin("a UI action equals a direct command (AC7)")
	var direct = Session.create("lunar", LUNAR)
	direct.run_to(m.session.tick())
	m.toggle_door("LD2")
	direct.issue("door", {"door": "LD2", "open": false})
	m._on_action("order", ["ration", {"meals": 2}])
	direct.issue("ration", {"meals": 2})
	m.clock.advance(30)
	direct.advance(30)
	t.eq(m.session.state_hash(), direct.state_hash(), "door and order buttons produce exactly the direct commands")
	var ld2 := false
	for d in m.station.doors:
		if d.id == "LD2":
			ld2 = d.open
	t.check(not ld2, "the door is shown closed")
	m.toggle_door("LD2")
	direct.issue("door", {"door": "LD2", "open": true})
	m.clock.advance(1)
	direct.advance(1)

	t.begin("the clock cannot change outcomes")
	m.clock.paused = false
	m.clock.set_speed(3)
	var deltas := [0.016, 0.5, 0.0, 2.0, 0.033, 9.0, 0.25]
	for i in 40:
		m.clock.step(deltas[i % deltas.size()])
	m.clock.paused = true
	direct.run_to(m.session.tick())
	t.eq(m.session.state_hash(), direct.state_hash(), "uneven real-time frames give the same world (tick %d)" % m.session.tick())

	t.begin("event cues and the station log")
	var before: int = m.hud.notices.item_count
	m._on_action("order", ["overtime", {"role": "engineer", "days": 1}])
	m.clock.advance(1)
	t.check(m.hud.notices.item_count > before, "an order shows in the station log")
	t.check(m.hud.notices.get_item_text(m.hud.notices.item_count - 1).contains("Overtime"), "described in words", m.hud.notices.get_item_text(m.hud.notices.item_count - 1))
	t.eq(m.audio.last_shot, "click", "with its sound cue")
	var table := EventCues.load_table()
	var missing := []
	var re := RegEx.create_from_string("\"type\": \"([a-z]+\\.[a-zA-Z.]+)\"")
	for path in ["res://sim/environment/environment.gd", "res://sim/environment/systems.gd", "res://sim/commands/commands.gd", "res://sim/civilization/civilization.gd", "res://sim/individual/individual.gd", "res://sim/individual/needs.gd", "res://sim/individual/physiology.gd", "res://sim/civilization/population.gd", "res://sim/agency/decisions.gd"]:
		if not FileAccess.file_exists(path):
			continue
		for mm in re.search_all(FileAccess.get_file_as_string(path)):
			if not table.has(mm.get_string(1)):
				missing.append(mm.get_string(1))
	for k in ["equipment.degraded", "equipment.failed", "equipment.repaired", "equipment.restored", "door.closed", "door.opened"]:
		if not table.has(k):
			missing.append(k)
	t.eq(missing, [], "every simulation event type has an entry in the cue table")

	t.begin("inspector")
	m.select("person", "P-0001")
	t.check(m.hud.inspector.text.contains("rest") and m.hud.inspector.text.contains("What they know"), "a person shows needs and knowledge")
	m.select("equipment", "scrubber")
	t.check(m.hud.inspector.text.contains("Condition"), "equipment shows its condition")
	m.select("place", "L3")
	t.check(m.hud.inspector.text.contains("Commons"), "a room shows its name and occupants")

	t.begin("follow mode (Crew Operations)")
	var g = _app()
	g.start(Session.create("lunar", LUNAR))
	g.clock.advance(400)
	g.select("person", "P-0002")
	g.open_room(g.where_is("P-0002"))
	g.set_following(true)
	var moved := 0
	var last: String = g.current_place
	for i in 120:
		g.clock.advance(1)
		if g.current_place != last:
			moved += 1
			last = g.current_place
		if g.current_place != g.where_is("P-0002"):
			t.check(false, "the view stays with the followed person (tick %d)" % g.session.tick())
			break
	t.check(moved >= 1, "following crosses rooms with the person (%d room changes)" % moved)
	t.check(g.room_views[g.current_place].figures.has("P-0002"), "and they are drawn in the room shown")
	g.queue_free()

	t.begin("saves (AC12)")
	var a = Session.create("lunar", LUNAR)
	a.advance(900)
	var b = _app()
	b.start(Session.create("lunar", LUNAR))
	for i in 9:
		b.clock.advance(100)
		b.open_room(["L1", "L2", "L3", "L4"][i % 4])
		b.select("person", "P-000%d" % (1 + i % 8))
	t.eq(b.session.save_text(), a.save_text(), "a save is byte-identical whether or not rooms were visited and people inspected")
	t.check(b.save_game(SAVE).ok, "saved from the app")
	b.clock.advance(300)
	var after: String = b.session.state_hash()
	var r: Dictionary = b.load_game(SAVE)
	t.check(r.ok, "loaded from the app")
	t.eq(b.session.tick(), 900, "back at the saved minute")
	t.eq(b.current_place, "L1", "still looking at the same room")
	t.eq(b.room_views["L1"].figures.keys().size(), b.session.room("L1").occupants.size(), "with the right people in it")
	b.clock.advance(300)
	t.eq(b.session.state_hash(), after, "and it continues exactly as before")
	b.queue_free()
	var abs := ProjectSettings.globalize_path(SAVE)
	for f in [abs, abs + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)

	t.begin("an emergency is shown")
	m.start(Session.create("slice-1"))
	m.clock.advance(540)
	m.open_room("C1")
	t.check(m.room_views["C1"].emergency.light_energy > 0.0, "the breached room's emergency lamp is on")
	var breach := false
	for i in m.hud.alerts.item_count:
		if m.hud.alerts.get_item_text(i).contains("Hull breach"):
			breach = true
	t.check(breach, "and Mission Control's alerts show the breach")
	m.queue_free()
	completed = true
