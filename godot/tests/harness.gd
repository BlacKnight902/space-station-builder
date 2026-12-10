## Minimal assertion collector shared by the headless suites.
extends RefCounted

var suite := ""
var results: Array = []
var _current := ""


func begin(name: String) -> void:
	_current = name


func check(cond: bool, label: String, evidence: String = "") -> bool:
	results.append({"suite": suite, "test": _current, "check": label, "pass": cond, "evidence": evidence})
	if not cond:
		print("    FAIL %s: %s %s" % [_current, label, evidence])
	return cond


func eq(got: Variant, want: Variant, label: String) -> bool:
	return check(got == want, label, "" if got == want else "got %s, want %s" % [str(got).left(200), str(want).left(200)])


func failures() -> int:
	var n := 0
	for r in results:
		if not r.pass:
			n += 1
	return n


static func repo_path(rel: String) -> String:
	return ProjectSettings.globalize_path("res://").path_join("..").path_join(rel).simplify_path()
