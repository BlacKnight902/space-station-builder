"""SSB-ENG-001 schema and semantic contract validation.

This validates authored data contracts. It is not a physical network solver.
"""
from __future__ import annotations

import json
from pathlib import Path
from typing import Any

from jsonschema import Draft202012Validator
from referencing import Registry, Resource

ROOT = Path(__file__).resolve().parents[2]
SCHEMA_DIR = ROOT / "schemas" / "v1"
SCHEMA_FILES = (
    "service_port.schema.json",
    "maintenance_access.schema.json",
    "equipment_node.schema.json",
    "network_edge.schema.json",
    "network_solver_config.schema.json",
)
BASE_URI = "https://schemas.spacestationbuilder.dev/engineering/v1/"
NETWORKS = {"ELECTRICAL", "THERMAL_COOLANT", "ATMOSPHERE", "WATER_CONDENSATE", "DATA_TELEMETRY"}
STATES = ("OFF", "STARTUP", "NOMINAL", "DEGRADED", "FAULT")
TRANSITIONS = {
    "OFF": {"STARTUP", "FAULT"},
    "STARTUP": {"NOMINAL", "DEGRADED", "FAULT", "OFF"},
    "NOMINAL": {"DEGRADED", "FAULT", "OFF"},
    "DEGRADED": {"NOMINAL", "FAULT", "OFF"},
    "FAULT": {"OFF"},
}


def load_schemas() -> tuple[dict[str, dict[str, Any]], Registry]:
    schemas = {name.removesuffix(".schema.json"): json.loads((SCHEMA_DIR / name).read_text()) for name in SCHEMA_FILES}
    resources = []
    for schema in schemas.values():
        Draft202012Validator.check_schema(schema)
        resources.append((schema["$id"], Resource.from_contents(schema)))
    return schemas, Registry().with_resources(resources)


def schema_errors(instance: Any, schema_name: str, schemas=None, registry=None) -> list[str]:
    if schemas is None or registry is None:
        schemas, registry = load_schemas()
    validator = Draft202012Validator(schemas[schema_name], registry=registry)
    return [f"{'/'.join(map(str, error.absolute_path)) or '<root>'}: {error.message}"
            for error in validator.iter_errors(instance)]


def require_valid(instance: Any, schema_name: str, schemas=None, registry=None) -> None:
    errors = schema_errors(instance, schema_name, schemas, registry)
    if errors:
        raise ValueError(f"{schema_name} invalid: " + "; ".join(errors))


def validate_equipment_semantics(equipment: dict[str, Any]) -> list[str]:
    errors: list[str] = []
    physical = equipment.get("physical", {})
    envelope = physical.get("envelope_m", [0, 0, 0])
    com = physical.get("com_offset_m", [0, 0, 0])
    if len(envelope) == 3 and len(com) == 3 and any(abs(com[i]) > envelope[i] / 2 for i in range(3)):
        errors.append("center-of-mass offset lies outside the equipment envelope")
    for port in equipment.get("ports", []):
        limits = port.get("limits", {})
        if limits.get("network_type") != port.get("network_type"):
            errors.append(f"port {port.get('port_id')}: limits.network_type must match network_type")
        if port.get("network_type") == "THERMAL_COOLANT" and limits.get("min_temp_k", 0) > limits.get("max_temp_k", 0):
            errors.append(f"port {port.get('port_id')}: min_temp_k exceeds max_temp_k")
        if port.get("network_type") == "WATER_CONDENSATE" and limits.get("min_temp_k", 0) > limits.get("max_temp_k", 0):
            errors.append(f"port {port.get('port_id')}: min_temp_k exceeds max_temp_k")
    for curve in equipment.get("operating_state", {}).get("curves", []):
        points = curve.get("points", [])
        if any(points[i][0] >= points[i + 1][0] for i in range(len(points) - 1)):
            errors.append(f"curve {curve.get('metric')}: input coordinates must be strictly increasing")
        valid_range = curve.get("valid_input_range", [])
        if len(valid_range) == 2 and valid_range[0] > valid_range[1]:
            errors.append(f"curve {curve.get('metric')}: valid_input_range is reversed")
    return errors


