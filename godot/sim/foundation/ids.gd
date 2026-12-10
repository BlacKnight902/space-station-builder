## Identity registry: ids are minted once, never reused, never derived from position.
extends RefCounted


static func mint(f: Dictionary, kind: String) -> String:
	f.ids[kind] = int(f.ids.get(kind, 0)) + 1
	return "%s-%04d" % [kind, f.ids[kind]]
