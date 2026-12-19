## Room layouts (ADR-0012): presentation data keyed by simulation place id.
## Which room type a place is drawn as, where it sits in the cutaway, where its
## hatches, equipment slots, activity anchors and camera rail are. The simulation
## never reads layouts. Places without a layout get a generic room.
extends RefCounted

const PlaceRef = preload("res://presentation/app/place_ref.gd")

const DIR := "res://presentation/layouts/"
## The room types of the Room Visual Bible. 0.4.0 builds farm, workshop, common, habitat.
const ROOM_TYPES := ["habitat", "farm", "power", "dock", "scrubber", "sensor", "airlock", "repair", "medbay", "common", "trauma", "recycler", "workshop", "generic"]
## Animation clip for each simulation activity.
const CLIPS := {"work": "work", "sleep": "sleep", "meal": "eat", "social": "talk", "exercise": "exercise", "private": "sit", "treatment": "lie", "travel": "walk", "stand": "idle"}
const DEFAULT_ROOM := {"length": 8.0, "width": 4.4, "height": 3.0}


## The layout for a station read model: the profile's file if there is one, with a
## generic entry for any place it lacks. Always returns every place in the station.
static func for_station(station: Dictionary) -> Dictionary:
	var path: String = DIR + str(station.profile) + ".json"
	var data: Dictionary = {}
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			data = parsed
	var out := {"profile": station.profile, "room": data.get("room", DEFAULT_ROOM), "cutaway": data.get("cutaway", {"size": [1000, 360]}), "places": {}, "fallbacks": []}
	var known: Dictionary = data.get("places", {})
	var n: int = station.places.size()
	for i in n:
		var pl: Dictionary = station.places[i]
		var k := PlaceRef.key(pl.id)
		if known.has(k):
			out.places[k] = known[k]
		else:
			out.places[k] = _generic(station, k, i, n)
			out.fallbacks.append(k)
	return out


## A plain room for a place nobody laid out (new construction, unknown profiles).
static func _generic(station: Dictionary, place: String, i: int, n: int) -> Dictionary:
	var gap := 26.0
	var w := (1000.0 - gap * (n + 1)) / maxf(n, 1)
	var hatches := {}
	var side := 0
	for d in station.doors:
		if d.a == place or d.b == place:
			hatches[d.id] = "west" if side % 2 == 0 else "east"
			side += 1
	var eq := {}
	var j := 0
	for e in station.equipment:
		if e.place == place:
			eq[e.id] = [-1.7 if j % 2 == 0 else 1.7, -2.6 + 1.2 * (j / 2)]
			j += 1
	return {"room": "generic", "cutaway": [gap + i * (w + gap), 90, w, 180], "hatches": hatches, "equipment": eq,
		"anchors": {"stand": [[0, 0], [0.7, -1.8], [-0.7, 1.8], [0.7, 2.6], [-0.7, -2.6], [0, -1], [0, 1]]}, "rail": [[0, 1.6, -3.6], [0, 1.6, 3.4]]}


## Where each person in a room is drawn and with which clip. Deterministic: the
## same room read model always gives the same placement (people sorted by id,
## anchors taken in order, a position never used twice).
## Returns {person_id: {pos: [x, z], clip, kind, toward}}.
static func assign(room: Dictionary, place_layout: Dictionary, route: Dictionary) -> Dictionary:
	var out := {}
	var used := {}
	var used_bunks := {}
	var anchors: Dictionary = place_layout.get("anchors", {})
	var bunks: Array = place_layout.get("bunks", [])
	var occupants: Array = room.get("occupants", []).duplicate()
	occupants.sort_custom(func(a, b): return str(a.id) < str(b.id))
	var overflow := 0
	var travellers := {}
	for o in occupants:
		var kind := "stand"
		if o.has("activity"):
			kind = "travel" if o.travelling else str(o.activity)
		var toward = null
		var pos = null
		var bed_data := {}
		if kind == "travel":
			toward = route.get(PlaceRef.key(o.target), null)
			var side: String = place_layout.get("hatches", {}).get(toward, "")
			if side != "":
				var n: int = travellers.get(toward, 0)
				travellers[toward] = n + 1
				pos = [-0.6 + 0.6 * (n % 3), (3.3 - 0.5 * (n / 3)) * (1.0 if side == "east" else -1.0)]
			else:
				kind = "stand"
		if pos == null and kind == "sleep" and not bunks.is_empty():
			for bunk in bunks:
				var bunk_id := str(bunk.get("id", ""))
				if not used_bunks.has(bunk_id):
					used_bunks[bunk_id] = true
					var bed_pos: Array = bunk.get("pos", [0.0, 0.0])
					var bed_yaw := float(bunk.get("yaw", 0.0))
					var foot_offset := Vector2(0.0, -0.86).rotated(bed_yaw)
					pos = [float(bed_pos[0]) + foot_offset.x, float(bed_pos[1]) + foot_offset.y]
					bed_data = {"bed_id": bunk_id, "bed_y": float(bunk.get("sleep_y", 0.69)), "bed_yaw": bed_yaw}
					break
			if pos == null:
				kind = "stand"
		if pos == null:
			for a in anchors.get(kind, []) + anchors.get("stand", []):
				var key := "%.2f,%.2f" % [a[0], a[1]]
				if not used.has(key):
					used[key] = true
					pos = [float(a[0]), float(a[1])]
					break
		if pos == null:
			pos = [-1.0 + 0.5 * (overflow % 5), -3.0 + 0.6 * (overflow / 5)]
			overflow += 1
		out[o.id] = {"pos": pos, "clip": CLIPS.get(kind, "idle"), "kind": kind, "toward": toward}
		out[o.id].merge(bed_data, true)
	return out


## For a place, which door to take next toward each other place (breadth-first over
## the station's doors, open or not: the simulation decides whether they can pass).
## Returns {target_place: door_id}.
static func routes_from(station: Dictionary, place: String) -> Dictionary:
	var adj := {}
	for d in station.doors:
		adj[d.a] = adj.get(d.a, []) + [[d.b, d.id]]
		adj[d.b] = adj.get(d.b, []) + [[d.a, d.id]]
	var first := {place: null}
	var queue := [place]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		var nexts: Array = adj.get(cur, [])
		nexts.sort_custom(func(x, y): return x[0] < y[0])
		for nx in nexts:
			if not first.has(nx[0]):
				first[nx[0]] = nx[1] if cur == place else first[cur]
				queue.append(nx[0])
	first.erase(place)
	return first
