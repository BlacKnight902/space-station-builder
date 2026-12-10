## Every place reference in presentation goes through here (ADR-0012 rule 4).
## Today a place is its simulation id within the one habitat. When habitats are
## added (ADR-0008 option A) this becomes {habitat, place} in one place.
extends RefCounted


static func key(place: Variant) -> String:
	return "" if place == null else str(place)


static func same(a: Variant, b: Variant) -> bool:
	return key(a) == key(b)
