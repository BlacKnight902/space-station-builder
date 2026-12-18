# SSB Scientific Model Register

**Authority:** Whole-Game Systems Integration Blueprint, owner-accepted scientific realism and model-boundary standard (18 December 2026).  
**Purpose:** single inventory of consequential scientific models and their evidence/implementation state.  
**Rule:** status is per model. A reference implementation, synthetic test, or architectural description is not a production implementation or scientific validation.

## Status vocabulary

- **Unresolved:** not yet investigated or specified sufficiently.
- **Specified:** model contract, scope, equations/algorithm, units, sources, assumptions, uncertainty, omissions and validation cases are documented.
- **Reference implemented:** independent test/oracle implementation exists, not authoritative simulation state.
- **Production implemented:** authoritative code exists in its assigned owner module.
- **Verified:** code passes implementation tests against the specification.
- **Scientifically validated:** independently compared against suitable empirical/engineering reference evidence within a stated operating envelope.
- **Owner accepted:** explicit owner approval of the model/baseline. This is separate from every technical status.

## Model inventory

| Model ID | Domain | Authoritative owner | Required dependencies | Specification | Reference implementation | Production implementation | Verification | Scientific validation |
|---|---|---|---|---|---|---|---|---|
| SCI-ORB-001 | Elliptic orbital state, finite-disc eclipse, solar irradiance, ideal solar-array output | Environment; external ephemeris boundary supplied by External Environment | Orbital elements, central-body μ/radius, time-tagged Sun vector, panel geometry/efficiency | Specified in this branch | Added under `godot/tests/reference/`; PR #18 | Partial: integer-only array conversion from supplied incident irradiance; orbital/eclipse production model not implemented | CI pending | Open |
| SCI-PWR-001 | Electrical generation, bus, loads, storage, dispatch and energy ledger | Environment | SCI-ORB-001, equipment, loads, storage, distribution topology | Specified in this branch | None | Partial: integer-only array conversion, aggregate bus/load allocation and battery energy ledger; not yet Environment/World-integrated | Open | Open |
| SCI-THM-001 | Thermal nodes, heat transfer/storage, radiation, radiator rejection and thermal control | Environment | Orbit/illumination, material properties, internal dissipation, radiator geometry | Specified in this branch | None | Partial: integer thermal-energy, conduction and radiation node model; not yet Environment/World-integrated | CI pending | Open |
| SCI-ATM-001 | Pressure, gas species/partial pressures, ventilation, contaminants and scrubbing | Environment | Compartment geometry, crew metabolism boundary, equipment | Unresolved | Existing scalar air/pressure gameplay abstraction only | Partial gameplay abstraction | Existing software tests only | Open |
| SCI-WAT-001 | Water quantity/quality, treatment, recycling and losses | Environment | Occupancy/consumption boundary, power, equipment, waste | Unresolved | None | Partial gameplay abstraction | Existing software tests only | Open |
| SCI-WST-001 | Waste streams, processing, residuals and resource recovery | Environment | Water, food, hygiene, atmosphere and equipment | Unresolved | None | Unresolved | Open | Open |
| SCI-AGR-001 | Crop growth, environment, nutrients, harvest and food quality | Environment | Light, power, thermal, atmosphere, water, nutrients, labour | Unresolved | None | Partial gameplay abstraction | Existing software tests only | Open |
| SCI-HUM-001 | Human physiology, health, sleep, exercise, radiation and long-duration effects | Civilization/Individual; Environment supplies physical exposures | Atmosphere, thermal, radiation, nutrition, workload and medical capability | Unresolved | None | Partial gameplay abstraction | Existing software tests only | Open |
| SCI-STR-001 | Structures, materials, loads, pressure boundaries and degradation | Environment | Geometry, materials, pressure, thermal, construction and hazards | Unresolved | None | Partial gameplay abstraction | Open | Open |
| SCI-REL-001 | Reliability, hazards, detection, isolation, repair and recovery | Environment; Civilization supplies qualified labour | Equipment, structures, services, monitoring, people and spares | Unresolved | None | Partial gameplay abstraction | Existing software tests only | Open |
| SCI-OBS-001 | Sensors, instruments, calibration, uncertainty and data provenance | Environment supplies physical signals; Civilization owns knowledge | Physical state, instrument characteristics, comms, storage and processing | Unresolved | None | Partial research-process abstraction | Open | Open |
| SCI-COM-001 | Communications geometry, link availability, latency, bandwidth and outage | Environment | Orbit, attitude, antennas, ground/relay boundary, power | Unresolved | None | Unresolved | Open | Open |
| SCI-MFG-001 | Manufacturing, materials, process yield, defects and qualification | Environment owns physical production; Civilization owns skills/knowledge | Materials, energy, equipment, labour, quality control | Unresolved | None | Unresolved | Open | Open |
| SCI-SOC-001 | Demographics, institutions, economics, education and succession | Civilization | Population, health, labour, resource flows, governance | Unresolved | None | Partial gameplay abstraction | Existing software tests only | Open |
| SCI-NUM-001 | Units, numerical methods, precision, stability, conservation and reproducibility | World / model owners | All numerical scientific models | Existing deterministic software rules; scientific solver policy incomplete | N/A | Partial | Existing regression/lint suites | Open |

