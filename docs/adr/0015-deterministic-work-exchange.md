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

The existing World composition-root and tick-order contract remain authoritative. The first implementation must define a single work-exchange phase between Civilization's worker/assignment snapshot and Environment's physical step, with accepted results returned to Civilization before its person-facing update. Any change to the exact placement must be reflected in this ADR and covered by deterministic regression tests. The JavaScript reference's existing tick order remains frozen; task-based work is introduced only in Godot-specific station scenarios until an explicit compatibility decision is made.

## Consequences

- People, physical state and authority remain in their authoritative modules.
- Work can be interrupted, resumed, audited and tested without direct cross-domain mutation.
- Mission Control can later inspect a privacy-safe task portfolio and issue typed approvals through the existing gateway.
- The cost is a more explicit task/result lifecycle and migration work for aggregate labour consumers.

## Initial contract scope

The first shared contract layer defines lifecycle transitions, offer/assignment/result validation and deterministic result ordering. It does not yet implement task creation, worker qualification, task queues, Environment execution or persistence. Those arrive through the maintenance vertical slice and must be tested before broad migration.

## Validation required

- Unit tests for invalid, stale, expired, misattributed, duplicate and future-dated offers/results.
- Snapshot immutability and isolation.
- Deterministic same-tick result ordering and replay.
- Save/load of task and assignment state before any persistent integration is enabled.
- Existing JS differential, emergency repair and aggregate maintenance/growing regressions remain unchanged.
- Architectural validation and owner milestone acceptance are recorded separately.
