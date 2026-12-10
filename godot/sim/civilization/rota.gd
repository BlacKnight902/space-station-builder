## The duty rota: an institution whose rules are a day of blocks, held in data.
## Rules: {"day": [[start, end, kind], ...], "overtime": [...]} in minutes of the
## day, and optionally "week": the pattern name for each day of the week.
## A person under an overtime order follows the overtime pattern on those days.
extends RefCounted

const Foundation = preload("res://sim/foundation/foundation.gd")


## The station's rota institution (the first by id), or null.
static func of(civ: Dictionary) -> Variant:
	var ids: Array = civ.institutions.keys()
	ids.sort()
	for iid in ids:
		if civ.institutions[iid].kind == "rota":
			return civ.institutions[iid]
	return null


## The block a person is in at `tick`: {kind, end}. Outside any block it is free time.
static func block(civ: Dictionary, p: Dictionary, tick: int) -> Dictionary:
	var inst = of(civ)
	if inst == null:
		return {"kind": "free", "end": tick + 60}
	var day := tick / Foundation.DAY
	var tod := tick % Foundation.DAY
	var pattern := "day"
	if inst.rules.has("week"):
		pattern = inst.rules.week[day % inst.rules.week.size()]
	var ot = p.get("overtime", null)
	if ot != null and day >= ot.from and day < ot.to and inst.rules.has("overtime"):
		pattern = "overtime"
	for b in inst.rules[pattern]:
		if tod >= int(b[0]) and tod < int(b[1]):
			return {"kind": b[2], "end": day * Foundation.DAY + int(b[1])}
	return {"kind": "free", "end": tick + 1}
