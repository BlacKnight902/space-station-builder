# ADR-0005: One folder per concern; dependency table enforced by lint; World runs agency

**Status:** **Accepted** (owner, 2026-12-10, with M1; decision O1) · Validated by `test_lint.gd`

## Decision
`godot/sim` has one folder per concern in the M1 brief (ARCHITECTURE.md section 2). The allowed `preload` edges are a table in `test_lint.gd`, and ARCHITECTURE.md draws the same graph. Environment and Civilization never import each other; they meet in `world/` (tick) and `commands/` (validation). `contracts/` holds what the peers share: freezing and spatial queries over the conditions snapshot.

## Change from the reference
In JS, `Civ.step` made the decisions. In Godot, the World calls agency after Civilization's step. The order of operations is identical; the change removes a cycle (agency reads institutions, so civilization calling agency would be circular).

## Consequences
New modules need a row in the table. A wrong import fails CI with a named rule.
