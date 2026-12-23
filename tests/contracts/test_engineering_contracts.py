from __future__ import annotations

import copy
import unittest

from tools.engineering_contracts.validate import (
    aabb_intersects, canonical_json, classify_access, effective_transport,
    load_schemas, multiply_divide_checked, schema_errors, signed_transfer, transition_allowed,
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

    def test_valid_equipment_and_network_edge_resolve_external_schema_refs(self):
        access = {"service_face":"FRONT",
          "crew_working_volume":{"center_m":[0,0,0],"size_m":[1,1,1]},
          "component_extraction_volume":{"center_m":[0,0,0],"size_m":[0.5,0.5,0.5]},
          "restraint_search_radius_m":0.8,"requires_restraint":True,"base_repair_time_s":120,
          "tuning_penalties":{"obstructed_working_space_multiplier":3,"missing_restraint_multiplier":1.5},
          "classification":{"working_volume_obstruction_classes":["FLEXIBLE_CONDUIT"],
                            "extraction_blocking_classes":["RIGID_PIPE"]}}
        equipment = {"schema_version":"1.0.0","node_id":"HYD-TEST","archetype_id":"TEST",
          "assembly_tier":"STANDARDIZED_RACK",
          "physical":{"envelope_m":[1,1,2],"dry_mass_kg":100,"com_offset_m":[0,0,0]},
          "operating_state":{"mode":"NOMINAL","health_ratio":1,"acoustic_dba":30,"curves":[]},
          "ports":[port()],
          "buffers":{"thermal_capacitance_j_per_k":1000,"temperature_k":293.15,
                     "fluid_volume_m3":0.01,"gas_volume_m3":0,"species_mol":{"O2":2},"fluid_id":"WATER"},
          "maintenance":access}
        self.assertEqual(schema_errors(equipment,"equipment_node",self.schemas,self.registry), [])
        edge = {"schema_version":"1.0.0","edge_id":"EDGE-1","network_type":"WATER_CONDENSATE",
          "routing_mode":"TRUSS_SNAP","endpoint_a":"A:P1","endpoint_b":"B:P1",
          "geometry":{"length_m":1,"cross_section_m2":0.0001,"bend_count":0,"waypoints_m":[]},
          "transport":{"network_type":"WATER_CONDENSATE","hydraulic_resistance_pa_s2_per_kg2":10,
                       "max_mass_flow_kg_s":0.01,"biofilm_growth_rate_per_s":0.000001,"bidirectional":True},
          "fault_state":{"integrity":1,"leak_rate_fraction":0,"is_severed":False}}
        self.assertEqual(schema_errors(edge,"network_edge",self.schemas,self.registry), [])

    def test_service_port_rejects_network_limit_type_mismatch(self):
        instance = port()
        instance["limits"]["network_type"] = "ELECTRICAL"
        self.assertTrue(schema_errors(instance, "service_port", self.schemas, self.registry))

    def test_service_port_rejects_valid_but_cross_network_limits(self):
        instance = port(network="THERMAL_COOLANT")
        instance["limits"] = {"network_type":"ELECTRICAL","max_power_w":1000,"nominal_voltage_v":120,"max_current_a":10}
        errors = schema_errors(instance, "service_port", self.schemas, self.registry)
        self.assertTrue(errors)
    def test_service_port_semantic_validator_rejects_cross_network_keys(self):
        from tools.engineering_contracts.validate import validate_service_port_semantics
        instance = port(network="THERMAL_COOLANT")
        instance["limits"] = {"network_type":"ELECTRICAL","max_power_w":1000,
                              "nominal_voltage_v":120,"max_current_a":10}
        self.assertTrue(validate_service_port_semantics(instance))

    def test_service_port_rejects_missing_required_field(self):
        instance = port()
        del instance["connector_spec"]
        self.assertTrue(schema_errors(instance, "service_port", self.schemas, self.registry))

    def test_equipment_curve_rejects_unknown_unit(self):
        # Unit identifiers are constrained by the schema's SI-oriented token catalogue.
        instance = {"schema_version":"1.0.0","node_id":"E1","archetype_id":"TEST",
          "assembly_tier":"STANDARDIZED_RACK",
          "physical":{"envelope_m":[1,1,2],"dry_mass_kg":1,"com_offset_m":[0,0,0]},
          "operating_state":{"mode":"NOMINAL","health_ratio":1,"acoustic_dba":20,
            "curves":[{"metric":"heat","input_metric":"power","input_unit":"horsepower",
              "output_unit":"W","points":[[0,0],[1,2]],"interpolation":"PIECEWISE_LINEAR",
              "extrapolation":"CLAMP","valid_input_range":[0,1]}]},
          "ports":[port()],
          "buffers":{"thermal_capacitance_j_per_k":1,"temperature_k":293,"fluid_volume_m3":0,
            "gas_volume_m3":0,"species_mol":{},"fluid_id":"NONE"},
          "maintenance":{"service_face":"FRONT","crew_working_volume":{"center_m":[0,0,0],"size_m":[1,1,1]},
            "component_extraction_volume":{"center_m":[0,0,0],"size_m":[1,1,1]},
            "restraint_search_radius_m":0.8,"requires_restraint":True,"base_repair_time_s":1,
            "tuning_penalties":{"obstructed_working_space_multiplier":3,"missing_restraint_multiplier":1.5},
            "classification":{"working_volume_obstruction_classes":[],"extraction_blocking_classes":[]}}}
        self.assertTrue(schema_errors(instance,"equipment_node",self.schemas,self.registry))

    def test_solver_schema_rejects_float_tick_durations(self):
        instance = {"schema_version":"1.0.0","deterministic_seed":1,
          "time_stepping":{"macro_dt_us":60.5,"min_substep_dt_us":10,"max_substeps":6},
          "numeric_policy":{"runtime_representation":"SIGNED_INTEGER_FIXED_POINT","default_fixed_point_scales":{"dimensionless":{"canonical_unit":"1","scale":1000000,"intermediate_width":"INT128"},"power":{"canonical_unit":"W","scale":1,"intermediate_width":"INT128"},"energy":{"canonical_unit":"J","scale":1,"intermediate_width":"INT128"},"thermal_capacitance":{"canonical_unit":"J/K","scale":1,"intermediate_width":"INT128"},"mass":{"canonical_unit":"kg","scale":1000000,"intermediate_width":"INT128"},"mass_flow":{"canonical_unit":"kg/s","scale":1000000,"intermediate_width":"INT128"},"length":{"canonical_unit":"m","scale":1000000,"intermediate_width":"INT128"},"area":{"canonical_unit":"m2","scale":1000000000,"intermediate_width":"INT128"},"volume":{"canonical_unit":"m3","scale":1000000000,"intermediate_width":"INT128"},"volumetric_flow":{"canonical_unit":"m3/s","scale":1000000000,"intermediate_width":"INT128"},"species_amount":{"canonical_unit":"mol","scale":1000000,"intermediate_width":"INT128"},"pressure":{"canonical_unit":"Pa","scale":1,"intermediate_width":"INT128"},"temperature":{"canonical_unit":"K","scale":1000,"intermediate_width":"INT128"},"voltage":{"canonical_unit":"V","scale":1000,"intermediate_width":"INT128"},"current":{"canonical_unit":"A","scale":1000,"intermediate_width":"INT128"},"time":{"canonical_unit":"us","scale":1,"intermediate_width":"INT64"},"acoustic_level":{"canonical_unit":"dBA","scale":1000,"intermediate_width":"INT128"},"concentration":{"canonical_unit":"ppm","scale":1,"intermediate_width":"INT128"},"charge":{"canonical_unit":"C","scale":1000,"intermediate_width":"INT128"}},"unit_to_quantity":{"1":"dimensionless","W":"power","J":"energy","J/K":"thermal_capacitance","kg":"mass","kg/s":"mass_flow","m":"length","m2":"area","m3":"volume","m3/s":"volumetric_flow","mol":"species_amount","Pa":"pressure","K":"temperature","V":"voltage","A":"current","s":"time","dBA":"acoustic_level","ppm":"concentration","ms":"time"},"field_quantity_aliases":{"temperature_k":"temperature","delta_temperature_k":"temperature","time_s":"time","time_ms":"time"},"intermediate_arithmetic":{"signed_storage_width":"INT64","multiplication_width":"INT128","max_abs_operand_fixed":3000000000000,"overflow_policy":"REJECT_BEFORE_OPERATION"},"rounding_mode":"ROUND_HALF_EVEN","si_input_quantization":"REJECT_UNREPRESENTABLE"},
          "execution_order":{"node_order":"LEXICOGRAPHIC_ID","edge_order":"LEXICOGRAPHIC_ID","solver_order":["ELECTRICAL"]},
          "solver_limits":{"max_iterations_per_network":32,"convergence_epsilon_fixed":1},
          "conservation_tolerances":{"energy_abs_j":0.001,"mass_abs_kg":0.000001,"charge_abs_c":0.000001,"relative_tolerance_ppm":1},
          "bounds_and_failure":{"min_temp_k":2.7,"max_temp_k":5000,"min_pressure_pa":0,"max_pressure_pa":500000,"on_violation":"HALT_AND_DUMP_STATE"}}
        self.assertTrue(schema_errors(instance, "network_solver_config", self.schemas, self.registry))

    def test_production_scale_catalogue_maps_all_19_unit_tokens(self):
        schema = self.schemas["network_solver_config"]
        units = schema["properties"]["numeric_policy"]["properties"]["unit_to_quantity"]["const"]
        self.assertEqual(len(units), 19)
        self.assertEqual(units["s"], units["ms"])
        aliases = schema["properties"]["numeric_policy"]["properties"]["field_quantity_aliases"]["const"]
        self.assertEqual(aliases["temperature_k"], aliases["delta_temperature_k"])
        self.assertEqual(aliases["time_s"], aliases["time_ms"])
        scales = schema["properties"]["numeric_policy"]["properties"]["default_fixed_point_scales"]["properties"]
        self.assertEqual(scales["temperature"]["properties"]["canonical_unit"]["const"], "K")
        self.assertEqual(scales["time"]["properties"]["canonical_unit"]["const"], "us")

    def test_solver_semantics_reject_incompatible_substep(self):
        config = {"time_stepping":{"macro_dt_us":100,"min_substep_dt_us":30},
                  "bounds_and_failure":{"min_temp_k":10,"max_temp_k":5,"min_pressure_pa":0,"max_pressure_pa":0}}
        errors = validate_solver_semantics(config)
        self.assertEqual(len(errors), 3)


class ContractTests(unittest.TestCase):
    def test_inventory_mass_is_derived_from_species_and_fluid_density(self):
        from decimal import Decimal
        from tools.engineering_contracts.validate import derive_inventory_masses
        result = derive_inventory_masses({"fluid_id":"WATER","fluid_volume_m3":0.01,"species_mol":{"O2":2,"N2":1}}, {"WATER":Decimal("997.0474")}, dry_mass_kg=100)
        expected_gas = Decimal("2") * Decimal("0.0319988") + Decimal("0.0280134")
        expected_fluid = Decimal("0.01") * Decimal("997.0474")
        self.assertEqual(result["gas_mass_kg"], expected_gas)
        self.assertEqual(result["fluid_mass_kg"], expected_fluid)
        self.assertEqual(result["wet_mass_kg"], Decimal("100") + expected_gas + expected_fluid)

    def test_inventory_mass_rejects_unknown_species_and_undefined_density(self):
        from tools.engineering_contracts.validate import derive_inventory_masses
        with self.assertRaisesRegex(ValueError, "unknown gas species"):
            derive_inventory_masses({"species_mol":{"ARGON":1},"fluid_volume_m3":0,"fluid_id":"NONE"}, {})
        with self.assertRaisesRegex(ValueError, "undefined fluid density"):
            derive_inventory_masses({"species_mol":{},"fluid_volume_m3":1,"fluid_id":"UNKNOWN"}, {})

    def test_inventory_load_validator_rejects_unknown_density(self):
        from tools.engineering_contracts.validate import validate_equipment_inventory
        equipment = {"physical":{"dry_mass_kg":10},
                     "buffers":{"fluid_id":"UNREGISTERED","fluid_volume_m3":0.5,"species_mol":{}}}
        self.assertIn("undefined fluid density", validate_equipment_inventory(equipment, {})[0])

    def test_inventory_mass_rejects_authored_mass_cache(self):
        from tools.engineering_contracts.validate import derive_inventory_masses
        with self.assertRaisesRegex(ValueError, "must not be authored"):
            derive_inventory_masses({"species_mol":{},"fluid_volume_m3":0,"fluid_id":"NONE","gas_mass_kg":0}, {})

    def test_fixed_point_operand_cap_is_enforced_at_and_above_boundary(self):
        from tools.engineering_contracts.validate import MAX_ABS_OPERAND_FIXED
        self.assertEqual(multiply_divide_checked(MAX_ABS_OPERAND_FIXED, 1, 1), MAX_ABS_OPERAND_FIXED)
        with self.assertRaisesRegex(ValueError, "MAX_ABS_OPERAND_FIXED"):
            multiply_divide_checked(MAX_ABS_OPERAND_FIXED + 1, 1, 1)
        with self.assertRaisesRegex(ValueError, "MAX_ABS_OPERAND_FIXED"):
            multiply_divide_checked(1, -(MAX_ABS_OPERAND_FIXED + 1), 1)

    def test_int128_intermediate_overflow_is_checked_before_multiplication(self):
        from unittest.mock import patch
        with patch("tools.engineering_contracts.validate.MAX_ABS_OPERAND_FIXED", 1 << 100):
            with self.assertRaisesRegex(OverflowError, "INT128 intermediate"):
                multiply_divide_checked(1 << 100, 1 << 100, 1, "INT128")

    def test_int64_intermediate_overflow_is_rejected_even_when_quotient_would_fit(self):
        from tools.engineering_contracts.validate import MAX_ABS_OPERAND_FIXED
        with self.assertRaisesRegex(OverflowError, "INT64 intermediate"):
            multiply_divide_checked(MAX_ABS_OPERAND_FIXED, MAX_ABS_OPERAND_FIXED, MAX_ABS_OPERAND_FIXED, "INT64")

    def test_signed_round_half_even_for_positive_negative_and_negative_divisors(self):
        self.assertEqual(multiply_divide_checked(5, 1, 2), 2)
        self.assertEqual(multiply_divide_checked(7, 1, 2), 4)
        self.assertEqual(multiply_divide_checked(-5, 1, 2), -2)
        self.assertEqual(multiply_divide_checked(-7, 1, 2), -4)
        self.assertEqual(multiply_divide_checked(5, 1, -2), -2)
        self.assertEqual(multiply_divide_checked(-5, 1, -2), 2)

    def test_int64_result_boundaries_and_overflow(self):
        int64_max_a, int64_max_b = 153092023, 60247241209
        self.assertEqual(int64_max_a * int64_max_b, (1 << 63) - 1)
        self.assertEqual(multiply_divide_checked(int64_max_a, int64_max_b, 1), (1 << 63) - 1)
        self.assertEqual(multiply_divide_checked(-(1 << 41), 1 << 22, 1), -(1 << 63))
        with self.assertRaisesRegex(OverflowError, "signed INT64"):
            multiply_divide_checked(1 << 41, 1 << 22, 1)

    def test_zero_numerator_and_zero_divisor(self):
        self.assertEqual(multiply_divide_checked(0, -3, -7), 0)
        with self.assertRaisesRegex(ValueError, "divisor cannot be zero"):
            multiply_divide_checked(1, 1, 0)

    def test_signed_bidirectional_flow_conserves_quantity(self):
        a_after, b_after = signed_transfer(100, 20, 25)
        self.assertEqual((a_after, b_after), (75, 45))
        self.assertEqual(a_after + b_after, 120)
        a_after, b_after = signed_transfer(100, 20, -15)
        self.assertEqual((a_after, b_after), (115, 5))
        self.assertEqual(a_after + b_after, 120)

    def test_equipment_semantics_reject_com_outside_envelope_and_unsorted_curve(self):
        from tools.engineering_contracts.validate import validate_equipment_semantics
        equipment = {"physical":{"envelope_m":[1,1,2],"com_offset_m":[0.6,0,0]},
          "ports":[],"operating_state":{"curves":[{"metric":"efficiency","points":[[1,1],[0,0]],"valid_input_range":[0,1]}]}}
        errors = validate_equipment_semantics(equipment)
        self.assertEqual(len(errors), 2)

    def test_graph_rejects_mismatched_connector_specs(self):
        from tools.engineering_contracts.validate import validate_graph
        a = {"ports":[port("P1", connector="QD_A")]}
        b = {"ports":[port("P1", connector="QD_B")]}
        edge = {"edge_id":"E1","endpoint_a":"A:P1","endpoint_b":"B:P1","network_type":"WATER_CONDENSATE"}
        self.assertIn("connector_spec mismatch", validate_graph({"A":a,"B":b},[edge])[0])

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

    def test_mul_div_golden_vectors_are_reproducible(self):
        import json
        from pathlib import Path
        from tools.engineering_contracts.export_mul_div_vectors import generate_vectors
        fixture = Path(__file__).resolve().parents[1] / "fixtures" / "engineering" / "mul_div_golden_vectors.json"
        self.assertEqual(json.loads(fixture.read_text(encoding="utf-8")), generate_vectors())


if __name__ == "__main__":
    unittest.main()
