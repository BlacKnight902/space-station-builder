## JSON helpers for simulation data. JSON has one number type and Godot parses
## every number as float; the simulation is integer-only, so whole floats become
## ints on the way in. A fractional number is rejected: it cannot be simulation state.
extends RefCounted


static func normalize(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			assert(v == floor(v), "Fractional number in simulation data: %s" % v)
			return int(v)
		TYPE_ARRAY:
			var out := []
			for item in v:
				out.append(normalize(item))
			return out
		TYPE_DICTIONARY:
			var out := {}
			for k in v:
				out[k] = normalize(v[k])
			return out
	return v


static func parse(text: String) -> Variant:
	var json := JSON.new()
	var err := json.parse(text)
	if err != OK:
		push_error("JSON parse error at line %d: %s" % [json.get_error_line(), json.get_error_message()])
		return null
	return normalize(json.data)


static func read_file(path: String) -> Variant:
	var fa := FileAccess.open(path, FileAccess.READ)
	if fa == null:
		push_error("Cannot open " + path)
		return null
	return parse(fa.get_as_text())
