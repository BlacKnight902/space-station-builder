# Base-game subsystem contracts — first tranche

**Status:** Proposed engineering contract, not an accepted ADR or implementation authorization.  
**Parent:** [Base-game systems architecture](BASE_GAME_SYSTEMS_ARCHITECTURE.md).  
**Scope:** First architectural tranche: structural model, service networks, resource accounting, construction and commissioning.  
**Compatibility:** Preserve current module boundaries, World tick, Session/read-model boundary, determinism rules, save policy and 0.4.0 review gate.

## 1. Purpose

Turn the accepted base-game product direction and proposed systems architecture into explicit subsystem responsibilities and testable contracts. This first tranche does not specify every future subsystem in full. It defines the shared contracts needed before implementation work begins.

The first playable outcome should be a room that can be planned, constructed, connected, tested, commissioned, operated, maintained and decommissioned, with resource and labour consequences visible to Mission Control.

## 2. Existing implementation baseline

The current repository already has:
- `environment.gd`: places, doors, pressure, air, breaches, repairs, power baseline, environment step and conditions snapshot.
- `systems.gd`: station stocks, equipment condition/wear, maintenance, growing, water recycling and resupply.
- `profiles.gd`: founding place/door profiles.
- `contracts/snapshot.gd`: frozen snapshot contract.
- `world.gd`: simulation composition and tick.
- `world/session.gd` and `world/read_models.gd`: presentation boundary and copied read models.
- `test_station.gd` and `test_layouts.gd`: existing station and spatial validation coverage.

ADR-0010 already establishes the physical station systems loop: people → work → equipment and stocks → conditions → people. It places physical station systems in Environment and passes labour/meals through World's frozen snapshot. This proposal extends that model; it does not relocate those responsibilities.

The current implementation is intentionally simpler than the target architecture. It does not yet implement the full structural construction lifecycle, general service networks, thermal management, resource quality/location accounting, or industrial production described here.

## 3. Contract vocabulary

- **Owner:** the only module allowed to mutate authoritative state for the concern.
- **Input snapshot:** immutable, frozen data supplied by World for one simulation step.
- **Output snapshot:** immutable, copied facts published for other domains and presentation.
- **Command:** requested state change, validated and executed by the existing Commands pipeline.
- **Event:** committed causal record of an occurrence or state transition.
- **Proposal:** recommended action from agency; it is not state mutation.
- **Capacity:** maximum supported quantity or rate over a defined interval.
- **Availability:** whether a requested service or resource can be delivered at the consumer.
- **Commissioned:** required tests passed; the facility is allowed to operate.

All simulation state remains deterministic, serializable and headless. Use integer/fixed-point values, stable identifiers and sorted iteration. No engine objects, wall clock or presentation geometry in simulation.

## 4. Ownership and dependency rules

| Concern | Authoritative owner | Inputs | Outputs |
|---|---|---|---|
| Structural topology and integrity | Environment | founding/structural data, validated construction commands | structure state, connectivity, integrity, structural events |
| Service networks | Environment | topology, equipment state, generation/storage, consumer requests | service availability, delivered quantities, overload/shortfall events |
| Material inventories and flows | Environment | production, consumption, conversion, transfer and loss requests | stock state, quality, location, flow ledger/events |
| Equipment and maintenance | Environment | elapsed simulation time, service duty, labour snapshot, parts inventory | condition, operating state, maintenance events |
| Construction projects | Environment | validated plan, materials, tools, labour snapshot, access and service constraints | progress, stage, installed structure/equipment, construction events |
| Crew labour and qualifications | Civilization/Individual | needs, skills, duties, policies, work availability | frozen labour offers, assignments, work outcomes |
| Command authorization | Commands/World | player or agent command, actor, current state | accepted/rejected command and event |
| Tick orchestration | World | commands and snapshots | deterministic phase order |
| Read models | World/Session | authoritative state and committed events | copied presentation-safe data |

Environment must not import Civilization or Individual. Civilization must not import Environment. World builds frozen snapshots and coordinates the two.

## 5. Structural model contract

### 5.1 Entities

Proposed simulation entities:
- **Structural module:** stable ID, structural type, integrity/condition, installation state, connection ports and any abstract physical properties required for simulation.
- **Place:** stable ID and function/kind, belonging to a structural module or defined structural region.
- **Connection:** stable ID, endpoints, connection type, state and capacity/limits where applicable.
- **Door/hatch:** stable ID, endpoint places, open/closed/sealed state and relevant safety/pressure properties.
- **Construction site/project:** stable ID, target structural entity, stage, required work/materials, progress and blocking conditions.

