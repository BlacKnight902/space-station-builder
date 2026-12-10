## The ten architecture checks of the JavaScript reference, ported to Godot.
## Same scenarios, same thresholds; evidence strings are informational.
extends RefCounted

const H = preload("res://tests/harness.gd")
const World = preload("res://sim/world/world.gd")
const Commands = preload("res://sim/commands/commands.gd")
const Canon = preload("res://sim/foundation/canon.gd")
const Foundation = preload("res://sim/foundation/foundation.gd")
const EventLog = preload("res://sim/history/event_log.gd")
const Causality = preload("res://sim/history/causality.gd")
const Persistence = preload("res://sim/persistence/persistence.gd")
const Env = preload("res://sim/environment/environment.gd")
const Individual = preload("res://sim/individual/individual.gd")
const Snapshot = preload("res://sim/contracts/snapshot.gd")

const END := 2000
const SCRIPT := [
	{"tick": 640, "type": "arrival", "args": {"pool": "earth", "count": 2}},
	{"tick": 1900, "type": "door", "args": {"door": "D2", "open": false}},
	{"tick": 1950, "type": "door", "args": {"door": "D2", "open": true}},
]

var fast := false
var completed := false
var outcomes := {}


static func scripted(seed_text: String) -> Dictionary:
	var w := World.create(seed_text)
	for i in SCRIPT.size():
		var c: Dictionary = SCRIPT[i]
		w.foundation.commandLog.append({"tick": c.tick, "issuer": "player", "type": c.type, "args": c.args.duplicate(true), "seq": i})
	return w


static func run_hashes(w: Dictionary, to_tick: int) -> Array:
	var out := []
	while w.foundation.tick < to_tick:
		World.tick(w)
		out.append(World.quick_hash(w))
	return out


static func load_world(text: String) -> Dictionary:
	return Persistence.load_text(text).world


func _ok(t, id: String, pass_: bool, evidence: String) -> void:
	t.begin(id)
	outcomes[id] = pass_
	t.check(pass_, id, evidence)


func run(t) -> void:
	for seed_text in (["slice-1"] if fast else ["slice-1", "slice-3"]):
		run_seed(t, seed_text)
	completed = true

