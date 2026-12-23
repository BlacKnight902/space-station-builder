# SSB-IND-001 — Industrial Systems Architecture

**Version:** Draft v0.2  
**Prepared:** 23 December 2026  
**Status:** PROPOSED — architecture baseline for review  
**Implementation status:** NOT AUTHORIZED BY THIS DOCUMENT  
**Owner acceptance:** OPEN  
**Supersedes:** Draft v0.1 (working draft; not an accepted implementation contract)

---

## 1. Purpose

SSB-IND-001 defines the architectural boundaries for industrial production, fabrication, inspection, equipment assembly, operation, maintenance, and repair in Space Station Builder.

The objective is to make industrial capability emerge from a physically and causally coherent production system.

A station should not simply unlock a pump because it has accumulated enough abstract resources. It should acquire suitable feedstock, process it, produce components to measurable specifications, inspect those components, assemble equipment, qualify it for operation, and maintain it as it wears.

Industrial systems must use the same authoritative simulation as the rest of SSB. Material, energy, environmental conditions, equipment state, and work execution must remain causally connected.

This document establishes logical responsibilities and integration boundaries. It does not authorize implementation or define final JSON schemas.

## 2. Scope

### 2.1 Included

- Material identity, quantity, quality, provenance, and accounting.
- Material processing, refining, machining, and fabrication.
- Discrete material and component transfers.
- Industrial process execution.
- Tooling, equipment subassemblies, wear, and replacement.
- Dimensional and compositional inspection.
- Equipment qualification and requalification.
- Thermal and ECLSS coupling.
- Industrial capability, dependency, and conservation validation.

### 2.2 Excluded from this revision

- A complete technology tree or research progression.
- A comprehensive catalogue of alloys, materials, and manufacturing processes.
- Final material-lot, process, tooling, or inspection schemas.
- Detailed industrial numerical models and empirical coefficients.
- A complete factory-management economy.
- Full industrial automation or production scheduling interfaces.
- Multiplayer industrial ownership and logistics rules.

These may be developed later against the contracts established here.

## 3. Architectural principles

### 3.1 One authoritative simulation

Industrial processes do not maintain an independent world simulation.

They operate on defined inputs from the authoritative World state and return bounded results for the relevant simulation interval. The World controls transaction ordering and commitment.

No industrial subsystem may independently commit authoritative material, energy, equipment, or environmental state.

### 3.2 Conservation before convenience

Material and energy cannot be created, destroyed, or silently discarded by an industrial operation.

Every process must account for its inputs and outputs, including where applicable:

- Finished product.
- Intermediate product.
- Scrap and recoverable offcuts.
- Slag and process residue.
- Contamination.
- Captured or vented volatile material.
- Material remaining in process equipment.
- Energy consumed.
- Heat retained, transferred, or rejected.

The exact accounting boundary must be defined for each process. A process must not appear to conserve mass merely because an unmodelled output has been omitted.

### 3.3 Fabrication is not qualification

A manufactured component is not automatically suitable for operational use.

Fabrication establishes that a process produced a physical component. Inspection establishes measured characteristics and their uncertainty. Qualification determines whether the evidence demonstrates suitability for a defined operating envelope.

Rejected, uninspected, uncalibrated, or out-of-tolerance components must not silently enter qualified equipment inventories.

### 3.4 Environmental conditions affect industrial capability

Manufacturing quality and process performance may depend on environmental conditions, including:

- Temperature and thermal stability.
- Vibration and mechanical disturbance.
- Particulate contamination.
- Microgravity and acceleration.
- Available electrical and thermal services.
- Atmosphere and process-fluid conditions.

These effects must be represented through evidence-based models with defined operating envelopes. Do not invent universal linear penalties or arbitrary multipliers to simulate scientific effects.

### 3.5 Progressive fidelity

The initial industrial system should model a small number of meaningful processes with defensible accounting and measurable outcomes.

Scientific detail can expand as reference data, numerical methods, and validation evidence become available. Progressive fidelity must not create incompatible duplicate authorities.

## 4. Authoritative contract boundaries

The following boundaries are proposed as the governing architecture for industrial integration.

### 4.1 CRA-001 — Conservation and Resource Accounting

