# ADR-0002: Keep the JS prototype as an executable reference; bit-exact differential tests

**Status:** **Accepted** (owner, 2026-12-10, with M1; decision O1) · Validated by `test_differential.gd` and CI `js-reference`

## Context
The prototype embodies decisions that were tested interactively. The original Godot work was lost, so the prototype is the only executable statement of intended behaviour.

## Decision
- Preserve `index.html`, `sim.js` and `test.html` byte-for-byte (hashes checked in CI).
- Export golden fixtures from it (per-tick state hashes, a mid-breach save, final state, primitive vectors, check verdicts).
- Require the Godot simulation to match bit for bit on every shared scenario: the canonical-JSON FNV-1a hash of the whole world state at every tick.
- CI regenerates the fixtures with Node and fails on drift.

## Alternatives
Comparing outcomes only (deaths, final positions) was rejected: it hides divergence until it is large and gives no tick at which to start debugging. Bit-exact hashes give the first divergent tick.

## Consequences
Shared scenarios freeze reference behaviour, including its quirks (MIGRATION_MAP section 4). Deliberate divergence needs an ADR and either proof that it is inert on shared scenarios, or retiring the affected scenarios into "reference v1" regression status. Retiring the reference as oracle is an owner decision (readiness Q7).
