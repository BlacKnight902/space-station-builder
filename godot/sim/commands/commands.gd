## Command validation and execution. Every change of intent, from the player or
## from an agent, passes through here: the actor is checked by Civilization, the
## action by Environment, and a rejection is recorded as an event, never thrown.
extends RefCounted

const EventLog = preload("res://sim/history/event_log.gd")
const Env = preload("res://sim/environment/environment.gd")
const Profiles = preload("res://sim/environment/profiles.gd")
const Systems = preload("res://sim/environment/systems.gd")
const Civilization = preload("res://sim/civilization/civilization.gd")
const Population = preload("res://sim/civilization/population.gd")
const Work = preload("res://sim/contracts/work.gd")

const ENV_CMDS := ["door", "move", "carry", "repair"]


## Records a player command for the next tick, discarding any recorded future.
## Queues a player command for the next tick. Commands already queued for the next
## tick are kept, so several orders given in one paused minute all happen, in the
## order given. Commands further in the future (a replayed log) are dropped: issuing
## a new command starts a new branch of history.
## Deliberate divergence from the JS reference (sim.js line 503), which kept only
## ticks <= now, so a second order in the same minute replaced the first.
## Owner decision, 2026-12-10 ("Yes, fix and continue").
static func issue(w: Dictionary, type: String, args: Dictionary) -> Dictionary:
	var f: Dictionary = w.foundation
	var kept := []
	for c in f.commandLog:
		if c.tick <= f.tick + 1:
			kept.append(c)
	f.commandLog = kept
	var c := {"tick": f.tick + 1, "issuer": "player", "type": type, "args": args.duplicate(true), "seq": kept.size()}
	f.commandLog.append(c)
	return c


static func _reject(w: Dictionary, c: Dictionary, reason: String, subjects: Array) -> Dictionary:
	EventLog.emit(w.foundation, {"type": "command.rejected", "subjects": subjects, "truth": {"command": c.type, "args": c.get("args", {}), "issuer": c.issuer, "reason": reason}})
	return {"ok": false, "reason": reason}


