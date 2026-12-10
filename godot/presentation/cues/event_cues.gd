## EventCues (ADR-0011 point 3): reads committed events from the session's feed and
## turns them into presentation cues using cues.json. It never creates events and
## never reports anything back to the simulation.
extends Node

signal cue(kind: String, value: String, event: Dictionary)  # kind: notice, sound or flash

const TABLE_PATH := "res://presentation/cues/cues.json"

var session: RefCounted
var cursor := 0
var table: Dictionary = {}


func _init() -> void:
	table = load_table()


static func load_table() -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(TABLE_PATH))
	return parsed.types if parsed is Dictionary else {}


## Start from the newest event: nothing that already happened is replayed.
func reset() -> void:
	cursor = session.latest_cursor() if session != null else 0


## Delivers cues for every event committed since the last poll. Returns the events.
func poll() -> Array:
	if session == null:
		return []
	var got: Dictionary = session.events_since(cursor, 5000)
	cursor = got.cursor
	for e in got.events:
		var row: Dictionary = table.get(e.type, {})
		for kind in ["notice", "sound", "flash"]:
			if row.has(kind):
				cue.emit(kind, str(row[kind]), e)
	return got.events


## One line for the station log: what happened, where, to whom.
static func describe(e: Dictionary, names: Dictionary, places: Dictionary) -> String:
	var who := []
	for s in e.get("subjects", []):
		who.append(names.get(s, s))
	var where: String = places.get(e.place, str(e.place)) if e.place != null else ""
	var tr: Dictionary = e.get("truth", {})
	var text := str(e.type).replace(".", " ").capitalize()
	match e.type:
		"equipment.degraded", "equipment.failed", "equipment.repaired", "equipment.restored":
			text = "%s %s (%d%%)" % [str(tr.get("unit", "Equipment")).capitalize(), str(e.type).get_slice(".", 1), int(tr.get("condition", 0)) / 10]
		"stock.low", "stock.empty", "stock.restored":
			text = "%s stock %s" % [str(tr.get("stock", "")).capitalize(), str(e.type).get_slice(".", 1)]
		"supply.arrived":
			text = "Supply ship arrived: food %d, water %d, spares %d" % [int(tr.get("food", 0)), int(tr.get("water", 0)), int(tr.get("spares", 0))]
		"command.rejected":
			text = "Order refused: %s (%s)" % [str(tr.get("command", "")), str(tr.get("reason", ""))]
		"order.ration":
			text = "Rationing set to %d meals a day" % int(tr.get("meals", 3))
		"order.overtime":
			text = "Overtime ordered for %s" % str(tr.get("role", tr.get("person", "crew")))
	if not who.is_empty():
		text += ": " + ", ".join(who)
	if where != "":
		text += " · " + where
	return text
