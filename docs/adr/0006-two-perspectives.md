# ADR-0006: Mission Control and crew views as separate read-only APIs

**Status:** **Accepted** (owner, 2026-12-10, with M1; decision O1) · Validated (presentation suite: views are copies; a UI action equals a direct command)

## Decision
`world/views.gd` gives presentation two perspectives. `mission(w)` is ground truth: conditions, everyone, offices. `record` and `because` give the history and its causes. `crew_member(w, id)` is what that person learned, when, and how surely, plus their relationships. Presentation never reads Environment or Civilization modules directly and changes the world only through `World.issue`.

## Consequences
Any future crew-perspective UI (diaries, rumours, a first-person mode) builds on `crew_member` and inherits the knowledge model's guarantees. Mission Control can show the gap between truth and belief.
