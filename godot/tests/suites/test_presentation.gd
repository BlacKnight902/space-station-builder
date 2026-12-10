## Presentation smoke test, headless: the console builds, holds only a Session, and
## an action taken in the UI produces exactly the world a direct World.issue would
## (the UI has no private path into the simulation). Also checks that views are
## copies and that the console's frame timing cannot change outcomes.
extends RefCounted

const H = preload("res://tests/harness.gd")
const World = preload("res://sim/world/world.gd")
const Session = preload("res://sim/world/session.gd")

var fast := false
var completed := false
var tree: SceneTree


func run(t) -> void:
	t.begin("console")
	var console = load("res://presentation/console.tscn").instantiate()
	tree.root.add_child(console)
	if not console.is_node_ready():
		console._ready()  # before the main loop starts, the engine has not readied the node yet
	t.check(not ("world" in console), "the console has no world field; it holds a Session")
	t.eq(console.session.tick(), 0, "console starts a world at tick 0")
	console._advance(600)
	console._issue("door", {"door": "D2", "open": false})
	console._advance(10)
	var direct := World.create("slice-1")
	World.run(direct, 600)
	World.issue(direct, "door", {"door": "D2", "open": false})
	World.run(direct, 611)
	t.eq(console.session.state_hash(), World.full_hash(direct), "UI action equals a direct command (same pipeline)")
	t.check(console._log.item_count > 0, "event log populated")
	console._on_event_selected(0)
	t.check(console._because.text.contains("Because"), "causal chain shown")
	t.begin("views are read-only copies")
	var v: Dictionary = console.session.person("P-0002")
	var before: String = console.session.state_hash()
	v.memories.clear()
	v.name = "changed"
	var m: Dictionary = console.session.mission()
	m.people.clear()
	t.eq(console.session.state_hash(), before, "editing a view changes nothing")
	t.begin("frame timing cannot change outcomes")
	console.session = Session.create("slice-1")
	console.running = true
	var deltas := [0.016, 0.5, 0.0, 3.0, 0.033, 61.0, 0.25, 0.0, 7.5, 0.016]
	var k := 0
	while console.session.tick() < 900:
		console._process(deltas[k % deltas.size()])
		k += 1
	console.running = false
	var reached: int = console.session.tick()
	var same := World.create("slice-1")
	World.run(same, reached)
	t.eq(console.session.state_hash(), World.full_hash(same), "uneven frames, a 240-tick cap and pauses give the world a direct run gives (tick %d)" % reached)
	t.begin("console with daily life")
	console.session = Session.create("month", "res://data/founding_ordinary_month.json")
	console._advance(600)
	console._issue("overtime", {"role": "engineer", "days": 3})
	t.check(console._status_label.text.contains("morale"), "status shows station morale", console._status_label.text)
	t.check(console._person_text.text.contains("mood"), "crew tab shows mood and needs")
	t.eq(console.session.events_since(0, 1000000).events.filter(func(e): return e.type == "order.overtime").size(), 1, "overtime ordered from the console")
	console.session = Session.create("station", "res://data/founding_station.json")
	console._advance(60)
	t.check(console._status_label.text.contains("food") and console._status_label.text.contains("scrubber"), "status shows supplies and equipment", console._status_label.text)
	console.queue_free()
	completed = true
