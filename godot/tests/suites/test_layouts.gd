## Spatial layouts (ADR-0012, 0.4.0 step 3, AC8): every place has a layout or a
## declared fallback; hatches match the profile's doors; every equipment unit has a
## slot; anchors are enough for the slice's crew; placement is deterministic; the
## lunar slice station runs. Headless, no scenes.
extends RefCounted

const H = preload("res://tests/harness.gd")
const Session = preload("res://sim/world/session.gd")
const Profiles = preload("res://sim/environment/profiles.gd")
const Layouts = preload("res://presentation/app/layouts.gd")

var fast := false
var completed := false


func run(t) -> void:
	var foundings := {"lunar-habitat": "res://data/founding_lunar_station.json", "orbital-outpost": "res://data/founding_station.json"}
	for profile in Profiles.all():
		t.begin("layout: %s" % profile)
		var path: String = Layouts.DIR + profile + ".json"
		t.check(FileAccess.file_exists(path), "%s has a layout file" % profile)
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		t.eq(raw.profile, profile, "the file names its profile")
		var prof: Dictionary = Profiles.get_profile(profile)
		var place_ids := []
		for pl in prof.places:
			place_ids.append(pl.id)
			t.check(raw.places.has(pl.id), "%s is laid out" % pl.id)
		for pid in raw.places:
			t.check(place_ids.has(pid), "%s in the layout exists in the profile" % pid)
			t.check(Layouts.ROOM_TYPES.has(raw.places[pid].room), "%s uses a known room type" % pid, raw.places[pid].room)
			t.check(raw.places[pid].rail.size() >= 2, "%s has a camera rail" % pid)
		for d in prof.doors:
			for side in [d.a, d.b]:
				t.check(raw.places[side].hatches.has(d.id), "door %s has a hatch in %s" % [d.id, side])
		for pid in raw.places:
			for did in raw.places[pid].hatches:
				var ok := false
				for d in prof.doors:
					if d.id == did and (d.a == pid or d.b == pid):
						ok = true
				t.check(ok, "hatch %s in %s is a real door of that place" % [did, pid])
		var s = Session.create("layout", foundings[profile])
		var st: Dictionary = s.station()
		var lay := Layouts.for_station(st)
		t.eq(lay.fallbacks, [], "no place falls back to a generic room")
		for e in st.equipment:
			t.check(raw.places[e.place].equipment.has(e.id), "%s has a slot in %s" % [e.id, e.place])
		var home := ""
		for pl in prof.places:
			if pl.kind == "home":
				home = pl.id
		t.check(raw.places[home].anchors.get("sleep", []).size() >= 8, "%s has a bunk for each of the 8 crew" % home)

	t.begin("placement")
	var s2 = Session.create("place", "res://data/founding_lunar_station.json")
	s2.advance(600 if fast else 1500)
	var st2: Dictionary = s2.station()
	var lay2 := Layouts.for_station(st2)
	var drawn := 0
	for pl in st2.places:
		var room: Dictionary = s2.room(pl.id)
		var route := Layouts.routes_from(st2, pl.id)
		var a := Layouts.assign(room, lay2.places[pl.id], route)
		var b := Layouts.assign(s2.room(pl.id), lay2.places[pl.id], route)
		t.eq(a, b, "%s: the same room gives the same placement" % pl.id)
		t.eq(a.size(), room.occupants.size(), "%s: everyone in the room is placed" % pl.id)
		# Upper/lower bunks share floor coordinates; bed_y distinguishes their physical 3D berths.
		var spots := {}
		var berth_ids := {}
		for id in a:
			var pos: Array = a[id].pos
			var y := float(a[id].get("bed_y", 0.0))
			spots["%.2f,%.2f,%.2f" % [pos[0], y, pos[1]]] = true
			if a[id].has("bed_id"):
				var berth_id := str(a[id].bed_id)
				t.check(not berth_ids.has(berth_id), "%s has a unique berth" % id, berth_id)
				berth_ids[berth_id] = true
			t.check(Layouts.CLIPS.values().has(a[id].clip), "%s has a known clip" % id, a[id].clip)
		t.eq(spots.size(), a.size(), "%s: nobody shares a 3D spot" % pl.id)
		drawn += a.size()
	t.eq(drawn, 8, "all 8 crew are placed somewhere")
	var r := Layouts.routes_from(st2, "L2")
	t.eq(r, {"L1": "LD1", "L3": "LD1", "L4": "LD1"}, "from the workshop every route leaves by LD1")
	t.eq(Layouts.routes_from(st2, "L3"), {"L1": "LD2", "L2": "LD2", "L4": "LD3"}, "from the commons routes split by direction")
	var fake := {"id": "L1", "occupants": [
		{"id": "P-0009", "activity": "meal", "target": "L3", "travelling": true},
		{"id": "P-0010", "activity": "work", "target": "L1", "travelling": false}]}
	var fa := Layouts.assign(fake, lay2.places["L1"], Layouts.routes_from(st2, "L1"))
	t.eq(fa["P-0009"].toward, "LD2", "someone heading to the commons waits at the east hatch")
	t.check(fa["P-0009"].pos[1] > 0 and fa["P-0009"].clip == "walk", "drawn walking at the east end", str(fa["P-0009"]))
	t.eq(fa["P-0010"].clip, "work", "someone working is at a work anchor")

	t.begin("fallback for unknown places")
	var odd := {"profile": "no-such-profile", "places": [{"id": "X1"}, {"id": "X2"}], "doors": [{"id": "XD", "a": "X1", "b": "X2", "open": true}], "equipment": [{"id": "pump", "place": "X2"}]}
	var lo := Layouts.for_station(odd)
	t.eq(lo.fallbacks, ["X1", "X2"], "unknown places are listed as fallbacks")
	t.eq(lo.places.X1.room, "generic", "and drawn as generic rooms")
	t.check(lo.places.X1.hatches.has("XD") and lo.places.X2.hatches.has("XD"), "generic rooms still get their hatches")
	t.check(lo.places.X2.equipment.has("pump"), "and their equipment slots")

	t.begin("the lunar slice station")
	var s3 = Session.create("lunar", "res://data/founding_lunar_station.json")
	s3.advance(1440 * (3 if fast else 10))
	var dead := 0
	for p in s3.mission().people:
		if p.status == "dead":
			dead += 1
	t.eq(dead, 0, "nobody dies in ordinary days on the moon")
	t.check(int(s3.mission().morale) > 500, "morale stays comfortable", str(s3.mission().morale))
	var ok := true
	for e in s3.station().equipment:
		if e.state != "ok":
			ok = false
	t.check(ok, "equipment is maintained")
	completed = true