static func execute(w: Dictionary, c: Dictionary) -> Dictionary:
	var f: Dictionary = w.foundation
	var civ: Dictionary = w.civilization
	var a: Dictionary = c.get("args", {})
	if c.type == "relocate":
		var prof = Profiles.get_profile(str(a.get("profile", "")))
		if prof == null:
			return _reject(w, c, "unknown-profile", [])
		if a.profile == w.environment.profile:
			return _reject(w, c, "already-there", [])
		var old_cond := Env.conditions(w.environment)
		var home := ""
		for pl in prof.places:
			if pl.kind == "home":
				home = pl.id
				break
		var mapping := {}
		for pid in old_cond.places:
			var target := home
			for pl in prof.places:
				if pl.kind == old_cond.places[pid].kind:
					target = pl.id
					break
			mapping[pid] = target
		var old_env: Dictionary = w.environment
		w.environment = Env.create(a.profile)
		Systems.carry(old_env, w.environment)
		Population.relocate(civ, mapping)
		EventLog.emit(f, {"type": "society.relocated", "truth": {"from": old_cond.profile, "to": a.profile, "mapping": mapping}})
		return {"ok": true}
	if c.type == "arrival":
		var pool_id: String = a.get("pool", "earth")
		if not civ.offstage.has(pool_id):
			return _reject(w, c, "unknown-pool", [])
		var n := int(a.get("count", 0)) if typeof(a.get("count")) in [TYPE_INT, TYPE_FLOAT] else 0
		if n < 1 or n > 10:
			return _reject(w, c, "bad-count", [])
		var out := Population.arrive(civ, f, pool_id, n, w.environment.dock)
		var ids := []
		var roles := []
		for o in out:
			ids.append(o.id)
			roles.append(o.role)
		var arrived := EventLog.emit(f, {"type": "crew.arrived", "place": w.environment.dock, "subjects": ids, "truth": {"pool": pool_id, "roles": roles}})
		Civilization.note_arrival(civ, arrived)
		return {"ok": true}
	if c.type == "overtime" or c.type == "ration":
		if c.issuer != "player":
			return _reject(w, c, "player-only", [c.issuer])
		var r := Civilization.order_overtime(civ, f, a) if c.type == "overtime" else Civilization.order_ration(civ, f, a)
		return r if r.ok else _reject(w, c, r.reason, [])
	if c.type == "work-assign":
		if c.issuer != "player":
			return _reject(w, c, "player-only", [c.issuer])
		if not w.environment.has("systems") or not w.environment.systems.has("work"):
			return _reject(w, c, "work-system-disabled", [])
		var offer_id := String(a.get("offer_id", ""))
		var offer = civ.get("workOffers", {}).get(offer_id, null)
		if offer == null:
			return _reject(w, c, "unknown-work-offer", [])
		var task = w.environment.systems.work.tasks.get(offer.get("task_id", ""), null)
		if task == null:
			return _reject(w, c, "unknown-work-task", [])
		var can_assign := false
		if task.get("state", "") == "open":
			can_assign = Work.can_transition("open", "offered") and Work.can_transition("offered", "assigned")
		else:
			can_assign = Work.can_transition(String(task.get("state", "")), "assigned")
		if not can_assign:
			return _reject(w, c, "task-not-assignable", [])
		var worker_views := Civilization.worker_snapshots(civ, f.tick)
		var assigned := Civilization.assign_work(civ, offer_id, task, worker_views, f.tick, f)
		if not assigned.ok:
			return _reject(w, c, assigned.reason, [String(offer.get("worker_id", ""))])
		var assignment: Dictionary = assigned.assignment
		task.state = "assigned"
		task.assignment_id = assignment.id
		EventLog.emit(f, {"type": "work.assignment.created", "place": task.get("location", null), "subjects": [assignment.worker_id], "causes": task.get("causes", []).duplicate(), "truth": {"task": task.id, "assignment": assignment.id, "authorizedBy": assignment.authorized_by}})
		return {"ok": true, "assignment_id": assignment.id}
	var cv := Civilization.validate(civ, c, f.tick)
	if not cv.ok:
		var subj := []
		if c.issuer != "player":
			subj = [c.issuer]
		elif a.get("person") != null:
			subj = [a.person]
		return _reject(w, c, cv.reason, subj)
	var actor: Dictionary = cv.actor
	var actor_subj := [actor.id] if actor.has("id") else []
	if ENV_CMDS.has(c.type):
		var args := a
		if c.type == "carry":
			args = a.duplicate()
			args["targetAt"] = cv.targetAt
		var ev := Env.validate(w.environment, {"type": c.type, "args": args}, actor)
		if not ev.ok:
			return _reject(w, c, ev.reason, actor_subj)
	var by: String = "player" if actor.kind == "player" else actor.id
	match c.type:
		"door":
			var d: Dictionary = w.environment.doors[a.door]
			var occ := Population.occupancy(civ)
			var sealed: String = d.a if w.environment.places[d.a].breach != null else (d.b if w.environment.places[d.b].breach != null else d.a)
			var pl: Dictionary = w.environment.places[sealed]
			Env.apply(w.environment, c, actor, f)
			var opening := bool(a.get("open", false))
			var causes := []
			if pl.breach != null:
				causes = [pl.breach.lowEvent if pl.breach.lowEvent != null else pl.breach.event]
			EventLog.emit(f, {
				"type": "door.opened" if opening else "door.closed",
				"place": actor.location if actor.kind == "person" else sealed,
				"subjects": actor_subj, "causes": causes,
				"truth": {"door": a.door, "by": by, "sealedPlace": sealed, "occupants": [] if opening else occ.ids.get(sealed, []).duplicate(), "breach": pl.breach != null},
			})
			return {"ok": true}
		"repair":
			Env.apply(w.environment, c, actor, f)
			return {"ok": true}
		"move":
			Civilization.apply(civ, c, actor, f.tick)
			EventLog.emit(f, {"type": "person.moved", "place": a.to, "subjects": [actor.id], "truth": {"from": actor.location, "to": a.to, "orderedBy": by}})
			return {"ok": true}
		"carry":
			Civilization.apply(civ, c, actor, f.tick)
			EventLog.emit(f, {"type": "person.carried", "place": actor.location, "subjects": [actor.id, a.target], "truth": {"from": cv.targetAt, "to": actor.location}})
			return {"ok": true}
		"activity":
			if actor.kind != "person":
				return _reject(w, c, "needs-a-person", [])
			if not w.environment.places.has(a.get("place", "")):
				return _reject(w, c, "unknown-place", actor_subj)
			Civilization.apply(civ, c, actor, f.tick)
			return {"ok": true}
		"assign-office":
			Civilization.apply(civ, c, actor, f.tick)
			EventLog.emit(f, {"type": "office.assigned", "subjects": [a.holder], "truth": {"office": a.office, "holder": a.holder, "by": by}})
			return {"ok": true}
	return _reject(w, c, "unknown-command", [])
