# Architecture assessment for 0.4.0 and beyond

**Status:** Proposed (assessment, 2026-12-10). Nothing here is Accepted until the owner says so.
**Baseline:** commit `a63ec75`, 0.3.0 (Accepted). Evidence is in `docs/reports/BASELINE_RECONCILIATION_0.4.0.md`.
**Companion documents:**
- `PRESENTATION_3D.md`: 3D, integration contracts, characters, camera, Mission Control
- `docs/milestones/0.4.0_SPEC.md`: scope, acceptance, tests, plan, owner decisions
- ADR-0011 to 0014 (Proposed)

## 1. Executive summary
- **The simulation core is in good shape for 3D.** It is headless, deterministic, data-driven, and has one command pipeline and a causal history. Nothing in it depends on frames, scenes or the clock. That is the most valuable property going into 3D, and it is already tested (lint, differential, 504 checks reproduced).
- **The weak point is the seam, not the core.** Presentation holds the world dictionary, drives the tick from `_process`, and saves straight to a file. With one console that is harmless. With a cutaway, room scenes, characters, inspectors and audio it would erode silently. ADR-0011 (a session object, narrow read models and a pull-based event feed) fixes this before 3D is built on it.
- **3D should be a presentation of rooms, not a 3D world.**
  - Measured on this machine, one lit module holds 60+ fps with about 50 figures on the Mobile or Compatibility renderer.
  - Forward+ does not reach 60 even with 8.
  - Hybrid (2D cutaway plus one 3D interior at a time) is therefore both the design direction and the only affordable one (ADR-0013).
- **Civilization scale is a simulation problem before it is a rendering problem.** On a single core here:
  - Simulation cost is about linear, roughly 0.042 ms per person per tick: 4.1 ms at 100 people, 21 ms at 500.
  - At the console's 60× speed, 100 people take 25% of a core and 500 take 126%, so the simulation must move to a worker thread before large stations.
  - A 1,000-person world was killed for lack of memory twice on this 3.5 GB machine, while 500 peaked at 142 MB. That jump is unexplained and is the first scaling item to investigate.
- **Recommendation:** make 0.4.0 "the station becomes a place".
  - Build the session boundary, the spatial layout model, a 2D cutaway, three or four 3D rooms on rails with the existing named crew, inspection, event cues, safe saves and measurements.
  - Keep simulation hashes unchanged.
  - Defer social growth, births, multiple habitats and construction to later milestones with their own slices.

## 2. Current architecture (Established, measured from the repository)

```mermaid
flowchart LR
  subgraph presentation["godot/presentation (scene tree)"]
    console["console.gd<br/>holds world Dictionary<br/>_process → World.tick<br/>writes user://station.json"]
  end
  subgraph sim["godot/sim (headless, deterministic)"]
    world["world/<br/>tick order, views, hash"]
    commands --> environment & civilization
    agency --> civilization & individual
    civilization --> individual
    environment["environment/<br/>places, air, systems"]
    world --> commands & agency & civilization & environment & scenarios & contracts & history
    history --> foundation
    persistence --> foundation
  end
  console -->|preload| world
  console -->|preload| persistence
  console -. "mutable reference to world state" .-> sim
```

- **Dependency rules** are enforced in `tests/suites/test_lint.gd` (`ALLOWED` table, 249 checks):
  - Environment and Civilization never import each other.
  - `sim/` never imports presentation.
- **Not enforced:** what presentation does with the dictionary it receives.

### Dependency table (current)

| Module | May preload | Notes |
|---|---|---|
| foundation | – | time, ids, RNG streams, 32-bit maths, canonical JSON |
| history | foundation | event log, causality |
| persistence | foundation | text in, text out |
| contracts | – | snapshot freezing, spatial queries |
| individual | contracts, history | person, perception, needs, body |
| environment | history, persistence | places, air, systems |
| civilization | individual, persistence | population, institutions, rota |
| agency | civilization, individual, contracts | decisions |
| commands | environment, civilization, history | the authority boundary |
| scenarios | persistence | founding data |
| world | all of the above | composition root, views |
| presentation | world, history, persistence, scenarios, foundation (allowed); world, persistence (used) | **proposed: `world/session.gd`, `world/views.gd`, foundation constants only** |

