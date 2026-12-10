## Stage 1, "an ordinary month" (ADR-0009): needs, the duty rota, daily
## activities and orders. Godot-only: the JavaScript reference has no needs.
extends RefCounted

const H = preload("res://tests/harness.gd")
const World = preload("res://sim/world/world.gd")
const Scenarios = preload("res://sim/scenarios/scenarios.gd")
const Persistence = preload("res://sim/persistence/persistence.gd")
const Causality = preload("res://sim/history/causality.gd")
const Commands = preload("res://sim/commands/commands.gd")
const Needs = preload("res://sim/individual/needs.gd")
const Views = preload("res://sim/world/views.gd")

const MONTH := "res://data/founding_ordinary_month.json"
const DAY := 1440

var fast := false
var completed := false


static func month_world(seed_text: String) -> Dictionary:
	return World.create(seed_text, Scenarios.founding(MONTH))


static func order(w: Dictionary, at_tick: int, type: String, args: Dictionary) -> void:
	var f: Dictionary = w.foundation
	f.commandLog.append({"tick": at_tick, "issuer": "player", "type": type, "args": args, "seq": f.commandLog.size()})


## Runs to `to_tick`, recording each person's lowest value per need per day.
static func run_tracking(w: Dictionary, to_tick: int, track: Dictionary) -> void:
	while w.foundation.tick < to_tick:
		World.tick(w)
		var t: int = w.foundation.tick
		var d: int = (t - 1) / DAY
		var ids: Array = w.civilization.persons.keys()
		ids.sort()
		for id in ids:
			var p: Dictionary = w.civilization.persons[id]
			if not p.has("needs"):
				continue
			if not track.has(id):
				track[id] = {"kinds": {}}
				for k in Needs.NAMES:
					track[id][k] = []
			var tr: Dictionary = track[id]
			for k in Needs.NAMES:
				var a: Array = tr[k]
				while a.size() <= d:
					a.append(Needs.MAX)
				a[d] = mini(a[d], int(p.needs[k]))
			var kind: String = p.activity.kind if p.location == p.activity.place else "travel"
			tr.kinds[kind] = int(tr.kinds.get(kind, 0)) + 1


static func events_of(w: Dictionary, type: String) -> Array:
	var out := []
	for e in w.foundation.log:
		if e.type == type:
			out.append(e)
	return out


func run(t) -> void:
	_reference_untouched(t)
	_ordinary_month(t)
	_double_shifts(t)
	_rations(t)
	_save_load(t)
	_arrivals_and_rejections(t)
	_breach_during_daily_life(t)
	_views(t)
	completed = true


func _reference_untouched(t) -> void:
	t.begin("reference founding has no daily life")
	var w := World.create("slice-1")
	t.check(not w.civilization.has("life"), "no life block without the founding switch")
	var any := false
	for id in w.civilization.persons:
		any = any or w.civilization.persons[id].has("needs")
	t.check(not any, "no person carries needs in the reference founding")


func _ordinary_month(t) -> void:
	t.begin("ordinary month")
	var days := 7 if fast else 30
	var w := month_world("month")
	var tr := {}
	run_tracking(w, days * DAY, tr)
	t.eq(tr.size(), 8, "8 crew tracked")
	var worst := {}
	var worst_who := {}
	for id in tr:
		for k in Needs.NAMES:
			var a: Array = tr[id][k]
			var m: int = a.slice(1).min()
			if not worst.has(k) or m < worst[k]:
				worst[k] = m
				worst_who[k] = id
	for k in Needs.NAMES:
		t.check(worst[k] >= Needs.FINE, "%s stays fine or better after day 1" % k, "lowest %d (%s) over %d days" % [worst[k], worst_who[k], days])
	t.eq(events_of(w, "need.strained").size() + events_of(w, "need.critical").size(), 0, "no need strained on an ordinary day")
	t.eq(events_of(w, "person.died").size(), 0, "nobody dies")
	var missing := []
	for id in tr:
		for kind in ["sleep", "meal", "work", "social", "exercise"]:
			if int(tr[id].kinds.get(kind, 0)) == 0:
				missing.append("%s %s" % [id, kind])
	t.check(missing.is_empty(), "everyone sleeps, eats, works, socialises and exercises", ", ".join(missing))
	# Determinism over the first two days: same seed, same history.
	var a := World.run(month_world("month"), 2 * DAY)
	var b := World.run(month_world("month"), 2 * DAY)
	t.eq(World.full_hash(a), World.full_hash(b), "same seed, same two days")


func _double_shifts(t) -> void:
	t.begin("three double shifts")
	var w := month_world("month")
	order(w, 600, "overtime", {"role": "engineer", "days": 3})
	var tr := {}
	run_tracking(w, 9 * DAY, tr)
	var orders := events_of(w, "order.overtime")
	t.eq(orders.size(), 1, "the overtime order is recorded")
	if orders.is_empty():
		return
	var oe: Dictionary = orders[0]
	t.eq([oe.truth.from, oe.truth.to], [1, 4], "ordered at 10:00 on day 1, it covers days 2 to 4")
	var engineers := []
	var others := []
	for id in tr:
		(engineers if w.civilization.persons[id].role == "engineer" else others).append(id)
	t.eq(engineers.size(), 2, "two engineers")
	var lows := []
	var recovered := true
	for id in engineers:
		var r: Array = tr[id].rest
		lows.append(r.min())
		# Back to fine for a whole day within four days of the last shift (days 8 and 9).
		recovered = recovered and r.slice(7).min() >= Needs.FINE
	t.check(lows.max() < Needs.FINE, "rest becomes strained for each engineer", "lowest rest per engineer %s" % str(lows))
	t.check(lows.min() >= Needs.STRAINED, "three double shifts do not make rest critical", "lowest %s" % str(lows))
	t.check(recovered, "rest is fine again all day by the fourth day after", "rest per day %s" % str(tr[engineers[0]].rest))
	var other_low := Needs.MAX
	for id in others:
		other_low = mini(other_low, int(tr[id].rest.slice(1).min()))
	t.check(other_low >= Needs.FINE, "crew not on overtime keep fine rest", "lowest %d" % other_low)
	var traced := 0
	var strained := []
	for e in events_of(w, "need.strained"):
		if e.truth.need == "rest":
			strained.append(e)
			if Causality.trace(w.foundation, e.id).chain.has(oe.id):
				traced += 1
	t.check(not strained.is_empty() and traced == strained.size(), "every strained rest traces back to the overtime order", "%d of %d" % [traced, strained.size()])
	t.check(not events_of(w, "need.recovered").is_empty(), "recovery is recorded")