def validate_graph(nodes: dict[str, dict[str, Any]], edges: list[dict[str, Any]]) -> list[str]:
    """Check endpoint existence, network type and connector compatibility."""
    errors: list[str] = []
    for edge in edges:
        a, b = edge["endpoint_a"].split(":", 1), edge["endpoint_b"].split(":", 1)
        if a[0] not in nodes or b[0] not in nodes:
            errors.append(f"edge {edge['edge_id']}: endpoint node missing")
            continue
        ports = []
        for node_id, port_id in (a, b):
            port = next((p for p in nodes[node_id].get("ports", []) if p["port_id"] == port_id), None)
            if port is None:
                errors.append(f"edge {edge['edge_id']}: port {node_id}:{port_id} missing")
                ports = []
                break
            ports.append(port)
        if len(ports) != 2:
            continue
        if any(p["network_type"] != edge["network_type"] for p in ports):
            errors.append(f"edge {edge['edge_id']}: endpoint network type mismatch")
        if ports[0]["connector_spec"] != ports[1]["connector_spec"]:
            errors.append(f"edge {edge['edge_id']}: connector_spec mismatch")
    return errors


def signed_transfer(inventory_a: int, inventory_b: int, signed_flow: int) -> tuple[int, int]:
    """Return endpoint inventories; positive flow is A->B, negative is B->A."""
    if inventory_a < 0 or inventory_b < 0:
        raise ValueError("inventories cannot be negative")
    if signed_flow >= 0:
        if signed_flow > inventory_a:
            raise ValueError("transfer exceeds endpoint A inventory")
        return inventory_a - signed_flow, inventory_b + signed_flow
    reverse = -signed_flow
    if reverse > inventory_b:
        raise ValueError("reverse transfer exceeds endpoint B inventory")
    return inventory_a + reverse, inventory_b - reverse


def effective_transport(edge: dict[str, Any], requested_flow: int) -> int:
    """A severed edge carries no transport; otherwise retain signed flow."""
    if edge.get("fault_state", {}).get("is_severed", False):
        return 0
    return requested_flow


def transition_allowed(current: str, target: str) -> bool:
    if current not in TRANSITIONS or target not in STATES:
        return False
    return target == current or target in TRANSITIONS[current]


def aabb_intersects(a: dict[str, Any], b: dict[str, Any]) -> bool:
    """Axis-aligned boxes in the same declared coordinate frame; touching is non-overlap."""
    if a.get("coordinate_frame", "EQUIPMENT_LOCAL") != b.get("coordinate_frame", "EQUIPMENT_LOCAL"):
        raise ValueError("AABBs must use the same coordinate frame")
    for axis in range(3):
        if abs(a["center_m"][axis] - b["center_m"][axis]) >= (a["size_m"][axis] + b["size_m"][axis]) / 2:
            return False
    return True


def classify_access(working_volume: dict[str, Any], extraction_volume: dict[str, Any],
                    obstructions: list[dict[str, Any]], working_classes: set[str],
                    extraction_classes: set[str]) -> str:
    """BLOCKED outranks OBSTRUCTED; only declared obstruction classes count."""
    for item in obstructions:
        volume = item["volume"]
        kind = item["class"]
        if kind in extraction_classes and aabb_intersects(extraction_volume, volume):
            return "BLOCKED"
    for item in obstructions:
        if item["class"] in working_classes and aabb_intersects(working_volume, item["volume"]):
            return "OBSTRUCTED"
    return "CLEAR"


def canonical_json(value: Any) -> str:
    """Stable serialization for contract/config artifacts (not a runtime solver)."""
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=False, allow_nan=False)


def validate_solver_semantics(config: dict[str, Any]) -> list[str]:
    errors = []
    stepping = config.get("time_stepping", {})
    macro, sub = stepping.get("macro_dt_us", 0), stepping.get("min_substep_dt_us", 0)
    if macro and sub and sub > macro:
        errors.append("min_substep_dt_us cannot exceed macro_dt_us")
    if macro and sub and macro % sub:
        errors.append("macro_dt_us must be an integer multiple of min_substep_dt_us")
    bounds = config.get("bounds_and_failure", {})
    if bounds.get("min_temp_k", 0) >= bounds.get("max_temp_k", 0):
        errors.append("min_temp_k must be below max_temp_k")
    if bounds.get("min_pressure_pa", 0) >= bounds.get("max_pressure_pa", 0):
        errors.append("min_pressure_pa must be below max_pressure_pa")
    return errors


def main() -> int:
    schemas, registry = load_schemas()
    print(f"PASS: {len(schemas)} Draft 2020-12 schemas are structurally valid")
    for name, schema in schemas.items():
        print(f"  {name}: {schema['$id']}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
