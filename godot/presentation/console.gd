## Minimal operator console. Presentation only: it reads views and issues commands
## through World.issue, exactly as the player's other future interfaces will.
## It never writes simulation state.
extends Control

const World = preload("res://sim/world/world.gd")
const Views = preload("res://sim/world/views.gd")
const Persistence = preload("res://sim/persistence/persistence.gd")
const Foundation = preload("res://sim/foundation/foundation.gd")
const Scenarios = preload("res://sim/scenarios/scenarios.gd")

const SAVE_PATH := "user://station.json"
const SPEEDS := [["1×", 1], ["4×", 4], ["16×", 16], ["60×", 60]]
const BG := Color("0d1117")
const PANEL := Color("161b22")
const LINE := Color("30363d")
const TEXT := Color("c9d1d9")
const DIM := Color("8b949e")
const SAFE := Color("2ea39a")
const DANGER := Color("e5534b")

var world: Dictionary
var running := false
var ticks_per_second := 4
var _acc := 0.0
var _record: Array = []

var _time_label: Label
var _status_label: Label
var _play: Button
var _cutaway: Cutaway
var _doors_box: HBoxContainer
var _log: ItemList
var _because: RichTextLabel
var _person_pick: OptionButton
var _person_text: RichTextLabel


func _ready() -> void:
	world = World.create("slice-1")
	# Optional: godot --path godot -- --month --tick=560
	#   --month   the stage 1 founding: daily life, needs and the duty rota
	#   --station the connected station: stage 1 plus supplies, equipment, resupply
	#   --tick=N  start the view at a given tick
	for a in OS.get_cmdline_user_args():
		if a == "--month":
			world = World.create("month", Scenarios.founding("res://data/founding_ordinary_month.json"))
		if a == "--station":
			world = World.create("station", Scenarios.founding("res://data/founding_station.json"))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tick="):
			World.run(world, int(a.substr(7)))
	_build()
	_refresh()


func _process(delta: float) -> void:
	if not running:
		return
	_acc += delta * ticks_per_second
	var steps := int(_acc)
	_acc -= steps
	for i in mini(steps, 240):
		World.tick(world)
	if steps > 0:
		_refresh()


func _advance(n: int) -> void:
	for i in n:
		World.tick(world)
	_refresh()


func _issue(type: String, args: Dictionary) -> void:
	World.issue(world, type, args)
	_advance(1)


