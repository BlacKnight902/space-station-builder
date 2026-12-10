## Save files (ADR-0014 points 1–2, 0.4.0 step 2, AC12): atomic writes, a backup,
## recovery from a damaged save, the header, and detection of changed station data.
extends RefCounted

const H = preload("res://tests/harness.gd")
const Session = preload("res://sim/world/session.gd")
const SaveStore = preload("res://presentation/app/save_store.gd")
const Version = preload("res://presentation/app/version.gd")

const DIR := "user://test_saves"
const PATH := "user://test_saves/slot.json"

var fast := false
var completed := false


func _clear() -> void:
	var abs := ProjectSettings.globalize_path(DIR)
	if DirAccess.dir_exists_absolute(abs):
		for f in DirAccess.get_files_at(abs):
			DirAccess.remove_absolute(abs.path_join(f))


func run(t) -> void:
	_clear()
	var abs := ProjectSettings.globalize_path(PATH)
	t.begin("game version")
	var repo_version := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../VERSION")).strip_edges()
	t.eq(Version.GAME, repo_version, "the version written into saves matches the repository VERSION file")

	t.begin("atomic writes and the backup")
	var s = Session.create("files", "res://data/founding_station.json")
	s.advance(300)
	var first: String = s.save_text(Version.GAME)
	t.check(SaveStore.write(PATH, first).ok, "first save written")
	t.check(FileAccess.file_exists(abs) and not FileAccess.file_exists(abs + ".tmp"), "the save is in place and no temporary file is left")
	t.check(not FileAccess.file_exists(abs + ".bak"), "no backup until there is an older save")
	s.advance(300)
	var second: String = s.save_text(Version.GAME)
	t.check(SaveStore.write(PATH, second).ok, "second save written")
	t.eq(FileAccess.get_file_as_string(abs), second, "the main file holds the newest save")
	t.eq(FileAccess.get_file_as_string(abs + ".bak"), first, "the backup holds the previous save")

	t.begin("header")
	var r := SaveStore.load_session(PATH)
	t.check(r.ok and not r.from_backup, "the main save loads")
	var h: Dictionary = r.header
	t.eq(h.get("savedAtTick"), 600, "header: tick")
	t.eq(h.get("seed"), "files", "header: seed")
	t.eq(h.get("scenario"), "res://data/founding_station.json", "header: scenario")
	t.eq(h.get("gameVersion"), Version.GAME, "header: game version")
	t.eq(h.get("format"), 1, "header: format")
	t.check(str(h.get("contentHash", "")).length() > 0 and r.content_matches, "header: content hash, matching this build's data")
	t.eq(r.session.state_hash(), s.state_hash(), "the loaded world is the saved world")
	r.session.advance(200)
	s.advance(200)
	t.eq(r.session.state_hash(), s.state_hash(), "and continues identically")

	t.begin("damaged saves")
	var fa := FileAccess.open(abs, FileAccess.WRITE)
	fa.store_string(second.substr(0, second.length() / 2))  # a save cut off mid-write
	fa.close()
	var rb := SaveStore.load_session(PATH)
	t.check(rb.ok and rb.from_backup, "a truncated save falls back to the backup")
	t.eq(int(rb.header.savedAtTick), 300, "the backup is the previous save")
	t.check(rb.note.contains("backup"), "and the player is told", rb.note)
	DirAccess.remove_absolute(abs)
	var rm := SaveStore.load_session(PATH)
	t.check(rm.ok and rm.from_backup, "a missing main save falls back to the backup")
	DirAccess.remove_absolute(abs + ".bak")
	var none := SaveStore.load_session(PATH)
	t.check(not none.ok and none.error.contains("No usable save"), "with neither file the load is refused with a reason", none.get("error", ""))
	t.check(not SaveStore.exists(PATH), "and exists() agrees")

	t.begin("changed station data is detected")
	var edited: String = first.replace(Session.content_hash("res://data/founding_station.json"), "0000000000000000")
	SaveStore.write(PATH, edited)
	var rc := SaveStore.load_session(PATH)
	t.check(rc.ok and not rc.content_matches, "a save from different data still loads but is flagged")
	t.check(rc.note.contains("different station data"), "with a note for the player", rc.note)
	var plain := Session.from_save(Session.create("old").save_text())
	t.check(plain.ok and plain.content_matches, "a default-founding save matches")
	_clear()
	completed = true
