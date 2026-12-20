## World: the composition root. It owns the tick order and is the only module
## that talks to both Environment and Civilization, passing each a snapshot of
## the other. Commands from the player and from agents share one pipeline.

## Tick order preserves the frozen reference path when work exchange is disabled:
##   1. due player commands + last tick's agent proposals, player first
##   2. optional work-task preparation and immutable worker/task/assignment snapshots
##   3. Environment.step with a frozen occupancy snapshot
##   4. frozen conditions snapshot
##   5. optional Environment physical proposals; World validates, orders and commits
##   6. Civilization.step: knowledge arrives, bodies respond
##   7. agency: each able person proposes at most one command (for next tick)
##   8. perception of this tick's events, then commit to history
extends RefCounted

const Foundation = preload("res://sim/foundation/foundation.gd")
const EventLog = preload("res://sim/history/event_log.gd")
const Commands = preload("res://sim/commands/commands.gd")
const Decisions = preload("res://sim/agency/decisions.gd")
const Canon = preload("res://sim/foundation/canon.gd")
const Env = preload("res://sim/environment/environment.gd")
const Systems = preload("res://sim/environment/systems.gd")
const Civilization = preload("res://sim/civilization/civilization.gd")
const Population = preload("res://sim/civilization/population.gd")
const Scenarios = preload("res://sim/scenarios/scenarios.gd")
const Snapshot = preload("res://sim/contracts/snapshot.gd")
const WorkExecutor = preload("res://sim/environment/work_executor.gd")
const WorkCoordinator = preload("res://sim/world/work_coordinator.gd")



static func create(seed_text: String, founding: Dictionary = {}) -> Dictionary:
	if founding.is_empty():
		founding = Scenarios.founding()
	var f := Foundation.create(seed_text)
	var env := Env.create(founding.profile)
	for h in founding.hazards:
		env.scheduled.append(h.duplicate())
	if founding.has("station"):
		Systems.install(env, founding.station)
	var civ := Civilization.create(f, Env.conditions(env), founding)
	if WorkCoordinator.enabled(env):
		civ["workOffers"] = {}
		civ["workAssignments"] = {}
	return {"format": Foundation.FORMAT_VERSION, "foundation": f, "environment": env, "civilization": civ}


static func _cmd_order(x: Dictionary, y: Dictionary) -> bool:
	var px := 0 if x.issuer == "player" else 1
	var py := 0 if y.issuer == "player" else 1
	if px != py:
		return px < py
	if x.issuer != y.issuer:
		return x.issuer < y.issuer
	return x.seq < y.seq


## One tick: commands, environment, conditions, society, perception, commit.
static func _profile_phase(profile: Dictionary, phase: String, starting: bool) -> void:
	var observer: Variant = profile.get("observer", null)
	if typeof(observer) == TYPE_CALLABLE and observer.is_valid():
		observer.call(profile, phase, starting)


