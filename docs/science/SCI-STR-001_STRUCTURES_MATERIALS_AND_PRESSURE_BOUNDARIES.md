# SCI-STR-001 — Structures, Materials and Pressure-Boundary Model

**Status:** Specified · implementation not started · scientific validation open  
**Owner:** Environment  
**Dependencies:** SPI-001, SCI-ORB-001, SCI-THM-001, SCI-ATM-001, SCI-REL-001, SCI-MFG-001, SCI-OBS-001  
**Resolution:** structural elements, joints, load paths and capacity/failure envelopes.

## 1. Purpose

Represent station geometry as physically meaningful structural elements with materials, dimensions, connections, loads, capacity, degradation and failure consequences. Grid placement is a user interface, not evidence that modules are structurally interchangeable or safely connected. Adjacency does not imply a load-bearing joint or pressure seal.

The model must distinguish structure, pressure boundary, thermal insulation, radiation shielding, access and utility connections. One physical component may perform several functions, but each function has its own state and qualification.

## 2. Evidence and standards

- NASA-STD-5001B with Change 3 establishes structural design, test and service-life factors for spaceflight hardware: https://standards.nasa.gov/standard/nasa/nasa-std-5001 (E2 requirements).
- NASA-STD-5019A with Change 4 establishes fracture-control requirements for human-rated space systems and habitats: https://standards.nasa.gov/standard/NASA/NASA-STD-5019 (E2 requirements).
- NASA-STD-5009C defines nondestructive evaluation requirements supporting fracture control and probability-of-detection evidence: https://standards.nasa.gov/node/249 (E2 requirements).
- Structural pressure-vessel and pressure-loaded hardware standards must be selected by component type and application; NASA standards explicitly distinguish pressure vessels from other pressure-loaded structures. See applicable references in NASA-STD-5012C and referenced AIAA pressure-vessel standards: https://standards.nasa.gov/system/files/tmp/Final%20NASA-STD-5012C%2012-31-2025.pdf.

Standards provide design requirements and methods, not generic safe capacities for fictional materials or geometries. SSB must not copy factors of safety into a game formula without matching the component category, load definition, material allowables and verification method.

## 3. State and units

Structural element state includes material identity and revision; geometry; thickness/section properties; mass; joints and boundary conditions; load path; internal pressure differential; applied forces/moments; thermal state; fatigue/cycle history; damage/flaw state; inspection history; allowable/capacity envelope; safety factor; and qualification status.

Use SI units: m, m², m³, kg, N, Pa, K, J and seconds. Geometry and coordinate frames are explicit. Materials carry density, elastic properties, yield/ultimate allowables, thermal expansion, conductivity, fatigue/fracture data and environmental compatibility only where evidence exists.

## 4. Model form

For simple pressure vessels with justified thin-wall geometry, cylindrical hoop stress may be approximated as:
[
sigma_h=rac{Delta p,r}{t}
]
and longitudinal stress as:
[
sigma_l=rac{Delta p,r}{2t}.
]
These relations do not apply to arbitrary module shapes, thick walls, discontinuities, joints or local stress concentrations. Those require validated geometry-specific capacity envelopes or specialist analysis.

For other structures, represent load paths and component capacities using qualified envelopes or lookup data derived from structural analysis/test. Demand-to-capacity ratio and factor of safety are explicit:
[
FoS=rac{	ext{allowable capacity}}{	ext{applied demand}}.
]
Allowables, load factors and service-life factors must be sourced and appropriate to the component and failure mode. No universal FoS is hardcoded.

Degradation may be represented by condition state or calibrated damage accumulation. Fatigue life models (including Miner linear damage) are permitted only with material/environment-specific S-N data and stated limitations; crack-growth prediction requires fracture-mechanics parameters and inspection assumptions. Otherwise use evidence-bounded condition categories, not invented crack kinetics.

## 5. Inputs and outputs

Inputs: placement and assembly; material and joint data; pressure; thermal loads; mechanical loads; acceleration/rotation; equipment and payload mass; construction quality; impacts/debris boundary; corrosion/radiation/thermal cycling; inspection and repair.

Outputs: structural capacity and margin; pressure-boundary integrity; supported mass/load; damage and degradation; connection qualification; leak/failure events; inspection needs; and uncertainty.

## 6. Causal integration

- Pressure boundary failure creates gas loss through SCI-ATM-001.
- Thermal gradients and cycling affect material dimensions and degradation through SCI-THM-001.
- Shielding is a distinct material/geometry property that feeds radiation transport, not an automatic byproduct of structural thickness.
- Construction and repair consume materials, tools, labour and time; manufacturing qualification belongs to SCI-MFG-001.
- Failure detection and repair state belongs to SCI-REL-001.
- Sensors/inspection reports are observations under SCI-OBS-001.

## 7. Failure modes, omissions and uncertainty

Yield/ultimate overload; buckling; fracture; fatigue; joint/fastener failure; pressure leak; impact damage; thermal stress; corrosion; radiation/material degradation; manufacturing defect; and load-path discontinuity.

Full finite-element analysis of every fastener is not required if component-level validated capacity envelopes preserve decisions. It is not acceptable to ignore structural load transfer, pressure loads, joints or catastrophic failure modes. Dynamic launch loads are out of scope only when launch is not a player-controlled simulated operation; orbital micrometeoroid/debris damage remains a separate external hazard boundary.

## 8. Verification and validation

Verification: unit/dimensional checks; geometry/load-path connectivity; pressure-stress analytical benchmarks within valid thin-wall assumptions; capacity margin calculations; joint/connection discontinuity cases; buckling/fracture/fatigue state transitions; temperature effects; damage/repair accounting; and deterministic construction replay.

Validation: compare each represented component class with independent structural analysis or test data; validate pressure-boundary and joint capacity separately; demonstrate material allowables provenance; compare damage/inspection assumptions with fracture-control/NDE requirements; perform sensitivity analysis and uncertainty quantification.

**Acceptance gate:** no buildable module is treated as structurally safe solely because it occupies a grid cell. Each structural class needs defined loads, load paths, qualified capacities, joints, pressure integrity and validated failure envelope.

## 9. Status

Specified at model-contract level. Existing room/module placement and breach gameplay are partial abstractions, not validated structural engineering.
