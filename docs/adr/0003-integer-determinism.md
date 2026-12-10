# ADR-0003: Integer-only deterministic simulation; guarantee scope

**Status:** **Accepted** (owner, 2026-12-10, with M1; decision O1) · Validated for same build and same machine; cross-platform evidence in DETERMINISM.md

## Decision
- All simulation state and arithmetic are integers. Fractions are fixed-point: gravity in thousandths of g, pressure in 0.1% units, air in 0.01% units, health in points.
- Randomness only from named mulberry32 streams stored in state (`civ.panic`, `civ.perception`, `offstage.earth`), seeded by FNV-1a of `seed:name`. Adding a stream never perturbs the others.
- Ordering only from sorted keys or explicit sort keys.
- Lint bans floats, float maths, engine randomness, wall clock, OS, the scene tree, and `.values()` in `sim/`.

## Guarantee
**Guaranteed (Validated):** the same Godot build on the same machine, given the same seed, founding data and command log, produces the same state at every tick, and a saved and loaded world continues identically.
**Target (evidence-based, not guaranteed):** the same across operating systems and CPU architectures for the same Godot version. See DETERMINISM.md for what it rests on and what would break it.
