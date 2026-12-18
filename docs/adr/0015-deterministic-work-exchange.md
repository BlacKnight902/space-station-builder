# ADR-0015: Deterministic work exchange across Civilization and Environment

**Status:** **Accepted** (owner, 2026-12-18). Contract implementation is in progress; runtime integration, tests, architectural validation and milestone acceptance remain separate.

## Context

The current station uses location-aggregated labour for routine maintenance and growing. This is sufficient for the current slice but cannot represent individual offers, authorized assignments, task identity, interruptions, skill gates or auditable work results. Civilization owns people and their private/person-facing state; Environment owns physical equipment and execution. Neither may become a backdoor into the other's state.

## Decision

1. **Civilization is the source of worker and assignment snapshots.** It creates privacy-minimized immutable snapshots containing only operationally necessary identity, active/available status, location, relevant capability and the assignment authorized for execution. It does not expose needs, mood, memory, relationships or private activity details to Environment.
2. **Environment is the physical executor.** It receives frozen task and worker/assignment inputs, checks physical constraints (asset state, location/access, tools, materials, service availability), advances physical work, and returns typed result proposals. It never reads or mutates Individual records.
3. **World is the only exchange coordinator.** At a defined tick boundary it collects snapshots, invokes Environment execution, orders result proposals deterministically, validates task/assignment identity and revision, rejects stale/future/duplicate results, and commits accepted results exactly once.
4. **Civilization applies person-facing consequences.** Only after World accepts a result may Civilization apply effort, fatigue, skill/experience, memory, schedule and activity consequences to the responsible person.
5. **Authority remains centralized.** Offers and assignments originate from Civilization capability/availability but become commitments only through the existing validated command gateway and actor/authority checks. Natural-language conversation is never an executable command.
6. **Contracts are explicit.** Task identity/revision, worker identity, offer window, assignment authority, execution tick, typed outcome, effort, progress delta, physical result payload and causal references must be carried across the boundary. Environment results are proposals until World commits them.
7. **Determinism and compatibility.** Use integer values, stable IDs, sorted iteration, named RNG streams only where needed, append-only causal events, immutable snapshots, and save/load continuity. Keep the frozen JavaScript reference unchanged. Existing aggregate maintenance/growing remains active until each domain is migrated with no double counting. Emergency breach patching remains a separate command-driven pathway.
8. **No hidden capability.** A result cannot create skill, materials, tools, energy, equipment or research knowledge unless its validated physical/personnel inputs and costs support that outcome.

## Tick integration

The existing World composition-root and tick-order contract remain authoritative. The implementation uses a two-stage World-owned work phase to preserve the legacy Environment step:

1. After due commands, World refreshes tasks and obtains immutable Civilization worker/assignment snapshots plus immutable task snapshots.
2. The ordinary Environment step runs with its existing occupancy/labour snapshot. Migrated equipment is excluded from aggregate maintenance, preventing double counting.
3. World freezes the resulting physical conditions, invokes the snapshot-only Environment work executor, validates and deterministically commits accepted proposals, and records causal events.
4. Civilization receives the accepted results before its person-facing update.

This deliberately places physical proposal generation and commit after the ordinary Environment step, while snapshot preparation occurs before it. The split avoids changing the established one-minute Environment update order and gives the executor the post-step physical state for validation. Tests cover interruption/resumption, deterministic commits, equipment targeting, persistence and legacy aggregate maintenance. The JavaScript reference's existing tick order remains frozen; task-based work is introduced only in explicitly configured Godot station scenarios until an explicit compatibility decision is made.

## Consequences

- People, physical state and authority remain in their authoritative modules.
- Work can be interrupted, resumed, audited and tested without direct cross-domain mutation.
- Mission Control can later inspect a privacy-safe task portfolio and issue typed approvals through the existing gateway.
- The cost is a more explicit task/result lifecycle and migration work for aggregate labour consumers.

## Initial contract scope

The initial contract-only layer defined lifecycle transitions, offer/assignment/result validation and deterministic result ordering. The subsequent runtime implementation adds live worker snapshots, task creation, Environment execution, World commits and persistence through the maintenance vertical slice. These additions remain opt-in by scenario; broad migration is not authorized by this ADR alone.

## Implementation status — 18 December 2026

The runtime and maintenance implementation is present on the draft branch `feat/work-exchange-runtime-wp1` and consolidated in PR #9. It includes privacy-minimized worker snapshots, offers and player-authorized assignments, immutable physical proposals, World validation/commit, causal events, save/load continuation and a recycler-only opt-in maintenance fixture. Full CI and independent source review are required before implementation is called validated. This status does not constitute milestone acceptance or release authorization.

## Validation required

- Unit tests for invalid, stale, expired, misattributed, duplicate and future-dated offers/results.
- Snapshot immutability and isolation.
- Deterministic same-tick result ordering and replay.
- Save/load of task and assignment state before any persistent integration is enabled.
- Existing JS differential, emergency repair and aggregate maintenance/growing regressions remain unchanged.
- Architectural validation and owner milestone acceptance are recorded separately.
