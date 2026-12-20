# Milestones

Milestone gates are recorded separately: specification, implementation, testing, architectural validation, owner acceptance and release authorization. No gate is inferred from another.

## Governance update — 17 December 2026

The owner explicitly approved all defined SSB milestones and instructed agents to implement future milestones so each can be demonstrated as complete for final review. This is programme-level implementation authorization and removes the need to seek routine scope approval again for the already defined roadmap.

This authorization does **not** establish that 0.4.0 O10 (the owner review checkpoint after step 1) was completed or waived. The user later said they were ready to perform owner reviews; no explicit completion or waiver of O10 is recorded. O10 therefore remains pending. The owner has separately authorized the specific 18 December implementation scope in the current request: Civilization worker snapshots, Environment physical execution, World result commits, task persistence, the maintenance vertical slice and AC14–AC16 tooling. Those named tasks may proceed under that direct authorization. This is not a general O10 waiver, architectural validation, final milestone acceptance or release authorization.

Exact requirements must remain consistent with the accepted base-game direction and milestone specifications. Expansion work must be sequenced so it does not become a hidden prerequisite for a complete base game.

## M0: Architectural direction (2026-12)

| Gate | Status | Evidence |
|---|---|---|
| Review | Done | Claude Doc "Space Station Builder: Architectural Direction Review" |
| Owner acceptance | **Accepted** (2026-12-10) | Owner approved the recommended layered architecture and individual-centred simulation direction. |

## M1: Foundation (version 0.1.0)

Scope: preserve the prototype; Godot foundation equivalent to it; headless tests; differential tests; CI; documents.

| Gate | Status | Evidence |
|---|---|---|
| Implementation | **Done** | godot/sim, godot/presentation, reference/js/tools, CI workflow |
| Testing | **Done** | Historical local and CI evidence in docs/reports; exact current baseline must be re-run when changing simulation code |
| Architectural validation | **Accepted** | docs/reports and ADR-0002 to ADR-0007 |
| Owner acceptance | **Accepted** (2026-12-10) | Recorded owner decision O1 |

## Crew life, stage 1: an ordinary month (version 0.2.0)

Scope: needs, duty rota, daily activities, derived mood/morale, overtime, rationing and causal need events.

| Gate | Status | Evidence |
|---|---|---|
| Implementation | **Done** | sim/individual/needs.gd, sim/civilization/rota.gd, sim/agency/decisions.gd, data/founding_ordinary_month.json |
| Testing | **Done** | Historical life suite and full-suite results recorded in CHANGELOG and milestone history |
| Architectural validation | **Accepted with milestone** | ADR-0009 |
| Owner acceptance | **Accepted** (2026-12-10) | Owner tried and accepted stage 1 |

## A connected station (version 0.3.0)

Scope: connected station systems, stocks, equipment wear/failure, maintenance, greenhouse production, recycling and resupply.

| Gate | Status | Evidence |
|---|---|---|
| Implementation | **Done** | sim/environment/systems.gd, data/founding_station.json |
| Testing | **Done** | Historical station suite and full-suite results recorded in CHANGELOG and milestone history |
| Architectural validation | **Accepted** | ADR-0010 |
| Owner acceptance | **Accepted** (2026-12-10) | Owner accepted 0.3.0 |

## 0.4.0: The station becomes a place

Specification: docs/milestones/0.4.0_SPEC.md. Scope: Session boundary, read models, robust save files, lunar founding/layouts, 2D overview, 3D rooms, crew figures, inspectors, cues/audio, tests, benchmarks and owner walkthrough.

| Gate / work | Status | Evidence / remaining work |
|---|---|---|
| Specification | **Accepted** (2026-12-10) | 0.4.0_SPEC.md; owner decisions O1–O11 |
| Implementation authorization | **Approved** (2026-12-10; expanded 2026-12-17) | Owner authorized implementation of the defined milestone programme for final review; this does not complete or waive O10 |
| O10 owner review after step 1 | **Pending** | No explicit completion or waiver is recorded. Use `docs/milestones/0.4.0-o10-owner-review.md`; direct task authorization is not a waiver. |
| Steps 1–7 source presence | **Observed on main; regression-tested** | Session/read models; SaveStore; lunar founding and layouts; app shell/overview; room kit/interiors; crew figures/follow; inspectors/cues/audio and corresponding headless suites are present at 981c5f3. Source tree is unchanged on PR #2. |
| AC1–AC13 regression/integration | **CI passed on 2026-12-17** | Run 50104256814 for PR #2 head `e97de10944b1bc14840d0a5d3e878c60f58f0727`: Linux x86-64 full Godot headless suite, JavaScript reference checks, Windows and Linux ARM64 determinism jobs passed; macOS was skipped (manual-only). PR #2 is documentation-only, so the simulation source matches main commit `981c5f3`. Fresh CI is required after subsequent source changes. |
| AC14–AC15 benchmarks | **Tooling in PR #16, ready for review; measurements pending** | `tools/bench.sh`, `tools/bench_report.py`, simulation/render harnesses and CI syntax checks are present in PR #16, stacked on runtime PR #15. All automated checks passed on head `a819b0f`; macOS remains manual-only. No N100/Windows GPU measurements or performance pass is claimed. Rebase PR #16 onto main after PR #15 merges. |
| AC16 owner walkthrough | **Checklist prepared in PR #16; owner execution pending** | `docs/milestones/0.4.0-owner-walkthrough.md` contains the eight-step walkthrough. The owner must perform and record it after the implementation is available. |
| Architectural validation | **Pending** | Review actual implementation against accepted ADR-0011 to ADR-0013 and applicable ADR-0014 requirements; record any deviations and evidence. |
| Owner milestone acceptance | **Pending final review** | Broad milestone authorization is recorded; technical completion and the owner's final review remain distinct. |
| Release/version | **Not released** | VERSION and presentation/app/version.gd remain 0.3.0; CHANGELOG identifies 0.4.0 as unreleased/in progress. Do not bump until all gates are satisfied. |

