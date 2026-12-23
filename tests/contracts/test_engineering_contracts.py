from __future__ import annotations

import copy
import unittest

from tools.engineering_contracts.validate import (
    aabb_intersects, canonical_json, classify_access, effective_transport,
    load_schemas, schema_errors, signed_transfer, transition_allowed,
    validate_solver_semantics,
)


def port(port_id="P1", network="WATER_CONDENSATE", connector="QD_WATER_12MM"):
    limits = {
        "network_type": network, "max_mass_flow_kg_s": 0.01,
        "max_pressure_pa": 300000, "min_temp_k": 273.15, "max_temp_k": 350.0,
    }
    return {"port_id": port_id, "network_type": network, "connector_spec": connector,
            "face": "FRONT", "local_offset_m": [0, 0, 0],
            "flow_polarity": "BIDIRECTIONAL_SIGNED", "limits": limits}


def aabb(center, size, frame="EQUIPMENT_LOCAL"):
    return {"center_m": center, "size_m": size, "coordinate_frame": frame}


class SchemaTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.schemas, cls.registry = load_schemas()

    def test_all_five_schemas_are_draft_2020_12(self):
        self.assertEqual(len(self.schemas), 5)
        for schema in self.schemas.values():
            self.assertEqual(schema["$schema"], "https://json-schema.org/draft/2020-12/schema")
            self.assertTrue(schema["$id"].startswith("https://schemas.spacestationbuilder.dev/engineering/v1/"))

    def test_service_port_rejects_network_limit_type_mismatch(self):
        instance = port()
        instance["limits"]["network_type"] = "ELECTRICAL"
        self.assertTrue(schema_errors(instance, "service_port", self.schemas, self.registry))

    def test_service_port_rejects_non_si_or_missing_required_field(self):
        instance = port()
        del instance["connector_spec"]
        self.assertTrue(schema_errors(instance, "service_port", self.schemas, self.registry))

    def test_solver_schema_rejects_float_tick_durations(self):
        instance = {"schema_version":"1.0.0","deterministic_seed":1,
          "time_stepping":{"macro_dt_us":60.0,"min_substep_dt_us":10,"max_substeps":6},
          "numeric_policy":{"runtime_representation":"SIGNED_INTEGER_FIXED_POINT","fixed_point_scale":1000,"rounding_mode":"ROUND_HALF_EVEN","si_input_quantization":"REJECT_UNREPRESENTABLE"},
          "execution_order":{"node_order":"LEXICOGRAPHIC_ID","edge_order":"LEXICOGRAPHIC_ID","solver_order":["ELECTRICAL"]},
          "solver_limits":{"max_iterations_per_network":32,"convergence_epsilon_fixed":1},
          "conservation_tolerances":{"energy_abs_j":0.001,"mass_abs_kg":0.000001,"charge_abs_c":0.000001,"relative_tolerance_ppm":1},
          "bounds_and_failure":{"min_temp_k":2.7,"max_temp_k":5000,"min_pressure_pa":0,"max_pressure_pa":500000,"on_violation":"HALT_AND_DUMP_STATE"}}
        self.assertTrue(schema_errors(instance, "network_solver_config", self.schemas, self.registry))

    def test_solver_semantics_reject_incompatible_substep(self):
        config = {"time_stepping":{"macro_dt_us":100,"min_substep_dt_us":30},
                  "bounds_and_failure":{"min_temp_k":10,"max_temp_k":5,"min_pressure_pa":0,"max_pressure_pa":0}}
        errors = validate_solver_semantics(config)
        self.assertEqual(len(errors), 3)


class ContractTests(unittest.TestCase):
    def test_signed_bidirectional_flow_conserves_quantity(self):
        a_after, b_after = signed_transfer(100, 25)
        self.assertEqual((a_after, b_after), (75, 25))
        self.assertEqual(a_after + b_after, 100)
        a_after, b_after = signed_transfer(100, -25)
        self.assertEqual((a_after, b_after), (125, -25))
        self.assertEqual(a_after + abs(b_after), 150)  # reverse transfer is represented by signed endpoint delta

    def test_severed_edge_carries_zero_flow(self):
        edge = {"fault_state":{"is_severed":True}}
        self.assertEqual(effective_transport(edge, -42), 0)

    def test_operating_state_transition_table_is_deterministic(self):
        self.assertTrue(transition_allowed("NOMINAL", "DEGRADED"))
        self.assertFalse(transition_allowed("FAULT", "NOMINAL"))
        self.assertTrue(transition_allowed("FAULT", "OFF"))

    def test_aabb_touching_is_not_overlap(self):
        self.assertFalse(aabb_intersects(aabb([0,0,0],[1,1,1]), aabb([1,0,0],[1,1,1])))

    def test_access_classification_distinguishes_obstructed_and_blocked(self):
        working, extraction = aabb([0,0,0],[2,2,2]), aabb([0,0,0],[1,1,1])
        soft = [{"class":"FLEXIBLE_CONDUIT","volume":aabb([0.2,0,0],[0.2,0.2,0.2])}]
        hard = [{"class":"RIGID_PIPE","volume":aabb([0,0,0],[0.2,0.2,0.2])}]
        self.assertEqual(classify_access(working, extraction, soft, {"FLEXIBLE_CONDUIT"}, {"RIGID_PIPE"}), "OBSTRUCTED")
        self.assertEqual(classify_access(working, extraction, hard, {"FLEXIBLE_CONDUIT"}, {"RIGID_PIPE"}), "BLOCKED")
        self.assertEqual(classify_access(working, extraction, [], {"FLEXIBLE_CONDUIT"}, {"RIGID_PIPE"}), "CLEAR")

    def test_canonical_json_is_key_order_independent(self):
        self.assertEqual(canonical_json({"b":2,"a":1}), canonical_json({"a":1,"b":2}))


if __name__ == "__main__":
    unittest.main()
