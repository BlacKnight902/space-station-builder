# Changelog

Versions follow [Semantic Versioning](https://semver.org/). The save format has
its own integer version (`FORMAT_VERSION`); see CONTRIBUTING.md.

## 0.2.0 (2026-12-10): crew life, stage 1 "an ordinary month"

Implementation and tests complete. Architectural validation and owner acceptance pending. Owner decisions D1–D4 accepted (ADR-0009).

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
- **Purpose:** falls only while awake. Otherwise the walk to work drained it about 14 a day.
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
