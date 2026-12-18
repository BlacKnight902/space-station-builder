## Civilization: people, households, institutions, offstage pools, knowledge.
## It never reads the environment; it receives a frozen conditions snapshot.
extends RefCounted

const Ids = preload("res://sim/foundation/ids.gd")
const EventLog = preload("res://sim/history/event_log.gd")
const Individual = preload("res://sim/individual/individual.gd")
const Population = preload("res://sim/civilization/population.gd")
const Institutions = preload("res://sim/civilization/institutions.gd")
const Physiology = preload("res://sim/individual/physiology.gd")
const Needs = preload("res://sim/individual/needs.gd")
const Rota = preload("res://sim/civilization/rota.gd")
const Foundation = preload("res://sim/foundation/foundation.gd")
const Snapshot = preload("res://sim/contracts/snapshot.gd")
const Work = preload("res://sim/contracts/work.gd")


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
	if founding.has("life"):
		var life: Dictionary = founding.life
		civ["life"] = {"meals": int(life.get("meals", 3)), "rationEvent": null, "places": life.get("places", {}).duplicate(true), "capacity": int(life.get("capacity", 8)), "mealsTaken": 0}
		for id in pids:
			Needs.attach(civ.persons[id], "sleep", home, f.tick)
	return civ


static func _no(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}


## Build the live, privacy-minimized worker view consumed by World.
## Only operational identity, availability, location, role capability and a
## coarse work-effort value cross the domain boundary. Needs, mood, health,
## memory, relationships, personality and private activity are never copied.
static func worker_snapshots(civ: Dictionary, tick: int) -> Array:
	var out := []
	for id in Population.sorted_ids(civ):
		var p: Dictionary = civ.persons[id]
		var activity: Dictionary = p.get("activity", {})
		var location := String(p.get("location", ""))
		var role := String(p.get("role", ""))
		var capabilities := []
		if role == "engineer":
			capabilities.append("maintenance")
		var on_shift := false
		if civ.has("life"):
			on_shift = Rota.block(civ, p, tick).get("kind", "") == "work"
		var at_assigned_work: bool = bool(activity.get("kind", "") == "work" and activity.get("place", "") == location)
		var available: bool = Individual.able(p) and int(p.get("freezeUntil", 0)) <= tick and on_shift and at_assigned_work
		var effort_capacity := Needs.effort(p) if available and p.has("needs") else (4 if available else 0)
		out.append({
			"id": id,
			"status": String(p.get("status", "unknown")),
			"available": available,
			"location": location,
			"role": role,
			"capabilities": capabilities,
			"effort_capacity": effort_capacity,
		})
	return Snapshot.frozen(out)


## Civilization owns offers and authorized assignments. Tasks arrive as a
## read-only World snapshot; no physical Environment records are retained here.
static func refresh_work_offers(civ: Dictionary, tasks: Array, workers: Array, tick: int, f: Dictionary) -> Array:
	if not civ.has("workOffers"):
		civ["workOffers"] = {}
	if not civ.has("workAssignments"):
		civ["workAssignments"] = {}
	for offer_id in civ.workOffers.keys():
		if int(civ.workOffers[offer_id].get("expires_tick", -1)) < tick:
			civ.workOffers.erase(offer_id)
	var busy := {}
	for assignment_id in civ.workAssignments:
		var assignment: Dictionary = civ.workAssignments[assignment_id]
		if assignment.get("state", "") in ["assigned", "in_progress", "interrupted"]:
			busy[assignment.get("worker_id", "")] = true
	var task_ids := []
	for task in tasks:
		task_ids.append(String(task.get("id", "")))
	task_ids.sort()
	for task_id in task_ids:
		var task: Dictionary = {}
		for candidate in tasks:
			if candidate.get("id", "") == task_id:
				task = candidate
				break
		if task.is_empty() or task.get("state", "") not in ["open", "offered"]:
			continue
		var target: Dictionary = task.get("target", {})
		var capability := String(target.get("required_capability", ""))
		for worker in workers:
			var worker_id := String(worker.get("id", ""))
			if busy.has(worker_id) or worker.get("available", false) != true:
				continue
			if capability.is_empty() or not worker.get("capabilities", []).has(capability):
				continue
			if String(worker.get("location", "")) != String(task.get("location", "")):
				continue
			var already_offered := false
			for existing_id in civ.workOffers:
				var existing: Dictionary = civ.workOffers[existing_id]
				if existing.get("task_id", "") == task_id and existing.get("worker_id", "") == worker_id and existing.get("task_revision", -1) == task.get("revision", -2):
					already_offered = true
					break
			if already_offered:
				continue
			var offer_id := Ids.mint(f, "O")
			civ.workOffers[offer_id] = {
				"id": offer_id,
				"task_id": task_id,
				"worker_id": worker_id,
				"offered_tick": tick,
				"expires_tick": tick + 1,
				"task_revision": int(task.get("revision", 1)),
				"effort_limit": int(worker.get("effort_capacity", 0)),
			}
	var out := []
	var offer_ids: Array = civ.workOffers.keys()
	offer_ids.sort()
	for offer_id in offer_ids:
		out.append(civ.workOffers[offer_id])
	return Snapshot.frozen(out)


