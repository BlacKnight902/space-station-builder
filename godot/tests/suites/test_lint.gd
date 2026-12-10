## Static architecture rules, checked on the source.
## 1. Module dependencies: each folder under sim/ may preload only the folders listed.
## 2. Determinism: no floats, wall clocks, engine randomness or OS calls in sim/.
## 3. Presentation reaches the simulation only through world/, commands/ (via World), history/ and persistence/.
extends RefCounted

const H = preload("res://tests/harness.gd")

var fast := false
var completed := false

## The dependency rules. This table is the module dependency diagram in code;
## docs/architecture/ARCHITECTURE.md draws the same graph.
const ALLOWED := {
	"foundation": ["foundation"],
	"persistence": ["persistence", "foundation"],
	"history": ["history", "foundation"],
	"contracts": ["contracts"],
	"environment": ["environment", "foundation", "history", "persistence"],
	"individual": ["individual", "foundation", "history", "contracts"],
	"civilization": ["civilization", "individual", "foundation", "history", "persistence", "contracts"],
	"agency": ["agency", "individual", "civilization", "foundation", "history", "contracts"],
	"commands": ["commands", "environment", "civilization", "foundation", "history"],
	"scenarios": ["scenarios", "persistence"],
	"world": ["world", "commands", "agency", "civilization", "environment", "individual", "contracts", "history", "persistence", "scenarios", "foundation"],
	"presentation": ["presentation", "world", "history", "persistence", "scenarios", "foundation"],
}

## Patterns that would make the simulation depend on the machine, the clock or engine randomness.
const BANNED := [
	["float literal", "(?<![\\w.])\\d+\\.\\d+"],
	["float type", "\\bfloat\\b"],
	["engine randomness", "\\b(randf|randi|randf_range|randi_range|randomize|RandomNumberGenerator|seed)\\s*\\("],
	["wall clock", "\\b(Time|OS)\\."],
	["float maths", "\\b(sqrt|pow|sin|cos|tan|atan2|exp|log|lerp|fposmod|snapped|roundf|floorf|ceilf)\\s*\\("],
	["unordered iteration source", "\\.values\\(\\)"],
	["scene tree access", "\\b(get_tree|get_node|Engine\\.get_main_loop)\\b"],
]
## Files allowed to name floats, because their job is to keep floats out.
const FLOAT_GUARDS := ["res://sim/persistence/json_data.gd", "res://sim/foundation/canon.gd"]


func run(t) -> void:
	var files := []
	_collect("res://sim", files)
	_collect("res://presentation", files)
	var dep_re := RegEx.create_from_string("preload\\(\"res://(sim|presentation)/?([a-z_]*)/")
	var comment_re := RegEx.create_from_string("(?m)^\\s*##?.*$")
	t.begin("module dependencies")
	var edges := {}
	for path in files:
		var module := _module_of(path)
		if not ALLOWED.has(module):
			t.check(false, "%s belongs to a known module" % path)
			continue
		var src := FileAccess.get_file_as_string(path)
		for m in dep_re.search_all(src):
			var target: String = "presentation" if m.get_string(1) == "presentation" else m.get_string(2)
			if target == "":
				continue
			edges["%s -> %s" % [module, target]] = true
			t.check(ALLOWED[module].has(target), "%s may not depend on %s" % [path.get_file(), target], path)
	t.check(not edges.has("environment -> civilization") and not edges.has("civilization -> environment"), "Environment and Civilization never import each other")
	t.check(not edges.has("civilization -> agency"), "Civilization does not call agency (World does)")
	t.begin("determinism bans in sim/")
	var n := 0
	for path in files:
		if not path.begins_with("res://sim/"):
			continue
		var src := comment_re.sub(FileAccess.get_file_as_string(path), "", true)
		src = RegEx.create_from_string("\"(?:[^\"\\\\]|\\\\.)*\"").sub(src, "\"\"", true)
		for rule in BANNED:
			if rule[0] in ["float type", "float literal", "float maths"] and FLOAT_GUARDS.has(path):
				continue
			var hit = RegEx.create_from_string(rule[1]).search(src)
			n += 1
			t.check(hit == null, "%s: no %s" % [path.trim_prefix("res://"), rule[0]], hit.get_string() if hit else "")
	t.check(n > 50, "lint actually scanned the simulation sources", str(n))
	completed = true

func _module_of(path: String) -> String:
	if path.begins_with("res://presentation/"):
		return "presentation"
	return path.trim_prefix("res://sim/").get_slice("/", 0)


func _collect(dir: String, out: Array) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_collect(dir.path_join(d), out)
