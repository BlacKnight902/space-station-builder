# SSB-ENG-001 contract validation

Draft 0.1.0 — schemas and semantic harness only. No greenhouse hardware manifests or physical network solver are included.

## Install and run

```bash
python3 -m pip install -r requirements-dev.txt
python3 -m tools.engineering_contracts.validate
python3 -m unittest discover -s tests/contracts -v
```

The validator uses JSON Schema Draft 2020-12 and local URI resolution. It validates authored JSON contracts and selected cross-field semantics; it does not claim to solve electrical, thermal, fluid, atmospheric or data networks.

## Schema set

- `equipment_node.schema.json`: common rack/custom assembly envelope, mass inventory, state, curves, buffers and ports.
- `service_port.schema.json`: five typed port families and network-specific limits.
- `network_edge.schema.json`: endpoint topology, routing geometry, network-specific transport parameters and faults.
- `maintenance_access.schema.json`: separate crew working and rigid extraction AABBs.
- `network_solver_config.schema.json`: deterministic integer timestep, fixed-point policy, sorted execution order and bounded iteration.

## Unit and determinism policy

Authored physical values use SI units as identified by property names. JSON decimal values are configuration inputs, not permission to use floating-point simulation state. Runtime simulation state remains integer/fixed-point under ADR-0003; conversion must use the declared quantization and rounding policy. Tick durations are integer microseconds.

`wet_mass_kg` is derived, not independently stored: dry mass plus current fluid and gas inventory mass. Fluid inventory mass is derived using the archetype's fluid composition/density; gas inventory mass is derived from species amounts and the canonical molar-mass catalogue. The derived wet mass must not become a second independently mutable state field.

## Semantic rules not expressible in JSON Schema alone

The harness checks connector and network-type compatibility, equipment center-of-mass bounds, curve input ordering, solver timestep divisibility and bounds ordering. Runtime graph construction must additionally validate endpoint existence and matching connector specifications. The test helpers for signed transfer, severed-edge behavior, equipment transitions and AABB classification are contract-level reference behavior, not production solvers.

## Known scope boundary

Conservation tests for the five physical networks require explicit solver equations and declared control-volume boundaries. These schemas do not yet establish or validate those equations. Data/telemetry is tested for delivery semantics, not physical conservation.
