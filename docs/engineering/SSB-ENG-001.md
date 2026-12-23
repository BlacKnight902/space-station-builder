# SSB-ENG-001 contract validation

Draft 0.2.0 — versioned schemas and semantic harness only. No greenhouse hardware manifests or physical network solver are included.

## Install and run

```bash
python3 -m pip install -r requirements-dev.txt
python3 -m tools.engineering_contracts.validate
python3 -m unittest discover -s tests/contracts -v
```

The validator uses JSON Schema Draft 2020-12 and local URI resolution. It validates authored JSON contracts and selected cross-field semantics; it does not claim to solve electrical, thermal, fluid, atmospheric or data networks.

## Schema set

- `equipment_node.schema.json`: common rack/custom assembly envelope, dry mass, state, curves, inventories and ports.
- `service_port.schema.json`: five typed port families, network-discriminated limits and matching semantic key-set validation.
- `network_edge.schema.json`: endpoint topology, routing geometry, network-specific transport parameters and faults.
- `maintenance_access.schema.json`: separate crew working and rigid extraction AABBs.
- `network_solver_config.schema.json`: deterministic integer timestep, normative fixed-point quantity scales, sorted execution order and bounded iteration.

## Single-source inventory mass

Authored equipment buffers contain `species_mol`, `fluid_volume_m3` and `fluid_id`; they must not contain `gas_mass_kg` or `fluid_mass_kg`. The loader derives gas mass from the canonical molar-mass catalogue (kg/mol):

| Species | Molar mass (kg/mol) |
|---|---:|
| O2 | 0.0319988 |
| N2 | 0.0280134 |
| CO2 | 0.0440095 |
| H2O | 0.01801528 |
| CH4 | 0.0160425 |
| H2 | 0.00201588 |

These are fixed canonical reference values for the contract, based on standard isotopic composition conventions; a future isotope-resolved model would require explicit isotopologue species instead of silently changing these constants.

Fluid mass is derived from `fluid_volume_m3 × density`, where density is supplied by the equipment archetype's fluid-density catalogue. A nonzero volume with a missing/unknown fluid identifier or non-positive/missing density is rejected. A zero volume requires `fluid_id: "NONE"`. The load-time entry point is `validate_equipment_contract(equipment, fluid_density_catalogue_kg_m3)`; wet mass is returned by `derive_inventory_masses` as dry mass plus derived fluid and gas mass. Derived mass is never a second authored state variable.

## Quantity-to-unit scale policy

The production defaults are locked in the NetworkSolverConfig schema. The 19 authored unit tokens map to physical quantities, not independent scale entries. In particular, `s` and `ms` map to one `time` quantity represented canonically as integer microseconds; `temperature_k` and `delta_temperature_k` are explicitly aliased to one `temperature` quantity and share the Kelvin scale. No second runtime representation is introduced for aliases.

| Quantity | Canonical unit | Scale | Intermediate |
|---|---:|---:|---|
| dimensionless | 1 | 1,000,000 | INT128 |
| power | W | 1 | INT128 |
| energy | J | 1 | INT128 |
| thermal_capacitance | J/K | 1 | INT128 |
| mass | kg | 1,000,000 | INT128 |
| mass_flow | kg/s | 1,000,000 | INT128 |
| length | m | 1,000,000 | INT128 |
| area | m2 | 1,000,000,000 | INT128 |
| volume | m3 | 1,000,000,000 | INT128 |
| volumetric_flow | m3/s | 1,000,000,000 | INT128 |
| species_amount | mol | 1,000,000 | INT128 |
| pressure | Pa | 1 | INT128 |
| temperature | K | 1,000 | INT128 |
| voltage | V | 1,000 | INT128 |
| current | A | 1,000 | INT128 |
| time | us | 1 | INT64 |
| acoustic_level | dBA | 1,000 | INT128 |
| concentration | ppm | 1 | INT128 |
| charge | C | 1,000 | INT128 |

The signed runtime storage width is INT64. Multiplication intermediates use INT128 and are rejected before operation if they exceed the signed 128-bit range. The locked operand bound is 3,000,000,000,000 fixed units; its square exceeds INT64 but remains within INT128. Tests prove the intermediate-width distinction and reject INT128 overflow. This is a declared contract bound, not a proof that every future solver's operands obey it: each solver must establish its own physical input bounds and prove it never exceeds the configured operand bound before using this arithmetic path.

Authored physical values remain SI-oriented JSON numbers, not runtime floating-point simulation state. Conversion to fixed point follows the declared quantization and rounding policy. Tick durations are integer microseconds. Unit spellings such as `m2`, `m3`, `dBA` and `ppm` are canonical schema tokens, not a claim that every token is an SI base unit.

## Semantic rules

- ServicePort JSON Schema `if/then` discriminators bind each network type to its corresponding limits object. Python semantic validation independently checks the exact expected key set and matching `limits.network_type`.
- Equipment center-of-mass bounds, curve input ordering and range ordering are checked.
- Runtime graph construction must validate endpoint existence and matching connector specifications.
- Signed transfer, severed-edge behavior, equipment transitions, fixed-point intermediate bounds and AABB classification tests define contract-level reference behavior, not production solvers.

## Known scope boundary

Conservation tests for the five physical networks require explicit solver equations and declared control-volume boundaries. These schemas do not establish or validate those equations. Data/telemetry is tested for delivery semantics, not physical conservation. The greenhouse manifests remain blocked until this contract-hardening change passes CI and receives owner review.
