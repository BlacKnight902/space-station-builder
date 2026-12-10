## Causal history queries: why did something happen? Read-only.
extends RefCounted

const EventLog = preload("res://sim/history/event_log.gd")

const MAX_DEPTH := 50


## Follows first causes back from event `id`. Returns {depth, root, chain}.
static func trace(f: Dictionary, id: String) -> Dictionary:
	var chain := []
	var cur = EventLog.find(f, id)
	var depth := 0
	while cur != null:
		chain.append(cur.id)
		if cur.causes.is_empty() or depth >= MAX_DEPTH:
			break
		cur = EventLog.find(f, cur.causes[0])
		depth += 1
	return {"depth": depth, "root": cur, "chain": chain}


## All events with `id` among their causes, in log order.
static func consequences(f: Dictionary, id: String) -> Array:
	var out := []
	for e in f.log:
		if e.causes.has(id):
			out.append(e)
	return out