**Responsibility:** Authoritative accounting for physical material stocks, flows, transformations, transfers, and losses.

CRA-001 owns the accounting authority for industrial material lots, feedstock, intermediate products, finished components, scrap, residue, and other accounted material streams.

It governs:

- Material identity and quantity.
- Material location and stock ownership.
- Quality and usability as accounting-relevant properties.
- Production, consumption, conversion, recovery, and loss.
- Transfers and atomic stock commitment.
- Material balance and accounting history.

The industrial architecture may require additional typed material specifications and lot-level detail. Those extensions must remain within CRA-001's accounting authority rather than introducing a second material ledger.

CRA-001 does not, by itself, define a complete industrial material-grade ontology or manufacturing process model.

### 4.2 EquipmentNode — Equipment identity and condition

**Responsibility:** Describe physical equipment and its operational state.

EquipmentNode represents equipment identity, physical characteristics, operating mode, health, performance curves, service ports, buffers, and maintenance access.

It must not become the storage location for:

- Complete production histories.
- Material-lot accounting.
- Work-in-progress inventories.
- Manufacturing process definitions.
- General tooling inventories.
- All inspection and qualification records.

Those concerns belong to separately governed records or contracts linked to equipment where necessary.

The current PR #24 EquipmentNode schema is a draft contract artifact, not proof of merged runtime integration.

### 4.3 ServicePort and NetworkEdge — Continuous utility networks

**Responsibility:** Represent continuous physical service connections.

ServicePort is restricted to the defined utility network families:

- ELECTRICAL
- THERMAL_COOLANT
- ATMOSPHERE
- WATER_CONDENSATE
- DATA_TELEMETRY

NetworkEdge describes connections between compatible ports.

These contracts represent continuous or network-mediated services. They are not general-purpose material-lot transfer interfaces.

A coolant circuit may continuously transport working fluid through a network. A batch of machined impellers transferred from a workshop to an assembly area is a discrete material transaction and belongs under CRA-001.

Do not overload ServicePort with ore, finished components, tooling, or other discrete industrial inventory transfers.

### 4.4 SCI-OBS-001 — Measurement and observation

**Responsibility:** Govern instrument observations and measurement evidence.

SCI-OBS-001 provides the measurement principles needed for industrial metrology, including instrument identity, measured quantity, units, target, time, resolution, uncertainty, calibration, drift, noise, and provenance.

Historical measurements must remain immutable when an instrument is recalibrated. New calibration information must not rewrite the evidence available at the time of an earlier inspection.

Industrial inspection may require a dedicated extension or linked inspection record. SCI-OBS-001 should be reused as the measurement foundation, not expanded indiscriminately to contain every manufacturing workflow.

### 4.5 VCS-001 — Validation, calibration, and qualification governance

**Responsibility:** Govern evidence that models and equipment satisfy defined requirements.

VCS-001 distinguishes:

- Verification: implementation conforms to its specification.
- Validation: the model adequately represents its intended real-world use.
- Calibration: parameters are estimated against evidence.
- Qualification: equipment meets defined operating requirements.
- Owner acceptance: the project owner explicitly accepts the result.

An inspection result can contribute evidence to qualification. It does not automatically constitute qualification.

Qualification criteria must identify the intended use, operating envelope, evidence, uncertainty, tolerances, failure cases, acceptance criteria, and responsible owner.

## 5. Source-to-contract matrix

The matrix distinguishes what already exists in the repository from what is specified architecturally and what still requires new contracts.

