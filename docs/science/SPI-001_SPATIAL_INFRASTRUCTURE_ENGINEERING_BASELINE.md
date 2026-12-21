# SPI-001 — Spatial and Infrastructure Engineering Baseline

**Status:** Foundational baseline specified · 18 December 2026  
**Owner:** Environment for physical station infrastructure; World for sequencing; Presentation for visualization only.

## 1. Purpose and governing boundary

Define the physical station as an engineered system of structures, compartments, equipment, services and connections. Preserve the accepted distinction between simulation topology and presentation geometry. A mesh, room label or visual effect is never authoritative physical state.

## 2. Spatial reference and geometry

Every spatial model declares:
- Coordinate frame, origin, axis directions, handedness, units and reference epoch where relevant.
- Local/global transformations and rounding policy.
- Stable simulation entity IDs, spatial extent, adjacency and connection endpoints.
- Distinction between geometric location, structural support, pressure compartment and service-network membership.
- Tolerances and collision/clearance rules appropriate to the abstraction.

Do not silently mix local room coordinates, station coordinates and celestial inertial coordinates.

## 3. Structural and pressure engineering

For each structural module or connection, specify:
- Materials and relevant properties, joining/connection method and design envelope.
- Loads, load paths, supports, capacity, margins and failure modes.
- Pressure boundary, differential pressure, seal/leak assumptions, compartment isolation and restoration.
- Degradation, fatigue/thermal cycling, damage inspection, repair and replacement.
- Structural and pressure testing required before commissioning.

A place can physically exist without being structurally qualified, pressurized, connected or habitable. Construction completion and commissioning remain distinct.

## 4. Infrastructure/service networks

Use explicit nodes, edges, endpoints, capacity, directionality, availability, isolation, losses and compatibility. Networks may share topology concepts but retain service-specific physics:
- Electrical power: generation, storage, bus/distribution and loads.
- Thermal: heat sources, thermal mass, transfer paths, radiators and controls.
- Atmosphere: gas species/partial pressures, circulation, treatment and containment.
- Water: quantity, quality, storage, transfer, treatment and residuals.
- Waste: typed streams, processing, storage and residual outputs.
- Data/communications: connectivity, availability, delay, capacity and outage.
- Logistics: physical access, storage location, handling and transfer limits.

Consumers receive no service through a disconnected, incompatible, isolated or over-capacity path. Every unmet critical demand must trace to an upstream constraint or failure.

## 5. Construction, commissioning and operations

Model explicit lifecycle states and preconditions: planned, prepared, building, connected, tested, commissioned, operating, damaged/repairing, modified and decommissioned. Exact names may follow the existing code convention.

Tests are facility-specific: structural integrity, pressure/leak, electrical, thermal, atmosphere, water, safety and service capacity. No facility operates merely because construction work is complete.

## 6. Thermal and environmental engineering

Thermal models must account for absorbed solar, planetary albedo, planetary infrared, internal dissipation, thermal storage, conductive/internal transfer and radiative rejection. Vacuum does not provide ordinary external convection. Equipment and materials have explicit operating/survival limits.

Atmosphere models must distinguish total pressure from gas composition and partial pressures, and must account for ventilation, contaminants, humidity and treatment where consequential.

## 7. Engineering accounting and safety

- Use SI units and dimensional checks.
- Separate material inventory from service flow.
- Distinguish power from energy, quantity from quality, nominal capacity from delivered service.
- Model degradation and maintenance as causal physical processes.
- Define safe isolation and recovery states before allowing hazardous construction or maintenance.
- Record external boundary inputs and internal state ownership explicitly.

## 8. Validation requirements

Each engineering model needs:
- Applicable reference geometry/configuration and operating envelope.
- Load/capacity or energy/flow balance.
- Analytical or engineering reference case.
- Failure and degraded-mode cases.
- Interface/integration tests and save/load/determinism checks.
- Independent validation evidence appropriate to the claimed fidelity.

## 9. Existing architectural constraints

Environment owns physical station state. Civilization owns people, skills, knowledge, institutions and decisions. World composes the systems through frozen snapshots and deterministic tick ordering. Mission Control observes, forecasts and commands through the shared gateway. Presentation is read-only with respect to authoritative simulation truth. No parallel simulation engine or hidden UI physics is permitted.

## 10. References

- NASA Small Spacecraft State of the Art, Thermal Control: https://www.nasa.gov/smallsat-institute/sst-soa/thermal-control/
- NASA Small Spacecraft State of the Art, Power Systems: https://www.nasa.gov/smallsat-institute/sst-soa/power-subsystems/
- NASA Systems Engineering Handbook, verification and validation processes: https://www.nasa.gov/reference/2-0-fundamentals-of-systems-engineering/

**Current limitation:** this is an engineering baseline. Detailed material properties, structural models, service network models and validation cases remain model-specific work.
