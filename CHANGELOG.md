# Changelog

Versions follow [Semantic Versioning](https://semver.org/). The save format has
its own integer version (`FORMAT_VERSION`); see CONTRIBUTING.md.

## Unreleased: 0.4.0 "the station becomes a place", in progress

Specification accepted by the owner (2026-12-10); implementation programme authorized by the owner (2026-12-17). See `docs/milestones/0.4.0_SPEC.md`.

### Step 1: the session boundary (ADR-0011), implementation delivered; former O10 review hold cleared
- `sim/world/session.gd`: the only object presentation holds. It advances time in whole ticks, issues commands through the existing pipeline, saves and loads, returns read models, and offers a committed-event feed (`events_since(cursor)`, `latest_cursor()`).
- `sim/world/read_models.gd`: `station()`, `room(place)`, `equipment(id)`, sized to what a view shows; places, people and equipment keyed by simulation id.
- The console holds a Session instead of the world dictionary. Behaviour unchanged.
- The former O10 step-1 owner-review hold was cleared by the 2026-12-17 owner authorization. Architectural validation, AC14/AC15 evidence, AC16 owner walkthrough and final 0.4.0 acceptance remain separate gates.
- Lint: presentation may preload only `world/session.gd` and foundation constants; no `.foundation`, `.civilization`, `.environment` or `World`/`Views`/`Persistence`/`Commands` calls in presentation; no engine objects (`Node`, `RenderingServer`, `Thread`, …) in `sim/`.
- `session` test suite: four clock patterns give identical worlds; every read model is a copy; each event is delivered once and none replay after load; read models agree with the simulation.

### Unchanged
- No simulation behaviour, hash or save format changed. The JS reference is untouched.

## 0.3.0 (2026-12-10): a connected station

**Accepted by the owner (2026-12-10)** (ADR-0010).

### Added
- Station systems (`sim/environment/systems.gd`): food, water and spares stocks; scrubber, power and water-recycler wear, degradation and failure; engineers' maintenance; greenhouse food growing; water recycling; a supply ship every 30 days.
- Work effort depends on rest and mood. Tired crew maintain and grow less.
- Engineers go where equipment needs them. The injured go to the medic, are fed there, and are discharged at 90 health. Healing is faster under a medic's care.
- A weekly rest day in the rota. Breach patches use a spare. Crowding names the arrival that caused it.
- Events: `equipment.degraded/failed/repaired/restored`, `stock.low/empty/restored`, `supply.arrived`, `meal.missed`. `air.low` now names a failing unit as its cause.
- `data/founding_station.json`; console `--station` shows stocks and equipment.
- `station` test suite (40 checks): a 90-day quarter, neglected equipment, waiting for spares, a supply cut, crowding, healing, effort, relocation and saves.

### Unchanged
- Systems install only with a `station` block. The reference scenarios and the stage 1 month are bit-identical. Save format 1.

## 0.2.0 (2026-12-10): crew life, stage 1 "an ordinary month"

**Accepted by the owner (2026-12-10).** Owner decisions D1–D4 accepted (ADR-0009).

### Added
- Needs (`sim/individual/needs.gd`): rest, food, safety, belonging, purpose, privacy and fitness, integers from 0 to 1000 with bands. Mood and station morale are derived, never stored.
- The duty rota as data (`sim/civilization/rota.gd`, an institution of kind `rota`), with a day pattern and an overtime pattern.
- Daily-life decision layers after the emergency behaviours: critical need, rota block, then free time (held for 60 minutes). People choose an activity, then walk to it. New command `activity`.
- Player orders `overtime` and `ration`, recorded as events. `need.strained`, `need.critical` and `need.recovered` events name their causes, so a tired engineer traces back to the order.
- `data/founding_ordinary_month.json`; console `--month`, with morale, needs and the new orders.
- `life` test suite (39 checks): a 30-day month, three double shifts, rationing, save/load, arrivals, a breach during daily life, views.

### Unchanged
- Daily life is off unless the founding data has a `life` block, so every reference scenario is bit-identical (differential suite unchanged). Save format 1.

### Deviations from the design doc, found by the month-long test
- **Fitness:** falls 120 a day (not 480) and exercise restores 1 a minute. At the old rate, three double shifts drove fitness critical.
- **Purpose:** falls only while awake (320 a day instead of 480). Falling around the clock, it lost about 14 a day more than a working day restores, once the walk to work is counted. The walk was never the cause; the budget was too tight.
- **Company:** counts anyone sharing a meal, company or exercise in the same place. The commons hosts all three. With the gym elsewhere, the medic, who works alone, was always out of step and belonging fell to 0.
- **Bands:** a need climbs back a band only 50 above the line, so meals under rationing do not flip it back and forth.

## 0.1.0 (2026-12-10): foundation

Implementation and tests complete. Architectural validation and owner acceptance pending.

### Added
- JavaScript prototype "Station slice v1" preserved byte-for-byte as the reference implementation, with Node and browser runners and golden fixtures.
- Godot 4.7.2 simulation in `godot/sim`, one folder per concern, bit-exact with the JS reference on every shared scenario (per-tick state hashes).
- Headless test suites: primitives, lint (dependency table and determinism bans), the ten architecture checks, differential tests, extensibility, presentation smoke test.
- Read-only Mission Control and crew views; a minimal Godot console.
- CI: JS checks and fixture drift, Godot suites, determinism matrix on four platforms.
- `air.low` / `air.restored` events (Godot only): life-support overload is now a recorded cause. Inert on all reference scenarios. Pending acceptance (ADR-0007).

### Changed (relative to the JS reference, behaviour-preserving)
- Founding conditions, hazards and institutions are data (`godot/data`), not code.
- Warden behaviour reads any door-warden office a person holds, not a hard-coded `warden-D1`.
- Agency is called by World after Civilization's step, not from inside it.

Save format: 1 (unchanged, shared with the JS reference).