| Capability | Status | Authority / source | Remaining work |
|---|---|---|---|
| Aggregate resource stocks | EXISTING | `systems.gd` | Not a general industrial ledger |
| Basic equipment condition and maintenance | EXISTING | `systems.gd` | Reconcile with EquipmentNode |
| General material conservation and accounting | SPECIFIED | CRA-001 | Industrial lot-level implementation |
| Material identity and quality concepts | SPECIFIED | CRA-001 | Detailed grade/specification ontology |
| Material lots and typed grades | EXTENSION REQUIRED | CRA-001 | Define identity, quantity, grade, provenance, and usability |
| Atomic discrete batch transfers | NEW CONTRACT REQUIRED | CRA-001 | Define transaction and commitment semantics |
| Equipment identity and physical condition | SPECIFIED | EquipmentNode v1 draft | Runtime integration and acceptance |
| Continuous utility connections | SPECIFIED | ServicePort / NetworkEdge drafts | Solver integration and validation |
| Industrial process execution | NEW CONTRACT REQUIRED | Environment / World boundary | Define deterministic process inputs and results |
| Tooling and replaceable subassemblies | NEW CONTRACT REQUIRED | Linked to equipment and material accounting | Define ownership, wear, calibration, and replacement |
| Instrument measurement and calibration | SPECIFIED | SCI-OBS-001 | Apply to industrial inspection |
| Dimensional and compositional inspection | EXTENSION REQUIRED | SCI-OBS-001 / VCS-001 | Define part inspection evidence and acceptance |
| Equipment qualification | SPECIFIED | VCS-001 | Define industrial qualification cases |
| Thermal process coupling | EXTENSION REQUIRED | SCI-THM-001 | Define industrial heat and control-volume boundaries |
| Water-system integration | EXTENSION REQUIRED | CRA-001 / ECLSS / ServicePort | Reconcile discrete materials with continuous water services |
| Deterministic industrial acceptance tests | EXTENSION REQUIRED | VCS-001 / SSB-ENG-001 | Define reference vectors and integration evidence |

**Interpretation of statuses**

- **EXISTING:** A corresponding runtime capability exists, but may be simplified and insufficient for industrial use.
- **SPECIFIED:** An architectural or draft contract already defines the responsibility.
- **EXTENSION REQUIRED:** An existing contract needs additional domain-specific coverage.
- **NEW CONTRACT REQUIRED:** A distinct logical contract is needed; its final schema remains open.

A specified contract is not proof of runtime implementation. A passing schema test is not scientific validation or owner acceptance.

## 6. Six core gap definitions

### GAP-01 — Typed material lots and grades

**Status:** EXTENSION REQUIRED

Industrial accounting requires material to be distinguishable by more than an aggregate resource name and quantity.

A material lot must ultimately support traceable identity, material specification, quantity, location, provenance, and relevant quality or usability information.

A grade is meaningful only relative to a defined specification. Alloy composition, purity, contamination, and material condition must not be treated as interchangeable properties.

Where material characteristics are measured, the record must retain the measurement evidence and uncertainty rather than pretending that a nominal grade is a perfect observation.

**Boundary:** CRA-001 remains the accounting authority. Material specifications and inspection evidence may be linked to lots but must not create a competing ledger.

**Required proof:** Two lots of the same broad material identity but different specifications must remain distinguishable through processing, storage, transfer, and consumption.

### GAP-02 — Discrete batch transfers

**Status:** NEW CONTRACT REQUIRED

Industrial logistics require atomic movement of discrete material lots and components.

The transfer contract must eventually define:

- Source and destination.
- Lot identity and quantity.
- Availability and reservation.
- Compatibility and acceptance conditions.
- Transfer completion or failure.
- Atomic commitment and accounting history.

A failed or interrupted transfer must not duplicate or silently lose material.

Continuous fluid and utility transport remains within its appropriate network contract. Discrete batches remain under CRA-001.

**Required proof:** Replaying a transfer must not duplicate material, and a rejected or interrupted transfer must leave a deterministic, auditable state.

### GAP-03 — Process execution

**Status:** NEW CONTRACT REQUIRED

Industrial operations need a common execution boundary.

A process consumes a defined input snapshot, operating conditions, equipment capability, and available services. It returns a bounded result for the simulation interval.

The World controls whether and when that result is committed.

The process contract must eventually account for:

- Input materials and quantities.
- Output products and intermediate products.
- Scrap, residue, contamination, and losses.
- Energy consumption and thermal consequences.
- Equipment condition and process limits.
- Yield, quality, and uncertainty where supported by evidence.
- Failure, interruption, and recovery.

Processes must be deterministic under identical authoritative inputs and simulation conditions.

No process may commit partial material changes outside the authoritative transaction boundary.

**Required proof:** A representative refining or machining process produces a reproducible, fully accounted material balance, including failure and recovery cases.

### GAP-04 — Tooling and replaceable subassembly lifecycles