## 3. Proposed architecture

```mermaid
flowchart LR
  subgraph sim["godot/sim (unchanged rules)"]
    worldroot["world/ composition root"]
    session["world/session.gd (new)<br/>advance · issue · save_text/load_text<br/>read models · events_since(cursor)"]
    session --> worldroot
  end
  subgraph pres["godot/presentation"]
    clock["SimClock<br/>real time → whole ticks"]
    store["SaveStore<br/>atomic files"]
    cues["EventCues<br/>event type → visual/audio/notice (data)"]
    cutaway["Cutaway 2D<br/>overview · Mission Control"]
    rooms["RoomView 3D<br/>layout + parts kit + rail camera"]
    people["CrewFigure<br/>person id → figure"]
    inspect["Inspectors<br/>person · equipment · cause chain"]
  end
  layouts[("presentation/layouts<br/>place id → anchors, scene, rail")]
  clock --> session
  store --> session
  cues --> session
  cutaway --> session
  rooms --> session
  rooms --> layouts
  people --> session
  inspect --> session
```

**Contracts** (details in `PRESENTATION_3D.md` §2):
1. **Read:** presentation reads only read models (fresh copies, sized to what is shown).
2. **Write:** presentation writes only through `session.issue(type, args)`, which goes to the existing `Commands` pipeline and validation.
3. **Time:** only `session.advance(n)` moves time. The clock's frame rate cannot change outcomes, because commands land on tick boundaries.
4. **Events:** `session.events_since(cursor)` returns committed causal events; presentation maps types to cues. Presentation never writes to the causal log.
5. **Save:** `session.save_text()` and `session.load_text()`; files belong to `SaveStore`.
6. **Determinism boundary:** nothing from physics, navigation, animation, asynchronous loading or threads enters the simulation. A simulation worker thread, if used, owns the session exclusively between ticks; presentation reads results only after a tick completes.

**New lint rules:**
- presentation may preload only `world/session.gd`, `world/views.gd` and `foundation` constants;
- no `.foundation`, `.civilization` or `.environment` access in presentation sources;
- `sim/` may not reference `RenderingServer`, `Node`, `Thread` or `ResourceLoader`.

The current lint already bans floats, wall clocks (`Time.`, `OS.`), engine randomness and scene-tree access in `sim/` (`BANNED` in `test_lint.gd`); the bans listed above would be new.

### Proposed module structure

```
godot/sim/world/session.gd                 new: the only object presentation holds
godot/sim/world/read_models.gd             new: station(), room(place), person(id), equipment(id)
godot/presentation/app/                    main scene, SimClock, SaveStore, mode switching
godot/presentation/cutaway/                2D overview, Mission Control panels
godot/presentation/rooms/                  RoomView, parts kit scenes, rail camera
godot/presentation/crew/                   CrewFigure, anchor assignment, animation mapping
godot/presentation/inspect/                person, equipment, cause-chain panels
godot/presentation/cues/                   event → cue table (data) and players (sound, highlight, notice)
godot/presentation/layouts/<profile>.json  place id → room type, cutaway rect, scene, anchors, rail
godot/presentation/console.gd              kept: debug and regression harness, moved onto the session
```

## 4. Time model

| Clock | Owner | Unit | Affects outcomes? |
|---|---|---|---|
| Simulation time | `foundation.tick` | 1 tick = 1 game minute | Yes, the only one |
| Presentation time | `SimClock` (real seconds × speed) | fractional ticks | No: converted to whole ticks for `advance` |
| Animation time | AnimationPlayer, interpolation | seconds | No: interpolates between tick states |
| Camera and UI time | camera rails, tweens | seconds | No; runs while paused |
| Save time | the tick at save | tick | Saves happen between ticks only |

