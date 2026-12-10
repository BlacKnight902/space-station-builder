## Scenario data: founding conditions and scripted hazards. Kept out of World so
## the composition root carries no hard-coded scenario.
extends RefCounted

const JsonData = preload("res://sim/persistence/json_data.gd")

const DEFAULT_FOUNDING := "res://data/founding_breach_slice.json"


static func founding(path: String = DEFAULT_FOUNDING) -> Dictionary:
	return JsonData.read_file(path)


## Player command scripts shared with the JavaScript reference.
static func shared() -> Dictionary:
	return JsonData.read_file(ProjectSettings.globalize_path("res://").path_join("../reference/scenarios/scenarios.json").simplify_path())


static func command_log(s: Dictionary) -> Array:
	var out := []
	for i in s.commands.size():
		var c: Dictionary = s.commands[i]
		out.append({"tick": c.tick, "issuer": "player", "type": c.type, "args": c.args.duplicate(true), "seq": i})
	return out
