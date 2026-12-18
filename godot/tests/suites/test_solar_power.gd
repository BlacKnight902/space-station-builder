## Integer-only production solar-array conversion tests.
extends RefCounted

const SolarPower = preload("res://sim/environment/solar_power.gd")

var fast := false
var completed := false


func run(t) -> void:
	t.begin("solar array unit and conservation arithmetic")
	var one_au := SolarPower.output_mw(1361600, 100000, 300)
	t.check(one_au.ok, "valid solar array inputs accepted")
	t.eq(one_au.electrical_power_mw, 4084800, "10 m2 at 30 percent and 1 AU gives 4084.8 W")
	t.eq(one_au.conversion_remainder, 0, "reference case has no fractional milliwatt remainder")
	var two_au := SolarPower.output_mw(340400, 100000, 300)
	t.eq(two_au.electrical_power_mw, 1021200, "2 AU inverse-square flux yields one quarter power")
	var no_sun := SolarPower.output_mw(0, 100000, 300)
	t.eq(no_sun.electrical_power_mw, 0, "eclipse boundary supplies zero direct solar power")
	var no_area := SolarPower.output_mw(1361600, 0, 300)
	t.eq(no_area.electrical_power_mw, 0, "zero active area supplies no power")
	var no_efficiency := SolarPower.output_mw(1361600, 100000, 0)
	t.eq(no_efficiency.electrical_power_mw, 0, "zero conversion efficiency supplies no power")
	var ideal := SolarPower.output_mw(1000000, 10000, 1000)
	t.eq(ideal.electrical_power_mw, 1000000, "100 percent conversion preserves incident power on one square metre")
	t.begin("invalid inputs rejected")
	t.check(not SolarPower.output_mw(-1, 10000, 300).ok, "negative irradiance rejected")
	t.check(not SolarPower.output_mw(10000001, 10000, 300).ok, "irradiance outside declared numeric envelope rejected")
	t.check(not SolarPower.output_mw(1000000, -1, 300).ok, "negative area rejected")
	t.check(not SolarPower.output_mw(1000000, 10000, 1001).ok, "efficiency above 100 percent rejected")
	t.check(not SolarPower.output_mw(1000000, 10000, 300, 10000000).ok, "out-of-range conversion remainder rejected")
	var first := SolarPower.output_mw(1000000, 1, 333)
	var second := SolarPower.output_mw(1000000, 1, 333, first.conversion_remainder)
	var third := SolarPower.output_mw(1000000, 1, 333, second.conversion_remainder)
	var fourth := SolarPower.output_mw(1000000, 1, 333, third.conversion_remainder)
	t.eq(first.electrical_power_mw + second.electrical_power_mw + third.electrical_power_mw + fourth.electrical_power_mw, 133, "carried fractional remainder prevents repeated truncation loss")
	t.eq(fourth.conversion_remainder, 2000000, "conversion remainder remains bounded and traceable")
	completed = true