- **Interpolation:** a figure's drawn position blends from its previous to its current place (or anchor) over the 5-tick door hop, using `fraction = clock.partial_tick`.
- **Pause:** the simulation stops; camera, inspection and UI keep running.
- **Commands while paused:** they are queued for the next tick (the current behaviour, made explicit).

## 5. Read models versus snapshots
- **Snapshots** (frozen copies) remain the internal contract between Environment and Civilization inside a tick. They are complete and deterministic.
- **Read models** are for presentation. They are partial, shaped for one view, and computed on request after a tick.
- Presentation must never receive internal snapshots: they expose internal structure and would become a de facto API.
- **Measured cost of whole-world copies:**
  - `quick_hash` canonicalisation of the whole state takes 23 ms at 100 people and 114 ms at 500 (after one day).
  - Full-state operations are therefore unaffordable per frame; `views.mission(w)`, which copies everyone, is the current example.
  - Read models must cost O(shown), not O(world).

## 6. Causal events and presentation events
- **One causal log** (`foundation.log`) is the truth: who, where, why, and who learned it.
- **Presentation cues** are derived: `EventCues` maps an event type to zero or more cues, in data. Examples:
  - `equipment.degraded` → lamp flicker in that room, plus a Mission Control alert;
  - `breach` → alarm sound, red lamp, camera prompt;
  - `person.moved` → nothing, because figures already interpolate.
- Cues never create events. Animation completion never reports back.
- **Audio is a cue consumer.** The ambient layer reads ship clock and wear from read models; one-shot sounds come from cues. Both follow the Design Specs rule that space is silent.
- **Cursor semantics:** `events_since(cursor)` returns events with id > cursor. A loaded game sets the cursor to the newest event, so old events don't replay as cues.

## 7. Performance (measured, this machine)
Method: `founding_station.json` scaled to N people. Crew are cloned cyclically from the 8 founders, with paired relationships. Scrubber capacity is 2 per person and stocks are generous, so nobody suffocates or starves. Runs simulate one game day (1,440 ticks) from midnight, single-threaded and headless. Probe scripts lived outside the repository.

| People | ms per tick | agency | civilization | environment | perception | commands | events/day | save size after 1 day | save | load | full-state hash | peak memory |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 8 | 0.53 | 0.19 | 0.12 | 0.21 | 0.002 | 0.003 | 40 | 14 KB | 5 ms | 2 ms | 3 ms | 110 MB* |
| 50 | 2.18 | 1.12 | 0.67 | 0.37 | 0.002 | 0.012 | 248 | 74 KB | 22 ms | 11 ms | 12 ms | 112 MB* |
| 100 | 4.13 | 2.22 | 1.33 | 0.55 | 0.003 | 0.022 | 492 | 144 KB | 42 ms | 22 ms | 23 ms | 110 MB* |
| 250 | 9.97 | 5.48 | 3.31 | 1.10 | 0.004 | 0.054 | 1,248 | 357 KB | 100 ms | 52 ms | 54 ms | 121 MB |
| 500 | 21.03 | 11.47 | 7.15 | 2.26 | 0.007 | 0.115 | 2,492 | 711 KB | 216 ms | 111 ms | 114 ms | 142 MB |
| 1,000 | not measured | | | | | | | | | | | killed (out of memory) twice |

\* Most of this is the Godot runtime itself, about 95 MB with an empty script.