static func tick(w: Dictionary, profile: Dictionary = {}) -> Array:
	var profiling: bool = bool(profile.get("enabled", false))
	if profiling:
		_profile_phase(profile, "total", true)
		_profile_phase(profile, "commands", true)
	var f: Dictionary = w.foundation
	var civ: Dictionary = w.civilization
	var work_enabled := WorkCoordinator.enabled(w.environment)
	if work_enabled:
		if not civ.has("workOffers"):
			civ["workOffers"] = {}
		if not civ.has("workAssignments"):
			civ["workAssignments"] = {}
	f.tick += 1
	var t: int = f.tick
	var cmds := []
	for c in f.commandLog:
		if c.tick == t:
			cmds.append(c.duplicate())
	for p in civ.proposals:
		cmds.append({"tick": t, "issuer": p.issuer, "type": p.type, "args": p.args, "seq": p.seq})
	civ.proposals = []
	cmds.sort_custom(_cmd_order)
	var results := []
	for c in cmds:
		results.append({"command": c, "result": Commands.execute(w, c)})
	if profiling:
		_profile_phase(profile, "commands", false)
		_profile_phase(profile, "work_preparation", true)
	var worker_snapshot := []
	var task_snapshot := []
	var assignment_snapshot := []
	if work_enabled:
		WorkCoordinator.refresh_tasks(w.environment, f)
		worker_snapshot = Civilization.worker_snapshots(civ, t)
		WorkCoordinator.interrupt_unavailable(w.environment, civ, worker_snapshot, f)
		task_snapshot = WorkCoordinator.task_snapshots(w.environment)
		Civilization.refresh_work_offers(civ, task_snapshot, worker_snapshot, t, f)
		WorkCoordinator.sync_offer_states(w.environment, civ)
		assignment_snapshot = Civilization.assignment_snapshots(civ)
	if profiling:
		_profile_phase(profile, "work_preparation", false)
		_profile_phase(profile, "occupancy", true)
	var occ := Population.occupancy(civ)
	if civ.has("life"):
		var assigned_workers := {}
		for assignment in assignment_snapshot:
			if assignment.get("state", "") in ["assigned", "in_progress", "interrupted"]:
				assigned_workers[String(assignment.get("worker_id", ""))] = true
		occ["labour"] = Population.labour(civ, assigned_workers)
		occ["meals"] = Population.take_meals(civ)
	if profiling:
		_profile_phase(profile, "occupancy", false)
		_profile_phase(profile, "environment_step", true)
	Env.step(w.environment, Snapshot.frozen(occ), f)
	if profiling:
		_profile_phase(profile, "environment_step", false)
		_profile_phase(profile, "conditions_snapshot", true)
	var cond: Dictionary = Snapshot.frozen(Env.conditions(w.environment))
	if profiling:
		_profile_phase(profile, "conditions_snapshot", false)
		_profile_phase(profile, "work_execution_commit", true)
	if work_enabled:
		var proposals: Array = WorkExecutor.execute(cond, task_snapshot, worker_snapshot, assignment_snapshot, t)
		WorkCoordinator.commit_results(w.environment, civ, proposals, f)
	if profiling:
		_profile_phase(profile, "work_execution_commit", false)
		_profile_phase(profile, "civilization_step", true)
	Civilization.step(civ, cond, f)
	if profiling:
		_profile_phase(profile, "civilization_step", false)
		_profile_phase(profile, "agency", true)
	Decisions.decide(civ, cond, f, Population.sorted_ids(civ))
	if profiling:
		_profile_phase(profile, "agency", false)
		_profile_phase(profile, "perception_history", true)
	for ev in f.pending:
		Civilization.perceive(civ, ev, cond, f)
	EventLog.commit(f)
	if profiling:
		_profile_phase(profile, "perception_history", false)
		_profile_phase(profile, "total", false)
	return results

static func run(w: Dictionary, to_tick: int) -> Dictionary:
	while w.foundation.tick < to_tick:
		tick(w)
	return w


static func conditions(w: Dictionary) -> Dictionary:
	var out := Env.conditions(w.environment)
	if WorkCoordinator.enabled(w.environment):
		out["work"] = WorkCoordinator.summary(w.environment, w.civilization)
	return out


static func quick_hash(w: Dictionary) -> String:
	var f: Dictionary = w.foundation
	return Canon.hash_of({"t": f.tick, "rng": f.rng, "ids": f.ids, "n": f.log.size(), "last": f.log.back() if not f.log.is_empty() else null, "env": w.environment, "civ": w.civilization})


static func full_hash(w: Dictionary) -> String:
	return Canon.hash_of(state_of(w))


static func state_of(w: Dictionary) -> Dictionary:
	return {"format": w.format, "foundation": w.foundation, "environment": w.environment, "civilization": w.civilization}


static func issue(w: Dictionary, type: String, args: Dictionary) -> Dictionary:
	return Commands.issue(w, type, args)


static func replay_to(seed_text: String, command_log: Array, to_tick: int) -> Dictionary:
	var w := create(seed_text)
	w.foundation.commandLog = command_log.duplicate(true)
	return run(w, to_tick)
