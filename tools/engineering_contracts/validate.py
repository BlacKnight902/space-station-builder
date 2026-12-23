"""SSB-ENG-001 schema and semantic contract validation.

This validates authored data contracts. It is not a physical network solver.
"""
from __future__ import annotations

import json
from decimal import Decimal, InvalidOperation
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
INT64_MAX = (1 << 63) - 1
INT128_MAX = (1 << 127) - 1
INT64_MIN = -(1 << 63)
INT128_MIN = -(1 << 127)
MAX_ABS_OPERAND_FIXED = 3_000_000_000_000
# IUPAC standard atomic weights/isotopic composition conventions expressed as kg/mol.
SPECIES_MOLAR_MASS_KG_PER_MOL = {
    "O2": Decimal("0.0319988"),
    "N2": Decimal("0.0280134"),
    "CO2": Decimal("0.0440095"),
    "H2O": Decimal("0.01801528"),
    "CH4": Decimal("0.0160425"),
    "H2": Decimal("0.00201588"),
}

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


def validate_service_port_semantics(port: dict[str, Any]) -> list[str]:
    """Enforce network discriminator and exact network-specific limit keys."""
    network = port.get("network_type")
    limits = port.get("limits", {})
    expected = {
        "ELECTRICAL": {"network_type", "max_power_w", "nominal_voltage_v", "max_current_a"},
        "THERMAL_COOLANT": {"network_type", "max_mass_flow_kg_s", "max_pressure_pa", "min_temp_k", "max_temp_k"},
        "ATMOSPHERE": {"network_type", "max_vol_flow_m3_s", "max_pressure_pa"},
        "WATER_CONDENSATE": {"network_type", "max_mass_flow_kg_s", "max_pressure_pa", "min_temp_k", "max_temp_k"},
        "DATA_TELEMETRY": {"network_type", "max_payload_bytes", "max_latency_ms"},
    }
    errors = []
    if network not in expected:
        return [f"port {port.get('port_id')}: unknown network_type"]
    if limits.get("network_type") != network:
        errors.append(f"port {port.get('port_id')}: limits.network_type must match network_type")
    if set(limits) != expected[network]:
        errors.append(f"port {port.get('port_id')}: limits keys do not match {network} contract")
    return errors


def derive_inventory_masses(buffers: dict[str, Any],
                            fluid_density_catalogue_kg_m3: dict[str, Decimal | int | str],
                            dry_mass_kg: Decimal | int | str = 0) -> dict[str, Decimal]:
    """Derive gas and fluid masses; authored mass caches are intentionally unsupported."""
    if "gas_mass_kg" in buffers or "fluid_mass_kg" in buffers:
        raise ValueError("inventory masses are derived and must not be authored")
    gas_mass = Decimal("0")
    species = buffers.get("species_mol", {})
    for name, amount in species.items():
        if name not in SPECIES_MOLAR_MASS_KG_PER_MOL:
            raise ValueError(f"unknown gas species {name!r}; no canonical molar mass")
        try:
            gas_mass += Decimal(str(amount)) * SPECIES_MOLAR_MASS_KG_PER_MOL[name]
        except (InvalidOperation, TypeError) as exc:
            raise ValueError(f"invalid amount for species {name!r}") from exc
    volume = Decimal(str(buffers.get("fluid_volume_m3", 0)))
    fluid_id = buffers.get("fluid_id")
    if volume < 0:
        raise ValueError("fluid_volume_m3 cannot be negative")
    if volume == 0:
        if fluid_id != "NONE":
            raise ValueError("fluid_id must be NONE when fluid_volume_m3 is zero")
        fluid_mass = Decimal("0")
    else:
        if not fluid_id or fluid_id not in fluid_density_catalogue_kg_m3:
            raise ValueError(f"undefined fluid density for fluid_id {fluid_id!r}")
        density = Decimal(str(fluid_density_catalogue_kg_m3[fluid_id]))
        if density <= 0:
            raise ValueError(f"fluid density for {fluid_id!r} must be positive")
        fluid_mass = volume * density
    return {"gas_mass_kg": gas_mass, "fluid_mass_kg": fluid_mass,
            "wet_mass_kg": Decimal(str(dry_mass_kg)) + gas_mass + fluid_mass}