**Findings:**
1. **Linear, not quadratic, in this scenario.** Cost is about 0.042 ms per person per tick. Agency (54%) and civilization (34%) dominate. The O(n²) paths found earlier (`_rescue`, per-event perception over everyone) only matter during emergencies: an earlier breach run took 13.1 ms at 250 people. **An emergency at scale is the realistic worst case and has not been measured at 500 or more.**
2. **Real-time headroom.** Ticks per second (console speeds 1×, 4×, 16×, 60×) × ms per tick = simulation CPU per real second:

   | People | 1× | 4× | 16× | 60× |
   |---|---|---|---|---|
   | 100 | 4 ms | 17 ms | 66 ms | 248 ms |
   | 500 | 21 ms | 84 ms | 336 ms | 1.26 s, impossible on one core |

   Up to about 150 people the simulation can share the main thread at all speeds, inside a 4 ms per frame budget. Beyond that, a worker thread, lower top speeds, or both are needed. Skipping a day at 500 people takes about 30 s.
3. **Memory.** Below 500 people, the simulation's own state is small (about 7 MB at 500). The 1,000-person runs were killed and also took the desktop app down; the cause is not yet identified. Candidates:
   - `observers` arrays on every event, potentially events × people;
   - canonical-JSON text built at save time;
   - something at world creation.

   It must be profiled on a machine with more memory before any 1,000-person claim.
4. **History growth.** In the measured scenario `person.moved` is 100% of day-one events (5 per person per day). Earlier 30-day runs measured about 11 per person per day. At 1,000 people that is about 330,000 events a month, saved whole. ADR-0014 proposes deterministic folding.
5. **Rendering is the binding constraint for what is visible; simulation cost is the binding constraint for how many people exist.** They are independent, as intended. ADR-0013 has the rendering measurements.

**Population targets (proposed):**

| People | Status | What it takes |
|---|---|---|
| 100 | Supported today | Simulation fits in main-thread headroom at all speeds |
| 250 | Supported with work | Worker thread for 16× and 60×; event folding for long games |
| 500 | Needs preparation | Worker thread; emergency paths made sub-quadratic; measured breach at 500 |
| 1,000 | Needs new work | Memory investigation; cheaper decisions (schedule-driven, re-decide on change rather than every tick); perception by place, not by person |

## 8. Civilization-scale readiness

| Capability | Classification | Evidence and reason |
|---|---|---|
| Persistent individual identities | **Supported** | Stable ids from the registry; arrivals use the same path; tests prove identity through save/load |
| Relationships (trust, friendship) | **Partially** | Pairwise numbers exist and change on events. There are no kinds of relationship (family, partner, rival) |
| Households | **Partially** | One household entity; membership. No formation or dissolution |
| Needs, mood, daily life | **Supported** (0.2.0 Accepted) | Seven needs, rota, activities |
| Work and maintenance | **Supported** (0.3.0 Accepted) | Equipment wear, maintenance posts, growing, recycling |
| Births, ageing, death by age | **Needs preparation** | Death exists (exposure, injury). No age or lifecycle; births need a design decision (spin gravity per Design Specs) |
| Population growth through arrivals | **Partially** | Offstage Earth pool, arrivals at resupply |
| Institutions and offices | **Partially** | Offices, holders, rules; the duty rota. No elections, succession or policies |
| Policies set by the player | **Partially** | Orders (overtime, ration) as commands. No standing policies |
| Social interaction (conversations, conflict) | **Needs new architecture** | No interaction events between people yet; needs an interaction model and how it creates memories |
| Personality | **Safe to defer** | Roles and needs carry behaviour today |
| Multiple habitats | **Needs new architecture** (designed) | ADR-0008 option A: environments keyed by habitat, `{habitat, place}`, format 2 |
| Resource exchange between habitats | **Needs new architecture** | Depends on ADR-0008; trips and cargo as events |
| Construction and expansion | **Needs preparation** | Places and doors are data. Commands to add them and layout fallbacks are needed (ADR-0012 rule 4) |
| Research and technology | **Safe to defer** | Design Specs flags tech nodes as inert |
| Mission Control knowledge limits | **Needs preparation** | Ground truth by design (ADR-0006). The seam is proposed in ADR-0011 |
| Long-game history | **Needs preparation** | ADR-0014 |
| 1,000 people | **Needs new architecture** in decisions and perception | §7 |
| Interplanetary and interstellar | **Safe to defer** | Location profiles exist as data; nothing else should be built now |

