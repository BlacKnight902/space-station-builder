## Deterministic series, redundant and common-cause service capability tests.
extends RefCounted

const Reliability = preload("res://sim/environment/reliability_model.gd")

var fast := false
var completed := false


func run(t) -> void:
	t.begin("series dependencies")
	var components := {
		"pump": {"state": "operational"},
		"controller": {"state": "degraded"},
		"valve": {"state": "failed"},
	}
	var series := Reliability.service_state(components, {"required": ["pump", "controller", "valve"]})
	t.check(series.ok, "known series dependencies evaluated")
	t.eq(series.available, false, "one failed required component disables service")
	t.check(series.failed_dependencies.has("valve"), "failed component is reported")

	t.begin("parallel alternatives and common cause")
	var redundant := {
		"pump_a": {"state": "failed", "common_cause_id": "power_bus"},
		"pump_b": {"state": "operational", "common_cause_id": "power_bus"},
	}
	var service := Reliability.service_state(redundant, {"required": [], "alternative_groups": {"flow": ["pump_a", "pump_b"]}})
	t.eq(service.available, true, "one functioning independent alternative preserves service")
	var common_failure := Reliability.service_state(redundant, {"required": [], "alternative_groups": {"flow": ["pump_a", "pump_b"]}}, {"power_bus": true})
	t.eq(common_failure.available, false, "common-cause event disables both redundant components")
	t.check(not Reliability.service_state({}, {"required": ["missing"]}).ok, "unknown required component rejected")
	completed = true
