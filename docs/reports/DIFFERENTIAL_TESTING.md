# Differential testing report: JavaScript reference vs Godot

Date: 2026-12-10 · Milestone M1 · ADR-0002 · Suite: `godot/tests/suites/test_differential.gd`

## 1. Method

1. The JS reference exports golden fixtures (`reference/js/tools/fixtures.js`): for every shared run, the canonical-JSON FNV-1a hash of the whole world state **after every tick**, full-state hashes at checkpoints, the final state hash, and a summary (people and the non-movement event history).
2. Godot runs the same scenario from `reference/scenarios/scenarios.json` and compares its hash at every tick. The first mismatch fails the run and reports the tick.
3. Beyond hashes, it compares the event history line by line and each person's status, health, location, memory count and relationships.
4. **Cross-implementation persistence:** Godot loads the save written by JavaScript at tick 520 (mid-breach, repair under way, people frozen in panic, messages in flight), continues to tick 2,000, and must match the unbroken JS run at every tick. Godot's own state at 520 must hash the same as the JS save.
5. **Final state:** the canonical JSON text of the whole Godot state at tick 2,000 equals the JS state text, byte for byte.
6. **Check verdicts:** the ten architecture checks, ported, give the same verdicts in both.

Equality of a 32-bit hash at every tick, plus exact text equality of the final state, is far stronger than comparing outcomes.

## 2. Scenarios

| Scenario | Seeds | Ticks | What it exercises |
|---|---|---|---|
| `breach` | slice-1, slice-2, slice-3, alpha, omega | 2,000 | breach at 500, panic, warden seals D1, repair, arrivals at 640, player closes and reopens D2 |
| `breach-sealed` | slice-1, slice-2 | 2,000 | player seals D1 at 502 with crew inside: exposures, deaths, rescue attempts, trust loss |
| `player-orders` | slice-1 | 1,200 | player moves people, reassigns the warden office, invalid repair, unknown door, arrivals above the limit, relocation to the current profile |
| `relocate` | slice-1 | 2,400 | the society moves to the lunar habitat at 2,001 |

## 3. Results

Local (Linux x86-64, Godot 4.7.2):

| Scenario / seed | Final hash (JS = Godot) | Deaths | Per-tick hashes |
|---|---|---|---|
| breach / slice-1 | `ad6f83ce` | 0 | 2,000 / 2,000 |
| breach / slice-2 | `45793259` | 0 | 2,000 / 2,000 |
| breach / slice-3 | `3c539084` | 1 | 2,000 / 2,000 |
| breach / alpha | `dd2a1f66` | 0 | 2,000 / 2,000 |
| breach / omega | `bbeb9d8d` | 1 | 2,000 / 2,000 |
| breach-sealed / slice-1 | `4c5dee7a` | 3 | 2,000 / 2,000 |
| breach-sealed / slice-2 | `c7b34f8a` | 3 | 2,000 / 2,000 |
| player-orders / slice-1 | `4580bbcc` | 0 | 1,200 / 1,200 |
| relocate / slice-1 | `1c609bf6` | 0 | 2,400 / 2,400 |

- JS save at tick 520 loaded by Godot: state hash equal; continued 1,480 ticks, all equal.
- Final state text at tick 2,000: identical.
- Godot save text: byte-stable across load and save.
- Architecture check verdicts: 10 of 10 the same (all pass).
- Primitive vectors (FNV-1a, canonical JSON, the first 16 values of each RNG stream, 32-bit multiply edge cases): all equal.

### Across platforms (CI, first run on 2026-12-10)

| Platform | Primitives, differential and architecture suites |
|---|---|
| Linux x86-64 (`ubuntu-latest`) | pass (full suite) |
| Linux ARM64 (`ubuntu-24.04-arm`) | pass |
| Windows x86-64 (`windows-latest`) | pass |
| macOS (`macos-latest`) | not run: cancelled twice before a runner was assigned; now a manual job (Actions > CI > Run workflow) |

The JS fixtures were generated in Chromium and regenerated in CI under Node 22: byte-identical (no drift). So the reference is itself reproducible across two JS engines' hosts and two machines.

## 4. How the port reached equivalence

The first complete run of the breach scenario matched at all 2,000 ticks. Most of the work went into ruling out the usual failure points in advance (MIGRATION_MAP section 1): 32-bit multiply, unsigned shifts, truncating division, UTF-16 hashing, sorted iteration and JSON number types. Issues found during the port were in the Godot environment, not in equivalence: a constant named `Environment` shadowing a native class, GDScript type inference, and `StringName` keys from dot-assignment.

## 5. Deliberate differences and their check

`air.low` (ADR-0007) exists only in Godot. Every reference run passes with it present, which shows it never triggers on them. Its own behaviour is covered by the extensibility suite (60-person and lunar probes), where every death traces to a recorded cause.

## 6. What this does not prove

- Behaviour outside the shared scenarios. The extensibility probes are Godot-only and have no oracle.
- Equivalence of the presentation layer (the Godot console is a functional subset of `index.html`).
- Anything after a deliberate divergence. After Q4 or Q7 (readiness report), the shared fixtures become a frozen "reference v1" regression set.