def validate_equipment_inventory(equipment: dict[str, Any],
                                 fluid_density_catalogue_kg_m3: dict[str, Decimal | int | str]) -> list[str]:
    try:
        derive_inventory_masses(equipment.get("buffers", {}),
                                fluid_density_catalogue_kg_m3,
                                equipment.get("physical", {}).get("dry_mass_kg", 0))
    except (ValueError, InvalidOperation) as exc:
        return [str(exc)]
    return []


def multiply_divide_checked(a: int, b: int, divisor: int, width: str = "INT128") -> int:
    """Multiply, divide, and round with bounded signed-integer semantics.

    Operand bounds and intermediate overflow are checked before multiplication.
    Division uses exact signed ROUND_HALF_EVEN; the returned value must fit INT64.
    """
    limits = {"INT64": (INT64_MIN, INT64_MAX), "INT128": (INT128_MIN, INT128_MAX)}
    if width not in limits:
        raise ValueError(f"unsupported intermediate width {width!r}")
    if abs(a) > MAX_ABS_OPERAND_FIXED or abs(b) > MAX_ABS_OPERAND_FIXED:
        raise ValueError("operand exceeds MAX_ABS_OPERAND_FIXED")
    if divisor == 0:
        raise ValueError("divisor cannot be zero")

    lo, hi = limits[width]
    product_negative = (a < 0) != (b < 0)
    # The negative range has one additional representable magnitude (e.g. INT128_MIN).
    product_magnitude_limit = -lo if product_negative else hi
    if a != 0 and abs(b) > product_magnitude_limit // abs(a):
        raise OverflowError(f"{width} intermediate multiplication overflow")

    # Safe only after the pre-operation division guard above.
    product = a * b
    divisor_magnitude = abs(divisor)
    quotient, remainder = divmod(abs(product), divisor_magnitude)
    doubled_remainder = 2 * remainder
    if doubled_remainder > divisor_magnitude or (
        doubled_remainder == divisor_magnitude and (quotient & 1) == 1
    ):
        quotient += 1

    result_negative = product_negative != (divisor < 0)
    result = -quotient if result_negative and quotient else quotient
    if result < INT64_MIN or result > INT64_MAX:
        raise OverflowError("result does not fit signed INT64 runtime storage")
    return result


def validate_equipment_semantics(
    equipment: dict[str, Any],
    fluid_density_catalogue_kg_m3: dict[str, Decimal | int | str] | None = None,
) -> list[str]:
    errors: list[str] = []
    if "buffers" in equipment:
        errors.extend(validate_equipment_inventory(equipment, fluid_density_catalogue_kg_m3 or {}))
    physical = equipment.get("physical", {})
    envelope = physical.get("envelope_m", [0, 0, 0])
    com = physical.get("com_offset_m", [0, 0, 0])
    if len(envelope) == 3 and len(com) == 3 and any(abs(com[i]) > envelope[i] / 2 for i in range(3)):
        errors.append("center-of-mass offset lies outside the equipment envelope")
    for port in equipment.get("ports", []):
        errors.extend(validate_service_port_semantics(port))
        limits = port.get("limits", {})
        if port.get("network_type") in {"THERMAL_COOLANT", "WATER_CONDENSATE"} and limits.get("min_temp_k", 0) > limits.get("max_temp_k", 0):
            errors.append(f"port {port.get('port_id')}: min_temp_k exceeds max_temp_k")
    for curve in equipment.get("operating_state", {}).get("curves", []):
        points = curve.get("points", [])
        if any(points[i][0] >= points[i + 1][0] for i in range(len(points) - 1)):
            errors.append(f"curve {curve.get('metric')}: input coordinates must be strictly increasing")
        valid_range = curve.get("valid_input_range", [])
        if len(valid_range) == 2 and valid_range[0] > valid_range[1]:
            errors.append(f"curve {curve.get('metric')}: valid_input_range is reversed")
    return errors




def validate_equipment_contract(
    equipment: dict[str, Any],
    fluid_density_catalogue_kg_m3: dict[str, Decimal | int | str],
    schemas=None,
    registry=None,
) -> list[str]:
    """Load-time gate: structural schema plus semantic inventory/port/geometry checks."""
    if schemas is None or registry is None:
        schemas, registry = load_schemas()
    errors = schema_errors(equipment, "equipment_node", schemas, registry)
    if errors:
        return errors
    return validate_equipment_semantics(equipment, fluid_density_catalogue_kg_m3)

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
