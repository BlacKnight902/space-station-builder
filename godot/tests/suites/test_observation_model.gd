## Sensor calibration, uncertainty, quantization and saturation tests.
extends RefCounted

const Observation = preload("res://sim/environment/observation_model.gd")

var fast := false
var completed := false


func run(t) -> void:
	t.begin("calibrated measurement and uncertainty")
	var sensor := {
		"gain_permille": 900,
		"offset": 10,
		"bias": 5,
		"uncertainty": 3,
		"resolution": 10,
		"minimum": 0,
		"maximum": 1500,
		"calibration_version": "CAL-01",
	}
	var measured := Observation.measure(1000, sensor, -2)
	t.check(measured.ok, "calibrated sensor returns a reading")
	t.eq(measured.value, 910, "gain, offset, bias, noise and quantization applied")
	t.eq(measured.uncertainty, 3, "measurement uncertainty is reported")
	t.eq(measured.calibration_version, "CAL-01", "calibration provenance is retained")
	t.eq(measured.saturated, false, "in-range measurement not saturated")

	t.begin("saturation and invalid calibration")
	var saturated := Observation.measure(2000, sensor)
	t.eq(saturated.saturated, true, "out-of-range signal is flagged as saturated")
	t.eq(saturated.value, 1500, "saturated reading is bounded by instrument range")
	t.check(not Observation.measure(100, {"gain_permille": 1000, "resolution": 1}).ok, "missing calibration provenance rejected")
	t.check(not Observation.measure(100, {"gain_permille": 1000, "resolution": 0, "uncertainty": 1, "calibration_version": "x"}).ok, "zero resolution rejected")
	completed = true
