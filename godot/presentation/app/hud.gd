## The HUD: one layer over every view (overview and rooms), so time, speed, alerts,
## stocks, the inspector and orders are never lost while looking around.
## It only shows text it is given and emits what the player asked for.
extends Control

signal action(name: String, arg: Variant)  # pause, speed, step, save, load, overview, follow, order, door, work-assign, link

const BG := Color(0.05, 0.07, 0.09, 0.92)
const TEXT := Color("d8dee6")
const DIM := Color("8b949e")
const SPEED_LABELS := ["1×", "4×", "16×", "60×"]

var time_label: Label
var stats_label: Label
var play_button: Button
var speed_buttons: Array = []
var view_button: Button
var follow_button: Button
var alerts: ItemList
var inspector: RichTextLabel
var notices: ItemList
var orders_box: HFlowContainer
var status_label: Label
var _alert_events: Array = []


var _built := false


func _ready() -> void:
	setup()


## Builds the nodes once. Called by the app directly as well, because nodes added
## before the main loop starts (headless tests) are not readied by the engine.
func setup() -> void:
	if _built:
		return
	_built = true
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", _panel())
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	add_child(top)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	top.add_child(bar)
	var title := Label.new()
	title.text = "Space Station Builder"
	title.add_theme_font_size_override("font_size", 17)
	bar.add_child(title)
	time_label = Label.new()
	time_label.add_theme_color_override("font_color", DIM)
	bar.add_child(time_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	play_button = _button(bar, "Play", func(): action.emit("pause", null), "Space")
	for i in SPEED_LABELS.size():
		var b := _button(bar, SPEED_LABELS[i], func(): action.emit("speed", i), "Keys 1–4")
		b.toggle_mode = true
		speed_buttons.append(b)
	_button(bar, "+1 min", func(): action.emit("step", 1), "")
	_button(bar, "+1 hour", func(): action.emit("step", 60), "")
	view_button = _button(bar, "Station", func(): action.emit("overview", null), "Esc: back to the station overview")
	follow_button = _button(bar, "Follow", func(): action.emit("follow", null), "Follow the selected person between rooms")
	follow_button.toggle_mode = true
	_button(bar, "Save", func(): action.emit("save", null), "")
	_button(bar, "Load", func(): action.emit("load", null), "")

	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", _panel())
	side.anchor_left = 1.0
	side.anchor_right = 1.0
	side.anchor_top = 0.0
	side.anchor_bottom = 1.0
	side.offset_left = -360
	side.offset_top = 44
	add_child(side)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	side.add_child(col)
	stats_label = Label.new()
	stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	stats_label.add_theme_font_size_override("font_size", 13)
	col.add_child(stats_label)
	col.add_child(_heading("Alerts"))
	alerts = ItemList.new()
	alerts.custom_minimum_size = Vector2(0, 90)
	alerts.item_selected.connect(func(i): action.emit("link", _alert_events[i]))
	col.add_child(alerts)
	col.add_child(_heading("Inspector"))
	inspector = RichTextLabel.new()
	inspector.bbcode_enabled = true
	inspector.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inspector.add_theme_font_size_override("normal_font_size", 13)
	inspector.add_theme_font_size_override("bold_font_size", 14)
	inspector.meta_clicked.connect(func(m): action.emit("link", str(m)))
	col.add_child(inspector)
	col.add_child(_heading("Orders (Mission Control)"))
	orders_box = HFlowContainer.new()
	col.add_child(orders_box)
	col.add_child(_heading("Station log"))
	notices = ItemList.new()
	notices.custom_minimum_size = Vector2(0, 150)
	notices.add_theme_font_size_override("font_size", 12)
	col.add_child(notices)
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	status_label.add_theme_color_override("font_color", DIM)
	status_label.add_theme_font_size_override("font_size", 12)
	col.add_child(status_label)


func _panel() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = BG
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s


func _heading(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_color_override("font_color", DIM)
	l.add_theme_font_size_override("font_size", 12)
	return l


func _button(parent: Node, text: String, cb: Callable, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func show_clock(text: String, paused: bool, speed_index: int, in_room: bool, following: bool) -> void:
	time_label.text = text
	play_button.text = "Play" if paused else "Pause"
	for i in speed_buttons.size():
		speed_buttons[i].button_pressed = i == speed_index
	view_button.disabled = not in_room
	follow_button.button_pressed = following


func show_alerts(rows: Array) -> void:
	alerts.clear()
	_alert_events.clear()
	for r in rows:
		alerts.add_item(r.text)
		alerts.set_item_custom_fg_color(alerts.item_count - 1, Color("e5534b") if r.severe else Color("e0b02a"))
		_alert_events.append(r.link)
	if rows.is_empty():
		alerts.add_item("All systems nominal")
		alerts.set_item_custom_fg_color(0, Color("2ea39a"))
		_alert_events.append("")


func set_orders(rows: Array) -> void:
	for c in orders_box.get_children():
		c.queue_free()
	for r in rows:
		var b := Button.new()
		b.text = r.label
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func(): action.emit(r.action, r.arg))
		orders_box.add_child(b)


func notice(text: String, severity: String) -> void:
	notices.add_item(text)
	var c: Color = {"danger": Color("e5534b"), "warning": Color("e0b02a"), "good": Color("2ea39a")}.get(severity, TEXT)
	notices.set_item_custom_fg_color(notices.item_count - 1, c)
	while notices.item_count > 60:
		notices.remove_item(0)
	notices.ensure_current_is_visible()
	notices.select(notices.item_count - 1)
	notices.deselect_all()
	notices.get_v_scroll_bar().value = notices.get_v_scroll_bar().max_value
