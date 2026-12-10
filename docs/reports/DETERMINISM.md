# Determinism report

Date: 2026-12-10 · Milestone M1 · ADR-0003

## 1. The guarantee (Validated)

> Given the same Godot build on the same machine, the same seed, the same founding data and the same command log, the simulation produces the same world state at every tick. A world saved and loaded at any tick continues exactly as the unbroken run.

Evidence:

| Test | What it shows |
|---|---|
| `test_architecture.gd` replay | 2,000 ticks run twice; all 2,000 per-tick hashes equal (seeds `slice-1`, `slice-3`) |
| `test_architecture.gd` saveload | save at 520 mid-breach, load, continue: 1,480 of 1,480 hashes equal; RNG streams restored |
| `test_architecture.gd` offstage | 30 more arrivals drawn identically before and after save/load |
| `test_extensibility.gd` | the same with 60 founders (full-state hash after 1,200 ticks) |
| `test_differential.gd` | two independent implementations (V8 JavaScript and GDScript) agree at every tick, which a hidden source of nondeterminism would be unlikely to allow |

"Same state" means the FNV-1a hash of canonical JSON (sorted keys, no whitespace) of the whole world state. Tests compare it at every tick, not only at the end, so a divergence is found at the tick where it starts.

## 2. What the guarantee rests on (Established; enforced by `test_lint.gd`)

1. **Integer arithmetic only.** No float type, float literal or float maths anywhere in `sim/`. 32-bit operations are emulated exactly (`Bits.imul32`, masking), so results do not depend on the width of the host's ints.
2. **Owned randomness.** Three named mulberry32 streams live in the world state and are saved with it. No `randi`, `randf`, `RandomNumberGenerator` or `randomize`.
3. **No ambient inputs.** No `Time`, `OS`, scene tree or wall clock. One tick is one game minute, independent of frame rate.
4. **Defined ordering.** Dictionaries are walked in sorted key order where order can matter; `.values()` is banned. Command order is player first, then issuer, then sequence.
5. **Data normalisation.** Godot parses JSON numbers as floats; `JsonData.normalize` converts whole numbers to ints and rejects fractional ones, so loaded state is identical in type to live state.
6. **Strings.** Hashing uses UTF-16 code units, as JavaScript does, and ids are ASCII, so sorting is the same everywhere.

## 3. Cross-platform determinism: what it would require

**Position (Proposed):** treat cross-platform determinism for the same Godot version as a *target backed by CI evidence*, not a guarantee, until the owner decides it is a requirement (readiness Q5).

Why it is plausible: the simulation uses none of the usual sources of cross-platform divergence (floating point, SIMD, platform RNG, hash-table iteration order, threads). The computation is integer arithmetic, string building and sorting over ASCII keys, and Godot specifies these the same on every platform.

What CI measures: the `determinism` job runs the primitive, differential and architecture suites with the official Godot 4.7.2 builds (SHA-512 verified) on:

| Platform | Runner | Result |
|---|---|---|
| Linux x86-64 | `ubuntu-latest` | see DIFFERENTIAL_TESTING.md |
| Linux ARM64 | `ubuntu-24.04-arm` | see DIFFERENTIAL_TESTING.md |
| Windows x86-64 | `windows-latest` | see DIFFERENTIAL_TESTING.md |
| macOS (Apple silicon, universal build) | `macos-latest`, manual only | not yet run (no runner assigned to this private repo) |

Each compares against the same JS fixtures, so passing on a platform means bit-identical state to the reference at every tick of all 9 runs.

What would break it, and the countermeasure for each:

| Risk | Countermeasure |
|---|---|
| A float creeps into `sim/` (for example a percentage or a lerp) | lint bans; fixed-point policy in CONTRIBUTING.md |
| Parallel or threaded simulation | not used. If added later: fixed partitioning and deterministic merge order, and an ADR |
| Different Godot versions (GDScript semantics, sort stability, `String` behaviour) | pin the engine version; rerun the differential suite before any engine upgrade; record the engine version in saves (Proposed for format 2) |
| Unstable sorting with equal keys | every comparator in `sim/` breaks ties explicitly (place id, issuer, sequence) |
| Locale-dependent formatting | the sim never formats numbers for state; locale-dependent evidence strings are excluded from fixtures |
| Non-ASCII ids or keys sorted differently | ids are generated ASCII; Unicode is confined to names, which are values, not keys |
| JSON parsing differences (large ints beyond 2^53, `-0`) | values stay well within 2^31; the primitives suite parses 4294967295 and -2147483648 |
| Physics or animation feeding back into the simulation | presentation is read-only and the lint keeps the scene tree out of `sim/` |

What it would take to *guarantee* cross-platform determinism (if the owner requires it, for example for lockstep multiplayer or shared replays):
1. Keep the CI matrix required (a failing platform blocks merge).
2. Add a long-run soak (for example 100,000 ticks and larger crews) to the matrix nightly.
3. Record the engine version and a state hash in every save; refuse or warn on mismatch.
4. Decide the policy for engine upgrades (differential rerun plus fixture refresh as a gated change).

## 4. Not covered

- Behaviour across Godot versions (only 4.7.2 is tested).
- Long horizons beyond 2,400 ticks and populations beyond 60 (no evidence yet either way).
- The presentation layer (by design it is not deterministic, and it does not need to be).
