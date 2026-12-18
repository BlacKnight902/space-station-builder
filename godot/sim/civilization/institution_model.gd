## Deterministic institutional capacity and population accounting primitives.
## This does not prescribe social values, fertility rates or political structures.
extends RefCounted

const MAX_COUNT := 1000000000


static func task_capacity(limits: Dictionary) -> Dictionary:
	var required := ["qualified_people_hours", "equipment_capacity", "materials_capacity", "energy_capacity", "information_capacity", "authority_capacity"]
	var capacity := MAX_COUNT
	for key in required:
		if not limits.has(key) or typeof(limits[key]) != TYPE_INT:
			return {"ok": false, "reason": "missing-or-non-integer-capacity"}
		var value: int = int(limits[key])
		if value < 0 or value > MAX_COUNT:
			return {"ok": false, "reason": "capacity-out-of-range"}
		capacity = mini(capacity, value)
	return {"ok": true, "task_capacity": capacity}


static func population_balance(population: int, births: int, deaths: int, arrivals: int, departures: int) -> Dictionary:
	if population < 0 or population > MAX_COUNT or births < 0 or births > MAX_COUNT or deaths < 0 or deaths > MAX_COUNT or arrivals < 0 or arrivals > MAX_COUNT or departures < 0 or departures > MAX_COUNT:
		return {"ok": false, "reason": "invalid-population-flow"}
	var next_population: int = population + births - deaths + arrivals - departures
	if next_population < 0 or next_population > MAX_COUNT:
		return {"ok": false, "reason": "population-balance-out-of-range"}
	return {
		"ok": true,
		"population": next_population,
		"change": births - deaths + arrivals - departures,
	}
