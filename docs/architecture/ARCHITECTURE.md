# Architecture specification

Version 0.1.0 · status of each statement uses the vocabulary in CONTRIBUTING.md.
The direction (layered modules, individuals everywhere, multi-scale deferred,
offstage aggregates only) is **Accepted** (owner, 2026-12-10). The concrete
module design below is **Implemented and Validated by tests**, but still
**Accepted** with M1 (owner, 2026-12-10).

## 1. Principles

1. **The simulation stands alone.** `godot/sim` has no scenes, nodes, rendering, input, clock or engine randomness. It runs and is tested headless. *(Validated: `test_lint.gd`.)*
2. **The civilization is the protagonist.** Everyone simulated is an individual with a stable identity, a body, memories, knowledge and relationships. Groups (households, institutions) are made of individuals. Off-screen populations are aggregates that only ever produce individuals. *(Validated: identity and offstage checks.)*
3. **Two perspectives.** Mission Control sees ground truth. A crew member sees only what reached them, late and with a confidence. The views are separate APIs (`sim/world/views.gd`). *(Validated: knowledge check, presentation suite.)*
4. **Agents propose; the simulation decides.** People and the player issue commands through one pipeline that validates, executes or rejects. A rejection is an event, never an exception. *(Validated: commands check; UI-equals-command test.)*
5. **Every consequence has a recorded cause.** Events carry the truth, their observers (who learned, with what delay and confidence) and their causes. History is append-only. *(Validated: causal check, extensibility probes.)*
6. **Determinism.** Same build, same seed and same commands give the same state, bit for bit, every tick. *(Validated; see DETERMINISM.md for the cross-platform position.)*
7. **Peers through snapshots.** Environment and Civilization never import each other. The World passes each a frozen snapshot of the other. *(Validated: lint, owner check.)*
8. **Data, not code, for content.** Station layouts, founding crews, hazards, institutions and names live in `godot/data`. *(Established.)*

## 2. Modules

One folder per concern, matching the concerns in the M1 brief:

| Concern (brief) | Folder | Owns | Key files |
|---|---|---|---|
| Simulation foundation | `foundation/` | seed, tick, named RNG streams, id registry, 32-bit maths, canonical JSON | `foundation.gd`, `rng.gd`, `ids.gd`, `bits.gd`, `canon.gd` |
| Event scheduling and causal history | `history/` | event emission, commit, lookup; causal traces | `event_log.gd`, `causality.gd` |
| Persistence and restoration | `persistence/` | save/load, format check, JSON number normalisation | `persistence.gd`, `json_data.gd` |
| (shared contracts) | `contracts/` | snapshot freezing; spatial queries over the conditions snapshot | `snapshot.gd`, `navigation.gd` |
| Environmental simulation | `environment/` | places, doors, pressure, air, power, scrubbers, breaches, repairs, profiles; station systems (stocks, equipment wear, growing, recycling, resupply) | `environment.gd`, `profiles.gd`, `systems.gd` |
| Individual identity, memory, relationships | `individual/` | the person record, perception, memory, trust, body exposure, needs and mood | `individual.gd`, `physiology.gd`, `needs.gd` |
| Civilization and population | `civilization/` | persons collection, households, institutions and offices, the duty rota, orders, offstage pools, arrivals, relocation | `civilization.gd`, `population.gd`, `institutions.gd`, `rota.gd` |
| Autonomous decision-making | `agency/` | per-person behaviours in priority order, proposals | `decisions.gd` |
| Command validation and execution | `commands/` | issue, validate (actor via Civilization, action via Environment), execute, reject | `commands.gd` |
| Scenarios | `scenarios/` | founding data, shared scripts | `scenarios.gd` |
| World state (composition root) | `world/` | tick order, hashing, replay; read-only views; the Session, the only object presentation holds (ADR-0011), and its read models and event feed | `world.gd`, `views.gd`, `session.gd`, `read_models.gd` |
| Presentation and user interaction | `godot/presentation/` | console scene | `console.gd`, `console.tscn` |

World state is one Dictionary: `{format, foundation, environment, civilization}`. Each top-level part is owned by exactly one module (single owner). Since 0.4.0 step 1, presentation never receives it: it holds a `Session` that advances time, issues commands, saves and loads, and returns read models and committed events as copies.

## 3. Module dependency diagram

Arrows mean "may preload". The same table is enforced in code (`ALLOWED` in `godot/tests/suites/test_lint.gd`); a PR that changes one must change the other. The edges below are the ones in use today.

```mermaid
flowchart TD
  presentation[presentation<br/>console scene] -->|"session.gd only"| world
  world[world<br/>composition root, views] --> commands
  world --> agency
  world --> civilization
  world --> environment
  world --> scenarios
  world --> contracts
  world --> history
  commands[commands<br/>validate, execute, reject] --> environment
  commands --> civilization
  commands --> history
  agency[agency<br/>decisions] --> civilization
  agency --> individual
  agency --> contracts
  civilization[civilization<br/>population, households, institutions, offstage] --> individual
  civilization --> persistence
  individual[individual<br/>identity, memory, relationships, perception, body] --> contracts
  individual --> history
  environment[environment<br/>places, air, pressure, hazards] --> history
  environment --> persistence
  scenarios --> persistence
  history[history<br/>event log, causality] --> foundation
  persistence --> foundation
  contracts[contracts<br/>snapshots, spatial queries]
  foundation[foundation<br/>time, ids, RNG, canonical JSON]
  environment -. "no edge, ever" .- civilization
```