Do not equate a presentation room mesh with a simulation structural module. ADR-0012 keeps simulation places and connections separate from presentation geometry. The simulation may need abstract footprint/adjacency data for collision-free construction planning, but that data must be presentation-independent and its required fidelity remains an open design question.

### 5.2 Invariants

- Every structural and spatial entity has a unique stable ID.
- Every connection references existing endpoints.
- No connection silently joins incompatible endpoint types.
- Structural removal cannot strand occupants or delete stored resources without an explicit validated operation.
- A place may exist without being habitable or commissioned.
- Doors and service connections have distinct identities and state.
- A room's visible layout is derived from layout data; simulation truth does not depend on mesh presence.
- Construction placement is deterministic and does not depend on render frame timing.

### 5.3 Commands and events

Candidate commands:
- `structure.plan`
- `construction.start`
- `construction.cancel`
- `construction.install`
- `structure.modify`
- `structure.decommission`

Candidate events:
- `construction.planned`
- `construction.started`
- `construction.progressed` (only if progress events provide meaningful history; otherwise expose progress in read models)
- `construction.blocked`
- `construction.completed`
- `structure.connected`
- `facility.tested`
- `facility.commissioned`
- `facility.decommissioned`

Exact command and event names are provisional and must be reconciled with existing naming conventions before code is written.

## 6. Service network contract

### 6.1 Shared representation

A service network consists of:
- Nodes: equipment, storage, room/compartment interfaces or distribution points.
- Edges: compatible physical connections.
- Capacity: maximum transfer/service rate for the edge or node.
- Supply: generation, stored supply or upstream service.
- Demand: a consumer's requested service.
- Allocation: deterministic priority and service guarantees.
- Delivery: amount actually received and any unmet demand.

Do not force all services into one physical solver. Reuse topology and allocation concepts while preserving service-specific rules.

### 6.2 Initial services

| Service | Initial model | Explicitly deferred |
|---|---|---|
| Electrical power | generation, storage, demand, edge capacity, allocation, outage | AC waveform, circuit-level transient simulation |
| Thermal | heat sources/sinks, transfer, insulation, room/equipment heat balance | Computational fluid dynamics |
| Atmosphere | compartment pressure/composition, circulation, scrubber capacity and isolation | Molecule-level gas simulation |
| Water | quantity, quality, storage, transfer, purification and loss | Particle-level fluid dynamics |
| Waste | waste streams, storage, processing capacity, residuals | Molecular chemistry |
| Data/communications | connectivity, availability, delay, outage | Full radio propagation |

### 6.3 Invariants

- Consumers receive no more than requested or physically deliverable.
- No edge or node exceeds its capacity.
- Supply allocation is deterministic and stable under sorted IDs.
- Priority and reserve policies are explicit, not accidental iteration order.
- An isolated node cannot receive service through a disconnected path.
- A failed or degraded component changes the service it provides according to an explicit rule.
- Every unmet critical demand can be traced to an upstream constraint or failure.
- Network evaluation does not mutate Civilization state.
- The published conditions snapshot reports delivered service/availability, not internal mutable references.

### 6.4 Unresolved design choices

- Whether networks are directed, bidirectional or service-specific.
- Whether allocation is all-or-nothing, proportional, priority-based or mixed.
- Whether reserve capacity is global, per-network or per-critical consumer.
- How simultaneous competing demands are ordered.
- How topology changes during construction are made safe.
- Which services need explicit physical connections in the first vertical slice.

These choices should be settled per service with a small testable example, not by inventing one universal rule.

## 7. Resource accounting contract

### 7.1 Resource definition

Each resource definition must specify:
- Stable resource ID and display name.
- Canonical integer unit and scale.
- Whether quality grades/contamination matter.
- Whether it is storable, perishable or degradable.
- Permitted production, consumption, conversion and loss operations.
- Storage and transfer constraints.
- Whether it is a material inventory or a service flow.

Do not mix units within a resource. Water currently uses litres in station rules; preserve or deliberately migrate that convention through an explicit decision. Power and thermal units require an agreed scale before their rates become balanceable.

### 7.2 Inventory

A material inventory is associated with a stable storage/location ID and contains resource quantities partitioned by quality where quality affects usability. Capacity and accessibility are explicit.

Quantity at a location is not automatically available to every consumer. A consumer needs a valid transfer path, transfer capacity, compatible quality and sufficient processing capability.

### 7.3 Atomic flow accounting

A flow operation records:
- Resource ID and amount.
- Source and destination (or explicit external source/sink).
- Operation type: production, consumption, transfer, conversion, loss or recovery.
- Tick and causal event IDs.
- Quality before/after when relevant.
- Conversion yield and residual outputs when relevant.

