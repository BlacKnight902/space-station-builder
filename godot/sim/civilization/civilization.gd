## Civilization: people, households, institutions, offstage pools, knowledge.
## It never reads the environment; it receives a frozen conditions snapshot.
extends RefCounted

const Ids = preload("res://sim/foundation/ids.gd")
const EventLog = preload("res://sim/history/event_log.gd")
const Individual = preload("res://sim/individual/individual.gd")
const Population = preload("res://sim/civilization/population.gd")
const Institutions = preload("res://sim/civilization/institutions.gd")
const Physiology = preload("res://sim/individual/physiology.gd")


## founding: see data/founding_breach_slice.json
static func create(f: Dictionary, cond: Dictionary, founding: Dictionary) -> Dictionary:
	var home := ""
	for pid in cond.places:
		if cond.places[pid].kind == "home":
			home = pid
			break
	var civ := {"persons": {}, "households": {}, "institutions": {}, "offstage": {}, "inbox": [], "proposals": [], "propSeq": 0}
	var hh := Ids.mint(f, "H")
	civ.households[hh] = {"id": hh, "name": founding.household.name, "members": []}
	var pids := []
	for c in founding.crew:
		var id := Ids.mint(f, "P")
		civ.persons[id] = Individual.new_person(id, c.name, c.role, c.work, hh, home)
		civ.households[hh].members.append(id)
		pids.append(id)
	for r in founding.relationships:
		civ.persons[pids[r[0]]].rel[pids[r[1]]] = r[2]
	for spec in founding.institutions:
		Institutions.create(civ, f, spec, pids)
	for pool_id in founding.offstage:
		var spec: Dictionary = founding.offstage[pool_id]
		civ.offstage[pool_id] = {"name": spec.name, "roles": spec.roles.duplicate(), "drawn": 0}
	return civ


static func _no(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}


## Checks the actor of a command: who they are and whether they can act now.
static func validate(civ: Dictionary, cmd: Dictionary, tick: int) -> Dictionary:
	var a: Dictionary = cmd.get("args", {})
	if cmd.type == "assign-office":
		if Institutions.find_office(civ, a.get("office")) == null:
			return _no("unknown-office")
		var h = civ.persons.get(a.get("holder"), null)
		if h == null:
			return _no("unknown-person")
		if not Individual.able(h):
			return _no("actor-dead" if h.status == "dead" else "actor-incapacitated")
		return {"ok": true, "actor": {"kind": "player"}}
	var pid = a.get("person") if cmd.issuer == "player" else cmd.issuer
	if pid == null and cmd.issuer == "player":
		return {"ok": true, "actor": {"kind": "player"}}
	var p = civ.persons.get(pid, null)
	if p == null:
		return _no("unknown-person")
	if p.status == "dead":
		return _no("actor-dead")
	if p.status != "active":
		return _no("actor-not-present")
	if p.health < 30:
		return _no("actor-incapacitated")
	if p.freezeUntil > tick:
		return _no("actor-frozen-in-panic")
	var actor := {"kind": "person", "id": pid, "location": p.location}
	if cmd.type == "carry":
		var tg = civ.persons.get(a.get("target"), null)
		if tg == null or tg.status != "active" or tg.health >= 30:
			return _no("target-not-incapacitated")
		return {"ok": true, "actor": actor, "targetAt": tg.location}
	return {"ok": true, "actor": actor}


static func apply(civ: Dictionary, cmd: Dictionary, actor: Dictionary, tick: int) -> void:
	var a: Dictionary = cmd.get("args", {})
	match cmd.type:
		"move":
			var p: Dictionary = civ.persons[actor.id]
			p.location = a.to
			p.nextMove = tick + 5
		"carry":
			var p: Dictionary = civ.persons[actor.id]
			civ.persons[a.target].location = p.location
			p.nextMove = tick + 8
		"assign-office":
			Institutions.find_office(civ, a.office).office.holder = a.holder


## One step of society: knowledge arrives and bodies respond. Decisions are
## made afterwards by the agency layer, which the World calls.
static func step(civ: Dictionary, cond: Dictionary, f: Dictionary) -> void:
	var tick: int = f.tick
	var ids := Population.sorted_ids(civ)
	var due := []
	var later := []
	for item in civ.inbox:
		if item.at <= tick:
			due.append(item)
		else:
			later.append(item)
	civ.inbox = later
	for item in due:
		var p = civ.persons.get(item.person, null)
		var ev = EventLog.find(f, item.event)
		if p != null and ev != null and p.status == "active":
			Individual.remember(p, item, ev, f, tick)
	Physiology.step(civ, cond, f, ids)


static func perceive(civ: Dictionary, ev: Dictionary, cond: Dictionary, f: Dictionary) -> void:
	Individual.perceive(civ, ev, cond, f)