**Status:** NEW CONTRACT REQUIRED

Production capability depends on tools and replaceable components as well as the primary machine.

Tooling must be distinguishable from the equipment that uses it. A machine's identity and condition do not fully describe the condition, calibration, availability, or remaining life of its cutting tools, fixtures, dies, bearings, or replaceable subassemblies.

The lifecycle contract must eventually account for:

- Tool identity and compatibility.
- Installation and removal.
- Wear and remaining capability.
- Calibration and qualification where applicable.
- Replacement and consumed spare parts.
- Maintenance and repair history.
- Tool failure and resulting process restrictions.

Do not add a general tooling inventory to EquipmentNode merely because the machine uses the tool.

**Required proof:** A worn or out-of-calibration tool must affect the relevant process capability, and replacement must produce a traceable state transition.

### GAP-05 — Dimensional and compositional inspection

**Status:** EXTENSION REQUIRED

Industrial metrology must distinguish nominal design values from measured manufactured characteristics.

Inspection records must eventually support:

- The inspected part and its manufacturing provenance.
- The characteristic being measured.
- The instrument and calibration state.
- Measurement value, units, resolution, and uncertainty.
- Acceptance limits and applicable specification revision.
- Inspection result and disposition.
- Rework, rejection, quarantine, or qualification referral.

A Coordinate Measuring Machine or composition analyzer can provide observations under SCI-OBS-001 principles. The industrial inspection contract must connect those observations to the relevant part and specification.

VCS-001 governs qualification decisions. A component must not become flight-qualified merely because a machining operation completed successfully.

**Required proof:** A component outside its acceptance tolerance is rejected or quarantined; a component within tolerance can proceed to the appropriate qualification process, subject to all other requirements.

### GAP-06 — Thermal and ECLSS coupling

**Status:** EXTENSION REQUIRED

Industrial processes are physical operations with environmental consequences.

Machining, refining, heat treatment, pumping, and other processes may exchange energy and material with their surroundings.

The architecture must connect industrial operations to:

- SCI-THM-001 thermal state and heat-transfer boundaries.
- Electrical and thermal-coolant services through ServicePort and NetworkEdge.
- ECLSS water and fluid systems.
- CRA-001 material accounting for discrete material and accounted transfers.
- The Environmental State Contract once accepted.

Thermal energy must be accounted for through explicit process and control-volume boundaries. Do not confuse energy, power, temperature, heat capacity, and heat-transfer rate.

A process may be degraded or unavailable when environmental or utility conditions exceed its validated operating envelope.

**Required proof:** A representative industrial process produces a traceable energy and material balance and responds correctly to constrained utilities or environmental conditions.

## 7. Reference industrial proof chain

The first integrated industrial demonstration should be a water-pump production and maintenance chain.

1. **Feedstock acquisition:** Import or recover suitable metal feedstock.
2. **Material verification:** Identify the material specification and establish usable stock.
3. **Refining:** Convert feedstock into a suitable intermediate, accounting for product, residue, and loss.
4. **Stock verification:** Confirm the resulting material's identity, quantity, and applicable quality evidence.
5. **Precision machining:** Produce pump components using qualified equipment and suitable tooling.
6. **Inspection:** Measure relevant dimensions and composition; retain uncertainty and calibration evidence.
7. **Assembly:** Combine qualified components and other required materials into a pump assembly.
8. **Qualification:** Establish that the pump meets its intended operating requirements.
9. **Installation and operation:** Connect the pump to the relevant water system and operate it within its qualified envelope.
10. **Wear and maintenance:** Accumulate condition changes, diagnose faults, replace or repair components, and requalify when required.

The chain should demonstrate both local manufacturing capability and the dependencies that still require imported materials, precision equipment, tools, or replacement parts.

The first proof should be narrow enough to validate completely. It should not require a complete industrial economy.

## 8. Industrial capability and progression

Industrial progression should emerge from capability, not simply from a technology-unlock list.

The player should develop the ability to:

- Obtain suitable feedstock.
- Process and refine materials.
- Produce controlled dimensions and surface characteristics.
- Measure and verify manufactured parts.
- Maintain precision equipment.
- Assemble reliable machinery.
- Repair and requalify equipment.
- Reduce dependence on imported components.

