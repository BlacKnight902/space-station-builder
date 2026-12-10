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
| Architectural validation | **Accepted with the milestone** (2026-12-10) | docs/reports/*.md, ADR-0002 to ADR-0007 (Accepted) |
| Owner acceptance | **Accepted** (2026-12-10, decision O1) | Owner, 2026-12-10: "I accept and acknowledge your changes, and agree we can proceed as recommended." Q1 answered by accepting ADR-0007; Q2–Q7 remain open |

## Crew life, stage 1: an ordinary month (version 0.2.0)

Authorized by the owner on 2026-12-10 ("Yes, start stage 1") after accepting D1–D4 (ADR-0009). Scope: needs, the duty rota, daily activities (sleep, meals, work, company, exercise, time alone), derived mood and morale, overtime and rationing orders, cause chains for strained needs. Design: Claude Doc "Space Station Builder: Crew Life and Needs Design".

| Gate | Status | Evidence |
|---|---|---|
| Implementation | **Done** | `sim/individual/needs.gd`, `sim/civilization/rota.gd`, daily-life layers in `sim/agency/decisions.gd`, `data/founding_ordinary_month.json`, console `--month` |
| Testing | **Done, local** | `life` suite, 39 checks; full suite 451 checks pass (Linux x86-64); the 109 differential checks are unchanged |
| Architectural validation | **Validated by the owner through acceptance** | ADR-0009; deviations from the design listed in CHANGELOG 0.2.0 |
| Owner acceptance | **Accepted** (2026-12-10) | Owner: "I tried and accept stage 1." |

## A connected station (version 0.3.0)

Requested by the owner on 2026-12-10 before the move to 3D: everything connected logically, a station that runs realistically.

| Gate | Status | Evidence |
|---|---|---|
| Implementation | **Done** | `sim/environment/systems.gd`, `data/founding_station.json`, console `--station`; ADR-0010 |
| Testing | **Done, local** | `station` suite, 40 checks; full suite 504 checks pass (Linux x86-64); the differential checks are unchanged |
| Architectural validation | **Accepted with the milestone** | ADR-0010 (Accepted) |
| Owner acceptance | **Accepted** (2026-12-10) | Owner: "I accept 0.3.0." |

Stages 2 to 4 (people who differ, every crisis, a thousand people) each need their own authorization.

## The station becomes a place (version 0.4.0): authorized, in progress

Commissioned by the owner on 2026-12-10 as an assessment and proposal only ("This assignment does not yet authorize implementation of 0.4.0"). Specification: `docs/milestones/0.4.0_SPEC.md`. Assessment: `docs/architecture/ASSESSMENT_0.4.0.md`. Design: `docs/architecture/PRESENTATION_3D.md`. ADR-0011 to 0014 (Proposed). Reconciliation: `docs/reports/BASELINE_RECONCILIATION_0.4.0.md`.

| Gate | Status | Evidence |
|---|---|---|
| Specification | **Accepted** (2026-12-10) | 0.4.0_SPEC.md; owner decisions O1–O11 taken as recommended. Owner, 2026-12-10: "I accept and acknowledge your changes, and agree we can proceed as recommended." |
| Implementation | **Authorized** (O10): all steps in sequence, with a stop for owner review after step 1 | Step 1 (session boundary): **done, awaiting owner review**. Steps 2–9 wait for that review |
| Testing | **Step 1, local:** AC2–AC7 covered by the `session`, `presentation` and `lint` suites | Acceptance criteria AC1–AC16 defined |
| Architectural validation | – | – |
| Owner acceptance | – | – |

## M2: Second vertical slice (not started; needs authorization)

Candidate scope (Proposed, see IMPLEMENTATION_READINESS.md): multi-habitat state (format 2), emergency doctrine for compartments with several doors, a second society-level institution, a population in the low hundreds. Each needs its own owner authorization.
