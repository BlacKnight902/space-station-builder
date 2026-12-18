extends SceneTree

const World = preload("res://sim/world/world.gd")
const Scenarios = preload("res://sim/scenarios/scenarios.gd")
const Population = preload("res://sim/civilization/population.gd")
const Individual = preload("res://sim/individual/individual.gd")
const Needs = preload("res://sim/individual/needs.gd")
const Ids = preload("res://sim/foundation/ids.gd")
const Persistence = preload("res://sim/persistence/persistence.gd")

const DEFAULT_POPULATIONS := [8, 100, 250, 500]
const DEFAULT_TICKS := 300
const DEFAULT_WARMUP := 30


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var output_path := _arg(args, "--output=", "user://bench_simulation.json")
	var commit := _arg(args, "--commit=", "unknown")
	var seed_prefix := _arg(args, "--seed-prefix=", "ssb-ac15")
	var ticks := maxi(1, int(_arg(args, "--ticks=", str(DEFAULT_TICKS))))
	var warmup := maxi(0, int(_arg(args, "--warmup=", str(DEFAULT_WARMUP))))
	var populations := _populations(_arg(args, "--populations=", "8,100,250,500"))
	if populations.is_empty():
		push_error("No valid population sizes supplied.")
		quit(2)
		return

	var report := {
		"schema": 1,
		"benchmark": "ssb-simulation",
		"commit": commit,
		"godot_version": Engine.get_version_info().get("string", "unknown"),
		"os": OS.get_name(),
		"processor": OS.get_processor_name(),
		"model": OS.get_model_name(),
		"renderer": str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "unknown")),
		"resolution": "headless",
		"warmup_ticks": warmup,
		"measured_ticks": ticks,
		"seed_prefix": seed_prefix,
		"results": [],
	}

	for population_size in populations:
		var seed_text := seed_prefix
		var world := World.create(seed_text, Scenarios.founding("res://data/founding_lunar_station.json"))
		_add_synthetic_people(world, population_size)
		var initial_people: int = int(world.civilization.persons.size())
		if initial_people != population_size:
			push_error("Population setup mismatch: requested %d, created %d." % [population_size, initial_people])
			quit(5)
			return
		for i in warmup:
			World.tick(world)

		var profile := {"enabled": true, "phases_usec": {}, "phase_started_usec": {}, "ticks": 0}
		profile["observer"] = Callable(self, "_profile_phase")
		var tick_started := Time.get_ticks_usec()
		for i in ticks:
			World.tick(world, profile)
		var tick_elapsed_usec := Time.get_ticks_usec() - tick_started

		var save_started := Time.get_ticks_usec()
		var save_text: String = Persistence.save(world)
		var save_elapsed_usec := Time.get_ticks_usec() - save_started
		var load_started := Time.get_ticks_usec()
		var loaded: Dictionary = Persistence.load_text(save_text)
		var load_elapsed_usec := Time.get_ticks_usec() - load_started
		var load_hash_matches := false
		if loaded.get("ok", false):
			load_hash_matches = World.full_hash(loaded.world) == World.full_hash(world)

		var phase_ms_per_tick := {}
		for phase in profile["phases_usec"]:
			phase_ms_per_tick[phase] = float(profile["phases_usec"][phase]) / float(ticks) / 1000.0
		var active_people := 0
		for id in world.civilization.persons:
			if world.civilization.persons[id].status == "active":
				active_people += 1
		var memory_static_bytes := int(Performance.get_monitor(Performance.MEMORY_STATIC))
		var result := {
			"seed": seed_text,
			"initial_population": initial_people,
			"final_population": world.civilization.persons.size(),
			"final_active_population": active_people,
			"warmup_ticks": warmup,
			"measured_ticks": ticks,
			"average_tick_ms": float(tick_elapsed_usec) / float(ticks) / 1000.0,
			"phase_ms_per_tick": phase_ms_per_tick,
			"save_ms": float(save_elapsed_usec) / 1000.0,
			"load_ms": float(load_elapsed_usec) / 1000.0,
			"save_bytes": save_text.to_utf8_buffer().size(),
			"memory_static_bytes": memory_static_bytes,
			"process_rss_bytes": _proc_status_bytes("VmRSS:"),
			"process_peak_rss_bytes": _proc_status_bytes("VmHWM:"),
			"final_hash": World.full_hash(world),
			"load_ok": bool(loaded.get("ok", false)),
			"load_hash_matches": load_hash_matches,
		}
		report.results.append(result)
		print("AC15 population %d: %.3f ms/tick, save %.2f ms, load %.2f ms" % [
			population_size,
			result.average_tick_ms,
			result.save_ms,
			result.load_ms,
		])

	var file := FileAccess.open(output_path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write benchmark output: %s" % output_path)
		quit(3)
		return
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	print("AC15 simulation report: %s" % output_path)
	for result in report.results:
		if not result.load_ok or not result.load_hash_matches:
			push_error("Save/load verification failed at population %d." % result.initial_population)
			quit(4)
			return
	quit(0)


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


func _add_synthetic_people(world: Dictionary, target_count: int) -> void:
	var civ: Dictionary = world.civilization
	var ids: Array = Population.sorted_ids(civ)
	if ids.is_empty():
		return
	var household_ids: Array = civ.households.keys()
	household_ids.sort()
	if household_ids.is_empty():
		return
	var role_work: Dictionary = Population.names().get("roleWork", {})
	var roles: Array = role_work.keys()
	roles.sort()
	if roles.is_empty():
		return
	for index in range(ids.size(), target_count):
		var household_id := String(household_ids[index % household_ids.size()])
		var household: Dictionary = civ.households[household_id]
		var members: Array = household.get("members", [])
		var home := String(civ.persons[members[0]].home) if not members.is_empty() else "home"
		var role := String(roles[index % roles.size()])
		var id := Ids.mint(world.foundation, "P")
		var person := Individual.new_person(
			id,
			"Benchmark %04d" % index,
			role,
			String(role_work[role]),
			household_id,
			home
		)
		person.home = home
		person.location = home
		civ.persons[id] = person
		household.members.append(id)
		Needs.attach(civ.persons[id], "sleep", home, world.foundation.tick)


func _populations(value: String) -> Array:
	var out := []
	for part in value.split(","):
		var size := int(part.strip_edges())
		if size >= 8 and not out.has(size):
			out.append(size)
	out.sort()
	return out


func _arg(args: Array, prefix: String, fallback: String) -> String:
	for arg in args:
		if String(arg).begins_with(prefix):
			return String(arg).substr(prefix.length())
	return fallback


func _proc_status_bytes(key: String) -> int:
	if OS.get_name() != "Linux":
		return -1
	var file := FileAccess.open("/proc/self/status", FileAccess.READ)
	if file == null:
		return -1
	for line in file.get_as_text().split("\n"):
		if line.begins_with(key):
			var parts := line.strip_edges().split(" ", false)
			if parts.size() >= 2:
				return int(parts[1]) * 1024
	return -1
