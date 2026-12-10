# Baseline reconciliation before 0.4.0

**Date:** 2026-12-10 · **Commit:** `a63ec75` (branch `main`, clean working tree) · **VERSION:** 0.3.0
**Status of this document:** Established facts plus findings. It records what the repository shows, not what anyone intends.

## Reproduced evidence
- The full suite reran locally on the commit above with `tools/test.sh` on Ubuntu 26.04, Intel N100, 3.5 GB RAM, Godot 4.7.2: **ALL PASSED, 504 checks, 0 failed** (primitives 25, lint 249, architecture 21, differential 109, extensibility 11, presentation 10, life 39, station 40; 4 min 24 s wall time, exit 0).
- CI run 48659570546 on `a63ec75`: JavaScript reference, Godot suite (linux-x86_64), and determinism on linux-arm64 and windows all succeeded; macOS skipped (manual only). Previous run 48655671447 on `44051d4` failed on Windows because the runner image no longer had `unzip`; the Godot download never ran. Fixed in `73d9e00`.
- The JavaScript reference is unchanged since `a8ea22b`: CI checks `reference/js/PRESERVED.sha256`.

## Reconciliation table

| Area | Documented state | Actual repository state | Evidence | Discrepancy |
|---|---|---|---|---|
| M1 / 0.1.0 foundation | Handover: "M1 has been accepted" | `docs/MILESTONES.md`: implementation and testing done; architectural validation "evidence submitted, not yet validated"; owner acceptance **Pending** on Q1–Q7. ADR-0001 alone is Accepted. ADR-0002 to 0007 are Proposed. | MILESTONES.md, adr/README.md | **Yes.** The repo does not record M1 as accepted. Either the owner accepts M1 (and answers or defers Q1–Q7), or the handover is corrected. |
| 0.2.0 crew life, stage 1 | Accepted | Accepted (owner, 2026-12-10); ADR-0009 D1–D4 Accepted | MILESTONES.md, CHANGELOG, ADR-0009 | None |
| 0.3.0 connected station | Accepted | Accepted (owner, 2026-12-10); ADR-0010 Accepted | MILESTONES.md, ADR-0010 | None |
| Needs | "Seven needs" | Seven: rest, food, safety, belonging, purpose, privacy, fitness. Fitness always exists but only falls below 0.5 g. | `sim/individual/needs.gd` | Wording only. Fitness is tracked everywhere, not only in low gravity. |
| Mission Control | "Should not possess perfect knowledge" (new brief) | `views.mission` is ground truth by design (ADR-0006, Proposed) | `sim/world/views.gd` | **A design change, not a defect.** It needs an owner decision. |
| Presentation boundary | "Presentation never mutates the simulation" | True in practice. The console never writes state, but it holds the world dictionary, and lint checks imports only. | `presentation/console.gd` lines 40–71, 275 | **A gap in enforcement.** See ADR-0011 (Proposed). |
| Saves | Save/load works | Works, and is tested for identical continuation. The console writes `user://station.json` directly (not atomic). The loader checks only `format == 1`. There is no schema validation or migration path. | `persistence.gd`, `console.gd` `_save` | Not documented as limits. An interrupted save can corrupt the only save file. |
| Event history | Causal log of every consequence | True. The log is append-only and unbounded, and is saved whole. `person.moved` events dominate in daily-life worlds. | Measured below | Growth was not documented. See the performance section. |
| Spatial model | Room Visual Bible: "13 rooms in the sim", the Farm prototype "built" | The current simulation has 3 places (orbital) or 4 (lunar) with kinds `home`, `work-bio`, `work-eng`, `hub`. There are no room types and no 3D code. The Farm prototype and the 13-room simulation belonged to the lost earlier codebase. | `data/profiles.json`; no `.tscn` besides the console | **Yes.** The Bible describes the lost game. The 13 room types are a design asset, not current state. |
| Art direction | Design Specs: "Art: layered 2D cutaway" (lit vector, treatment B); Full 3D "far more cost" | Room Visual Bible (later): hybrid, with 3D interiors on rails and a 2D exterior cutaway. The new brief: 3D interiors, rail camera, 2D cutaway exterior. | Both Claude Docs | **The two design docs contradict each other.** The Bible and the brief agree; the Specs table is superseded but not marked. Owner confirmation needed (decision O2). |
| Population scale | "Stage 4: 1,000 people" not built | Earlier measurement: 13 ms per tick at 250 (breach founding). A 1,000-person run was killed (exit 137) on this 3.5 GB machine. | IMPLEMENTATION_READINESS.md; session log | Remeasured with the station founding: about linear, 21 ms per tick at 500; 1,000 killed for lack of memory again (ASSESSMENT_0.4.0.md §7). |
| Open decisions | D5–D8, Q1–Q7, ADR-0008 | As listed. Q1 (ADR-0007, `air.low`) is still Proposed, although 0.3.0 builds on it (air.low now names failed equipment). | adr/README.md | ADR-0010 (Accepted) depends on ADR-0007 (Proposed). Accept ADR-0007, or record the dependency. |
| Random faults | Need a decision | None exist. Adding a named stream changes every reference hash. | `foundation.gd` STREAMS | None |

