## Radiation absorbed/equivalent dose accounting tests.
extends RefCounted

const Exposure = preload("res://sim/individual/exposure_model.gd")

var fast := false
var completed := false


func run(t) -> void:
	t.begin("fractional dose carry and constant quality factor")
	var first := Exposure.step({}, 1, 20000, 1800)
	t.check(first.ok, "first half-hour exposure accepted")
	t.eq(first.added_absorbed_nGy, 0, "sub-nGy absorbed dose is carried")
	t.eq(first.state.absorbed_remainder, 1800, "absorbed dose remainder retained")
	t.eq(first.added_equivalent_nSv, 10, "fractional absorbed dose contributes to equivalent dose in its own interval")
	t.eq(first.state.equivalent_dose_nSv, 10, "first interval's weighted dose is accumulated immediately")
	var second := Exposure.step(first.state, 1, 20000, 1800)
	t.check(second.ok, "second half-hour exposure accepted")
	t.eq(second.added_absorbed_nGy, 1, "two half-hour intervals accumulate one absorbed nGy")
	t.eq(second.added_equivalent_nSv, 10, "second interval is independently weighted")
	t.eq(second.state.absorbed_dose_nGy, 1, "cumulative absorbed dose retained")
	t.eq(second.state.equivalent_dose_nSv, 20, "cumulative equivalent dose retained")

	t.begin("fractional intervals retain their own quality factor")
	var low_qf := Exposure.step({}, 1, 1000, 1800)
	t.check(low_qf.ok, "first half-nGy at quality factor one accepted")
	t.eq(low_qf.added_equivalent_nSv, 0, "half nSv is retained as a fraction")
	var high_qf := Exposure.step(low_qf.state, 1, 20000, 1800)
	t.check(high_qf.ok, "second half-nGy at quality factor twenty accepted")
	t.eq(high_qf.added_equivalent_nSv, 10, "new quality factor weights only the new interval")
	t.eq(high_qf.state.equivalent_dose_nSv, 10, "whole equivalent dose is ten nSv")
	t.eq(high_qf.state.equivalent_remainder, 1800000, "prior half nSv remains as a half-unit remainder")
	t.eq(high_qf.state.absorbed_dose_nGy, 1, "absorbed dose still accumulates across both intervals")

	t.begin("zero quality factor and repeated accumulation")
	var zero_qf := Exposure.step({}, 1, 0, 1800)
	t.eq(zero_qf.added_equivalent_nSv, 0, "zero quality factor contributes no equivalent dose")
	var repeated_a := Exposure.step({}, 1, 1000, 1800)
	var repeated_b := Exposure.step(repeated_a.state, 1, 1000, 1800)
	t.eq(repeated_b.state.equivalent_dose_nSv, 1, "two half-nGy intervals at QF one accumulate one nSv")

	t.begin("numeric envelope and overflow")
	t.check(not Exposure.step({}, -1, 1000, 60).ok, "negative dose rate rejected")
	t.check(not Exposure.step({}, 1, 100000001, 60).ok, "unsupported quality factor rejected")
	t.check(not Exposure.step({}, 1, 1000, 0).ok, "zero-duration exposure rejected")
	t.check(not Exposure.step({}, 500000000000, 100000, 86400).ok, "equivalent-dose overflow rejected without overflowing intermediate arithmetic")
	t.check(not Exposure.step({"equivalent_remainder": 3600000}, 0, 0, 1).ok, "out-of-range equivalent remainder rejected")
	completed = true
