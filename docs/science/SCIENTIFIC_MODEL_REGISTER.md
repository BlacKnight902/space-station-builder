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
| SCI-ATM-001 | Pressure, gas species/partial pressures, ventilation, contaminants and scrubbing | Environment | Compartment geometry, crew metabolism, water vapour, thermal state, power, sensors | Specified: `SCI-ATM-001_ATMOSPHERE_COMPOSITION_AND_REVITALIZATION.md` | None | Partial legacy scalar abstraction; pure species-transfer/pressure kernel added with tests, not integrated into Environment/World | Open | Open |
| SCI-WAT-001 | Water quantity/quality, treatment, recycling and losses | Environment | Crew metabolic/waste boundary, atmosphere condensate, crops, power, treatment equipment | Specified: `SCI-WAT-001_WATER_QUANTITY_QUALITY_AND_RECOVERY.md` | None | Partial legacy stock abstraction; pure quality-bearing transfer/treatment kernel added with tests, not integrated into Environment/World | Open | Open |
| SCI-WST-001 | Waste streams, processing, residuals and resource recovery | Environment | Human metabolism, water treatment, crops, manufacturing, atmosphere | Specified: `SCI-WST-001_WASTE_STREAMS_PROCESSING_AND_RECOVERY.md` | None | Pure mass-partition kernel added with tests; no station waste-stream integration | Open | Open |
| SCI-AGR-001 | Crop growth, environment, nutrients, harvest and food quality | Environment | Light, power, thermal, atmosphere, water, nutrients, labour, crop profiles | Specified: `SCI-AGR-001_CONTROLLED_ENVIRONMENT_CROP_MODEL.md` | None | Partial legacy grow/harvest abstraction; pure carbon/water/nutrient resource-limitation kernel and tests added, not integrated | Open | Open |
| SCI-HUM-001 | Human physiology, health, sleep, exercise, radiation and long-duration effects | Civilization/Individual; Environment supplies physical exposures | Atmosphere, thermal, radiation, nutrition, workload, medical capability | Specified: `SCI-HUM-001_HUMAN_PHYSIOLOGY_HEALTH_AND_CAPABILITY.md` | None | Partial needs/mood/fatigue abstraction; pure radiation absorbed/equivalent dose accounting kernel and tests added, not integrated | Open | Open |
| SCI-STR-001 | Structures, materials, loads, pressure boundaries and degradation | Environment | Geometry, materials, pressure, thermal, construction, manufacturing and hazards | Specified: `SCI-STR-001_STRUCTURES_MATERIALS_AND_PRESSURE_BOUNDARIES.md` | None | Partial placement/breach abstraction; pure qualified-capacity envelope kernel and tests added, not integrated | Open | Open |
| SCI-REL-001 | Reliability, hazards, detection, isolation, repair and recovery | Environment; Civilization supplies qualified labour | Equipment, structures, services, monitoring, people, spares and authority | Specified: `SCI-REL-001_RELIABILITY_HAZARD_AND_RECOVERY_MODEL.md` | None | Partial wear/maintenance/breach abstractions; pure fault-dependency/redundancy kernel and tests added, not integrated | Open | Open |
| SCI-OBS-001 | Sensors, instruments, calibration, uncertainty and data provenance | Environment supplies physical signals; Civilization owns knowledge | Physical state, instrument characteristics, communications, storage and processing | Specified: `SCI-OBS-001_SENSORS_MEASUREMENT_AND_KNOWLEDGE.md` | None | Partial research/knowledge abstraction; pure calibrated measurement transform and tests added, not integrated | Open | Open |
| SCI-COM-001 | Communications geometry, link availability, latency, bandwidth and outage | Environment; Civilization owns message knowledge/authority | Orbit, attitude, antennas, ground/relay boundary, power, traffic | Specified: `SCI-COM-001_COMMUNICATIONS_GEOMETRY_AND_LINK_MODEL.md` | None | Pure link-budget/propagation-delay envelope kernel and tests added; not integrated | Open | Open |
| SCI-MFG-001 | Manufacturing, materials, process yield, defects and qualification | Environment owns physical production; Civilization owns skills/knowledge | Materials, energy, equipment, labour, quality control, inspection | Specified: `SCI-MFG-001_MANUFACTURING_MATERIALS_AND_QUALIFICATION.md` | None | Pure qualified process/material-routing ledger kernel and tests added; not integrated | Open | Open |
| SCI-SOC-001 | Demographics, institutions, economics, education and succession | Civilization | Population, health, labour, resource flows, governance, knowledge | Specified: `SCI-SOC-001_DEMOGRAPHICS_INSTITUTIONS_AND_COLLECTIVE_CAPABILITY.md` | None | Partial population/institution abstraction; pure task-capacity and population-ledger kernel with tests added, not integrated | Open | Open |
| SCI-NUM-001 | Units, numerical methods, precision, stability, conservation and reproducibility | World / model owners | All scientific models | Specified: `SCI-NUM-001_NUMERICAL_METHODS_UNITS_AND_REPRODUCIBILITY.md`; existing deterministic architecture also applies | N/A | Existing deterministic foundation; per-model numerical compliance not yet verified | Existing suites do not establish scientific validity | Open |

