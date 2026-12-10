## Append-only causal history. Events are emitted into `pending` during a tick,
## receive their observers in the perception phase, then are committed.
extends RefCounted

const Ids = preload("res://sim/foundation/ids.gd")


## ev keys: type (required), place, causes, subjects, truth.
static func emit(f: Dictionary, ev: Dictionary) -> String:
	var place = ev.get("place", null)
	if place is String and place == "":
		place = null
	var rec := {
		"id": Ids.mint(f, "E"),
		"tick": f.tick,
		"type": ev.type,
		"causes": ev.get("causes", []),
		"subjects": ev.get("subjects", []),
		"place": place,
		"truth": ev.get("truth", {}),
		"observers": [],
	}
	f.pending.append(rec)
	return rec.id


static func commit(f: Dictionary) -> void:
	f.log.append_array(f.pending)
	f.pending = []


static func find(f: Dictionary, id) -> Variant:
	if id == null or not (id is String) or id.length() < 3:
		return null
	var i := int(id.substr(2)) - 1
	if i >= 0 and i < f.log.size() and f.log[i].id == id:
		return f.log[i]
	for e in f.pending:
		if e.id == id:
			return e
	return null