## Model records

- SCI-ORB-001: `docs/science/SCI-ORB-001_ORBITAL_STATE_ECLIPSE_SOLAR_ARRAY.md`
- SCI-PWR-001: `docs/science/SCI-PWR-001_ELECTRICAL_POWER_SYSTEM.md`
- SCI-THM-001: `docs/science/SCI-THM-001_THERMAL_NETWORK_MODEL.md`

All three specifications are at model-contract stage. Only SCI-ORB-001 has a test-only reference oracle. None has authoritative production implementation or independent scientific validation.


## Foundational baselines

The six foundational baselines that were previously only named in architecture records now have canonical repository specifications on this branch:

- EVD-001 — `docs/science/EVD-001_SCIENTIFIC_EVIDENCE_UNCERTAINTY_REGISTER.md`
- SPI-001 — `docs/science/SPI-001_SPATIAL_INFRASTRUCTURE_ENGINEERING_BASELINE.md`
- CRA-001 — `docs/science/CRA-001_CONSERVATION_RESOURCE_ACCOUNTING_SPECIFICATION.md`
- RSA-001 — `docs/science/RSA-001_RELIABILITY_SAFETY_ENGINEERING_BASELINE.md`
- HIC-001 — `docs/science/HIC-001_HUMAN_INSTITUTIONAL_CAPABILITY_BASELINE.md`
- VCS-001 — `docs/science/VCS-001_VALIDATION_CALIBRATION_SUITE.md`

These are foundational process/engineering baselines, not completed model specifications. Each domain model must instantiate them with its own evidence claims, physical parameters, operating envelope, omissions, tests and independent validation. The six baselines themselves remain in review on this branch and are not yet merged or owner-accepted as separate revisions.

## First model record: SCI-ORB-001

- Canonical specification: `docs/science/SCI-ORB-001_ORBITAL_STATE_ECLIPSE_SOLAR_ARRAY.md`.
- Reference oracle: `godot/tests/reference/orbital_illumination_reference.gd`.
- Test suite: `godot/tests/suites/test_orbital_illumination.gd`.
- CI registration: `godot/tests/run_tests.gd`; cross-platform selection in `.github/workflows/ci.yml`.
- Pull request: https://github.com/BlacKnight902/space-station-builder/pull/18
- Current boundary: reference-only, not authoritative World state. Production implementation is blocked on a deterministic fixed-point or quantized ephemeris strategy consistent with accepted simulation rules.

## Closure rules

1. Every row must eventually link to a complete model record and exact source-to-claim evidence.
2. “Partial gameplay abstraction” is not equivalent to scientific specification or validation.
3. No model advances status based solely on a successful code compile or synthetic test.
4. A model is not owner-accepted because it appears in this register or an open pull request.
5. Models must be integrated through existing Environment/Civilization/World/Mission Control ownership; no parallel simulation engine.
6. A full causal chain is not complete until all required upstream and downstream models have passed their own gates.
