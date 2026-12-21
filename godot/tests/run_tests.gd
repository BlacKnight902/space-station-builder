## Headless test runner. No rendering, no scenes, no UI.
##   godot --headless --path godot -s tests/run_tests.gd [-- --suite=name[,name]] [--fast]
## Writes tests/out/results.json and exits 1 if any check fails.
extends SceneTree

const Harness = preload("res://tests/harness.gd")
const SUITES := {
	"primitives": "res://tests/suites/test_primitives.gd",
	"work": "res://tests/suites/test_work.gd",
	"worker_snapshots": "res://tests/suites/test_worker_snapshots.gd",
	"work_executor": "res://tests/suites/test_work_executor.gd",
	"work_integration": "res://tests/suites/test_work_integration.gd",
	"lunar_work_playtest": "res://tests/suites/test_lunar_work_playtest.gd",
	"lint": "res://tests/suites/test_lint.gd",
	"architecture": "res://tests/suites/test_architecture.gd",
	"differential": "res://tests/suites/test_differential.gd",
	"extensibility": "res://tests/suites/test_extensibility.gd",
	"presentation": "res://tests/suites/test_presentation.gd",
	"session": "res://tests/suites/test_session.gd",
	"files": "res://tests/suites/test_files.gd",
	"layouts": "res://tests/suites/test_layouts.gd",
	"scenes": "res://tests/suites/test_scenes.gd",
	"life": "res://tests/suites/test_life.gd",
	"station": "res://tests/suites/test_station.gd",
	"orbital_illumination": "res://tests/suites/test_orbital_illumination.gd",
	"solar_power": "res://tests/suites/test_solar_power.gd",
	"electrical_power": "res://tests/suites/test_electrical_power.gd",
	"thermal_network": "res://tests/suites/test_thermal_network.gd",
	"atmosphere_model": "res://tests/suites/test_atmosphere_model.gd",
	"water_model": "res://tests/suites/test_water_model.gd",
	"waste_model": "res://tests/suites/test_waste_model.gd",
	"structure_model": "res://tests/suites/test_structure_model.gd",
	"reliability_model": "res://tests/suites/test_reliability_model.gd",
	"observation_model": "res://tests/suites/test_observation_model.gd",
	"communications_model": "res://tests/suites/test_communications_model.gd",
	"manufacturing_model": "res://tests/suites/test_manufacturing_model.gd",
	"crop_resource_model": "res://tests/suites/test_crop_resource_model.gd",
	"exposure_model": "res://tests/suites/test_exposure_model.gd",
	"institution_model": "res://tests/suites/test_institution_model.gd",
}


func _initialize() -> void:
	var only := []
	var fast := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--suite="):
			only = a.substr(8).split(",")
		if a == "--fast":
			fast = true
	var all := []
	var failed := 0
	for name in SUITES:
		if not only.is_empty() and not only.has(name):
			continue
		var t0 := Time.get_ticks_msec()
		var h := Harness.new()
		h.suite = name
		var script = load(SUITES[name])
		if script == null or not script.can_instantiate():
			h.check(false, "suite compiles", SUITES[name])
		else:
			var s = script.new()
			s.fast = fast
			if "tree" in s:
				s.tree = self
			s.run(h)
			h.begin("suite")
			h.check(s.completed == true, "%s ran to completion" % name)
		var n_fail := h.failures()
		failed += n_fail
		all.append_array(h.results)
		print("%-14s %4d checks, %d failed  (%d ms)" % [name, h.results.size(), n_fail, Time.get_ticks_msec() - t0])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/out"))
	var fa := FileAccess.open("res://tests/out/results.json", FileAccess.WRITE)
	fa.store_string(JSON.stringify({"engine": Engine.get_version_info().string, "failed": failed, "results": all}, " "))
	fa.close()
	print("ALL PASSED" if failed == 0 and not all.is_empty() else "%d FAILED" % failed)
	quit(1 if failed or all.is_empty() else 0)
