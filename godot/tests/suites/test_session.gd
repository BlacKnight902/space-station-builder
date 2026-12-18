## The session boundary (ADR-0011, 0.4.0 step 1):
## - clock independence: how time is chunked into advance() calls cannot change outcomes (AC4);
## - read models are copies (AC5);
## - the event feed delivers each committed event once, in order, and not again after a load (AC6);
## - read models agree with the simulation (rooms, people, equipment, doors).
extends RefCounted

const H = preload("res://tests/harness.gd")
const Session = preload("res://sim/world/session.gd")
const World = preload("res://sim/world/world.gd")
const Scenarios = preload("res://sim/scenarios/scenarios.gd")

const STATION := "res://data/founding_station.json"
const MONTH := "res://data/founding_ordinary_month.json"

var fast := false
var completed := false


## Runs a session to `end`, issuing `orders` ({tick: [type, args]}) when the clock
## reaches each tick, advancing in chunks chosen by `chunk.call(i)`.
func _drive(founding: String, end: int, orders: Dictionary, chunk: Callable) -> RefCounted:
	var s = Session.create("clock", founding)
	var stops: Array = orders.keys()
	stops.sort()
	var i := 0
	var done := {}
	while s.tick() < end:
		var next_stop := end
		for st in stops:
			if st > s.tick():
				next_stop = mini(next_stop, st)
				break
		if orders.has(s.tick()) and not done.has(s.tick()):
			done[s.tick()] = true
			var o: Array = orders[s.tick()]
			s.issue(o[0], o[1])
		var n: int = clampi(int(chunk.call(i)), 0, next_stop - s.tick())
		s.advance(n)  # n may be 0: a "frame" in which no whole tick elapsed
		i += 1
	return s