Forbidden edges with tests: Environment to Civilization (and back); Civilization to Agency (the World calls agency); anything in `sim/` to `presentation/`; presentation to anything but `world/session.gd` and foundation constants; presentation access to `.foundation`, `.civilization`, `.environment` or calls to `World`, `Views`, `Persistence` or `Commands` (lint, ADR-0011); engine objects (`Node`, `RenderingServer`, `Thread`, …) in `sim/`.

## 4. The tick

One tick is one game minute. `World.tick` (must stay identical to the JS reference while shared scenarios are in force):

1. **Commands.** Player commands due this tick, then last tick's agent proposals, sorted player first, then issuer, then sequence. Each is validated and executed or rejected (`commands.gd`).
2. **Environment.** `Env.step` with a frozen occupancy snapshot (headcounts per place): scheduled hazards, leaks, equalisation through open doors, repressurisation, breathing, scrubbing, derived hazard events, repairs.
3. **Conditions.** A frozen conditions snapshot (pressure, air, enterable, breach, hazard event per place; doors; alarm).
4. **Civilization.** Knowledge due this tick arrives (memory, panic, trust changes); bodies respond to conditions (exposure, death).
5. **Agency.** Each able, unfrozen person runs their behaviours in priority order and proposes at most one command, for the next tick.
6. **Perception and commit.** Each event emitted this tick gets its observers (delay and confidence by distance and importance); then it is committed to history.

## 5. Knowledge model

An event record is `{id, tick, type, place, subjects, causes, truth, observers}`. `truth` is what happened; `observers` is who will learn it (`delay`, `confidence`); `causes` are earlier event ids. A person's `memory` holds `{event, at, confidence}` entries, and the knowledge check proves every memory matches an observer entry. Decisions read only a person's `aware` set and the conditions snapshot, so a person cannot act on what they have not learned.

## 6. Extension points (where growth goes)

| Growth | Where | Today |
|---|---|---|
| New places, layouts | `data/profiles.json` | 2 profiles, 3 to 4 compartments |
| New founding societies | `data/*.json` via `Scenarios.founding(path)` | breach slice; tests found 60-person and lunar societies |
| New hazards | `Env.step` + `scheduled` data | breach (scripted), air.low (derived) |
| New behaviours | a function in `agency/decisions.gd`, added to the priority list | 6 behaviours |
| New institutions and offices | founding data; behaviours read offices by role (`warden_post`) | duty rota with door wardens |
| New offstage pools | founding `offstage` | Earth applicant pool |
| Multiple habitats | **Unresolved**: needs save format 2 (ADR-0008) | one `environment` |

## 7. Known limits (Established)

- One environment (habitat) at a time; relocation replaces it.
- Perception visits every person for every event: O(people × events) per tick.
- `quick_hash` canonicalises the whole state; tests use it every tick, the game does not need to.
- Behaviours are a fixed priority list, not utility-scored.
- The JS reference's behaviour is reproduced exactly, including its quirks (see the migration map, section 4).

## 8. Direction for 0.4.0 (Accepted, being implemented)

The presentation boundary, spatial model, 3D approach and save safety proposed for 0.4.0 are in `ASSESSMENT_0.4.0.md`, `PRESENTATION_3D.md` and ADR-0011 to 0014. The owner accepted them on 2026-12-10. Sections 1–7 above describe the system as built; they are updated as each 0.4.0 step lands.

- **Step 1 (session boundary): implemented.** `sim/world/session.gd`, `sim/world/read_models.gd`, the console moved onto the session, lint extended, `session` test suite (clock independence, copies, event feed, read models).


## 9. Long-term modding and extensibility direction (ADR-0016)

**Accepted direction (owner, 2026-12-25):** SSB should support independently authored, versioned and interoperable content and, eventually, controlled simulation extensions. The intended progression is data-first content, explicit deterministic extension contracts, then (only if justified) sandboxed advanced scripting and broader civilization/total-conversion capabilities.

This direction must preserve simulation ownership, World/Session boundaries, command validation, immutable snapshots, causal events, determinism, scientific integrity, save compatibility, security and target-hardware performance. Future external content will need stable namespaced IDs, schemas, manifests, dependency/version rules and deliberate missing-content/migration behaviour.

**Status boundary:** this is an accepted long-term architectural direction, not an implemented capability, public modding API, mod-loader specification, milestone, release commitment or authorization to change simulation code. Existing data-driven content is not by itself proof of mod support. See [ADR-0016](../adr/0016-extensible-community-authored-simulation-content.md) for scope, invariants, stages and trade-offs.
