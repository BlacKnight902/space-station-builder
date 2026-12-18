# Base-game systems architecture

**Status:** The base-game product direction is **Accepted** by the owner (2026-12-16). The technical architecture below is **Proposed**. It is not an implementation authorization, ADR acceptance, architectural validation, milestone acceptance, or release acceptance.  
**Scope:** Complete Space Station Builder base game. Expansion destinations and interplanetary simulation are excluded.  
**Compatibility:** Extends the accepted layered architecture and ADRs 0001–0014. It does not supersede them.

## 1. Product objective

The player builds the conditions necessary for a civilization to exist, develop and sustain itself. The station is the foundation, not the ultimate achievement. The base game must feel complete without expansion content.

The game should model one connected socio-technical system:
- Construction changes the station's structure and service topology.
- Infrastructure determines what can safely operate.
- Operations consume resources and create maintenance obligations.
- Crew health, skills, knowledge and institutions determine available work.
- Work changes production, reliability, research and future capability.
- The resulting society develops priorities, institutions and ambitions.

Success is not restricted to complete independence from Earth. A productive, socially successful and operationally stable station that remains partly dependent on resupply is a valid outcome.

## 2. Accepted product pillars

The owner accepted these eight base-game pillars on 2026-12-16:

1. **Station construction and architectural progression:** from initial foundations through pressurized infrastructure, life support, habitation, production and advanced capabilities. Physical construction and operational readiness are distinct.
2. **Integrated engineering and infrastructure:** power, thermal management, atmosphere, water, waste, data/communications, logistics and structural systems interact through capacities, bottlenecks, maintenance, redundancy and failures.
3. **Environmental safety and emergencies:** prevention, containment and recovery; failures should arise from operating conditions, exposure, reliability and decisions wherever possible.
4. **Resource economy and industrial development:** resources have lifecycles; recycling is imperfect and incurs losses, contamination, energy and labour costs.
5. **Crew society and civilization:** needs, personality, relationships, memory, duties and activities develop into skills, institutions, culture, governance and collective priorities without prescribing one political model.
6. **Mission Control and operations:** scheduling, automation, monitoring, forecasting, prioritization, reporting, command and delegation.
7. **Scientific development and research:** observation, validated understanding, development and industrial capability are distinct.
8. **Station identity and customization:** expressive visual and architectural customization; cosmetic changes remain separate from simulation statistics.

The accepted six-stage developmental framework is establishment, habitation, stability, development, independence and civilization. These are non-linear developmental milestones, not mandatory technology gates.

Accepted priority order:
1. Integrated infrastructure.
2. Resource economy.
3. Construction progression.
4. Safety and reliability.
5. Crew society.
6. Mission Control.
7. Research and industrial development.
8. Customization and identity.

## 3. Existing architectural constraints to preserve

The current repository's accepted architecture remains authoritative for implementation:
- Simulation is headless and independent of scenes, rendering, input, clocks and engine randomness.
- Individuals are the basic social units; households and institutions are composed of people.
- Mission Control ground truth and crew knowledge remain distinct.
- Player and agent actions use one command validation/execution pipeline.
- Events are causal and history is append-only.
- Determinism, named random streams, integer/fixed-point arithmetic and sorted iteration remain mandatory.
- Environment and Civilization remain peers that exchange frozen snapshots through World; they must not import each other.
- World remains the composition root and preserves the established one-minute tick.
- Presentation receives Session/read models and must not calculate simulation truth.
- Content remains data-driven.
- The JavaScript reference remains frozen; any deliberate shared-behaviour divergence requires an ADR and regression strategy.
- Persistence and save compatibility follow ADR-0014; no save-format change is implied here.
- The spatial distinction in ADR-0012 remains: simulation places and connections are not presentation geometry.

See [Architecture specification](ARCHITECTURE.md), [ADRs](../adr/), [Milestones](../MILESTONES.md), and [Contributing and governance](../../CONTRIBUTING.md).

## 4. Proposed module ownership

Keep existing top-level modules. Extend them in place; do not create a parallel simulation.

### Environment — physical station

**Existing owner:** `godot/sim/environment/`  
**Proposed capabilities:**
- Structure: hull/structural modules, places, doors, connections, integrity and compartment topology.
- Construction and commissioning: plan, prepare, build, connect, test, commission, operate, modify and decommission.
- Power: generation, storage, demand, distribution capacity, allocation and reserve.
- Thermal: heat generation, transfer, insulation and rejection.
- Atmosphere: pressure, composition, circulation, scrubbing and contamination.
- Water: storage, quality, use, purification, recycling and losses.
- Waste: collection, processing, storage, contamination and residuals.
- Food production: crops, harvest, storage and processing.
- Equipment: condition, wear, failure, maintenance and repair.
- Logistics: inventories, storage locations, transport, access and transfer capacity.
- Safety: detection, isolation, containment, evacuation, refuge and recovery.
- Communications: availability, connectivity, delay and outage.

