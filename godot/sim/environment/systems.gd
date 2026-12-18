## Station systems: stocks, equipment wear and maintenance, food growing, water
## recycling and resupply. Physical, so it lives in the environment; it never
## reads people, only the labour and meals in the World's frozen snapshot.
## Installed only when the founding data has a `station` block, so reference
## scenarios keep their fixed scrubber and power figures.
extends RefCounted

const EventLog = preload("res://sim/history/event_log.gd")

const FULL := 1000
## Below this a unit runs at reduced output; at 0 it fails and needs a spare.
const DEGRADED := 300
const MARGIN := 50
## A failed unit comes back from a spare at this condition.
const AFTER_SPARE := 100
## Effort points per condition point maintained (one engineer-minute at full effort is 4).
const MAINT_COST := 16
## Effort points per meal grown (4 hours of one person's full effort).
const GROW_COST := 960
## Water each person uses a day, in litres.
const WATER_PER_DAY := 4
const RECOVERY_OK := 93
const RECOVERY_DEGRADED := 80


static func _sorted(d: Dictionary) -> Array:
	var k := d.keys()
	k.sort()
	return k


static func _place_of(env: Dictionary, kind: String, place_kind: String) -> String:
	if kind == "scrubber":
		return env.scrubber.place
	if kind == "power":
		return env.power.place
	for id in _sorted(env.places):
		if env.places[id].kind == place_kind:
			return id
	return env.scrubber.place


## Adds the station's systems to a freshly created environment.
static func install(env: Dictionary, spec: Dictionary) -> void:
	var eq := {}
	for e in spec.equipment:
		eq[e.id] = {
			"id": e.id, "name": e.name, "kind": e.kind, "placeKind": e.get("placeKind", ""),
			"place": _place_of(env, e.kind, e.get("placeKind", "")),
			"condition": int(e.get("condition", 900)), "wearEvery": int(e.wearEvery),
			"state": "ok", "progress": 0, "event": null, "maintainedAt": 0,
		}
	env["systems"] = {
		"stocks": spec.stocks.duplicate(), "equipment": eq, "growing": 0, "grown": 0,
		"stockEvents": {}, "resupply": spec.resupply.duplicate(), "lowDays": int(spec.get("lowDays", 7)),
	}
	var work_spec: Dictionary = spec.get("workSystem", {})
	if not work_spec.is_empty():
		env.systems["work"] = {
			"migrated_equipment": work_spec.get("migratedEquipment", []).duplicate(),
			"trigger_condition": int(work_spec.get("triggerCondition", 800)),
			"repair_margin": int(work_spec.get("repairMargin", 50)),
			"tasks": {},
		}


## Moves the systems to a new environment after relocation, re-placing equipment by kind.
static func carry(old_env: Dictionary, new_env: Dictionary) -> void:
	if not old_env.has("systems"):
		return
	var sys: Dictionary = old_env.systems.duplicate(true)
	for id in _sorted(sys.equipment):
		var e: Dictionary = sys.equipment[id]
		e.place = _place_of(new_env, e.kind, e.placeKind)
	if sys.has("work"):
		for task_id in sys.work.tasks:
			var task: Dictionary = sys.work.tasks[task_id]
			if sys.equipment.has(task.get("equipment_id", "")):
				task.location = sys.equipment[task.equipment_id].place
	new_env["systems"] = sys


static func _unit(env: Dictionary, kind: String) -> Variant:
	if not env.has("systems"):
		return null
	for id in _sorted(env.systems.equipment):
		if env.systems.equipment[id].kind == kind:
			return env.systems.equipment[id]
	return null


## A value scaled by the state of the unit that provides it: full, halved, or nothing.
static func _scaled(env: Dictionary, kind: String, base: int) -> int:
	var u = _unit(env, kind)
	if u == null or u.state == "ok":
		return base
	return base / 2 if u.state == "degraded" else 0


static func scrub_capacity(env: Dictionary) -> int:
	return _scaled(env, "scrubber", env.scrubber.capacity)


static func power_supply(env: Dictionary) -> int:
	return _scaled(env, "power", env.power.supply)


## Events that explain air going bad: a scrubber or power unit not running normally.
static func air_causes(env: Dictionary) -> Array:
	var out := []
	for kind in ["scrubber", "power"]:
		var u = _unit(env, kind)
		if u != null and u.state != "ok" and u.event != null:
			out.append(u.event)
	return out


## Read-only summary for the conditions snapshot.
static func summary(env: Dictionary) -> Dictionary:
	var sys: Dictionary = env.systems
	var eq := {}
	for id in _sorted(sys.equipment):
		var e: Dictionary = sys.equipment[id]
		eq[id] = {"id": id, "name": e.name, "kind": e.kind, "place": e.place, "condition": e.condition, "state": e.state, "event": e.event}
	return {"stocks": sys.stocks.duplicate(), "equipment": eq, "stockEvents": sys.stockEvents.duplicate(), "grown": sys.grown}