A conversion must balance inputs against outputs plus declared losses/residuals. No resource may appear or disappear without a production, conversion, external supply, consumption or loss record.

Apply validated flows atomically: either all required inputs and capacity are available and the conversion commits, or no partial mutation occurs unless the operation explicitly defines staged processing.

### 7.4 Conservation and usability

For each resource and interval:

`opening stock + production + imports + recovered outputs = closing stock + consumption + exports + losses`

Transfers change location, not total station quantity. Conversions balance across resource types using explicit yields and residuals. Quality degradation may make stock unusable without changing its nominal quantity; this must be visible and traceable.

### 7.5 Events and read models

Candidate events:
- `stock.produced`
- `stock.consumed`
- `stock.transferred`
- `stock.converted`
- `stock.lost`
- `stock.contaminated`
- `stock.recovered`
- `stock.low`
- `stock.empty`
- `stock.restored`

Prefer events for meaningful state changes and causal facts, not every internal arithmetic operation. Read models expose current quantity, quality, location, capacity, flow rates, availability and forecast horizon. Event naming and event volume require review against the existing causal-history model.

## 8. Construction and commissioning contract

### 8.1 Lifecycle

`planned → prepared → building → connected → testing → commissioned → operating`

Alternative terminal or recovery states include `cancelled`, `blocked`, `damaged`, `under_repair` and `decommissioned`. Exact state names are provisional.

### 8.2 Entry and transition rules

- **Plan:** validate structural placement, adjacency, access, compatibility and required connections.
- **Prepare:** reserve/allocate materials, tools, work and safe access.
- **Build:** advance work deterministically from labour and project requirements.
- **Connect:** validate each required service path and capacity.
- **Test:** run explicit structural, pressure, electrical, thermal, atmosphere, water or equipment tests appropriate to the facility.
- **Commission:** allow operation only when required tests pass and dependencies are available.
- **Operate:** apply service demand, material flows, wear and maintenance.
- **Modify/decommission:** handle occupants, inventory, dependencies, isolation and recovery before removal.

A visual model being present is not proof of completion. A completed construction task is not proof of commissioning.

### 8.3 Blocking conditions

A project may be blocked by:
- Missing or inaccessible materials.
- No qualified labour or insufficient work time.
- Unsafe environment or inaccessible site.
- Structural incompatibility or unsupported placement.
- Missing service connections or insufficient capacity.
- Equipment/tools unavailable.
- An active project or dependency conflict.

Blocking reasons should be inspectable and deterministic. The player should receive actionable explanations, not a generic failure.

## 9. Civilization-to-Environment labour contract

Civilization remains authoritative for people, skills, needs, duties and work allocation. Environment receives a frozen labour offer, not person objects or direct references.

A labour offer should identify:
- Tick and place/work target.
- Work category.
- Available effort for that interval.
- Required qualification/skill band, if applicable.
- Whether the work is voluntary, assigned or emergency-directed.
- Any work-condition constraints already validated by Civilization.

Environment reports completed work, blocked work and consumed materials through a result snapshot/events. Civilization then applies the corresponding experience, fatigue, satisfaction or other person-level consequences in its own phase. Exact labour schema and timing must preserve the existing tick ordering.

## 10. World integration and deterministic ordering

Do not add a new top-level tick phase in this tranche.

Proposed integration:
1. Commands due this tick are validated/executed through the existing pipeline.
2. World builds frozen occupancy, meals, labour and resource-demand inputs.
3. Environment processes scheduled conditions, construction work, service allocation, resource flows, equipment wear/maintenance and hazards in a documented deterministic order.
4. Environment publishes a frozen conditions/economy snapshot.
5. Civilization applies environmental consequences and work outcomes.
6. Agency proposes commands for the next tick.
7. Perception and event commit proceed under the existing history contract.

The precise order of service allocation, production, consumption, wear and maintenance must be specified per interaction and tested. Do not assume an ordering based on the current incidental order in `systems.gd`.

Use sorted stable IDs for iteration. Any new randomness requires a named stream and explicit determinism/reference impact assessment. No wall-clock scheduling.

## 11. Session and read-model contract

Presentation accesses these systems only through Session and read models. Candidate read-model surfaces:
- Station structural overview: modules, places, connections, integrity, commissioning and occupancy.
- Facility inspector: lifecycle state, tests, dependencies, services, equipment and blockers.
- Network inspector: nodes, paths, capacity, supply, demand, allocation and outages.
- Resource ledger: quantities, qualities, locations, rates, losses and causal events.
- Construction planner: valid/invalid placement and reasons, cost, labour, dependencies and progress.

