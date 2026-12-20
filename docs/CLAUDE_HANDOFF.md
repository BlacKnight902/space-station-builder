# Space Station Builder — Claude Development Handoff

**Last consolidated:** 2026-12-20  
**Canonical repository:** https://github.com/BlacKnight902/space-station-builder  
**Engine:** Godot 4.7.2  
**Living Notion record:** https://app.notion.com/p/438bbafc88eb81f0a6dbe395877b02d1  
**Related specifications:** [Base-game systems architecture](architecture/BASE_GAME_SYSTEMS_ARCHITECTURE.md) · [First-tranche subsystem contracts](architecture/SUBSYSTEM_CONTRACTS_BASE_GAME.md) · [Mission Control specification in Notion](https://app.notion.com/p/438bbafc88eb811a9309ea72b548249d)

This file is the repository-local context brief for Claude and other agents. It is intentionally self-contained for core decisions and working state. The Notion handoff is the richer living record; consult it when connected, but do not assume Notion access. Repository source, ADRs, milestone records and reproducible test artifacts are authoritative for actual implementation state.

## Current integration state — 20 December 2026

This section supersedes the older repository/PR status snapshots later in this file. Older entries remain historical evidence, not current state.

### Authorization and canonical source
- The owner explicitly authorized implementation commits, pull requests and merges on the currently public GitHub repository on 20 December 2026. This clears the earlier repository-visibility approval gate. It does not waive local-worktree backup, O10, AC16, hardware testing, scientific validation or milestone acceptance.
- Canonical repository: `BlacKnight902/space-station-builder`. Current `main` after the 0.4.0 candidate merge: `3ee73ccf28cdec05cc2700aa0b8be30d69cac0f6`.
- PR #15 merged into `main` at `1769c522e6d820aae8f193e88de09fc8b92b73b8`. Its deterministic work exchange and maintenance vertical slice is now part of main.
- PR #16 merged into `main` at `b27dac5f77297e8835666941c2bca62e220746b6`. It adds external-only AC14/AC15 benchmark tooling, phase profiling and the AC16 walkthrough record. PR CI run [50651434991](https://github.com/BlacKnight902/space-station-builder/actions/runs/50651434991) passed Linux x86-64, Windows and Linux ARM64; macOS was skipped as manual-only. Main push validation [50652118334](https://github.com/BlacKnight902/space-station-builder/actions/runs/50652118334) passed Linux x86-64, Windows and Linux ARM64; macOS was skipped as manual-only.
- The benchmark runner's default output path now includes the process ID and refuses to overwrite an existing output directory (commit `f54de79d39290b14f331ea8a6795499aab84b2c0`). CI syntax checks pass. No N100/Windows hardware benchmark has been run; AC14/AC15 remain unmeasured.

### Playtest candidate
- PR #19 merged into `main` at `3ee73ccf28cdec05cc2700aa0b8be30d69cac0f6` on 20 December 2026. It integrates the connected lunar-station operations slice: water-recycler work exchange, Mission Control authorization, equipment task state, double-tier bunks, procedural crew rig, Linux/Windows export presets and smoke/package checks.
- Exact PR-head candidate CI run [50653442890](https://github.com/BlacKnight902/space-station-builder/actions/runs/50653442890) passed the full Godot 4.7.2 headless suite, JavaScript reference/fixture checks, benchmark/controller syntax, Windows and Linux ARM64 determinism, Linux/Windows exports, Linux startup smoke test, package validation and artifact upload. macOS determinism remains manual-only/skipped.
- Refreshed candidate artifact `SSB-0.4.0-playtest-pre1-6ac7f0647d8629a5e81889ccfe5f253d447551f4` is artifact ID `17377316187`, 66,676,258 bytes, created 20 December 2026 and expiring 3 January 2027. It is attached to a workflow run in the public repository, so repository readers can download it; it is not a private distribution or a GitHub Release.
- Post-merge `main` validation run [50666173092](https://github.com/BlacKnight902/space-station-builder/actions/runs/50666173092) was queued at the time of this update; do not claim it has passed until completed.
- The build begins with an established four-room station and eight crew. It is not the empty-foundation construction loop or the complete base game. The candidate does not establish milestone acceptance, release status or owner walkthrough completion.

### Other active PRs
- PR #21 merged into `main` at `cb4e58c52e0fcc4d2897ab6a04907bdaaa86b2dc`. It adds double-tier habitat bunks and a procedural skeletal crew rig. Its layout test distinguishes upper/lower berths using 3D height and unique berth IDs. Updated-base CI run [50652641199](https://github.com/BlacKnight902/space-station-builder/actions/runs/50652641199) passed Linux, Windows and Linux ARM64; macOS was skipped as manual-only. Owner visual acceptance remains separate.
- PR #17's GDScript type-inference blocker was fixed. CI run [50651955349](https://github.com/BlacKnight902/space-station-builder/actions/runs/50651955349) passed Linux, Windows and Linux ARM64. Keep this scientific orbital-illumination model separate until independent reference comparison, sampling-error characterization and scientific validation are complete.
- PR #18's whole-game scientific kernels/specifications pass their software checks but remain unvalidated and unintegrated. Do not treat test success as scientific validation.
- PR #17 and #18 remain separate from the 0.4.0 candidate scope until their scientific validation gates are satisfied. PR #21 and PR #19 are merged implementation; owner visual acceptance remains pending.

### Local worktree and hardware gates
- The local `~/ssb-play` repository contains branch `claude/follow-fixes` at `c17b5c8`, with untracked baselines, backups, prototype files, bundles and a rail-camera script. The local `~/Projects/ssb-test` repository contains `claude/realism-phase2` at `b347d78`. On 20 December, complete Git bundles were verified for both repositories and the untracked `ssb-play` archive was created and inspected by the backup script. Bundle checksums: `ssb-play` `b9ae0b3b0529d18c08f138656e66365f72fc5e9a452be96910568476e46d4fc7`; `ssb-test` `a7f80316ebee4c98f157ba9cda78c34e08823d6773ddd10f890eded72ac4b0b7`; untracked archive `714b77f5d5b912192d18fa08b5d28a8f93e694efcf6c894bd3e64afce111997e`. WP-0 backup evidence is complete; branch/source reconciliation is still pending. Do not overwrite, clean, merge or port local work until the path-level diff and integration plan are reviewed.
- The N100 Lubuntu diagnostics showed 3.5 GiB RAM, about 245 MiB available, 2.2 GiB swap fully used and 1.7 GiB zram fully used. Do not launch Godot/editor benchmarks in this state; reduce memory pressure first.
- The configured Godot executable is 4.7.2, while the observed running desktop process was Godot 4.8. Use the pinned 4.7.2 binary for project work and verify the active process before testing.

### Next execution sequence
1. PR #19 is merged and its refreshed artifact is available from Actions run [50653442890](https://github.com/BlacKnight902/space-station-builder/actions/runs/50653442890). Complete the owner graphical walkthrough and O10 disposition; do not equate CI with owner acceptance.
2. WP-0 backup is complete. Finish local branch/source reconciliation from the verified bundles and archive. Then port the grid-builder/materials work and power/resource work against current `main` in separate worktrees.
3. The next gameplay proof remains: build the first habitable compartment from an unfinished foundation, including construction, services, resource accounting, labour, commissioning, occupancy and autonomous operation. Keep hardware measurements, graphical playtests, scientific validation and owner acceptance distinct from CI/software correctness.

The separate Notion record referencing a January 2027 work-package taxonomy is future-dated relative to this 20 December 2026 snapshot; do not treat it as current sequencing until reconciled with the accepted Whole-Game Systems Integration Blueprint.

## 1. How to work on this project

1. Read this file, `CLAUDE.md`, the architecture and subsystem-contract documents, relevant ADRs, and milestone specifications before substantive work.
2. Inspect the live branch, commit, working tree, source, tests and CI. This handoff is a dated summary, not proof that every reported feature remains in the current checkout.
3. Distinguish: **proposed**, **owner-approved**, **implementation-authorized**, **implemented**, **verified**, **validated**, and **owner-accepted**. These are different states.
4. Design approval alone is not implementation authorization. The owner authorized implementation of the defined SSB milestone programme on 2026-12-17 for final review. This did not establish that O10 (the 0.4.0 owner review after step 1) was completed or waived; the user later said they were ready to perform owner reviews, and no explicit O10 completion/waiver is recorded. O10 remains pending. The owner has separately authorized the specific 18 December work-exchange/maintenance and AC14–AC16 tasks, which may proceed under that direct authorization. Do not infer a general O10 waiver, technical validation, final milestone acceptance or release authorization. A passing test is not owner acceptance.
5. Before implementing a new subsystem, produce a source-reconciliation map: current implementation, reusable types/interfaces, gaps, proposed changes, exact data contracts, tick placement, events, persistence impact, compatibility risk and tests.
6. Preserve the established layered architecture, deterministic headless simulation, stable IDs, causal append-only event history, save/load continuity, frozen JavaScript reference and ADR boundaries.
7. Prefer narrow, end-to-end vertical slices with explicit acceptance criteria. Report exact files changed, commands actually run, results, benchmark conditions, failures and remaining risks. Never claim unrun tests.
8. Do not create parallel simulation engines, put simulation truth in presentation, invent units/capacities/yields, or silently change accepted decisions.
9. Keep this file synchronized after material decisions and verified implementation changes. Update the existing handoff, do not create competing versions. Preserve dates and source/evidence links.

## 2. Product vision

The player builds the conditions for a civilization to exist, develop and sustain itself. The station is the foundation, not the ultimate achievement. The player should be constructing from the first minute, rather than merely decorating or extending an already complete habitat. The civilization is the protagonist.

The base game must be complete in itself: initial construction, infrastructure, life support, resource security, crew survival, relationships, institutions, knowledge and long-term development. It should support meaningful agency, difficult but fair trade-offs, causal and explainable systems, scientific defensibility, self-created objectives and a world that can continue operating without becoming infallible or omniscient.

Future orbits, travel, multiple habitats and larger settlement networks are expansion seams, not base-game dependencies. Dyson-swarm habitats are a research/expansion possibility, not an accepted base-game requirement.

## 3. Accepted base-game pillars and priorities

The owner accepted eight pillars:
1. Station construction and architectural progression.
2. Integrated engineering and infrastructure.
3. Environmental safety and emergencies.
4. Resource economy and industrial development.
5. Crew society and civilization.
6. Mission Control and operations.
7. Scientific development and research.
8. Station identity and customization.

The six-stage developmental framework is establishment, habitation, stability, development, independence and civilization. These are non-linear developmental milestones, not mandatory technology gates.

Accepted priority order:
1. Integrated infrastructure.
2. Resource economy.
3. Construction progression.
4. Safety and reliability.
5. Crew society.
6. Mission Control.
7. Research and industrial development.
8. Customization and identity.

Success does not require complete independence from Earth. A productive, socially successful, operationally stable station that remains partly dependent on resupply is valid.

## 4. Accepted scientific and engineering baselines

Six foundational baselines have been accepted:

- **EVD-001 — Scientific Evidence and Uncertainty Register.** E1 established science; E2 demonstrated engineering; E3 plausible extrapolation; E4 unresolved research; E5 speculation. Evidence class is distinct from implementation status. Consequential claims require provenance, conditions, limitations, uncertainty, units and applicability.
- **SPI-001 — Spatial and Infrastructure Engineering.** Distinguish placement, structure, compartments, access/movement, service networks, functional equipment and exposure/protection. Grid placement is an interface, not a claim that every module is physically identical. Adjacency does not imply structural, pressure or service connection. Model load paths, capacity, compartment integrity, access and service links at decision-relevant scale.
- **CRA-001 — Conservation and Resource Accounting.** Track quantity, quality, location, capacity, accessibility, transfer, conversion, degradation, recovery and loss. Distinguish mass from energy, inventory from availability, production from recovery, and power from energy. Transfers conserve totals; conversions account for outputs and residuals; losses need causes. Do not simulate molecules.
- **RSA-001 — Reliability and Safety Engineering.** Distinguish component condition from system capability. Model degradation, restricted operation, failure, isolation, diagnosis, maintenance, testing, restoration, redundancy and common-cause failure. Organize hazard control around detection, protection, containment, response and recovery. Maintenance consumes labour, time, access, skills, tools and parts.
- **HIC-001 — Human and Institutional Capability.** Model individuals, households/social groups, teams, institutions and civilization. Preserve multidimensional needs, relationships, skills, qualifications, experience and knowledge. Knowledge is not skill; skill is not qualification. Training and mentorship consume time. Institutions derive capability from actual people, facilities, equipment, resources and procedures; do not prescribe a political model or collapse society into one cohesion score.
- **VCS-001 — Validation and Calibration Suite.** Distinguish verification, validation, calibration and owner acceptance. Test invariants, components, integration, whole-station scenarios, long-duration behaviour, scaling and gameplay. Preserve deterministic replay, independent random streams, save/load continuation, resource conservation, causal history and frozen-reference compatibility. Retain reproducible evidence and explicit pass/fail/inconclusive/blocked outcomes.

## 5. Adopted first-tranche subsystem contracts

These are accepted planning defaults, not verified code interfaces and not implementation authorization by themselves.

### Structure, places and connections
- Keep structural module, place/compartment, equipment/facility and presentation geometry separate.
- A module may contain multiple places; a place may exist without being habitable; installed equipment may be non-operational; visual completion does not mean commissioning.
- Structural, access/door and service connections are distinct.
- Preserve stable place identity, occupants and inventory through modification/removal.
- Use grid-based planning with authoritative footprints and explicit relationships. Click-and-place must not imply instant construction.

### Networks and resources
- Reuse nodes, edges, supply, demand, capacity, allocation, delivery, shortfall and isolation where appropriate, while preserving service-specific physics.
- Initial service domains: electrical, atmosphere, water, thermal, waste and data.
- Start at equipment/compartment scale, not wires, pipes or molecules.
- Allocation uses explicit criticality/reserve policies and deterministic stable-ID tie-breaking. Partial allocation only where physically appropriate.
- Distinguish stock from usable/accessible stock; account for production, consumption, transfer, conversion, recovery, loss and import/export. Transfers change location, not total quantity. Recovery consumes capacity, energy and maintenance and has yield constraints.
- Use atomic resource operations by default. Preserve established units; define canonical units before adding resource types. Never invent capacities or yields.

### Construction and commissioning
Lifecycle: **Plan → Prepare → Assemble → Connect → Test → Commission → Operate/Maintain → Modify/Decommission.** Construction requires materials, labour, tools, safe access, suitable conditions, structural support and compatible connections. Completion is not operational readiness. Commissioning checks are facility-specific. Mission Control should expose blockers and viable remedies.

### Ownership and simulation boundaries
- Environment: physical structure, compartments, networks, equipment, inventories, flows, construction and physical consequences.
- Individual: body, needs, skills, knowledge, memory and activity.
- Civilization: duties, qualifications, labour availability, teams, institutions and governance.
- Commands/Mission Control: authorization and validation.
- World: deterministic tick orchestration and frozen snapshots.
- Session: presentation-facing access, commands, saves and read models.

Civilization remains authoritative for people and available work. Environment receives immutable snapshots and labour offers, not direct access to needs, mood or social decisions. Fit new behaviour into existing World/Environment phases unless source inspection proves otherwise. Proposed event names and internal ordering are not code contracts until reconciled with source.

### Recommended first integrated vertical slice
A constructed, commissioned and occupied habitat module with structural support, compartment/place identity, access, pressure boundary/isolation, electrical supply/demand, atmosphere support, water storage/quality/delivery, simple thermal balance, crew occupancy, equipment condition and maintenance. Waste and data should be architecturally accommodated but may be deferred from this first slice.

## 6. Mission Control — approved design direction

The owner approved the detailed Mission Control subsystem design specification on 2026-12-16. Five settled requirements:

1. **Configurable interaction:** centralized command, distributed departmental workstations, and hybrid central oversight with distributed execution.
2. **Variable departmental autonomy:** autonomy depends on leadership, experience and institutional maturity, not one global unlock.
3. **Configurable automation:** automation capabilities, authority, scope and safeguards are configurable.
4. **Context-sensitive consequence previews:** detail scales with consequence, uncertainty and reversibility.
5. **Hybrid unattended operation:** individual agency, institutional agency and technical autonomy jointly determine outcomes when the player does not intervene.

Mission Control is command, delegation and oversight, not a second simulation. It issues validated commands through the same pipeline as player/agent actions. Workstation location does not grant simulation authority. Small stations must work without fully formal departments; institutional complexity should emerge as the settlement grows.

The approved Notion specification covers data structures, command variants/lifecycle, execution contracts, authority domains/inheritance, leadership/succession, institutional maturity/memory, automation profiles/rules, emergency overrides, previews, information provenance, forecasts, interface layouts, metrics, reporting, persistence, determinism, acceptance criteria and sequencing.

**Status:** Mission Control v0.1 is owner-approved design and implementation is authorized by the 2026-12-17 development mandate. The current repository contains reusable command, event, Session and read-model foundations, but does not yet implement the full department, authority-profile, automation-policy, decision-queue or preset system. Source reconciliation and milestone-specific acceptance remain required. Recommendations or deferred questions labelled as such inside the specification are not automatically accepted. Read the [full Mission Control specification](https://app.notion.com/p/438bbafc88eb811a9309ea72b548249d) if Notion access is available.

## 7. Crew vocalization — adopted design direction

One unified, simulation-aware system with three cooperating layers:
1. **Ambient vocalization:** restrained reusable speech-like murmurs and brief nonverbal vocalizations to establish an inhabited station.
2. **Contextual dialogue:** short intelligible exchanges selected from actual activities, events, knowledge and circumstances.
3. **Dynamic conversations:** longer or recurring interactions shaped by personality, relationships, shared experiences and memories.

These are layers of one system, not alternatives. Dialogue respects presence, knowledge, activity and context; conversations can begin, develop, pause, end or be interrupted. Emergencies and relevant instructions take precedence. Silence is valid. Do not fill every interval with chatter. Dialogue cannot create or modify simulation truth.

The presentation/audio layer consumes authoritative state, events and read models. Start with a small reusable ambient asset library and positional playback; add contextual dialogue when event/knowledge signals support it; add dynamic conversations progressively. Generative AI is later research, not a prerequisite or authority source. Include independent audio/accessibility controls, repetition/overlap safeguards and performance limits suitable for the Intel N100 tier.

Design direction is adopted; implementation is not thereby authorized.

## 8. Reported existing mechanics and development findings

Reconcile all of this with current source and test artifacts before treating it as present-day code truth.

- Godot 4.7.2; layered simulation/presentation; deterministic simulation; frozen JavaScript reference.
- 2D station overview and 3D room presentation; camera/follow/navigation; save/load; eight-crew baseline.
- Crew needs: Rest (physical/mental/emotional), Food (energy/protein/freshness), Safety (physical/environmental/psychological), Belonging (friendship/team/home), Purpose (duty/mastery/meaning), Privacy (solitude/space/quiet), Fitness (strength/endurance/mobility).
- Personality/traits influence recovery and free-time behaviour. Exhaustion, hunger and injury override preferences. Reported thresholds: a need component below 450 changes free-time behaviour; below 350 slows/slumps.
- Earlier Mission Control orders include doors, double shifts and rations.
- Grower workflow reported: harvest two meals, carry them to the galley and unload over 15 minutes.
- Grid construction reported for gym, science lab and solar array, with hub/branch/loop trade-offs, power limits, Mission Control goals and rewards.
- Lunar-night design: life support reserved first; player ranks crops/research/exercise; 48-hour warning/forecast. Exact schedules remain balance/evidence-dependent.
- Historical 90-day no-Earth-after-founding run reportedly exhausted food around day 77; water declined 1,500→1,230; parts unused; materials around 710. A 96-night harness reportedly matched exact power-minute and eating outcomes. These are historical regression evidence, not balance targets.

### Claude duty-allocation experiment (reported)
A 42-day test excluding resupply reportedly found:
- No assignment: net food/day about -11; research 137.
- Commander crops: about -8.3 food/day.
- Commander research: about -11 food/day; research 215.
- Engineers crops: about -9 food/day; two units degraded.
- Growers research: about -24 food/day; harvest stranded.
- Best tested mix: about -6.5 food/day.

A proposed engineer-callout behaviour has a reassigned engineer return to repair degraded equipment, then resume the new duty. Claude reported survival preserved and recommended keeping this behaviour, with a broader emergency override system later. Confirm against source/tests before treating as verified. Core lesson: food, maintenance and research compete for finite labour; do not grant free labour/output to solve shortages.

### Hardware and performance context
- Main Windows PC: Intel i7-10700, 16 GB RAM, Radeon RX 640 plus Intel UHD 630.
- Lightweight laptop: HP 15-fd series, Intel N100, 4 GB RAM, Lubuntu.
- Reported N100 results: 8 crew 102 FPS with shadows / 194 without; 50 crew 75 / 134. Earlier Vulkan benchmark without custom model reported 116/90. Later in-game reading was 48 FPS before glow disabled and window maximized.
- These are different conditions, not directly comparable headline figures. Record build, scene, crew count, renderer, resolution, shadows, glow and measurement method.
- Visual direction: functional, inhabited, engineered station; visible life-support/engineering infrastructure, grow lights and purposeful workspaces. Avoid generic NASA branding and streamlined aircraft/fuselage styling. Tactile modular low-poly look is desired; recent crew models were judged too Lego/Minecraft-like. Improve proportions/silhouettes without sacrificing performance.

## 9. Repository and milestone governance

- Canonical repository: https://github.com/BlacKnight902/space-station-builder
- Default branch: `main`; governance/documentation baseline after PR #2 merge is `c35bb12bacca06f072c36f3e2402c40f51dc7441` (verify live state).
- 0.3.0 accepted.
- 0.4.0 is the lunar-station presentation/session slice. Step 1 (Session boundary) was implemented and awaits the O10 owner review. Steps 2–9 remain held behind that checkpoint unless separately and explicitly authorized. The 18 December direct authorization covers only the named work-exchange/maintenance and AC14–AC16 tasks; it is not a blanket waiver of O10. The 0.4.0 specification excludes construction, research, multiple habitats and simulation changes from that milestone.
- ADR-0011/0012/0013 were previously confirmed Accepted despite index/spec inconsistencies; inspect live documents before modifying.
- Frozen `reference/js/` is an executable compatibility reference protected by SHA/CI. Shared-behaviour divergence requires an ADR and regression strategy.
- Claude's historical local `/home/claude/ssb` working copy was separate/older than canonical repository and lacked some ADR/CI/SaveStore material. A prior handoff bundle used `baseline-98eeceb` as a pre-priority-fix baseline. Do not assume local checkout equals GitHub main.
- Documentation PR #2 added the base-game architecture/contract documentation and was merged into `main` on 18 December at baseline `c35bb12bacca06f072c36f3e2402c40f51dc7441`. It was documentation-only; no simulation source, save format or frozen JavaScript reference was changed.

**Hard gate:** preserve the 0.4.0 O10 owner-review checkpoint after step 1; no explicit completion or waiver is recorded. The owner's 18 December direct authorization permits the specifically named work-exchange/maintenance and AC14–AC16 tasks to proceed, but it is not a blanket O10 waiver. Do not infer authorization for unrelated held work.

## 10. Open work and unresolved records

1. Complete the required 0.4.0 step-1 owner review before held implementation steps.
2. Reconcile accepted first-tranche contracts against Environment, Systems, Commands, World, Civilization, persistence, frozen JS, events and tests. Mark each requirement implemented, partial, absent, contradicted or uninspected.
3. After reconciliation and authorization, define the smallest end-to-end habitat construction/commissioning/operation slice and tests.
4. Reconcile Mission Control command, authority, department, automation, preview and reporting contracts with current code before implementation.
5. Investigate food deficit, maintenance degradation and duty-allocation trade-offs with reproducible long-run scenarios. Confirm engineer repair-callout semantics.
6. Recover the exact accepted difficulty-balancing rules from the source discussion/docs; details are not fully captured in this handoff. Do not invent values.
7. Recover exact accepted starting-location alternatives/criteria; not fully captured here.
8. Room placement: grid-based planning, explicit physical connections and staged construction/commissioning. Any UI alternative must preserve the physical lifecycle.
9. Review the user's ecological infrastructure video request: https://youtube.com/shorts/tbIbgoyMjQo?si=KE4rIEeoNVamNLn2. Extract actual mechanisms, classify evidence and map gameplay value before adoption; concepts are not yet captured here.
10. Consolidate previously discussed free development tools/assets/workflows when original recommendations are available; do not assume they are installed or approved.
11. Recover the exact subtle causal relationship the owner approved; summary does not preserve its content.
12. Crew vocalization implementation and asset sourcing remain future work.
13. Continue science/research development: domains, observed metrics, interdependencies, causal effects, technology/industrial prerequisites. Preserve E1–E5 and distinguish discovery, validated capability and industrial production.
14. Preserve future orbit/habitat expansion seams without prematurely expanding base-game scope.

## 11. Immediate recommended Claude task

The initial source reconciliation is recorded in Section 13. Continue with the authorized implementation sequence rather than repeating a read-only audit:
1. Complete the remaining 0.4.0 benchmark workflow and report (AC14/AC15), with a reproducible harness and separate headless-simulation and GPU-rendering measurements.
2. Obtain fresh automated regression/determinism CI on the implementation branch; record the exact run and commit.
3. Prepare the AC16 owner walkthrough and architectural validation against ADR-0011–0014.
4. Keep final 0.4.0 milestone acceptance and release authorization reserved to the owner.
5. After 0.4.0 is ready for final review, proceed through the authorized 0.5.0 playable-station milestone and later milestones, preserving dependencies and accepted architecture.
6. Do not claim benchmark results from the N100/Lubuntu or Windows PC unless the actual target machine ran them and raw results are preserved.

## 12. Change log and update discipline

- **2026-12-16:** accepted scientific/engineering baselines and adopted first-tranche planning contracts consolidated.
- **2026-12-16:** Mission Control detailed design approved; implementation/source reconciliation remain separate.
- **2026-12-16:** three-layer crew vocalization design adopted.
- **2026-12-16:** documentation PR #2 reported opened for architecture and subsystem contracts.
- **Prior reports:** crew needs, builder, lunar-night, long-duration economy, 96-night harness and 42-day duty-allocation findings summarized above; verify raw artifacts before claiming current test status.

For every future update, record date, source (owner decision, Notion spec, commit/PR or test artifact), status and evidence. Do not erase a previous decision when implementation differs; document supersession and its authority.

## 13. Owner approval and complete-milestone mandate — 17 December 2026

The owner explicitly approved all defined SSB milestones and instructed agents to implement all future milestones so each can be demonstrated as complete for final review. This supersedes earlier statements in this file that 0.4.0 steps 2–9 or M2 are held solely pending owner authorization. Do not reopen routine scope approval for the defined roadmap.

The authorized programme includes remaining 0.4.0 work, 0.5.0 playable station, 0.6.0 growth, 0.7.0 second habitat and later staged systems already described in the governing Notion architecture and Mission Control specification. Sequence them as integrated playable slices. Multi-habitat and other expansion work must not become a hidden prerequisite for a complete single-habitat base game. Do not add unrelated scope or silently alter accepted architecture, scientific foundations, repository settings or product identity.

### Demonstrable milestone completion

Before presenting a milestone for final owner review, provide:
- Requirement-to-code traceability, exact paths, branch and commit.
- Runnable build and reproducible demonstration steps.
- Automated unit, integration, regression, determinism and persistence tests as appropriate.
- Exact test commands, runtime/engine version, OS/hardware, seed/scenario, duration, pass/fail/inconclusive results and raw logs/artifacts.
- Architectural validation against accepted ADRs and scientific/engineering baselines.
- Integrated normal, edge, failure and recovery scenarios with causal explanations.
- Hardware-specific performance and memory evidence, separating headless simulation from GPU rendering.
- Known defects, deferred work, uncertainty, compatibility risks and explicit non-claims.
- Concise owner walkthrough and expected observations.
- Separate states for implemented, verified, validated, ready for owner review, owner-accepted and released.

### Live repository reconciliation — 17 December 2026

Read-only inspection of main established:
- HEAD: 981c5f3fa23eb614c960b48b7df63855bb413faa.
- CI run 48737091261 (2026-12-11) succeeded for Linux x86-64 full Godot suite and JS reference checks; Windows and Linux ARM64 configured determinism jobs succeeded; macOS was skipped. Historical evidence only.
- 0.4.0 Session, read models, SaveStore, lunar founding data, layouts, app shell, room/crew presentation and headless suites are present in inspected source, suggesting most steps 1–7 exist but require fresh verification.
- tools/bench.sh and docs/reports/PERFORMANCE.md are present on stacked PR #16 but are not yet on main. AC14/AC15 measurements and the AC16 owner walkthrough remain outstanding.
- VERSION and presentation/app/version.gd remain 0.3.0; CHANGELOG describes 0.4.0 as unreleased/in progress.
- docs/MILESTONES.md still contained the superseded owner-review hold and M2 authorization language at inspection.
- PR #2 (docs/base-game-systems-architecture) was open, seven commits ahead and zero behind main before the latest documentation synchronization.

### Immediate execution order

1. Reconcile main, PR #2, ADR index/files, milestone records, source and exact CI evidence.
2. Complete 0.4.0 benchmark/report requirements and obtain fresh automated CI.
3. Prepare the actual N100/GPU benchmark and AC16 owner walkthrough; do not invent local results. O10 is separate: use docs/milestones/0.4.0-o10-owner-review.md and record an explicit owner disposition.
4. Present 0.4.0 only when all acceptance criteria and architectural validation are evidenced.
5. Continue the approved 0.5.0, 0.6.0, 0.7.0 and later roadmap without reopening settled design decisions.

### Repository, governance and implementation reconciliation — 18 December 2026

- Canonical GitHub `main` is at `c35bb12bacca06f072c36f3e2402c40f51dc7441`. Documentation PR #2 was merged into main; its scope was documentation-only. It did not change simulation source, save format or the frozen JavaScript reference.
- ADR-0011, ADR-0012 and ADR-0013 are owner-accepted. ADR-0014 points 1–3 are accepted; point 4 remains proposed. ADR-0015 is owner-accepted and present on draft PR #9; it is not yet part of main.
- The owner approved the defined milestone programme and authorized implementation for final review. This does not prove that 0.4.0 O10 (owner review after step 1) was completed or waived. The user later said they were ready to perform owner reviews; no explicit O10 completion or waiver is recorded. O10 remains pending. The owner has separately authorized the specific 18 December work-exchange/maintenance and AC14–AC16 tasks, which may proceed under that direct authorization. Do not infer a general O10 waiver.
- Draft PR #9, branch `feat/work-exchange-runtime-wp1`, contains the shared work contracts, live Civilization worker/assignment snapshots, Environment's proposal-only physical executor, World validation/commit, task persistence and the opt-in recycler maintenance slice. Its current CI run is still validating the work-enabled save path; a malformed JSON save was found and a recursive state scan plus parser diagnostics have been added. No full-suite pass or merge is claimed.
- Benchmark PR #10 was closed unmerged after its profiling implementation violated deterministic simulation lint; PR #12 was closed after its base became stale. The benchmark files were rebuilt into PR #16 on branch `feat/ac14-ac15-benchmarks-stacked`, stacked on runtime PR #15 and now ready for independent review. The branch includes external-only phase profiling, simulation and rendering harnesses, report generation, the AC16 checklist and CI syntax checks. No N100/Windows GPU measurements or performance pass are claimed.
- AC14/AC15 tooling is implemented in **PR #16**, ready for review but not measured or accepted. AC16 has a prepared checklist in the same PR, but the owner walkthrough has not been performed. Architectural validation, O10 owner review, final milestone acceptance and release authorization remain separate.
- The January 17 Claude Execution Pack is the current programme-level work-package taxonomy: WP0 source reconciliation; WP1 resource contracts; WP2 construction lifecycle; WP3 equipment maintenance/reliability; WP4 crew duties/skills/institutional capacity; WP5 Mission Control; WP6 research/validated knowledge/industrial capability; WP7 integrated survival-to-development validation; WP8 presentation/usability/performance. The older Task, Activity & Research Work-System plan is a detailed subsystem implementation plan. Its former WP1/WP2/WP3 labels must not be confused with the January 17 programme's WP numbering. The current work-exchange PR is an enabling contract/runtime slice for the programme's WP3 and WP4, not proof those broader packages are complete.
- Cosmic Dawn and Reionization remains an owner-approved flagship application of the general astronomy/research lifecycle in the Whole-Game Systems Integration Blueprint. It is not a base-game dependency or the only research programme.
- The historical crew-duty and long-duration simulation results remain historical claims unless their raw artifacts and exact commits are reverified against the current source. Local Claude/Codex worktree and unpushed changes remain unverified; no claim of a clean or unused local checkout is made.

### Updated execution order

1. Complete the PR #9 save/load diagnosis, full CI, source review and deterministic continuation evidence. Keep the PR draft until evidence is complete.
2. Complete PR #16 CI and review. After PR #15 merges, rebase the benchmark branch onto main. Do not claim AC14/AC15 until the N100 and Windows GPU runs are recorded in `docs/reports/PERFORMANCE.md`.
3. Have the owner perform the AC16 walkthrough using `docs/milestones/0.4.0-owner-walkthrough.md`, and obtain an explicit O10 disposition. The current specific implementation authorization does not replace either review.
4. Continue the January 17 programme sequence using its WP0–WP8 taxonomy, while mapping the already authorized work-exchange/maintenance slice to WP3/WP4 and keeping the research and Mission Control priorities intact.
5. For each work package, record exact branch/commit, changed files, requirement traceability, tests and raw evidence, known risks, and the separate states implemented/tested/validated/owner-accepted/released.

The ChatGPT session has GitHub API access but no checked-out source tree or executable Godot runtime. It has not run Godot, performed an N100/Windows GPU benchmark or modified simulation source. PR CI is remote automated evidence, not target-hardware evidence. Claude's local environment or a machine with Godot must perform local benchmarks and demonstrations, and report only evidence actually produced. This limitation does not reduce the owner's authorization.


## Latest handoff status
- PR #15 is ready for independent review and passed all automated CI (Linux full headless, JS reference, Windows and Linux ARM64); macOS remains manual-only. The review result is still pending.
- PR #16 is ready for independent review, stacked on PR #15 and unmerged. CI run [50315991951](https://github.com/BlacKnight902/space-station-builder/actions/runs/50315991951) passed Linux full headless (1,018 checks), JavaScript reference, benchmark/controller syntax, Windows and Linux ARM64; macOS is manual-only. It contains AC14/15 tooling and separate AC16/O10 owner checklists.


## Owner-accepted scientific realism boundary — 18 December 2026

The owner accepted the scientific-realism/model-boundary amendment in Whole-Game Systems Integration Blueprint v0.2 §14 and the crosswalk in Architecture Gap Closure & Owner Review Pack. The six governing foundations are EVD-001, SPI-001, CRA-001, RSA-001, HIC-001 and VCS-001. Evidence class is independent of implementation status; software tests do not establish scientific validity.

Read-only Notion retrieval found the model-record schema (§14.6) and global initial abstraction policy (§14.8), but no dedicated SSB scientific model register or domain-specific omission entries in the canonical Knowledge & Documents index. Do not invent records, create a replacement register or duplicate the standard. A separate read-only retrieval task is assigned in the Notion Claude Handoff.

PR #15's work exchange is operational software architecture. The recycler slice uses abstract condition/effort/spare game units, not calibrated physical repair rates or failure probabilities. Worker snapshots are not a complete HIC-001 skills/qualification model; the recycler slice is not a complete RSA-001 reliability model or CRA-001 resource ledger. No E1–E5 class or scientific validation is claimed. Technical CI verifies implementation behaviour only.

PR #16 AC14/AC15 reports software performance/reproducibility on recorded hardware only; they do not validate physical simulation models or upgrade an EVD-001 class. The generated report states this explicitly.

Continue technical CI and software-correctness work. Hold scientific review/expansion of maintenance and physical resource models, and hold January WP1/WP2 physical infrastructure implementation, until existing affected-domain model and omission records are retrieved. Do not change canonical source, tick order, save format, accepted ADRs, milestone status or release state by interpreting this standard.