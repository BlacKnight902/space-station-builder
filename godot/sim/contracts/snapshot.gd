## Read-only snapshots passed between Environment and Civilization.
## Godot has no deep freeze, so a snapshot is a deep copy made read-only at every
## level; a module that tries to write into one gets an engine error and no change.
extends RefCounted


static func frozen(v: Variant) -> Variant:
	match typeof(v):
		TYPE_DICTIONARY:
			var out := {}
			for k in v:
				out[k] = frozen(v[k])
			out.make_read_only()
			return out
		TYPE_ARRAY:
			var out := []
			for item in v:
				out.append(frozen(item))
			out.make_read_only()
			return out
	return v