### 0.4.0 immediate completion tasks

1. Documentation PR #2 was merged at `c35bb12`; governance correction PR #11 was merged at `0250de6`, preserving O10 as pending. Build-controller PR #13 is merged at current main `de5a061`. ADR-0011–0014 are accepted; ADR-0015 is owner-accepted and is on PR #15, not yet on main. PR #15 is ready for independent review and passed Linux x86-64 full headless, JavaScript reference, Windows and Linux ARM64 automated CI; macOS remains manual-only. Benchmark tooling and AC16/O10 checklists are in stacked PR #16, ready for review. CI run [50315991951](https://github.com/BlacKnight902/space-station-builder/actions/runs/50315991951) passed all automated jobs; macOS remains manual-only. Consult live CI before claiming tests pass.
2. Re-run the complete Godot suite and JavaScript reference checks on the verified base.
3. Implement a trustworthy benchmark workflow for simulation scaling, save/load and rendering. Per-phase timing must not introduce wall-clock calls or nondeterminism into simulation state; document the instrumentation design and test it.
4. Produce docs/reports/PERFORMANCE.md with raw measurements, CPU/GPU, RAM, OS, Godot version, renderer, resolution, crew count, simulation speed, warm-up, sample count and method.
5. Run rendering benchmarks on the actual N100/Lubuntu target and Windows PC. CI headless results do not substitute for GPU measurements.
6. Prepare and perform the owner walkthrough against AC16.
7. Submit a milestone report with exact commits, files, commands, raw evidence, known defects and architectural review.

## 0.5.0: Playable station

Roadmap scope from 0.4.0_SPEC.md: meaningful goals and failure conditions; a spatial crisis the player must manage; simple construction from a fixed catalogue; orbital/weightless variant. The result must be a coherent playable loop, not a collection of isolated features.

Status: **Owner-authorized roadmap work; not yet implemented or accepted.** Define detailed acceptance criteria and dependencies before coding, then demonstrate the full loop from construction through crisis and recovery.

## 0.6.0: Growth

Roadmap scope from 0.4.0_SPEC.md: arrivals/departures loop, richer relationship kinds, household formation, Mission Control knowledge limits, long-horizon history handling, population scaling and a justified worker-thread decision.

Status: **Owner-authorized roadmap work; not yet implemented or accepted.** Sequence around measured population limits and the stable 0.5.0 playable loop. History folding and worker-thread execution require evidence and compatibility tests, not assumptions.

## 0.7.0: Second habitat

Roadmap scope from 0.4.0_SPEC.md: multi-habitat state (ADR-0008 format 2), travel/cargo and a two-station overview.

Status: **Owner-authorized roadmap work; not yet implemented or accepted.** Requires versioned format migration, deterministic transfer/travel, conservation of resources, habitat-qualified identities and integrated failure/recovery scenarios. It must not compromise the independently complete single-habitat base game.

## Later staged systems

The approved project direction identifies births/ageing, institutions and policy, research/validated knowledge and industrial capability as later staged work.

Status: **Included in the continuing development mandate; detailed slices and acceptance criteria must be prepared against the governing architecture before implementation.** Each must produce a playable, causally explainable outcome and use real people, time, skills, facilities, equipment and resources.

## Final-review evidence contract

Every milestone must provide:
- Requirement-to-code traceability, exact repository paths, branch and commit.
- Runnable build and reproducible demonstration steps.
- Automated unit, integration, regression, determinism and persistence results as appropriate.
- Raw logs/artifacts, commands, environment, engine version, seed, duration and pass/fail/inconclusive outcomes.
- Architectural validation against accepted ADRs and scientific/engineering baselines.
- Integrated normal, edge, failure and recovery scenarios with causal explanations.
- Hardware-specific performance/memory results; separate headless simulation and GPU rendering.
- Known defects, deferred scope, uncertainty and compatibility risks.
- A concise owner walkthrough.
- Separate status labels for implemented, verified, validated, ready for owner review, owner-accepted and released.

The owner will perform final review after the milestone evidence package is complete. Passing CI is necessary evidence, not proof of gameplay quality or owner acceptance.


## Scientific integrity status — 18 December 2026

The owner-accepted scientific-realism amendment in Whole-Game Systems Integration Blueprint v0.2 §14 governs future specifications, implementation and validation. The six foundations are EVD-001, SPI-001, CRA-001, RSA-001, HIC-001 and VCS-001.

The accepted model-record schema and global abstraction policy are present, but read-only Notion retrieval found no dedicated SSB scientific model register or domain-specific omission entries in the canonical Knowledge & Documents index. Do not invent records or create a parallel register. A separate read-only retrieval task is in the Notion Claude Handoff.

PR #15 is an operational work-system implementation with an abstract recycler maintenance demonstration. Its integer condition, effort and spare mechanics are gameplay abstractions, not calibrated physical models; no E1–E5 class or scientific validation is claimed. PR #16 AC14/AC15 is software performance/reproducibility evidence only. Neither PR changes the scientific validity status of the simulation.

Scientific review or expansion of maintenance/resource models, and January WP1/WP2 physical infrastructure implementation, remain blocked until the existing affected-domain model and omission entries are retrieved and reconciled. This scientific gate does not alter the separate 0.4.0 O10, AC14, AC15, AC16, architectural validation or final owner-acceptance gates.