static func can_assign_work(task: Dictionary) -> bool:
	var state := String(task.get("state", ""))
	if state == "open":
		return Work.can_transition("open", "offered") and Work.can_transition("offered", "assigned")
	return Work.can_transition(state, "assigned")


## Accept an offer only through the validated command gateway. The offer and
## current worker view are revalidated at acceptance; no stale offer is trusted.
static func assign_work(civ: Dictionary, offer_id: String, task: Dictionary, workers: Array, tick: int, f: Dictionary) -> Dictionary:
	var offer = civ.get("workOffers", {}).get(offer_id, null)
	if offer == null:
		return _no("unknown-work-offer")
	var worker: Dictionary = {}
	for candidate in workers:
		if candidate.get("id", "") == offer.get("worker_id", ""):
			worker = candidate
			break
	if worker.is_empty():
		return _no("worker-unavailable")
	var offer_check := Work.validate_offer(offer, task, worker, tick)
	if not offer_check.ok:
		return offer_check
	if civ.has("workAssignments"):
		for existing_id in civ.workAssignments:
			var existing: Dictionary = civ.workAssignments[existing_id]
			if existing.get("worker_id", "") == worker.get("id", "") and existing.get("state", "") in ["assigned", "in_progress", "interrupted"]:
				return _no("worker-already-assigned")
	var assignment_id := Ids.mint(f, "A")
	var assignment := {
		"id": assignment_id,
		"offer_id": offer_id,
		"task_id": String(task.get("id", "")),
		"worker_id": String(worker.get("id", "")),
		"authorized_by": "player",
		"assigned_tick": tick,
		"task_revision": int(task.get("revision", 1)),
		"effort_limit": int(offer.get("effort_limit", 0)),
		"state": "assigned",
	}
	var assignment_check := Work.validate_assignment(assignment, offer, tick)
	if not assignment_check.ok:
		return assignment_check
	if not civ.has("workAssignments"):
		civ["workAssignments"] = {}
	civ.workAssignments[assignment_id] = assignment
	for other_offer_id in civ.workOffers.keys():
		var other_offer: Dictionary = civ.workOffers[other_offer_id]
		if other_offer.get("worker_id", "") == worker.get("id", "") or other_offer.get("task_id", "") == task.get("id", ""):
			civ.workOffers.erase(other_offer_id)
	return {"ok": true, "assignment": assignment.duplicate(true)}


## Only active commitments cross into Environment. The returned records are
## immutable and contain no Individual data.
static func assignment_snapshots(civ: Dictionary) -> Array:
	var out := []
	if not civ.has("workAssignments"):
		return Snapshot.frozen(out)
	var ids: Array = civ.workAssignments.keys()
	ids.sort()
	for id in ids:
		var assignment: Dictionary = civ.workAssignments[id]
		if assignment.get("state", "") in ["assigned", "in_progress", "interrupted"]:
			out.append(assignment)
	return Snapshot.frozen(out)


static func update_assignment(civ: Dictionary, assignment_id: String, revision: int, state: String) -> void:
	if not civ.has("workAssignments") or not civ.workAssignments.has(assignment_id):
		return
	civ.workAssignments[assignment_id].task_revision = revision
	civ.workAssignments[assignment_id].state = state