## 9. Persistence assessment
- **Format 1** is a complete canonical JSON of state: foundation, environment, civilization, and the command log. It has been tested for identical continuation after load (presentation and station suites).
- **Accommodates without a format change:**
  - optional `life` and `station` blocks;
  - new person fields with defaults;
  - presentation layouts, because they are not saved: layout is derived from the profile and place id.
- **Format change needed:**
  - multiple habitats (ADR-0008 option A, format 2);
  - folded history (ADR-0014; a format bump only if the log shape changes, otherwise a daily summary event).
- **Gaps:** no atomic write, no header with game version or content hash, no migration chain, no `.bak` recovery, no test of a truncated file. All are in ADR-0014. The atomic write and header are proposed for 0.4.0; folding is not.
- **What 0.4.0 adds to a save:** nothing, if presentation remains derived. Camera position and the selected room are UI preferences. If kept, they go in a separate `settings.cfg`, never in the world save, so saves stay presentation-independent.

## 10. Critical review (brief §14)
Severity scale: High = blocks the direction; Medium = costly later; Low = optional.

### 14.1 Excessive abstraction
- **Evidence:**
  - The 11 simulation folders are all populated and used (lint shows every edge in use).
  - Proposed new layers: session, read models, layouts, cues, parts kit.
- **Assessment:** risk Medium, likelihood Medium. The danger is building "civilization frameworks" (an institution engine, a generic resource graph, an ECS) before a slice needs them.
- **Response:**
  - Every new abstraction in 0.4.0 must have at least two real consumers in the slice. The session serves the cutaway, rooms, inspectors and console; layouts serve the cutaway and rooms.
  - No ECS, no generic graph, no plug-in system.
  - Read models stay functions until caching is measured to be needed.
- **Resolve now?** Yes, as a scope rule. **Defer safely?** Not applicable.

### 14.2 Insufficient abstraction
- **Evidence:**
  - Location is a bare place id (ADR-0008).
  - Equipment is found by kind (`Systems` with one scrubber, one power unit, one recycler).
  - There are no positions or capacity per place.
  - `views.mission` returns everything.
- **Assessment:** Medium. Multiple habitats and multiple equipment units of one kind will need keyed equipment and habitat-qualified places.
- **Response:**
  - A `PlaceRef` helper now (ADR-0012), so habitat qualification later changes one function.
  - Equipment already has ids in 0.3.0 data; keep read models keyed by equipment id, never by kind.
  - ADR-0008 waits for the slice that needs it.
- **Resolve now?** Only the helper. **Defer?** Yes, the rest.

### 14.3 Simulation and presentation coupling
- **Evidence:** `console.gd` lines 40–71 (holds the world, calls `World.tick` in `_process`), line 275 (reads `world.foundation.tick`), and its direct file write.
- **Assessment:** severity High for 3D, likelihood High (many new scenes). It does not affect simulation correctness today. The simulation never reads the scene tree, frame rate or visuals; lint and the headless tests prove it.
- **Response:** ADR-0011 session boundary and lint extensions, as step 1 of 0.4.0.
- **Resolve now?** Yes, before any 3D scene.

### 14.4 Determinism
- **Threats:**
  - physics or navigation feeding positions back;
  - animation completion used as the end of a task;
  - asynchronous scene loading reordering commands;
  - a worker thread racing presentation reads;
  - frame-rate-dependent command stamping;
  - `Time` or `OS` calls in `sim/`.
- **Boundaries:**
  - the simulation consumes only commands stamped with a tick;
  - presentation owns no state the simulation reads;
  - a worker thread owns the session during `advance`, and presentation reads between advances only;
  - lint already bans time and OS calls in `sim/`, and would also ban rendering and thread APIs.
