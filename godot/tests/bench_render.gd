extends SceneTree

const MainScene = preload("res://presentation/app/main.tscn")
const CrewFigure = preload("res://presentation/crew/crew_figure.gd")

const WIDTH := 1280
const HEIGHT := 720
const DEFAULT_WARMUP_FRAMES := 120
const DEFAULT_SAMPLE_FRAMES := 300
const ROLES := ["engineer", "botanist", "scientist", "medic", "commander", "technician"]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var output_path := _arg(args, "--output=", "user://bench_render.json")
	var commit := _arg(args, "--commit=", "unknown")
	var warmup_frames := maxi(0, int(_arg(args, "--warmup-frames=", str(DEFAULT_WARMUP_FRAMES))))
	var sample_frames := maxi(30, int(_arg(args, "--sample-frames=", str(DEFAULT_SAMPLE_FRAMES))))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(WIDTH, HEIGHT))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0

	var main: Variant = MainScene.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.clock.paused = true
	var actual_window_size: Vector2i = DisplayServer.window_get_size()

	var place_id := ""
	for place in main.station.places:
		if String(place.get("name", "")).to_lower() == "greenhouse":
			place_id = String(place.id)
			break
	if place_id.is_empty() and not main.station.places.is_empty():
		place_id = String(main.station.places[0].id)
	if place_id.is_empty():
		push_error("The lunar station has no renderable room.")
		quit(2)
		return

	# Benchmark-only fixture setup. Production presentation continues to use Session read models;
	# this harness places the eight simulated people together so AC14 measures the exact 8-person load.
	var sim_world: Dictionary = main.session._world
	for person_id in sim_world.civilization.persons:
		var person: Dictionary = sim_world.civilization.persons[person_id]
		person.location = place_id
		person.activity = {"kind": "work", "place": place_id, "since": sim_world.foundation.tick}
	main.refresh()

	var transition_started := Time.get_ticks_usec()
	main.open_room(place_id)
	await process_frame
	var first_transition_ms := float(Time.get_ticks_usec() - transition_started) / 1000.0
	var room: Variant = main.room_views[place_id]
	var actual_occupants := int(main.rooms[place_id].occupants.size())
	var eight_frames: Dictionary = await _sample_room(room, 8, warmup_frames, sample_frames, false)
	eight_frames["actual_simulated_occupants"] = actual_occupants

	var thirty_frames: Dictionary = await _sample_room(room, 30, warmup_frames, sample_frames, true)
	main.close_room()
	await process_frame
	var overview_frames: Dictionary = await _sample_frames(warmup_frames, sample_frames)

	var cached_transition_started := Time.get_ticks_usec()
	main.open_room(place_id)
	await process_frame
	var cached_transition_ms := float(Time.get_ticks_usec() - cached_transition_started) / 1000.0

	var report := {
		"schema": 1,
		"benchmark": "ssb-render",
		"commit": commit,
		"godot_version": Engine.get_version_info().get("string", "unknown"),
		"os": OS.get_name(),
		"processor": OS.get_processor_name(),
		"model": OS.get_model_name(),
		"renderer": str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "unknown")),
		"resolution": [actual_window_size.x, actual_window_size.y],
		"target_resolution": [WIDTH, HEIGHT],
		"vsync": "disabled",
		"warmup_frames": warmup_frames,
		"sample_frames": sample_frames,
		"room": place_id,
		"room_transition_ms": {
			"first_build": first_transition_ms,
			"cached_revisit": cached_transition_ms,
		},
		"interior_8": eight_frames,
		"interior_30_synthetic": thirty_frames,
		"overview": overview_frames,
		"memory": {
			"static_bytes": int(Performance.get_monitor(Performance.MEMORY_STATIC)),
			"process_rss_bytes": _proc_status_bytes("VmRSS:"),
			"process_peak_rss_bytes": _proc_status_bytes("VmHWM:"),
		},
	}

	var file := FileAccess.open(output_path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write render benchmark output: %s" % output_path)
		quit(3)
		return
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	print("AC14 render report: %s" % output_path)
	print("8 figures: %.2f FPS; 30 synthetic: %.2f FPS; overview: %.2f FPS" % [
		eight_frames.average_fps,
		thirty_frames.average_fps,
		overview_frames.average_fps,
	])
	print("Room transition: %.2f ms first, %.2f ms cached; process RSS %.1f MB" % [
		first_transition_ms,
		cached_transition_ms,
		float(report.memory.process_rss_bytes) / 1048576.0,
	])
	quit(0)


func _sample_room(room: Variant, figure_count: int, warmup_frames: int, sample_frames: int, synthetic: bool) -> Dictionary:
	if synthetic:
		_clear_figures(room)
		_add_figures(room, figure_count)
	else:
		# The founding lunar scenario starts its eight named crew in the home room.
		# Keep the actual simulation figures for the 8-person acceptance run.
		pass
	await process_frame
	var sample: Dictionary = await _sample_frames(warmup_frames, sample_frames)
	sample["rendered_figures"] = room.figures.size()
	sample["synthetic_figures"] = synthetic
	return sample


func _clear_figures(room: Variant) -> void:
	var ids: Array = room.figures.keys()
	for id in ids:
		var figure: Node = room.figures[id]
		figure.queue_free()
	room.figures.clear()


func _add_figures(room: Variant, count: int) -> void:
	for index in count:
		var id := "BENCH-%03d" % index
		var figure = CrewFigure.new()
		room.add_child(figure)
		figure.gravity = room.gravity
		figure.build(id, "Synthetic %02d" % (index + 1), ROLES[index % ROLES.size()])
		var columns := 5
		var rows := maxi(1, ceili(float(count) / float(columns)))
		var column := index % columns
		var row := int(index / columns)
		var x := -1.3 + float(column) * 0.65
		var z := -float(rows - 1) * 0.55 + float(row) * 1.1
		figure.show_state(Vector2(x, z), "work", 100, 0.0)
		figure.snap()
		room.figures[id] = figure


func _sample_frames(warmup_frames: int, sample_frames: int) -> Dictionary:
	for i in warmup_frames:
		await process_frame
	var samples_usec: Array[int] = []
	var previous := Time.get_ticks_usec()
	for i in sample_frames:
		await process_frame
		var now := Time.get_ticks_usec()
		samples_usec.append(maxi(1, now - previous))
		previous = now
	var total_usec := 0
	var max_usec := 0
	for sample in samples_usec:
		total_usec += sample
		max_usec = maxi(max_usec, sample)
	var sorted := samples_usec.duplicate()
	sorted.sort()
	var p95_index := clampi(int(ceil(float(sorted.size()) * 0.95)) - 1, 0, sorted.size() - 1)
	return {
		"frames": sample_frames,
		"average_fps": float(samples_usec.size()) * 1000000.0 / float(maxi(1, total_usec)),
		"p95_frame_ms": float(sorted[p95_index]) / 1000.0,
		"worst_frame_ms": float(max_usec) / 1000.0,
		"static_memory_bytes": int(Performance.get_monitor(Performance.MEMORY_STATIC)),
		"process_rss_bytes": _proc_status_bytes("VmRSS:"),
		"process_peak_rss_bytes": _proc_status_bytes("VmHWM:"),
	}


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
