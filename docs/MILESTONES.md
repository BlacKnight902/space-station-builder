# Milestones

Each milestone has four gates: Implementation, Testing, Architectural validation and Owner acceptance. They are recorded separately and never inferred from one another.

## M0: Architectural direction (2026-12)

| Gate | Status | Evidence |
|---|---|---|
| Review | Done | Claude Doc "Space Station Builder: Architectural Direction Review" |
| Owner acceptance | **Accepted** (2026-12-10) | Owner: "I approve the recommended direction." Layered modules (C), individuals everywhere, multi-scale (D) deferred, offstage aggregates only. |

## M1: Foundation (version 0.1.0)

Scope: preserve the prototype; Godot foundation equivalent to it; headless tests; differential tests; CI; documents.

| Gate | Status | Evidence |
|---|---|---|
| Implementation | **Done** | `godot/sim`, `godot/presentation`, `reference/js/tools`, CI workflow |
| Testing | **Done, local**; CI on four platforms reported in DIFFERENTIAL_TESTING.md | `tools/test.sh`: 385 checks pass locally (Linux x86-64) |
| Architectural validation | **Evidence submitted, not yet validated by the owner** | docs/reports/*.md, ADR-0002 to ADR-0007 (Proposed) |
| Owner acceptance | **Pending** | Owner decisions Q1 to Q7 in IMPLEMENTATION_READINESS.md |

## M2: Second vertical slice (not started; needs authorization)

Candidate scope (Proposed, see IMPLEMENTATION_READINESS.md): multi-habitat state (format 2), emergency doctrine for compartments with several doors, a second society-level institution, a population in the low hundreds. Each needs its own owner authorization.