- **Test:** the same commands at different frame rates and speed sequences (1×, 60×, paused, stepping) produce identical hashes. This is the new "clock independence" check.
- Severity High, likelihood Low if the boundaries are enforced. **Resolve now:** the boundaries and the test, in 0.4.0.

### 14.5 Scaling
- **Measured:** linear at about 0.042 ms per person per tick in daily life.
- **Measured but not explained:** out of memory at 1,000.
- **Theoretical:** quadratic emergency paths at 500 or more; history growth over months; whole-world view copies.
- Severity Medium for 0.4.0 (a 6–8 person slice), High for the civilization goal.
- **Response:**
  - Measurements become a repeatable `tools/bench.sh` with recorded baselines.
  - Investigate the 1,000-person memory before 0.5.
  - Worker thread before large stations.
- **Resolve now?** The bench only. **Defer?** The rest, safely, to 0.5 and 0.6.

### 14.6 Save architecture
- **Evidence:** format 1 is single-habitat (ADR-0008), with no header, migration or atomic write.
- **Assessment:** Medium. It does not block identities, relationships or spatial layouts, because layouts are derived. It blocks multiple habitats.
- **Response:** ADR-0014 (atomic save and header in 0.4.0; a migration chain is created with format 2).
- **Resolve now?** Atomic save and header, yes. Format 2 can be deferred safely.

### 14.7 Player experience
- **Risks:**
  - two perspectives that feel like two games;
  - 3D navigation that hides alerts;
  - large stations that can't be scanned room by room.
- **Response:**
  - One persistent HUD layer (alerts, time, speed, stocks) over every view.
  - The cutaway is always one key away and shows every room's status at a glance.
  - Selection is shared: selecting a person in any view selects them everywhere.
  - "Crew Operations" is not a separate mode but the act of following a person or a room.
  - The 0.4.0 acceptance includes a usability walk-through by the owner.
- Severity Medium, likelihood Medium. **Resolve now?** The HUD and shared-selection rules, yes.

### 14.8 Scope
- **Evidence:**
  - The brief lists more than 20 future systems.
  - The Design Specs warn "late game stays a sketch until research has an effect".
  - The game has no complete loop yet: goals, failure, progression.
- **Assessment:** High severity, High likelihood. This is the biggest risk to the project, not the architecture.
- **Response:**
  - Sequence by playable loops: 0.4.0 makes the station visible; 0.5.0 makes it playable (goals, a crisis to manage, building); then growth.
  - Every milestone must leave a better game, not just more systems.
  - Each new civilization system needs a slice showing a player decision that it creates.
- **Resolve now?** Yes, as roadmap ordering.

## 11. Counterarguments to the owner's direction
1. **"3D now" versus "a game loop now".** A credible alternative is to make 0.4.0 the core loop in 2D (goals, building, a crisis) and put 3D in 0.5.0, so the 3D effort shows a game rather than a simulation. Counter-counter: the owner explicitly wants 3D next, and 3D clarifies what the simulation does, which aids tuning. **Recommendation:** 3D in 0.4.0, but kept small, with 0.5.0 committed to the game loop.
2. **"Mission Control should not know everything."** Limited knowledge adds realism but can frustrate. **Recommendation:** telemetry (pressure, air, stocks, equipment health) is known instantly, because real stations do have it. Crew state and causes are known through reports, with delay. Not in 0.4.0; the seam is built now.
3. **A rail camera may feel restrictive.** **Recommendation:** keep it (the Visual Bible's comfort rules), and allow switching between rails within a room plus a free orbit in Mission Control's cutaway.
4. **Room-based 3D loses "one continuous place".** **Recommendation:** show neighbours through open hatches, and use transitions that fly along the corridor. A continuous view can come later without changing the simulation.