Three measures should guide later progression design:

**Material closure:** Can the station account for its material inputs, outputs, residues, losses, and remaining stocks?

**Capability closure:** Can the station perform and verify the processes required to produce and maintain a target component?

**Dependency exposure:** Which imported materials, tools, calibration services, precision machines, or replacement components still constrain production?

These are proposed architectural measures, not final player-facing formulas.

## 9. Numerical and environmental implementation gates

Industrial implementation remains behind two foundational gates.

### GATE-01 — SSB-ENG-001 numerical foundation

**Status:** IMPLEMENTATION GATE — OPEN

PR #24 provides draft engineering schemas and a Python contract harness. Its current contract declares:

- Signed INT64 runtime storage.
- INT128 multiplication intermediates.
- A maximum fixed-point operand bound.
- Reject-before-overflow behaviour.
- Canonical unit and scale declarations.
- Schema and semantic contract validation.

Both observed workflows completed successfully on commit `8517191c7679f7f86f45a89402e96ed237c29ba4`:

- Engineering contract validation, run #30: passed.
- Full repository CI, run #286: passed.

These results verify the tested PR contents. They do not, by themselves, establish every solver's physical input bounds, numerical parity in all target runtimes, complete conservation equations, scientific validation, merged status, or owner acceptance.

The engineering gate requires verified closure of the numerical foundation, including:

- Canonical fixed-point units and scales.
- Worst-case bounds for authoritative operations.
- Pre-operation overflow guards.
- Deterministic rounding rules.
- A validated wider-intermediate strategy.
- Reference vectors and runtime parity evidence.
- Required tests and explicit owner acceptance.

**Merge status:** PR #24 remains open and draft.  
**Owner acceptance:** OPEN.

### GATE-02 — Environmental State Contract

**Status:** IMPLEMENTATION GATE — OPEN

Before industrial processes consume environmental conditions, the Environmental State Contract must establish:

- Authoritative ownership.
- Units, scales, and bounds.
- Update cadence and tick placement.
- Consumers and permitted dependencies.
- Immutable World tick snapshots.
- Deterministic behaviour and validation evidence.

Candidate environmental variables include thermal state, vibration, particulate loading, and acceleration or microgravity conditions. Their exact fields and numerical definitions remain subject to contract review.

Industrial processes must not read arbitrary mutable environment state or invent their own environmental authorities.

### Gate ordering

1. Close and obtain owner acceptance for SSB-ENG-001.
2. Close and obtain owner acceptance for the Environmental State Contract.
3. Reconcile the relevant source contracts and runtime integration points.
4. Define the six industrial gap contracts.
5. Establish deterministic reference cases and conservation evidence.
6. Authorize bounded implementation.

PR #24 merge is necessary to the agreed engineering delivery sequence, but it is not by itself proof that every numerical or environmental gate has closed.

## 10. Validation and acceptance requirements

The industrial system must eventually demonstrate:

### Accounting and conservation
- Material balance for every implemented process.
- Explicit treatment of products, residues, scrap, contamination, and losses.
- No duplicate or missing material during transfers.
- Energy accounting with defined control-volume boundaries.

### Determinism
- Identical inputs produce identical authoritative outputs.
- Stable transaction ordering.
- Deterministic failure and recovery.
- Save/load continuity and replay.

### Equipment and process behaviour
- Valid operating-envelope enforcement.
- Tool wear and equipment degradation.
- Fault detection and safe process interruption.
- Repair, replacement, and requalification.

### Measurement and qualification
- Instrument uncertainty and calibration handling.
- Immutable historical observations.
- Specification-revision traceability.
- Correct acceptance, rejection, quarantine, and rework decisions.

### Environmental integration
- Thermal and utility coupling.
- Correct response to constrained services.
- No unaccounted energy or material exchange.
- Validated behaviour within declared environmental limits.

Verification, scientific validation, and owner acceptance must be reported separately. Passing software tests does not establish scientific validity or owner acceptance.

## 11. Decisions and unresolved questions

### Proposed architectural decisions in v0.2