## Model records

- SCI-ORB-001: `docs/science/SCI-ORB-001_ORBITAL_STATE_ECLIPSE_SOLAR_ARRAY.md`
- SCI-PWR-001: `docs/science/SCI-PWR-001_ELECTRICAL_POWER_SYSTEM.md`
- SCI-THM-001: `docs/science/SCI-THM-001_THERMAL_NETWORK_MODEL.md`
- SCI-ATM-001: `docs/science/SCI-ATM-001_ATMOSPHERE_COMPOSITION_AND_REVITALIZATION.md`
- SCI-WAT-001: `docs/science/SCI-WAT-001_WATER_QUANTITY_QUALITY_AND_RECOVERY.md`
- SCI-WST-001: `docs/science/SCI-WST-001_WASTE_STREAMS_PROCESSING_AND_RECOVERY.md`
- SCI-AGR-001: `docs/science/SCI-AGR-001_CONTROLLED_ENVIRONMENT_CROP_MODEL.md`
- SCI-HUM-001: `docs/science/SCI-HUM-001_HUMAN_PHYSIOLOGY_HEALTH_AND_CAPABILITY.md`
- SCI-STR-001: `docs/science/SCI-STR-001_STRUCTURES_MATERIALS_AND_PRESSURE_BOUNDARIES.md`
- SCI-REL-001: `docs/science/SCI-REL-001_RELIABILITY_HAZARD_AND_RECOVERY_MODEL.md`
- SCI-OBS-001: `docs/science/SCI-OBS-001_SENSORS_MEASUREMENT_AND_KNOWLEDGE.md`
- SCI-COM-001: `docs/science/SCI-COM-001_COMMUNICATIONS_GEOMETRY_AND_LINK_MODEL.md`
- SCI-MFG-001: `docs/science/SCI-MFG-001_MANUFACTURING_MATERIALS_AND_QUALIFICATION.md`
- SCI-SOC-001: `docs/science/SCI-SOC-001_DEMOGRAPHICS_INSTITUTIONS_AND_COLLECTIVE_CAPABILITY.md`
- SCI-NUM-001: `docs/science/SCI-NUM-001_NUMERICAL_METHODS_UNITS_AND_REPRODUCIBILITY.md`

The 12 remaining domain contracts have now been brought to a first specified state. This means scope, state variables, model form, interfaces, evidence basis, uncertainty/omissions and verification/validation gates are documented. It does not mean the models are implemented, verified, scientifically validated or owner-accepted. The first orbital/power/thermal tranche remains partial and not yet integrated into authoritative Environment/World state. No model in this register is scientifically validated solely by this documentation work.


## Source-to-claim evidence

- Canonical register: `docs/science/SCIENTIFIC_SOURCE_CLAIM_REGISTER.md`.
- This register maps each cited external source to the claims it supports, its revision/date, evidence class and limitations. Parameter-level traceability remains open where exact requirements, datasets or calibration data have not yet been extracted.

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