# ---------------------------------------------------------------- building

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 8)
	root.offset_left = 12
	root.offset_top = 10
	root.offset_right = -12
	root.offset_bottom = -10
	add_child(root)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	root.add_child(bar)
	var title := Label.new()
	title.text = "Space Station Builder"
	title.add_theme_font_size_override("font_size", 20)
	bar.add_child(title)
	_time_label = Label.new()
	_time_label.add_theme_color_override("font_color", DIM)
	bar.add_child(_time_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	_play = _button(bar, "Play", func(): running = not running; _refresh())
	_button(bar, "+1 min", func(): _advance(1))
	_button(bar, "+1 hour", func(): _advance(60))
	var speed := OptionButton.new()
	for s in SPEEDS:
		speed.add_item(s[0])
	speed.select(1)
	speed.item_selected.connect(func(i): ticks_per_second = SPEEDS[i][1])
	bar.add_child(speed)
	_button(bar, "Save", _save)
	_button(bar, "Load", _load)

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	root.add_child(_status_label)

	var split := HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(split)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.4
	split.add_child(left)
	_cutaway = Cutaway.new()
	_cutaway.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cutaway.custom_minimum_size = Vector2(500, 300)
	left.add_child(_cutaway)
	_doors_box = HBoxContainer.new()
	_doors_box.add_theme_constant_override("separation", 8)
	left.add_child(_doors_box)

	var tabs := TabContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(tabs)
	var mission := VBoxContainer.new()
	mission.name = "Mission Control"
	tabs.add_child(mission)
	_log = ItemList.new()
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.item_selected.connect(_on_event_selected)
	mission.add_child(_log)
	_because = RichTextLabel.new()
	_because.custom_minimum_size = Vector2(0, 110)
	_because.bbcode_enabled = true
	mission.add_child(_because)

	var crew := VBoxContainer.new()
	crew.name = "Crew"
	tabs.add_child(crew)
	_person_pick = OptionButton.new()
	_person_pick.item_selected.connect(func(_i): _refresh_person())
	crew.add_child(_person_pick)
	_person_text = RichTextLabel.new()
	_person_text.bbcode_enabled = true
	_person_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	crew.add_child(_person_text)


func _button(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


# ---------------------------------------------------------------- refreshing

func _refresh() -> void:
	var v := Views.mission(world)
	var t: int = v.tick
	_time_label.text = "Day %d · %02d:%02d · tick %d · state %s" % [t / Foundation.DAY + 1, (t % Foundation.DAY) / 60, t % 60, t, World.quick_hash(world)]
	_play.text = "Pause" if running else "Play"
	var cond: Dictionary = v.conditions
	var alerts := []
	for id in v.layout:
		var pl: Dictionary = cond.places[id]
		if pl.breach:
			alerts.append("%s breached (%s), pressure %d" % [pl.name, "repairing" if pl.repairing else "venting", pl.pressure])
	_status_label.text = "%s · gravity 0.%03d g" % [cond.profileName, cond.gravity] + (" · morale %d" % v.morale if v.has("morale") else "") + _systems_text(cond) + ("   ⚠ " + "; ".join(alerts) if not alerts.is_empty() else "   All compartments nominal")
	_status_label.add_theme_color_override("font_color", DANGER if not alerts.is_empty() else SAFE)
	_cutaway.view = v
	_cutaway.queue_redraw()

	for c in _doors_box.get_children():
		c.queue_free()
	var door_ids: Array = cond.doors.keys()
	door_ids.sort()
	for did in door_ids:
		var d: Dictionary = cond.doors[did]
		var want_open: bool = not d.open
		_button(_doors_box, "%s %s" % ["Open" if want_open else "Close", did], func(): _issue("door", {"door": did, "open": want_open}))
	var other := "lunar-habitat" if cond.profile == "orbital-outpost" else "orbital-outpost"
	_button(_doors_box, "Relocate to %s" % other, func(): _issue("relocate", {"profile": other}))
	_button(_doors_box, "Request 2 arrivals", func(): _issue("arrival", {"pool": "earth", "count": 2}))
	if v.has("morale"):
		_button(_doors_box, "Engineers: 3 double shifts", func(): _issue("overtime", {"role": "engineer", "days": 3}))
		_button(_doors_box, "Ration to 2 meals", func(): _issue("ration", {"meals": 2}))
		_button(_doors_box, "Lift rationing", func(): _issue("ration", {"meals": 3}))

	_record = Views.record(world, 200)
	_log.clear()
	for e in _record:
		var line := "%5d  %-18s %-4s %s" % [e.tick, e.type, e.place if e.place != null else "", ", ".join(e.subjects)]
		_log.add_item(line)
		if e.type in ["hull.breach", "person.died", "pressure.low", "air.low", "command.rejected"]:
			_log.set_item_custom_fg_color(_log.item_count - 1, DANGER)

	var keep := _person_pick.get_selected_id()
	_person_pick.clear()
	for p in v.people:
		_person_pick.add_item("%s (%s) · %s" % [p.name, p.role, p.status], int(p.id.substr(2)))
	if keep >= 0 and _person_pick.get_item_index(keep) >= 0:
		_person_pick.select(_person_pick.get_item_index(keep))
	_refresh_person()


func _systems_text(cond: Dictionary) -> String:
	if not cond.has("systems"):
		return ""
	var st: Dictionary = cond.systems.stocks
	var parts := [" · food %d meals · water %d L · spares %d" % [st.food, st.water, st.spares]]
	var ids: Array = cond.systems.equipment.keys()
	ids.sort()
	for id in ids:
		var e: Dictionary = cond.systems.equipment[id]
		parts.append("%s %d%%%s" % [id, e.condition / 10, "" if e.state == "ok" else " " + e.state.to_upper()])
	return " · ".join(parts)


func _on_event_selected(i: int) -> void:
	var lines := ["[b]Because[/b]"]
	for c in Views.because(world, _record[i].id):
		lines.append("  %d · %s %s (%s)" % [c.tick, c.type, c.place if c.place != null else "", c.id])
	_because.text = "\n".join(lines)


func _refresh_person() -> void:
	if _person_pick.item_count == 0:
		return
	var id := "P-%04d" % _person_pick.get_selected_id()
	var p := Views.crew_member(world, id)
	var lines := ["[b]%s[/b], %s · %s · health %d · in %s" % [p.name, p.role, p.status, p.health, p.location]]
	if p.has("needs"):
		lines.append("%s · mood %d · %s" % [p.activity, p.mood, p.reason])
		var bars := []
		for k in ["rest", "food", "safety", "belonging", "purpose", "privacy", "fitness"]:
			bars.append("%s %d" % [k, p.needs[k]])
		lines.append("  " + " · ".join(bars))
	lines.append_array(["", "[b]What they know[/b] (crew view: only what reached them)"])
	var mems: Array = p.memories
	for m in mems.slice(maxi(0, mems.size() - 25)):
		lines.append("  learned %d (happened %d, +%d) · %s %s · %d%% sure" % [m.learned, m.happened, m.learned - m.happened, m.type, m.place if m.place != null else "", m.confidence])
	if mems.is_empty():
		lines.append("  Nothing yet.")
	lines.append("")
	lines.append("[b]Relationships[/b]")
	for r in p.relationships:
		lines.append("  %s: %+d" % [r.name, r.value])
	_person_text.text = "\n".join(lines)


func _save() -> void:
	var fa := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	fa.store_string(Persistence.save(world))
	fa.close()
	_status_label.text = "Saved at tick %d to %s" % [world.foundation.tick, ProjectSettings.globalize_path(SAVE_PATH)]


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		_status_label.text = "No save yet."
		return
	var r := Persistence.load_text(FileAccess.get_file_as_string(SAVE_PATH))
	if not r.ok:
		_status_label.text = r.error
		return
	world = r.world
	_refresh()


## Cutaway: compartments in layout order, coloured by pressure, people as dots.
class Cutaway extends Control:
	var view: Dictionary = {}

	func _draw() -> void:
		if view.is_empty():
			return
		draw_rect(Rect2(Vector2.ZERO, size), Color("161b22"))
		var layout: Array = view.layout
		var n := layout.size()
		var gap := 26.0
		var w := (size.x - gap * (n + 1)) / n
		var h := size.y * 0.62
		var top := size.y * 0.14
		var font := get_theme_default_font()
		var boxes := {}
		for i in n:
			var pl: Dictionary = view.conditions.places[layout[i]]
			var r := Rect2(gap + i * (w + gap), top, w, h)
			boxes[pl.id] = r
			var p := clampf(pl.pressure / 1000.0, 0.0, 1.0)
			var fill := Color("e5534b").lerp(Color("2ea39a"), p)
			fill.a = 0.25 + 0.35 * p
			draw_rect(r, fill)
			draw_rect(r, Color("e5534b") if pl.breach else Color("30363d"), false, 3.0 if pl.breach else 1.5)
			draw_string(font, r.position + Vector2(8, 20), "%s  %s" % [pl.id, pl.name], HORIZONTAL_ALIGNMENT_LEFT, w - 12, 14, Color("c9d1d9"))
			draw_string(font, r.position + Vector2(8, 40), "pressure %d · air %d.%d%%" % [pl.pressure, pl.air / 100, (pl.air % 100) / 10], HORIZONTAL_ALIGNMENT_LEFT, w - 12, 12, Color("8b949e"))
			if pl.breach:
				draw_string(font, r.position + Vector2(8, h - 10), "BREACH" + (" · repairing" if pl.repairing else ""), HORIZONTAL_ALIGNMENT_LEFT, w - 12, 13, Color("e5534b"))
		for did in view.conditions.doors:
			var d: Dictionary = view.conditions.doors[did]
			var a: Rect2 = boxes[d.a]
			var b: Rect2 = boxes[d.b]
			var left := a if a.position.x < b.position.x else b
			var right := b if left == a else a
			var x0 := left.end.x
			var x1 := right.position.x
			var y := top + h * 0.5
			if absf(x1 - x0) <= gap + 1.0:
				draw_rect(Rect2(x0, y - 14, x1 - x0, 28), Color("2ea39a") if d.open else Color("e5534b"))
			else:
				draw_line(Vector2(x0, y), Vector2(x1, y), Color("2ea39a") if d.open else Color("e5534b"), 3.0)
			draw_string(font, Vector2((x0 + x1) * 0.5 - 12, y + 34), did, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("8b949e"))
		var per := {}
		for p in view.people:
			if not boxes.has(p.location):
				continue
			var k: int = per.get(p.location, 0)
			per[p.location] = k + 1
			var r: Rect2 = boxes[p.location]
			var pos := r.position + Vector2(18 + (k % 6) * 22, 70 + (k / 6) * 26)
			var col := Color("c9d1d9")
			if p.status == "dead":
				col = Color("484f58")
			elif p.health < 30:
				col = Color("e5534b")
			elif p.frozen:
				col = Color("d29922")
			draw_circle(pos, 8, col)
			draw_string(font, pos + Vector2(-7, 22), p.id.substr(3), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("8b949e"))
		draw_string(font, Vector2(gap, size.y - 12), "Mission Control view: ground truth. White crew, amber frozen in panic, red incapacitated, grey dead.", HORIZONTAL_ALIGNMENT_LEFT, size.x - 2 * gap, 12, Color("8b949e"))