All returned values are copies. UI calculations may format or aggregate already-published facts but may not invent authoritative simulation state.

## 12. Save/load and compatibility contract

- New authoritative state must serialize through the existing Persistence layer.
- Save format stays unchanged unless the actual state schema requires a migration.
- Additive optional fields must be tested against existing loaders and canonical hashes.
- A format change requires migration functions, fixtures and an explicit ADR/owner decision under ADR-0014.
- Save/load followed by N ticks must match an uninterrupted run.
- Presentation visits and UI state must not alter save output or simulation hashes.
- Reference scenarios remain bit-identical unless a separately accepted ADR establishes a deliberate divergence and test strategy.

## 13. Required tests

### Structural and construction
- Unique IDs and valid endpoints.
- No invalid or incompatible connections.
- Planning rejects blocked, overlapping or inaccessible placements as applicable to the selected geometry model.
- Construction consumes exactly the specified materials and work.
- Cancellation and decommissioning account for reserved materials, occupants and connected services.
- Commissioning cannot succeed with failed required tests.

### Networks
- Capacity is never exceeded.
- Disconnected consumers receive no service.
- Allocation is deterministic under repeated runs and reordered input dictionaries.
- Critical priorities and reserve policies behave as specified.
- Failures and repairs produce explainable changes in availability.
- Every unmet critical demand traces to a cause.

### Resource accounting
- Conservation equation holds for each resource and interval.
- Transfers preserve total quantity.
- Conversions account for yield, loss and residuals.
- Quality and location constraints prevent invalid consumption.
- No negative inventory or capacity overflow.
- Save/load continuation preserves all ledger totals.

### Labour and interaction
- Labour cannot exceed available work time/effort.
- Qualification constraints are enforced.
- Emergency work competes transparently with routine duties.
- Maintenance, farming, construction and research compete for the same finite labour budget.
- No person is simultaneously allocated incompatible full-time tasks.
- Labour output and person-level consequences are applied in the correct phases.

### Determinism and performance
- Same seed and command stream yield identical hashes.
- Sorted-order tests are insensitive to dictionary insertion order.
- Headless simulation works without presentation.
- Benchmarks report per-phase time and memory at agreed population/station scales.
- New simulation code obeys integer/fixed-point, RNG and engine-object lint rules.

## 14. First vertical slice acceptance criteria

The first implementation slice is ready for authorization only when its concrete scope and units are agreed. Candidate acceptance criteria:

1. Player can plan one additional functional room/module using simulation-valid structural data.
2. Placement and adjacency validation explain failures.
3. Construction consumes defined materials and crew labour over simulation ticks.
4. The completed structure exists but remains uncommissioned until required tests pass.
5. It can connect to at least one existing service network with explicit capacity.
6. A functioning consumer/producer uses and supplies resources with auditable accounting.
7. Equipment condition and maintenance affect actual service availability.
8. Mission Control read models expose construction state, resource ledger, service availability and causal events.
9. Save/load and deterministic continuation pass.
10. Existing shared reference scenarios remain unchanged.
11. Performance is measured on the target hardware class before expanding the simulation detail.

## 15. Decisions still open

| Decision | Recommendation | Status |
|---|---|---|
| Structural placement geometry | Keep simulation topology distinct from presentation meshes; define the minimum abstract footprint/adjacency data needed for valid construction | Unresolved |
| Network allocation | Define per-service policy; use deterministic priorities where emergency/life-support service requires them | Unresolved |
| Resource quality | Add quality only where it changes usability or processing decisions; avoid meaningless grades | Proposed |
| Resource ledger granularity | Record meaningful flows and causal state changes, not every arithmetic substep | Proposed |
| Unit system | Preserve existing units where established; define integer scales before balancing new services | Unresolved |
| Construction labour | Use existing effort model initially; qualify work by skills only when skill simulation exists and is evidenced | Proposed |
| Construction progress events | Expose progress in read models; emit events only at meaningful stage/block transitions | Proposed |
| Thermal model | Start with compartment/equipment heat balances, not fluid dynamics | Proposed |
| Network routing | Begin with simple deterministic path/capacity checks; defer complex optimization | Proposed |
| Save format | No bump until a real incompatible state change requires one | Accepted existing policy (ADR-0014) |

## 16. Authorization boundary

This specification is a proposed contract for review. It does not authorize code changes. The current 0.4.0 sequence remains governed by `docs/milestones/0.4.0_SPEC.md`, including its owner-review stop after step 1. Any work beyond that boundary requires the appropriate explicit authorization. New architecture decisions that alter module boundaries, tick order, save format, determinism or dependency rules require an ADR and owner acceptance.
