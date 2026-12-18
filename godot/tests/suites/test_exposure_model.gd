## Radiation absorbed/equivalent dose accounting tests.
extends RefCounted

const Exposure = preload("res://sim/individual/exposure_model.gd")

var fast := false
var completed := false


func run(t) -> void:
	t.begin("fractional dose carry and quality factor")
	var first := Exposure.step({}, 1, 20000, 1800)
	t.check(first.ok, "first half-hour exposure accepted")
	t.eq(first.added_absorbed_nGy, 0, "sub-nGy dose is carried, not discarded")
	t.eq(first.state.absorbed_remainder, 1800, "absorbed dose remainder retained")
	var second := Exposure.step(first.state, 1, 20000, 1800)
	t.eq(second.added_absorbed_nGy, 1, "two half-hour intervals accumulate one nGy")
	t.eq(second.added_equivalent_nSv, 20, "radiation quality factor converts absorbed to equivalent dose")
	t.eq(second.state.absorbed_dose_nGy, 1, "cumulative absorbed dose retained")

	t.begin("invalid exposure inputs")
	t.check(not Exposure.step({}, -1, 1000, 60).ok, "negative dose rate rejected")
	t.check(not Exposure.step({}, 1, 100000000, 60).ok, "unsupported quality factor rejected")
	t.check(not Exposure.step({}, 1, 1000, 0).ok, "zero-duration exposure rejected")
	completed = true