## Called only after World has accepted and committed a physical result.
static func apply_work_result(civ: Dictionary, result: Dictionary, event_id: String) -> void:
	var worker = civ.persons.get(result.get("worker_id", ""), null)
	if worker == null:
		return
	if not worker.has("workHistory"):
		worker["workHistory"] = []
	worker.workHistory.append({
		"event": event_id,
		"task_id": result.get("task_id", ""),
		"result_id": result.get("id", ""),
		"tick": int(result.get("tick", 0)),
		"outcome": result.get("outcome", ""),
	})
	if result.get("outcome", "") == "completed":
		worker["workCompleted"] = int(worker.get("workCompleted", 0)) + 1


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
	if cmd.type == "activity":
		if not civ.has("life") or not p.has("needs"):
			return _no("no-daily-life")
		if not Needs.KINDS.has(a.get("kind")):
			return _no("unknown-activity")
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
		"activity":
			var p: Dictionary = civ.persons[actor.id]
			p.activity = {"kind": a.kind, "place": a.place, "since": tick}
			p.decideAt = tick + 60


## Remembers the latest arrival, the usual explanation for crowding.
static func note_arrival(civ: Dictionary, event_id: String) -> void:
	if civ.has("life"):
		civ.life["arrivalEvent"] = event_id


## Player order: everyone in `role` (or one `person`) works the overtime pattern
## for `days` days, starting today if before 07:00, else tomorrow.
static func order_overtime(civ: Dictionary, f: Dictionary, a: Dictionary) -> Dictionary:
	if not civ.has("life"):
		return _no("no-daily-life")
	var days := int(a.get("days", 0)) if typeof(a.get("days")) in [TYPE_INT, TYPE_FLOAT] else 0
	if days < 1 or days > 14:
		return _no("bad-days")
	var targets := []
	for id in Population.sorted_ids(civ):
		var p: Dictionary = civ.persons[id]
		if p.status == "active" and p.has("needs") and (p.role == a.get("role") or id == a.get("person")):
			targets.append(id)
	if targets.is_empty():
		return _no("nobody-to-order")
	var start: int = f.tick / Foundation.DAY + (0 if f.tick % Foundation.DAY < 420 else 1)
	var ev := EventLog.emit(f, {"type": "order.overtime", "subjects": targets, "truth": {"from": start, "to": start + days, "role": a.get("role"), "person": a.get("person")}})
	for id in targets:
		civ.persons[id].overtime = {"from": start, "to": start + days, "event": ev}
	return {"ok": true}


## Player order: meals per person per day (1 to 3). Three lifts rationing.
static func order_ration(civ: Dictionary, f: Dictionary, a: Dictionary) -> Dictionary:
	if not civ.has("life"):
		return _no("no-daily-life")
	var meals := int(a.get("meals", 0)) if typeof(a.get("meals")) in [TYPE_INT, TYPE_FLOAT] else 0
	if meals < 1 or meals > 3:
		return _no("bad-meals")
	var ev := EventLog.emit(f, {"type": "order.ration", "truth": {"meals": meals}})
	civ.life.meals = meals
	civ.life.rationEvent = ev if meals < 3 else null
	return {"ok": true}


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
	if civ.has("life"):
		Needs.step(civ, cond, f, ids)
		_meals_in_care(civ, cond, f, ids)


static func perceive(civ: Dictionary, ev: Dictionary, cond: Dictionary, f: Dictionary) -> void:
	Individual.perceive(civ, ev, cond, f)


## Patients in treatment are brought their meals at the rota's mealtimes.
static func _meals_in_care(civ: Dictionary, cond: Dictionary, f: Dictionary, ids: Array) -> void:
	for id in ids:
		var p: Dictionary = civ.persons[id]
		if p.status != "active" or not p.has("needs") or p.activity.kind != "treatment" or p.location != p.activity.place:
			continue
		var b := Rota.block(civ, p, f.tick)
		if b.kind == "meal" and p.ateFor != b.end:
			Needs.eat(civ, cond, f, p, b.end)