static func _set_state(e: Dictionary, f: Dictionary, state: String, causes: Array, truth: Dictionary) -> void:
	var type: String = {"degraded": "equipment.degraded", "failed": "equipment.failed", "ok": "equipment.restored", "repaired": "equipment.repaired"}[state]
	e.state = "degraded" if state == "repaired" else state
	var t := truth.duplicate()
	t["unit"] = e.id
	t["condition"] = e.condition
	var id := EventLog.emit(f, {"type": type, "place": e.place, "causes": causes, "truth": t})
	e.event = null if state == "ok" else id


static func _check(e: Dictionary, f: Dictionary) -> void:
	if e.state == "ok" and e.condition < DEGRADED:
		_set_state(e, f, "degraded", [], {"lastMaintained": e.maintainedAt, "cause": "maintenance has not kept up with wear"})
	elif e.state == "degraded" and e.condition <= 0:
		_set_state(e, f, "failed", [e.event] if e.event != null else [], {})
	elif e.state == "degraded" and e.condition >= DEGRADED + MARGIN:
		_set_state(e, f, "ok", [e.event] if e.event != null else [], {})


## One minute of station systems. occ carries labour {place: {"maint", "grow"}}
## effort points, meals eaten last minute, and headcounts.
static func step(env: Dictionary, occ: Dictionary, f: Dictionary) -> void:
	var sys: Dictionary = env.systems
	var t: int = f.tick
	var stocks: Dictionary = sys.stocks
	var labour: Dictionary = occ.get("labour", {})
	var powered: bool = power_supply(env) >= env.power.demand
	# Wear
	for id in _sorted(sys.equipment):
		var e: Dictionary = sys.equipment[id]
		if e.state != "failed" and t % e.wearEvery == 0:
			e.condition = maxi(0, e.condition - 1)
			_check(e, f)
	# Maintenance: engineers' effort goes to the most worn unit where they are.
	for place in _sorted(labour):
		var effort: int = labour[place].get("maint", 0)
		if effort == 0:
			continue
		var target = null
		for id in _sorted(sys.equipment):
			var e: Dictionary = sys.equipment[id]
			if sys.get("work", {}).get("migrated_equipment", []).has(id):
				continue
			if e.place == place and e.condition < FULL and (target == null or e.condition < target.condition):
				target = e
		if target == null:
			continue
		target.progress += effort
		target.maintainedAt = t
		while target.progress >= MAINT_COST:
			if target.state == "failed":
				if int(stocks.get("spares", 0)) <= 0:
					target.progress = MAINT_COST - 1
					break
				stocks.spares -= 1
				target.condition = AFTER_SPARE
				_set_state(target, f, "repaired", [target.event] if target.event != null else [], {"spareUsed": true})
			else:
				target.condition = mini(FULL, target.condition + 1)
				_check(target, f)
			target.progress -= MAINT_COST
	# Growing food needs power and water.
	if powered and int(stocks.get("water", 0)) > 0:
		for place in _sorted(labour):
			if env.places.has(place) and env.places[place].kind == "work-bio":
				sys.growing += int(labour[place].get("grow", 0))
		while sys.growing >= GROW_COST:
			sys.growing -= GROW_COST
			stocks.food += 1
			sys.grown += 1
	# Meals eaten
	stocks.food = maxi(0, int(stocks.food) - int(occ.get("meals", 0)))
	var people := 0
	for pl in _sorted(occ.count):
		people += int(occ.count[pl])
	# Water, once a day: what the recycler does not recover is lost.
	if t % 1440 == 0:
		var r = _unit(env, "recycler")
		var rate := RECOVERY_OK
		if r != null and r.state != "ok":
			rate = RECOVERY_DEGRADED if r.state == "degraded" else 0
		var use := people * WATER_PER_DAY
		stocks.water = maxi(0, int(stocks.water) - use + (use * rate) / 100)
	# Resupply from Earth
	var rs: Dictionary = sys.resupply
	var every: int = rs.get("everyDays", 0)
	if every > 0 and t % 1440 == int(rs.get("at", 720)) and t / 1440 > 0 and (t / 1440) % every == 0:
		for k in ["food", "water", "spares"]:
			stocks[k] = int(stocks.get(k, 0)) + int(rs.get(k, 0))
		EventLog.emit(f, {"type": "supply.arrived", "place": env.dock, "truth": {"food": rs.get("food", 0), "water": rs.get("water", 0), "spares": rs.get("spares", 0)}})
	_stock_events(env, f, people)


