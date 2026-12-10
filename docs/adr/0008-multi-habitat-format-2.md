# ADR-0008: Multiple habitats need save format 2

**Status:** Unresolved (not implemented)

## Context
The state holds one `environment`. A person's `location` is a bare place id, unique only within that environment. Relocation replaces the environment wholesale. The brief says not to assume one habitat.

## Options
A. `environments: {habitatId: env}` and `location: {habitat, place}`; Env.step per habitat; conditions keyed by habitat. Format 2, with a loader that upgrades format 1 (wrap the single environment as `main`).
B. Globally unique place ids (`H1/C1`) with a habitat registry; `location` stays a string. Smaller change; mixes naming with structure.
C. Defer until a slice needs two habitats.

## Recommendation (Proposed)
A, when the second vertical slice needs it, with an upgrader and a differential guarantee that format-1 scenarios still hash identically after upgrade (compared on the inner environment). Needs owner authorization (readiness Q2).