func run(t) -> void:
	var end := 900 if fast else 2400
	var orders := {
		300: ["overtime", {"role": "engineer", "days": 1}],
		700: ["door", {"door": "D2", "open": false}],
		760: ["door", {"door": "D2", "open": true}],
		1500: ["ration", {"meals": 2}],
	}

	t.begin("clock independence (AC4)")
	var one = _drive(STATION, end, orders, func(_i): return 1)
	var reference: String = one.state_hash()
	var fast_fwd = _drive(STATION, end, orders, func(_i): return 60)
	t.eq(fast_fwd.state_hash(), reference, "60 ticks per frame gives the same world as 1 tick per frame")
	var paused = _drive(STATION, end, orders, func(i): return 0 if i % 3 != 0 else 7)
	t.eq(paused.state_hash(), reference, "frames with no elapsed tick (paused, slow clock) change nothing")
	var lcg := [12345]  # a fixed pseudo-random sequence of frame sizes (test-only, not simulation randomness)
	var jitter = _drive(STATION, end, orders, func(_i):
		lcg[0] = (lcg[0] * 1103515245 + 12345) % 2147483648
		return (lcg[0] >> 8) % 240)
	t.eq(jitter.state_hash(), reference, "random frame sizes (0 to 239 ticks) give the same world")
	var direct := World.create("clock", Scenarios.founding(STATION))
	for st in [300, 700, 760, 1500]:
		if st < end:
			World.run(direct, st)
			World.issue(direct, orders[st][0], orders[st][1])
	World.run(direct, end)
	t.eq(World.full_hash(direct), reference, "the session equals driving World directly")

	t.begin("read models are copies (AC5)")
	var s = Session.create("copies", STATION)
	s.advance(600)
	var before: String = s.state_hash()
	var st: Dictionary = s.station()
	st.places.clear()
	st.equipment.clear()
	st.stocks["food"] = -1
	var room: Dictionary = s.room("C3")
	room.occupants.clear()
	room["pressure"] = 0
	var eq: Dictionary = s.equipment("scrubber")
	eq["condition"] = 0
	var m: Dictionary = s.mission()
	m.people.clear()
	var p: Dictionary = s.person("P-0001")
	p.needs["rest"] = 0
	var fe: Dictionary = s.events_since(0)
	for e in fe.events:
		e.type = "changed"
		e.observers.clear()
	var issued: Dictionary = s.issue("ration", {"meals": 2})
	issued.args["meals"] = 0
	t.eq(s.state_hash(), World.full_hash(_replayed(STATION, "copies", 600, ["ration", {"meals": 2}])), "editing every read model and returned command changes nothing")
	t.check(before != "", "hash computed")

	t.begin("event feed (AC6)")
	var f = Session.create("feed", STATION)
	var cur: int = f.latest_cursor()
	t.eq(cur, 0, "a new world starts with an empty feed")
	var seen := []
	var expected_last := 0
	for step in [1, 59, 240, 600, 1]:
		f.advance(step)
		var got: Dictionary = f.events_since(cur)
		seen.append_array(got.events)
		cur = got.cursor
		t.eq(f.events_since(cur).events.size(), 0, "nothing is delivered twice (after %d ticks)" % f.tick())
	t.check(seen.size() > 0, "events were delivered", str(seen.size()))
	var in_order := true
	for i in seen.size():
		if int(seen[i].id.substr(2)) != i + 1:
			in_order = false
	t.check(in_order, "events arrive in id order with none missing")
	t.eq(cur, f.latest_cursor(), "the cursor reaches the newest event")
	var small: Dictionary = f.events_since(0, 3)
	t.eq(small.events.size(), 3, "a limit bounds one delivery")
	t.eq(small.cursor, 3, "and the cursor continues after it")
	var text: String = f.save_text()
	var r2: Dictionary = Session.from_save(text)
	t.check(r2.ok, "a session loads from save text")
	var g = r2.session
	t.eq(g.latest_cursor(), f.latest_cursor(), "a loaded game's feed starts at the newest event")
	t.eq(g.events_since(g.latest_cursor()).events.size(), 0, "so no old event is replayed as a cue")
	g.advance(300)
	f.advance(300)
	t.eq(g.state_hash(), f.state_hash(), "a loaded session continues identically")
	var bad: Dictionary = Session.from_save("{}")
	t.check(not bad.ok and bad.has("error"), "a bad save is refused with a reason")
	var keep: String = g.state_hash()
	t.check(not g.load_text("not json").ok, "load_text refuses garbage")
	t.eq(g.state_hash(), keep, "and a refused load leaves the world untouched")

	t.begin("read models match the simulation")
	var v = Session.create("rooms", STATION)
	v.advance(600 if fast else 1500)
	var sv: Dictionary = v.station()
	var total := 0
	var place_ids := []
	for pl in sv.places:
		place_ids.append(pl.id)
		total += int(pl.headcount)
		var rm: Dictionary = v.room(pl.id)
		t.eq(rm.occupants.size(), int(pl.headcount), "%s: room occupants equal the overview headcount" % pl.id)
		for o in rm.occupants:
			t.eq(v.person(o.id).location, pl.id, "%s is where the room says" % o.id)
	var alive := 0
	for row in v.mission().people:
		if row.status != "dead":
			alive += 1
	t.eq(total, alive, "every living person is in exactly one place")
	t.eq(place_ids, ["C1", "C2", "C3"], "places come in layout order")
	t.eq(sv.doors.size(), 2, "both doors listed")
	var eq_ids := []
	for e in sv.equipment:
		eq_ids.append(e.id)
		t.check(e.band in ["ok", "worn", "degraded", "failed"], "%s has a band" % e.id, e.band)
		t.eq(v.equipment(e.id).condition, e.condition, "%s: equipment model agrees with the overview" % e.id)
	t.eq(eq_ids, ["power", "recycler", "scrubber"], "all three units listed")
	t.check(sv.stocks.has("food") and sv.stocks.has("water") and sv.stocks.has("spares"), "stocks listed")
	t.eq(v.room("nowhere"), {}, "an unknown place gives an empty model")
	t.eq(v.equipment("nothing"), {}, "unknown equipment gives an empty model")
	var plain = Session.create("plain")
	t.eq(plain.station().equipment.size(), 0, "a world without station systems lists no equipment")
	t.eq(plain.station().stocks, {}, "and no stocks")

	t.begin("several orders in one paused minute all happen")
	var o = Session.create("orders", MONTH)
	o.advance(600)
	o.issue("overtime", {"role": "engineer", "days": 1})
	o.issue("ration", {"meals": 2})
	o.issue("door", {"door": "D2", "open": false})
	var c0: int = o.latest_cursor()
	o.advance(1)
	var types := []
	for e in o.events_since(c0).events:
		if e.type in ["order.overtime", "order.ration", "door.changed", "door.closed", "command.rejected"]:
			types.append(e.type)
	t.check(types.has("order.overtime") and types.has("order.ration"), "both orders given in the same minute took effect (the first is no longer replaced)", str(types))
	t.check(not types.has("command.rejected"), "none was rejected", str(types))
	t.eq(types.find("order.overtime") < types.find("order.ration"), true, "and they ran in the order given")

	t.begin("alerts come from simulation events")
	var a = Session.create("alerts")  # the breach slice: hull breach at tick 520
	a.run_to(560)
	var breach := false
	for al in a.station().alerts:
		if al.kind == "breach" and al.event != null:
			breach = true
	t.check(breach, "the breach shows as an alert carrying its event id")

	t.begin("optional profiling never changes simulation state")
	var plain_world := World.create("profile-invariance", Scenarios.founding(STATION))
	var profiled_world := World.create("profile-invariance", Scenarios.founding(STATION))
	var profile := {"enabled": true, "phases_usec": {}, "phase_started_usec": {}, "ticks": 0}
	profile["observer"] = Callable(self, "_profile_phase")
	for i in 100:
		World.tick(plain_world)
		World.tick(profiled_world, profile)
	t.eq(World.full_hash(profiled_world), World.full_hash(plain_world), "profiling does not alter deterministic world state")
	t.eq(profile["ticks"], 100, "profiler records every tick")
	t.check(profile["phases_usec"].has("commands") and profile["phases_usec"].has("environment_step") and profile["phases_usec"].has("civilization_step") and profile["phases_usec"].has("total"), "profiler records per-phase and total timings")
	completed = true


func _profile_phase(profile: Dictionary, phase: String, starting: bool) -> void:
	if phase == "total" and starting:
		profile["ticks"] = int(profile.get("ticks", 0)) + 1
	var started_times: Dictionary = profile.get("phase_started_usec", {})
	var phases: Dictionary = profile.get("phases_usec", {})
	if starting:
		started_times[phase] = Time.get_ticks_usec()
		profile["phase_started_usec"] = started_times
	else:
		var started := int(started_times.get(phase, Time.get_ticks_usec()))
		phases[phase] = int(phases.get(phase, 0)) + Time.get_ticks_usec() - started
		profile["phases_usec"] = phases


func _replayed(founding: String, seed_text: String, at: int, order: Array) -> Dictionary:
	var w := World.create(seed_text, Scenarios.founding(founding))
	World.run(w, at)
	World.issue(w, order[0], order[1])
	return w
