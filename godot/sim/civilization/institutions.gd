## Institutions: durable organisations with offices, rules and holders.
## They decide nothing themselves; people decide while holding their offices.
extends RefCounted

const Ids = preload("res://sim/foundation/ids.gd")


static func create(civ: Dictionary, f: Dictionary, spec: Dictionary, person_ids: Array) -> String:
	var id := Ids.mint(f, "I")
	var offices := {}
	for o in spec.offices:
		var office := {}
		for k in o:
			office[k] = o[k]
		office.holder = person_ids[o.holder]
		offices[o.id] = office
	civ.institutions[id] = {"id": id, "name": spec.name, "kind": spec.kind, "offices": offices, "rules": spec.rules.duplicate()}
	return id


static func find_office(civ: Dictionary, office_id) -> Variant:
	for iid in _sorted(civ.institutions):
		var inst: Dictionary = civ.institutions[iid]
		if inst.offices.has(office_id):
			return {"institution": inst, "office": inst.offices[office_id]}
	return null


## The first door-warden office a person holds, with its institution, or null.
static func warden_post(civ: Dictionary, person_id: String) -> Variant:
	for iid in _sorted(civ.institutions):
		var inst: Dictionary = civ.institutions[iid]
		for oid in _sorted(inst.offices):
			var o: Dictionary = inst.offices[oid]
			if o.holder == person_id and o.has("door") and o.has("guards"):
				return {"institution": inst, "office": o}
	return null


static func _sorted(d: Dictionary) -> Array:
	var k := d.keys()
	k.sort()
	return k
