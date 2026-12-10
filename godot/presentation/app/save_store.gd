## Save files (ADR-0014 points 1–2). The simulation only turns worlds into text and
## back; this class owns the files. A save is written to <path>.tmp, checked, then
## the old save becomes <path>.bak and the new file takes its place, so a crash or
## power loss mid-save never destroys the last good save. Loading falls back to
## the backup when the main file is missing or damaged.
extends RefCounted

const Session = preload("res://sim/world/session.gd")


## Writes text atomically. Returns {ok} or {ok: false, error}.
static func write(path: String, text: String) -> Dictionary:
	var abs := ProjectSettings.globalize_path(path)
	var tmp := abs + ".tmp"
	var bak := abs + ".bak"
	DirAccess.make_dir_recursive_absolute(abs.get_base_dir())
	var fa := FileAccess.open(tmp, FileAccess.WRITE)
	if fa == null:
		return {"ok": false, "error": "Cannot write %s (%s)." % [tmp, error_string(FileAccess.get_open_error())]}
	fa.store_string(text)
	fa.flush()
	fa.close()
	if FileAccess.get_file_as_string(tmp) != text:
		DirAccess.remove_absolute(tmp)
		return {"ok": false, "error": "The save could not be verified after writing; the previous save is untouched."}
	if FileAccess.file_exists(abs):
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(bak)
		var e1 := DirAccess.rename_absolute(abs, bak)
		if e1 != OK:
			return {"ok": false, "error": "Cannot keep a backup (%s); the previous save is untouched." % error_string(e1)}
	var e2 := DirAccess.rename_absolute(tmp, abs)
	if e2 != OK:
		return {"ok": false, "error": "Cannot move the new save into place (%s); the previous save is in %s." % [error_string(e2), bak]}
	return {"ok": true}


## Loads a session from path, or from its backup if the main file is missing or
## damaged. Returns {ok, session, from_backup, content_matches, header, note}
## or {ok: false, error}.
static func load_session(path: String) -> Dictionary:
	var abs := ProjectSettings.globalize_path(path)
	var problems := []
	for candidate in [abs, abs + ".bak"]:
		if not FileAccess.file_exists(candidate):
			problems.append("%s: missing" % candidate.get_file())
			continue
		var r: Dictionary = Session.from_save(FileAccess.get_file_as_string(candidate))
		if r.ok:
			r["from_backup"] = candidate != abs
			var notes := []
			if r.from_backup:
				notes.append("The main save was unreadable (%s); loaded the backup." % "; ".join(problems))
			if not r.content_matches:
				notes.append("This save was made with different station data; it may not continue as it would have.")
			r["note"] = " ".join(notes)
			return r
		problems.append("%s: %s" % [candidate.get_file(), r.error])
	return {"ok": false, "error": "No usable save. " + "; ".join(problems)}


static func exists(path: String) -> bool:
	var abs := ProjectSettings.globalize_path(path)
	return FileAccess.file_exists(abs) or FileAccess.file_exists(abs + ".bak")
