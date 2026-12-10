## Spatial reasoning over the conditions snapshot (never the environment itself).
extends RefCounted


static func neighbours(cond: Dictionary, place) -> Array:
	var out := []
	var ids: Array = cond.doors.keys()
	ids.sort()
	for id in ids:
		var d: Dictionary = cond.doors[id]
		if d.a == place:
			out.append({"place": d.b, "door": d})
		if d.b == place:
			out.append({"place": d.a, "door": d})
	return out


## First step of the shortest open, enterable route from `from` to `to`, or null.
static func next_hop(cond: Dictionary, from, to, avoid_breach: bool) -> Variant:
	if from == to:
		return null
	var prev := {from: null}
	var queue := [from]
	while not queue.is_empty():
		var cur = queue.pop_front()
		if cur == to:
			break
		for n in neighbours(cond, cur):
			var pl: Dictionary = cond.places[n.place]
			if not n.door.open or not pl.enterable or (avoid_breach and pl.breach and n.place != to) or prev.has(n.place):
				continue
			prev[n.place] = cur
			queue.append(n.place)
	if not prev.has(to):
		return null
	var step = to
	while prev[step] != from:
		step = prev[step]
	return step