1. CRA-001 remains the single authoritative accounting system for industrial materials.
2. EquipmentNode describes equipment identity, physical characteristics, operating state, and maintenance access—not the complete production lifecycle.
3. ServicePort and NetworkEdge handle continuous utility networks; CRA-001 handles discrete material accounting and transfers.
4. SCI-OBS-001 provides measurement principles; VCS-001 governs qualification and validation evidence.
5. Fabrication, inspection, and qualification are separate state transitions.
6. Industrial process execution returns bounded results; World owns authoritative commitment.
7. Tooling, process state, material lots, and inspection records remain distinct linked concerns rather than being accumulated into EquipmentNode.
8. Industrial implementation remains gated behind SSB-ENG-001 and the Environmental State Contract.

### Open questions

- Which material characteristics require canonical simulation fields, and which remain specification-linked evidence?
- What is the minimum useful material-grade ontology for the first pump chain?
- How should work-in-progress material be represented without duplicating inventory accounting?
- Which tooling properties require simulation in the first industrial demonstration?
- Which pump characteristics determine qualification for the initial ECLSS operating envelope?
- What process and environmental reference data are available for the first validated manufacturing models?
- Which thermal and fluid exchanges require explicit industrial control-volume contracts?

These questions must be resolved before detailed schemas and process equations are accepted.

## 12. Definition of readiness

SSB-IND-001 is ready to progress from architecture into detailed contract design when:

- Every authoritative responsibility has a clear owner.
- The six gaps have bounded interfaces and explicit dependencies.
- Units, scales, bounds, and tick placement are defined where required.
- Material and energy accounting boundaries are explicit.
- Process failure and recovery semantics are defined.
- Equipment, tooling, inspection, and qualification records have traceable relationships.
- The foundational engineering and environmental gates have been verified and owner-accepted.
- A deterministic reference plan exists for the water-pump proof chain.

This document alone does not satisfy those conditions.

## 13. Source references

**Repository and engineering contracts**

- [SSB repository](https://github.com/BlacKnight902/space-station-builder)
- [PR #24 — SSB-ENG-001 engineering schemas and contract harness](https://github.com/BlacKnight902/space-station-builder/pull/24)
- [EquipmentNode v1 draft schema](https://github.com/BlacKnight902/space-station-builder/blob/feat/ssb-eng-001-schema-harness/schemas/v1/equipment_node.schema.json)
- [ServicePort v1 draft schema](https://github.com/BlacKnight902/space-station-builder/blob/feat/ssb-eng-001-schema-harness/schemas/v1/service_port.schema.json)
- [Current aggregate systems runtime](https://github.com/BlacKnight902/space-station-builder/blob/main/godot/sim/environment/systems.gd)

**Science and validation specifications**

- [CRA-001 — Conservation and Resource Accounting](https://github.com/BlacKnight902/space-station-builder/blob/0d26cf2c601fc2b4829a02e3f098ebe9ee488757/docs/science/CRA-001_CONSERVATION_RESOURCE_ACCOUNTING_SPECIFICATION.md)
- [VCS-001 — Validation and Calibration Suite](https://github.com/BlacKnight902/space-station-builder/blob/0d26cf2c601fc2b4829a02e3f098ebe9ee488757/docs/science/VCS-001_VALIDATION_CALIBRATION_SUITE.md)
- [SCI-OBS-001 — Sensors, Measurement and Knowledge](https://github.com/BlacKnight902/space-station-builder/blob/0d26cf2c601fc2b4829a02e3f098ebe9ee488757/docs/science/SCI-OBS-001_SENSORS_MEASUREMENT_AND_KNOWLEDGE.md)

**Source status note:** The science specification links above refer to the inspected source revision. The EquipmentNode and ServicePort links refer to the PR #24 draft branch. Neither should be interpreted as proof of merged runtime implementation.

---

## Revision history

- **v0.1 — 23 December 2026:** Initial logical architecture draft. Established the industrial proof chain, conservation principles, and implementation boundaries.
- **v0.2 — 23 December 2026:** Integrates source-to-contract mapping, formalizes the four authoritative boundaries, defines six core gaps, and clarifies numerical and environmental implementation gates. Updated CI status to reflect both observed workflows passing on PR #24 head commit.

**Current disposition:** PROPOSED. Review and owner acceptance required before this becomes an accepted architectural baseline.
