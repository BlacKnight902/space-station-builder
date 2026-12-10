## Saving and restoring. A save is the complete world state plus a format version;
## nothing is rebuilt on load, so a loaded world continues exactly as it would have.
## The file format is shared with the JavaScript reference.
extends RefCounted

const Foundation = preload("res://sim/foundation/foundation.gd")
const Canon = preload("res://sim/foundation/canon.gd")
const JsonData = preload("res://sim/persistence/json_data.gd")


static func save(w: Dictionary) -> String:
	return Canon.canon({"format": Foundation.FORMAT_VERSION, "savedAtTick": w.foundation.tick, "state": {"format": w.format, "foundation": w.foundation, "environment": w.environment, "civilization": w.civilization}})


## The same save with a header (ADR-0014): format, game version, tick, seed, scenario
## and a hash of the data it was made from. Loaders that do not know the header ignore it.
static func save_with_header(w: Dictionary, header: Dictionary) -> String:
	return Canon.canon({"format": Foundation.FORMAT_VERSION, "savedAtTick": w.foundation.tick, "header": header, "state": {"format": w.format, "foundation": w.foundation, "environment": w.environment, "civilization": w.civilization}})


## Returns {ok, world, header} or {ok: false, error}. header is {} for saves without one.
static func load_text(text: String) -> Dictionary:
	var data = JsonData.parse(text)
	if typeof(data) != TYPE_DICTIONARY or not data.has("state"):
		return {"ok": false, "error": "Not a Space Station Builder save."}
	if data.get("format") != Foundation.FORMAT_VERSION:
		return {"ok": false, "error": "Save format %s is not supported by this build (expects %d)." % [str(data.get("format")), Foundation.FORMAT_VERSION]}
	return {"ok": true, "world": data.state, "header": data.get("header", {})}