func _rations(t) -> void:
	t.begin("rationing to two meals")
	var w := month_world("month")
	order(w, 10, "ration", {"meals": 2})
	var tr := {}
	run_tracking(w, 7 * DAY, tr)
	var ration: Array = events_of(w, "order.ration")
	t.eq(ration.size(), 1, "the ration order is recorded")
	var food: Array = tr["P-0001"].food
	t.check(food.back() < food[1], "food falls day by day", str(food))
	var strained := []
	var who := {}
	for e in events_of(w, "need.strained"):
		if e.truth.need == "food":
			strained.append(e)
			who[e.subjects[0]] = true
	t.eq(who.size(), 8, "everyone's food becomes strained within a week")
	var ok := not ration.is_empty()
	for e in strained:
		ok = ok and Causality.trace(w.foundation, e.id).chain.has(ration[0].id)
	t.check(ok, "each strained food traces to the ration order")
	# Lifting the ration lets food recover.
	order(w, 7 * DAY + 1, "ration", {"meals": 3})
	run_tracking(w, 11 * DAY, tr)
	t.check(int(w.civilization.persons["P-0001"].needs.food) >= Needs.FINE, "food recovers once rationing ends", str(tr["P-0001"].food))


func _save_load(t) -> void:
	t.begin("save and load with daily life")
	var w := month_world("save")
	order(w, 600, "overtime", {"role": "engineer", "days": 2})
	World.run(w, DAY + 700)
	var text := Persistence.save(w)
	var loaded: Dictionary = Persistence.load_text(text).world
	World.run(w, 3 * DAY)
	World.run(loaded, 3 * DAY)
	t.eq(World.full_hash(loaded), World.full_hash(w), "a loaded world continues identically")


func _arrivals_and_rejections(t) -> void:
	t.begin("arrivals and bad orders")
	var w := month_world("arrive")
	order(w, 30, "arrival", {"pool": "earth", "count": 2})
	order(w, 31, "overtime", {"role": "astronaut", "days": 2})
	order(w, 32, "ration", {"meals": 0})
	order(w, 33, "overtime", {"role": "engineer", "days": 40})
	World.run(w, DAY)
	var newcomers := 0
	for id in w.civilization.persons:
		var p: Dictionary = w.civilization.persons[id]
		if p.has("needs") and int(id.substr(2)) > 8:
			newcomers += 1
	t.eq(newcomers, 2, "arrivals get needs and join daily life")
	var reasons := []
	for e in events_of(w, "command.rejected"):
		reasons.append(e.truth.reason)
	reasons.sort()
	t.eq(reasons, ["bad-days", "bad-meals", "nobody-to-order"], "bad orders are rejected with reasons")
	var ref := World.create("slice-1")
	order(ref, 1, "ration", {"meals": 2})
	World.run(ref, 2)
	t.eq(events_of(ref, "command.rejected").map(func(e): return e.truth.reason), ["no-daily-life"], "orders need daily life")


func _breach_during_daily_life(t) -> void:
	t.begin("breach during daily life")
	var fd := Scenarios.founding(MONTH)
	fd.hazards = [{"tick": DAY + 600, "type": "breach", "place": "C1", "rate": 150}]
	var w := World.create("breach-life", fd)
	var tr := {}
	run_tracking(w, 2 * DAY, tr)
	var shaken := 0
	for id in tr:
		if int(tr[id].safety[1]) < Needs.MAX:
			shaken += 1
	t.check(shaken > 0, "learning of the breach lowers safety", "%d people shaken" % shaken)
	var rooted := true
	for e in events_of(w, "person.died"):
		var root = Causality.trace(w.foundation, e.id).root
		rooted = rooted and root != null and root.type == "hull.breach"
	t.check(rooted, "every death traces to the breach", "%d deaths" % events_of(w, "person.died").size())


func _views(t) -> void:
	t.begin("views show needs")
	var w := month_world("views")
	order(w, 600, "overtime", {"role": "engineer", "days": 3})
	World.run(w, 4 * DAY - 90)
	var m := Views.mission(w)
	var eng = null
	for p in m.people:
		if p.role == "engineer":
			eng = p
			break
	t.check(eng != null and eng.has("mood") and eng.has("needs") and eng.has("activity"), "Mission Control sees mood, needs and activity")
	t.check(m.has("morale"), "station morale is shown", str(m.get("morale")))
	if eng != null:
		t.check(String(eng.reason).begins_with("Rest strained") and String(eng.reason).contains("order.overtime"), "the reason names the strained need and its cause", String(eng.reason))
	var c := Views.crew_member(w, "P-0002")
	t.check(c.has("needs") and c.has("activity"), "the crew view shows the person's own needs")
