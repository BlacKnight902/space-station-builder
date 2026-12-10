## Environment profiles: the capabilities, layout and constraints of a location,
## loaded from data so new places need no code.
extends RefCounted

const JsonData = preload("res://sim/persistence/json_data.gd")

static var _cache: Dictionary = {}


static func all() -> Dictionary:
	if _cache.is_empty():
		_cache = JsonData.read_file("res://data/profiles.json")
	return _cache


static func get_profile(id: String) -> Variant:
	return all().get(id, null)
