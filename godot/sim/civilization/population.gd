## Population: who exists, where they are, households, arrivals and departures.
## Offstage pools are aggregates that only ever produce individuals.
extends RefCounted

const Ids = preload("res://sim/foundation/ids.gd")
const Rng = preload("res://sim/foundation/rng.gd")
const Individual = preload("res://sim/individual/individual.gd")
const JsonData = preload("res://sim/persistence/json_data.gd")
const Needs = preload("res://sim/individual/needs.gd")

static var _names: Dictionary = {}


static func names() -> Dictionary:
	if _names.is_empty():
		_names = JsonData.read_file("res://data/names.json")
	return _names


static func sorted_ids(civ: Dictionary) -> Array:
	var k: Array = civ.persons.keys()
	k.sort()
	return k


## Snapshot for the environment: living people per place.
static func occupancy(civ: Dictionary) -> Dictionary:
	var count := {}
	var ids := {}
	for id in sorted_ids(civ):
		var p: Dictionary = civ.persons[id]
		if p.status != "active":
			continue
		count[p.location] = int(count.get(p.location, 0)) + 1
		if not ids.has(p.location):
			ids[p.location] = []
		ids[p.location].append(id)
	return {"count": count, "ids": ids}


## Snapshot for the environment: effort spent this minute, per place. Engineers'
## effort maintains equipment; everyone else's grows food where that is the work.
static func labour(civ: Dictionary, excluded_worker_ids: Dictionary = {}) -> Dictionary:
	var out := {}
	for id in sorted_ids(civ):
		var p: Dictionary = civ.persons[id]
		if excluded_worker_ids.has(id):
			continue
		if p.status != "active" or not p.has("needs") or p.activity.kind != "work" or p.location != p.activity.place:
			continue
		if not out.has(p.location):
			out[p.location] = {"maint": 0, "grow": 0}
		out[p.location]["maint" if p.role == "engineer" else "grow"] += Needs.effort(p)
	return out


## Meals eaten since the environment last counted them; resets the count.
static func take_meals(civ: Dictionary) -> int:
	var n: int = civ.life.mealsTaken
	civ.life.mealsTaken = 0
	return n


static func relocate(civ: Dictionary, mapping: Dictionary) -> void:
	for id in sorted_ids(civ):
		var p: Dictionary = civ.persons[id]
		if mapping.has(p.location):
			p.location = mapping[p.location]
		if p.has("activity") and mapping.has(p.activity.place):
			p.activity.place = mapping[p.activity.place]


## Draws `count` people from an offstage pool without replacement.
static func arrive(civ: Dictionary, f: Dictionary, pool_id: String, count: int, dock: String) -> Array:
	var pool: Dictionary = civ.offstage[pool_id]
	var nm := names()
	var out := []
	for k in count:
		var roles: Array = pool.roles.keys()
		roles.sort()
		var total := 0
		for r in roles:
			total += int(pool.roles[r])
		var x := Rng.next(f, "offstage.earth", total)
		var role: String = roles[0]
		for r in roles:
			if x < pool.roles[r]:
				role = r
				break
			x -= pool.roles[r]
		pool.roles[role] -= 1
		pool.drawn += 1
		var first: String = nm.first[Rng.next(f, "offstage.earth", nm.first.size())]
		var last: String = nm.last[Rng.next(f, "offstage.earth", nm.last.size())]
		var id := Ids.mint(f, "P")
		var hh_keys: Array = civ.households.keys()
		hh_keys.sort()
		var hh: String = hh_keys[0]
		civ.persons[id] = Individual.new_person(id, first + " " + last, role, nm.roleWork[role], hh, dock)
		civ.households[hh].members.append(id)
		if civ.has("life"):
			Needs.attach(civ.persons[id], "private", dock, f.tick)
		out.append({"id": id, "role": role})
	return out
