## Structural capacity envelope and load-margin tests.
extends RefCounted

const Structure = preload("res://sim/environment/structure_model.gd")

var fast := false
var completed := false


func run(t) -> void:
	t.begin("qualified capacity envelope")
	var result := Structure.evaluate({
		"beam": {"allowable_load_n": 100000, "applied_load_n": 50000, "qualified": true},
		"joint": {"allowable_load_n": 80000, "applied_load_n": 40000, "qualified": true},
	})
	t.check(result.ok, "qualified elements evaluated")
	t.check(result.within_capacity, "all loads below allowable capacity")
	t.eq(result.elements.beam.margin_permille, 1000, "beam has 100 percent demand-relative margin")
	t.eq(result.minimum_margin_permille, 1000, "system reports minimum element margin")

	t.begin("overload and invalid qualification")
	var overloaded := Structure.evaluate({"panel": {"allowable_load_n": 100, "applied_load_n": 120, "qualified": true}})
	t.check(overloaded.ok, "overload remains represented")
	t.eq(overloaded.within_capacity, false, "overload is an explicit failure")
	t.eq(overloaded.elements.panel.margin_permille, -166, "negative margin reports overload")
	t.check(not Structure.evaluate({"unknown": {"allowable_load_n": 100, "applied_load_n": 50, "qualified": false}}).ok, "unqualified envelope rejected")
	t.check(not Structure.evaluate({"bad": {"allowable_load_n": 0, "applied_load_n": 1, "qualified": true}}).ok, "zero capacity rejected")

	t.begin("wide structural margin and zero-demand semantics")
	var extreme := Structure.evaluate({"long_life_member": {"allowable_load_n": 1000000000000, "applied_load_n": 1, "qualified": true}})
	t.check(extreme.ok, "maximum declared capacity with unit demand is accepted")
	t.eq(extreme.minimum_margin_permille, 999999999999000, "minimum margin preserves the full 64-bit result")
	var mixed := Structure.evaluate({
		"loaded": {"allowable_load_n": 1000, "applied_load_n": 500, "qualified": true},
		"unused": {"allowable_load_n": 1000000000000, "applied_load_n": 0, "qualified": true},
	})
	t.eq(mixed.minimum_margin_permille, 1000, "zero-demand elements do not mask the minimum loaded-element margin")
	t.eq(mixed.elements.unused.margin_permille, null, "zero-demand margin is explicitly undefined")
	var all_unused := Structure.evaluate({"unused": {"allowable_load_n": 100, "applied_load_n": 0, "qualified": true}})
	t.eq(all_unused.minimum_margin_permille, null, "all-zero-demand system has no finite demand-relative margin")
	completed = true
