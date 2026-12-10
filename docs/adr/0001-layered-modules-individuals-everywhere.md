# ADR-0001: Layered modules with individuals everywhere; multi-scale deferred

**Status:** Accepted (owner, 2026-12-10)

## Context
The Architectural Direction Review compared four directions. It recommended C (layered modules) with every simulated person as an individual, offstage populations as aggregates only, and full multi-scale simulation (D) deferred until evidence shows it is needed.

## Decision
Build the Godot simulation as layered modules around a composition root. Everyone onstage is an individual. Offstage pools are aggregates that only produce individuals when people arrive. No level-of-detail aggregation of onstage people. Records are never deleted (dormancy later, if needed, reduces detail without merging people).

## Consequences
Per-person cost grows with population. The extensibility suite runs 60 founders, and the readiness report gives scale headroom as an open question. Multi-scale can still be added behind the population module if it is ever needed.