## Classification

| Class | Items |
|---|---|
| Implemented and tested | Foundation and differential equivalence; needs, rota and daily life; station systems; save/load continuity; views are copies; UI command equals direct command |
| Implemented, not adequately tested | Console save/load file handling (no interrupted-save test); presentation at more than 12 people; lunar profile with daily life and station systems beyond one relocation test |
| Tested, not architecturally validated | ADR-0002 to 0007 (Proposed), M1 |
| Proposed, not implemented | ADR-0008 option A; readiness Q2–Q4 and Q7 recommendations; stages 2–4; ADR-0011 and 0012 (this planning round) |
| Unresolved | D5–D8, Q1–Q7, ADR-0008, Mission Control knowledge model, renderer and minimum hardware |
| Accepted | ADR-0001, ADR-0009 (D1–D4), ADR-0010; milestones 0.2.0 and 0.3.0 |

## Baseline issues reported separately (not fixed, no redesign applied)
Each issue is reported, not quietly fixed, as the brief requires. Proposed responses are in the ADRs named.

1. **M1 acceptance is not recorded** (MILESTONES.md says Pending). This needs an owner decision: O1 in the 0.4.0 spec.
2. **ADR-0010 (Accepted) builds on ADR-0007 (Proposed).** The `air.low` cause is part of accepted behaviour while its own ADR is unaccepted.
3. **Non-atomic save.** `console.gd` writes `user://station.json` in place; an interruption can destroy the only save. See ADR-0014.
4. **Presentation holds the mutable world.** It is not exploited today and is not caught by lint. See ADR-0011.
5. **The event log is unbounded.** `person.moved` is about 100% of routine events; save size grows linearly with population × days. See ADR-0014.
6. **A 1,000-person world was killed for lack of memory** on this 3.5 GB machine, twice, while 500 people peaked at 142 MB. The cause is unidentified. See ASSESSMENT_0.4.0 §7.
7. **The design documents contradict each other on art direction** (Design Specs "layered 2D cutaway" vs Room Visual Bible "hybrid"). This is decision O2.
8. **The Room Visual Bible describes 13 rooms and a Farm prototype "in the sim"**; both belonged to the lost earlier codebase. The current simulation has 3–4 places per profile.
9. **A second player command in the same minute replaces the first** (found during 0.4.0 step 1). `Commands.issue` keeps only commands with `tick <= current tick`, so a command already queued for the next tick is dropped when another is issued before time advances. The console hides it by advancing one minute after every order. A paused 3D interface would expose it: two orders given while paused, and only the last survives. The JS reference has the same rule (`reference/js/sim.js` line 503), so changing it is a deliberate divergence from the reference. It needs an owner decision before the step 4 clock lands. Proposed fix: keep commands with `tick <= current tick + 1`.