Environment must not read individual people or social decisions. It receives explicit frozen snapshots of occupancy, labour, consumption and other approved civilization outputs.

### Civilization and Individual — people and institutions

**Existing owners:** `godot/sim/civilization/` and `godot/sim/individual/`  
**Proposed capabilities:**
- Identity, body, needs, mood, personality, memory, knowledge and relationships.
- Activities: work, rest, meals, socializing, exercise, recreation and training.
- Duties, shifts, assignments, availability, overtime and emergency reassignment.
- Skills, qualifications, experience, mentoring and specialization.
- Relationships, households and social structures.
- Institutions, teams, offices, leadership, policies and collective priorities.
- Research participation and institutional knowledge.
- Governance and social development without a prescribed political model.

Institutional capacity must emerge from actual people, qualifications, available time, equipment and resources. Institutions must not generate output merely because a building or department exists.

### Research and development

Initially model research as Civilization institutions and projects rather than a new top-level simulation module. Distinguish:
1. Observation and data collection.
2. Understanding and validated knowledge.
3. Development and tested designs or procedures.
4. Industrial capability: the materials, equipment, skills and production needed to use a result.

Discovery does not automatically confer manufacturing capability.

### Commands, Mission Control and Session

Mission Control remains an interface and command authority, not a second simulation. It issues validated commands for priorities, assignments, schedules, maintenance, policies, emergency procedures and delegation. Forecasts and reports expose simulation facts through read models and committed events. Crew and player actions use the same validation pipeline.

### Presentation and station identity

Presentation reads authoritative state through Session/read models and events. It does not calculate whether a room is pressurized, a crop is ready, a crew member is hungry, or a machine is degraded. Cosmetic finishes, signage, visual lighting and decoration do not secretly alter simulation statistics. Functional geometry and equipment changes correspond to simulation entities and effects.

## 5. Resource economy: flows, not disconnected meters

Every material resource should account for:
- Quantity.
- Quality/usability.
- Location.
- Production, consumption, conversion and loss rates.
- Storage, transfer and processing capacity.

Represent production, consumption, conversion, spoilage, leakage, contamination, degradation, storage and transfer. A contaminated or inaccessible tank is not equivalent to usable stock at the point of demand.

Use explicit deterministic accounting so material changes can be explained. Do not simulate molecules. Simulate at the level that creates meaningful decisions.

Power, thermal and data services are not ordinary consumable inventories; they have their own generation, demand, capacity, allocation and availability rules. They may share network topology concepts without being forced into the same physical model.

## 6. Shared network concepts

Reuse concepts where appropriate:
- **Nodes:** equipment, storage, rooms or distribution points.
- **Connections:** physical or logical links.
- **Capacity:** maximum transfer or service rate.
- **Producers and stores:** available supply.
- **Consumers:** requested service or resource.
- **Allocation:** deterministic priority and service rules.
- **Availability:** whether the requested service can reach the consumer.

Network-specific rules remain distinct. Begin at equipment/compartment scale, not individual wire, pipe or molecule scale.

## 7. Construction and facility lifecycle

A facility moves through explicit states:
1. **Planned:** footprint, adjacency, access, structural compatibility and required service connections checked.
2. **Prepared:** materials, labour, tools and safe access allocated.
3. **Under construction:** work progresses through defined stages; visual completion is not operational readiness.
4. **Connected:** required power, thermal, atmosphere, water, waste, data and logistics services are connected.
5. **Testing:** integrity, pressure, service capacity, equipment and safety checks are performed.
6. **Commissioned:** required tests pass; the facility may enter operation.
7. **Operating:** consumes resources, provides services and accumulates wear/maintenance needs.
8. **Modified or decommissioned:** occupants, inventories, service dependencies and structural consequences are handled explicitly.

A room may physically exist without being safe, connected or operational. Commissioning is a separate state.

## 8. Safety and causal failures

Organize safety around prevention, containment and recovery. Candidate hazards include equipment degradation, pressure loss, compartment isolation, electrical/thermal faults, atmosphere and water hazards, fire, shortages, logistics interruption and crew emergencies.

Failures should have explainable causes. External events may introduce uncertainty, but random disasters must not substitute for causal simulation. Extend the existing event and causal-history model.

## 9. Cross-system feedback

