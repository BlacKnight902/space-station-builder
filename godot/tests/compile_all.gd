## Loads every script under sim/, presentation/ and tests/ and reports any that fail to compile.
## Usage: godot --headless --path godot -s tests/compile_all.gd
extends SceneTree


func _init() -> void:
	var bad := 0
	var files := []
	for dir in ["res://sim", "res://presentation", "res://tests"]:
		_collect(dir, files)
	for path in files:
		if path == get_script().resource_path:
			continue
		var s = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		if s == null or not s.can_instantiate():
			print("COMPILE FAIL ", path)
			bad += 1
	print("%d scripts, %d failed" % [files.size(), bad])
	quit(1 if bad else 0)


func _collect(dir: String, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_collect(dir.path_join(d), out)