func run_seed(t, seed_text: String) -> void:
	# 1. replay
	var A := scripted(seed_text)
	var h1 := run_hashes(A, END)
	var h2 := run_hashes(scripted(seed_text), END)
	var same := 0
	for i in h1.size():
		if h1[i] == h2[i]:
			same += 1
	_ok(t, "replay", same == END and h1.size() == END, "[%s] %d of %d tick hashes match; final %s" % [seed_text, same, h1.size(), h1.back()])
	# 2. save/load
	var B := World.run(scripted(seed_text), 520)
	var text := Persistence.save(B)
	var C := load_world(text)
	var rng_same := Canon.hash_of(C.foundation.rng) == Canon.hash_of(B.foundation.rng)
	var hc := run_hashes(C, END)
	var tail := h1.slice(520)
	var match_ := 0
	for i in tail.size():
		if i < hc.size() and hc[i] == tail[i]:
			match_ += 1
	_ok(t, "saveload", rng_same and match_ == tail.size() and World.full_hash(C) == World.full_hash(A), "[%s] %d of %d hashes match after load; %d RNG streams restored; save %d KB" % [seed_text, match_, tail.size(), C.foundation.rng.size(), text.length() / 1024])
	# 3. format
	var bad := Persistence.load_text(JSON.stringify({"format": Foundation.FORMAT_VERSION + 1, "state": {}}))
	_ok(t, "format", not bad.ok and str(bad.get("error", "")).contains("not supported"), "Refused with: %s" % bad.get("error", "LOADED"))
	# 4. single owner: source rules are in the lint suite; here, a write into a snapshot must not land
	var snap: Dictionary = Snapshot.frozen(Env.conditions(A.environment))
	var frozen_all := _all_read_only(snap)
	var env_src := FileAccess.get_file_as_string("res://sim/environment/environment.gd")
	var civ_src := FileAccess.get_file_as_string("res://sim/civilization/civilization.gd")
	var env_bad := env_src.contains("res://sim/civilization") or env_src.contains("persons")
	var civ_bad := civ_src.contains("res://sim/environment")
	_ok(t, "owner", frozen_all and not env_bad and not civ_bad, "Environment references Civilization: %s; Civilization references Environment: %s; write into snapshot %s" % ["yes" if env_bad else "no", "yes" if civ_bad else "no", "refused (read-only at every level)" if frozen_all else "allowed"])
	# 5. commands
	var D := World.run(scripted(seed_text), 560)
	var pids: Array = D.civilization.persons.keys()
	pids.sort()
	var state_before := Canon.hash_of({"env": D.environment, "civ": D.civilization})
	var in_c3: String = pids[0]
	for p in pids:
		if D.civilization.persons[p].location == "C3" and Individual.able(D.civilization.persons[p]):
			in_c3 = p
			break
	var cases := [
		[in_c3, "move", {"to": "C1"}, "not-adjacent"],
		[in_c3, "door", {"door": "D1", "open": not D.environment.doors.D1.open}, "not-at-door"],
		["player", "door", {"door": "D2", "open": true}, "door-already-open"],
		[in_c3, "carry", {"target": in_c3}, "target-not-incapacitated"],
		[in_c3, "repair", {"place": "C3"}, "no-breach"],
		["player", "move", {"person": in_c3, "to": "C9"}, "unknown-place"],
		["P-0999", "move", {"to": "C2"}, "unknown-person"],
	]
	var n0: int = D.foundation.pending.size()
	var right := 0
	for i in cases.size():
		var r := Commands.execute(D, {"tick": D.foundation.tick, "issuer": cases[i][0], "type": cases[i][1], "args": cases[i][2], "seq": 0})
		if not r.ok and r.reason == cases[i][3]:
			right += 1
	var rec := 0
	for e in D.foundation.pending.slice(n0):
		if e.type == "command.rejected":
			rec += 1
	var state_after := Canon.hash_of({"env": D.environment, "civ": D.civilization})
	_ok(t, "commands", right == cases.size() and rec == cases.size() and state_before == state_after, "%d of %d rejected with the expected reason; %d rejections recorded; state %s" % [right, cases.size(), rec, "unchanged" if state_before == state_after else "CHANGED"])
	# 6. causal
	var X := scripted(seed_text)
	X.foundation.commandLog.append({"tick": 502, "issuer": "player", "type": "door", "args": {"door": "D1", "open": false}, "seq": 99})
	World.run(X, END)
	var harmed := []
	var deaths := 0
	for e in X.foundation.log:
		if e.type == "person.died" or e.type == "person.exposed":
			harmed.append(e)
			if e.type == "person.died":
				deaths += 1
	var good := 0
	var longest := 0
	for e in harmed:
		var c := Causality.trace(X.foundation, e.id)
		longest = maxi(longest, c.depth)
		if c.depth <= 10 and c.root != null and c.root.type in ["hull.breach", "air.low", "command.rejected"]:
			good += 1
	_ok(t, "causal", harmed.size() > 0 and good == harmed.size(), "%d exposures and deaths (%d deaths) all reach a root; longest chain %d steps" % [harmed.size(), deaths, longest])
	# 7. knowledge
	var mems := 0
	var valid := 0
	for id in A.civilization.persons:
		var p: Dictionary = A.civilization.persons[id]
		for m in p.memory:
			mems += 1
			var ev = EventLog.find(A.foundation, m.event)
			if ev == null:
				continue
			for o in ev.observers:
				if o.person == id:
					if m.at == ev.tick + o.delay and m.at <= A.foundation.tick and m.confidence == o.confidence:
						valid += 1
					break
	_ok(t, "knowledge", mems > 0 and valid == mems, "%d of %d memories cite an event that lists that person as an observer, at the right delay" % [valid, mems])
	# 8. identity + 9. transition
	var s0 := _identity(A)
	var E := load_world(Persistence.save(A))
	World.issue(E, "relocate", {"profile": "lunar-habitat"})
	World.tick(E)
	var s1 := _identity(E)
	var same_identity := s0.size() == s1.size()
	if same_identity:
		for i in s0.size():
			var a: Dictionary = s0[i]
			var b: Dictionary = s1[i]
			if a.id != b.id or a.name != b.name or a.status != b.status or Canon.hash_of(a.rel) != Canon.hash_of(b.rel) or b.mem.slice(0, a.mem.size()) != a.mem:
				same_identity = false
	var all_ids := []
	for x in s1:
		all_ids.append(x.id)
	var unique := {}
	for i in all_ids:
		unique[i] = true
	var rel_ok := true
	for x in s1:
		for k in x.rel:
			if k != "player" and not all_ids.has(k):
				rel_ok = false
	_ok(t, "identity", same_identity and unique.size() == all_ids.size() and rel_ok, "%d people: ids, names, relationships and memories unchanged after save, load and relocation" % s1.size())
	var cond := Env.conditions(E.environment)
	var located := true
	for id in E.civilization.persons:
		if not cond.places.has(E.civilization.persons[id].location):
			located = false
	_ok(t, "transition", cond.profile == "lunar-habitat" and cond.gravity == 165 and located and same_identity, "Now on %s, gravity 0.%03d g; %s" % [cond.profileName, cond.gravity, "every person placed in a lunar compartment" if located else "SOME PEOPLE UNPLACED"])
	# 10. offstage
	var F := World.create(seed_text)
	for i in 3:
		Commands.execute(F, {"tick": 0, "issuer": "player", "type": "arrival", "args": {"pool": "earth", "count": 10}, "seq": i})
	var G := load_world(Persistence.save(F))
	var same30 := _draw_more(F) == _draw_more(G)
	var start := {"engineer": 300, "technician": 200, "botanist": 150, "scientist": 250, "medic": 100}
	var counts := {}
	var keys: Array = F.civilization.persons.keys()
	for id in keys.slice(8):
		var r: String = F.civilization.persons[id].role
		counts[r] = int(counts.get(r, 0)) + 1
	var worst := 0.0
	var pool_ok := true
	for r in start:
		worst = maxf(worst, absf(int(counts.get(r, 0)) - 60.0 * start[r] / 1000.0))
		if F.civilization.offstage.earth.roles[r] != start[r] - int(counts.get(r, 0)):
			pool_ok = false
	_ok(t, "offstage", same30 and pool_ok and worst <= 8.0, "60 arrivals; largest gap from the pool's mix %.1f people; pool counts %s; %s draws after save/load" % [worst, "match" if pool_ok else "DO NOT match", "identical" if same30 else "DIFFERENT"])


## Godot raises a script error (aborting the caller) on a write into a read-only
## container, so the check inspects the read-only flag at every level instead.
static func _all_read_only(v: Variant) -> bool:
	if v is Dictionary:
		if not v.is_read_only():
			return false
		for k in v:
			if not _all_read_only(v[k]):
				return false
	elif v is Array:
		if not v.is_read_only():
			return false
		for x in v:
			if not _all_read_only(x):
				return false
	return true


static func _identity(w: Dictionary) -> Array:
	var ids: Array = w.civilization.persons.keys()
	ids.sort()
	var out := []
	for id in ids:
		var p: Dictionary = w.civilization.persons[id]
		var mem := []
		for m in p.memory:
			mem.append(m.event)
		out.append({"id": id, "name": p.name, "status": p.status, "rel": p.rel, "mem": mem})
	return out


static func _draw_more(w: Dictionary) -> String:
	for i in 3:
		Commands.execute(w, {"tick": 0, "issuer": "player", "type": "arrival", "args": {"pool": "earth", "count": 10}, "seq": i})
	var ids: Array = w.civilization.persons.keys()
	ids.sort()
	var parts := PackedStringArray()
	for id in ids:
		parts.append(id + w.civilization.persons[id].role)
	return ",".join(parts)