Examples:
- A greenhouse consumes materials, labour, water, power and maintenance; harvest enters food inventory.
- Crew health, rest, skills and morale determine effective work capacity.
- Work capacity affects maintenance, farming, construction and research.
- Maintenance affects reliability; reliability affects production and safety.
- A laboratory needs qualified people, equipment, consumables and service capacity.
- Overtime can increase immediate output while reducing future capacity.
- Recycling recovers resources but consumes energy and labour and incurs losses.

There is no free workforce. Food production, maintenance, construction and research compete for finite human time. Existing long-duration tests already expose this tension; new systems must be tested against it rather than balancing each subsystem in isolation.

## 10. Tick, snapshots and event contracts

Preserve the established World tick unless a tested requirement proves otherwise:
1. Due player commands and prior agent proposals.
2. Environment step using frozen occupancy/labour/consumption snapshots.
3. Frozen environmental conditions.
4. Civilization, knowledge and bodily updates.
5. Agency proposals for the next tick.
6. Perception and event commit.

Initially fit construction and expanded infrastructure into Environment's existing step. New Environment outputs are published through frozen conditions/read models. Civilization supplies work and consumption through explicit snapshots.

Use stable IDs for people, structural modules, places, doors, equipment, construction projects, research projects, institutions and inventories. Events identify what happened, when and where, subjects, causes, observers, delay and confidence. Event history remains append-only.

## 11. Persistence and determinism

- Keep presentation state out of simulation saves.
- Save authoritative state and stable IDs, not derived display data.
- Test deterministic continuation after save/load and corrupted-save recovery.
- Version saves when compatibility requires it; migrations follow ADR-0014.
- Preserve integer/fixed-point simulation arithmetic, named RNG streams, sorted iteration and headless execution.
- Preserve the frozen JavaScript reference. Shared-behaviour divergence requires an ADR and regression plan.
- Do not add random faults merely to make a system feel alive; a new random stream and its effect on determinism require an explicit decision.

## 12. Development sequence and vertical slices

Accepted product priority is listed in §2. Implement incrementally, with each slice producing a playable and testable result.

Suggested slices:
1. Build and commission a functioning room.
2. Operate and maintain connected station equipment.
3. Establish an institution that produces demonstrable knowledge or capability.
4. Demonstrate a stable, developing society able to pursue goals beyond immediate survival.

The first infrastructure/economy/construction slice should validate:
- A structural place and connection can be planned and constructed.
- Materials and labour are consumed deterministically.
- Required services can be connected and capacity checked.
- Commissioning tests distinguish existence from operational readiness.
- Operation changes stocks, service availability and equipment condition.
- Maintenance and repair restore function when resources, access and skills are available.
- All consequential changes are traceable through events and read models.
- Save/load continuation remains deterministic.

## 13. Scope boundaries

Defer multiple orbital destinations, interplanetary travel, multiple planetary colonies, full-scale asteroid mining, large interplanetary industry and interstellar travel. Artificial gravity may have limited research/architectural groundwork, but speculative universal solutions are not established science.

Do not require:
- A separate unrelated meter for every machine.
- A mandatory linear technology tree.
- Fixed permanent crew classes.
- Generic maintenance that ignores skill, access, parts and time.
- Causeless random disasters.
- Instantly operational construction.
- Research that automatically grants manufacturing.
- Institutions that generate output without people.
- Cosmetic items that secretly alter simulation values.
- Physical detail that adds cost without meaningful player decisions.

The principal counterargument is complexity and opacity. Mitigate by simulating at decision-relevant scale, forecasting consequences, exposing causal explanations and benchmarking performance on the project's target hardware.

## 14. Readiness and status

This document records the accepted product direction and proposes technical architecture. Detailed subsystem contracts, implementation authorization, ADR acceptance, architectural validation, milestone acceptance and release acceptance remain separate.

Architecture readiness requires:
- [ ] Each subsystem has an owner and data boundary.
- [ ] Inputs, outputs, state and events are specified.
- [ ] Resource units, capacities and accounting rules are consistent.
- [ ] Network allocation and failure behaviour are defined.
- [ ] Construction and facility lifecycles are explicit.
- [ ] Labour, skills, fatigue and institutional allocation are coherent.
- [ ] Research separates knowledge, validated designs and manufacturing capability.
- [ ] Determinism, persistence and reference compatibility are preserved.
- [ ] Proposed boundaries are reconciled with existing ADRs and the 0.4.0 gate.
- [ ] Initial implementation slices have measurable acceptance criteria.

**Next document:** [Subsystem contract specification](SUBSYSTEM_CONTRACTS_BASE_GAME.md).  
**No implementation or milestone acceptance is implied.**
