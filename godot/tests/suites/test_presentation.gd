## Presentation smoke test, headless: the console builds, and an action taken in
## the UI produces exactly the world a direct World.issue would (the UI has no
## private path into the simulation). Also checks that views are copies.
extends RefCounted

const H = preload("res://tests/harness.gd")
const World = preload("res://sim/world/world.gd")
const Views = preload("res://sim/world/views.gd")

var fast := false
var completed := false
var tree: SceneTree


func run(t) -> void:
	t.begin("console")
	var console = load("res://presentation/console.tscn").instantiate()
	tree.root.add_child(console)
	if not console.is_node_ready():
		console._ready()  # before the main loop starts, the engine has not readied the node yet
	t.check(console.world.foundation.tick == 0, "console starts a world at tick 0")
	console._advance(600)
	console._issue("door", {"door": "D2", "open": false})
	console._advance(10)
	var direct := World.create("slice-1")
	World.run(direct, 600)
	World.issue(direct, "door", {"door": "D2", "open": false})
	World.run(direct, 611)
	t.eq(World.full_hash(console.world), World.full_hash(direct), "UI action equals a direct command (same pipeline)")
	t.check(console._log.item_count > 0, "event log populated")
	console._on_event_selected(0)
	t.check(console._because.text.contains("Because"), "causal chain shown")
	t.begin("views are read-only copies")
	var v := Views.crew_member(console.world, "P-0002")
	var before := World.full_hash(console.world)
	v.memories.clear()
	v.name = "changed"
	var m := Views.mission(console.world)
	m.people.clear()
	t.eq(World.full_hash(console.world), before, "editing a view changes nothing")
	t.begin("console with daily life")
	console.world = World.create("month", load("res://sim/scenarios/scenarios.gd").founding("res://data/founding_ordinary_month.json"))
	console._advance(600)
	console._issue("overtime", {"role": "engineer", "days": 3})
	t.check(console._status_label.text.contains("morale"), "status shows station morale", console._status_label.text)
	t.check(console._person_text.text.contains("mood"), "crew tab shows mood and needs")
	t.eq(console.world.foundation.log.filter(func(e): return e.type == "order.overtime").size(), 1, "overtime ordered from the console")
	console.world = World.create("station", load("res://sim/scenarios/scenarios.gd").founding("res://data/founding_station.json"))
	console._advance(60)
	t.check(console._status_label.text.contains("food") and console._status_label.text.contains("scrubber"), "status shows supplies and equipment", console._status_label.text)
	console.queue_free()
	completed = true