## Commit a World-validated physical maintenance result. The executor itself
## only proposes; this function is called after World has accepted the result.
static func apply_work_result(env: Dictionary, result: Dictionary, f: Dictionary) -> Variant:
	var physical: Dictionary = result.get("physical", {})
	if String(physical.get("kind", "")) != "equipment-maintenance":
		return null
	var equipment_id := String(physical.get("equipment_id", ""))
	var e: Dictionary = env.systems.equipment.get(equipment_id, {})
	if e.is_empty():
		return null
	var before := int(e.condition)
	var delta := int(physical.get("condition_delta", 0))
	var spares_delta := int(physical.get("spares_delta", 0))
	var progress_remainder := int(physical.get("progress_remainder", 0))
	if delta < 0 or delta > FULL or spares_delta not in [-1, 0] or progress_remainder < 0 or progress_remainder >= 16:
		return null
	if physical.has("condition_set") and physical.get("condition_set") != null and (int(physical.condition_set) < 0 or int(physical.condition_set) > FULL):
		return null
	if result.get("outcome", "") == "blocked" and String(physical.get("block_reason", "")).is_empty():
		return null
	if physical.get("spare_used", false) and (result.get("outcome", "") != "partial" or spares_delta != -1 or int(physical.get("condition_set", -1)) != 100):
		return null
	if physical.get("verified", false) and (result.get("outcome", "") != "completed" or delta != 0 or int(result.get("effort", 0)) != 0):
		return null
	if spares_delta < 0 and int(env.systems.stocks.get("spares", 0)) < -spares_delta:
		return null
	if spares_delta != 0:
		env.systems.stocks.spares = maxi(0, int(env.systems.stocks.get("spares", 0)) + spares_delta)
	if physical.has("condition_set") and physical.get("condition_set") != null:
		e.condition = clampi(int(physical.condition_set), 0, FULL)
	else:
		e.condition = clampi(before + delta, 0, FULL)
	if result.get("outcome", "") != "blocked":
		e.maintainedAt = f.tick
	if physical.get("spare_used", false):
		_set_state(e, f, "repaired", [e.event] if e.event != null else [], {"spareUsed": true})
	var result_causes: Array = result.get("causes", []).duplicate()
	if physical.get("spare_used", false) and e.event != null:
		result_causes.append(e.event)
	var result_event_type := "work.result.blocked" if result.get("outcome", "") == "blocked" else ("work.task.verified" if physical.get("verified", false) else "work.result.committed")
	var event_id := EventLog.emit(f, {
		"type": result_event_type,
		"place": e.place,
		"subjects": [result.get("worker_id", "")],
		"causes": result_causes,
		"truth": {
			"result": result.get("id", ""),
			"task": result.get("task_id", ""),
			"assignment": result.get("assignment_id", ""),
			"equipment": equipment_id,
			"conditionBefore": before,
			"conditionAfter": e.condition,
			"conditionDelta": delta,
			"sparesDelta": spares_delta,
			"spareUsed": bool(physical.get("spare_used", false)),
			"conditionSet": physical.get("condition_set", null),
			"blockReason": physical.get("block_reason", ""),
			"effort": int(result.get("effort", 0)),
			"outcome": result.get("outcome", ""),
		},
	})
	if e.state == "degraded" and e.condition >= DEGRADED + MARGIN:
		_set_state(e, f, "ok", [event_id], {"restoredByWork": true})
	elif e.state == "ok" and e.condition < DEGRADED:
		_set_state(e, f, "degraded", [event_id], {"cause": "condition fell below operating threshold"})
	return event_id


## stock.low below lowDays of use; stock.empty at 0; stock.restored when back above low.
static func _stock_events(env: Dictionary, f: Dictionary, people: int) -> void:
	var sys: Dictionary = env.systems
	var days: int = sys.lowDays
	var lows := {"food": people * 3 * days, "water": people * WATER_PER_DAY * days}
	for k in ["food", "water"]:
		var v := int(sys.stocks[k])
		var cur = sys.stockEvents.get(k, null)
		var cur_type: String = EventLog.find(f, cur).type if cur != null else ""
		if v == 0 and cur_type != "stock.empty":
			sys.stockEvents[k] = EventLog.emit(f, {"type": "stock.empty", "causes": [cur] if cur != null else [], "truth": {"stock": k}})
		elif v > 0 and v < lows[k] and cur == null:
			var causes := []
			var r = _unit(env, "recycler")
			if k == "water" and r != null and r.state != "ok" and r.event != null:
				causes.append(r.event)
			sys.stockEvents[k] = EventLog.emit(f, {"type": "stock.low", "causes": causes, "truth": {"stock": k, "amount": v, "days": days}})
		elif cur != null and v >= lows[k] + lows[k] / 7:
			EventLog.emit(f, {"type": "stock.restored", "causes": [cur], "truth": {"stock": k, "amount": v}})
			sys.stockEvents.erase(k)
