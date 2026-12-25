# ADR-0016: Extensible, community-authored simulation content

- **Status:** **Accepted** (owner, 2026-12-25)
- **Decision type:** Product/architecture direction; future implementation requires separate design, authorization and validation.
- **Scope:** Long-term extensibility of SSB's content and simulation. This ADR does not authorize or schedule implementation.

## Context

SSB already uses data-driven founding conditions and content, a headless deterministic simulation, explicit module ownership, frozen snapshots between Environment and Civilization, causal events, and versioned persistence. These are useful foundations for extensibility, but they do not constitute a public modding API or guarantee that arbitrary external content is safe or interoperable.

The long-term product opportunity is to let players and community creators author station content and, eventually, new simulation and civilization experiences that participate in the same authoritative world. Modded systems must not become disconnected minigames or bypass the scientific, deterministic and causal rules of the base simulation.

## Decision

SSB will be architected over time for **independently authored, versioned and interoperable content and simulation extensions**, while preserving the integrity of its authoritative simulation.

The design will progress in layers:

1. **Data-first content:** externally authored definitions for content such as modules, equipment, materials, crops, scenarios, institutions and other bounded entities. Prefer declarative data over executable extensions where practical.
2. **Controlled simulation extensions:** when data alone is insufficient, expose explicit, versioned interfaces with declared ownership, inputs, outputs, cadence, permissions and failure behaviour. Extensions must use the same command, snapshot, event and commit boundaries as native systems.
3. **Advanced creator capabilities:** consider sandboxed scripting and broader civilization/total-conversion capabilities only after the lower layers, compatibility model and security boundaries are proven.

This is a long-term architectural direction, not a commitment to ship a mod loader, scripting language, Workshop integration, creator marketplace or public API by a particular release.

## Invariants

Any future modding architecture must preserve:

- **Determinism:** authoritative extensions may not introduce wall-clock dependence, uncontrolled randomness, nondeterministic iteration, hidden asynchronous state mutation or platform-dependent results. Randomness, if permitted, must use explicitly allocated deterministic streams and documented consumption rules.
- **Simulation ownership:** extensions cannot bypass module ownership, World orchestration, command validation, immutable snapshot exchange, event commit or Session/read-model boundaries.
- **Causal explainability:** consequential state changes must have attributable causes and auditable events at the appropriate simulation granularity.
- **Scientific integrity:** physical and biological extensions must declare units, scales, bounds, assumptions, provenance, uncertainty and validation class as appropriate. Conservation/accounting requirements must be explicit. Gameplay abstractions must not be presented as validated physical models.
- **Persistence safety:** content IDs, extension versions, save dependencies and migration behaviour must be explicit. Missing, disabled, incompatible or updated extensions must produce a deliberate and understandable load outcome; silent substitution or destructive data loss is unacceptable.
- **Compatibility:** manifests must eventually declare stable namespaced identifiers, versions, dependencies, supported game/schema versions and conflicts. Dependency resolution and load ordering must be deterministic.
- **Security and permissions:** executable extensions, if introduced, must run behind a documented capability boundary. They must not receive unrestricted filesystem, network, process, engine or simulation-state access by default.
- **Performance:** extension costs must be measurable and bounded. The low-memory target hardware class remains a constraint; extensibility must not require heavyweight runtime infrastructure for ordinary play.
- **Base-game independence:** the complete base game must remain coherent and playable without community content.

## Candidate extension domains

Potential domains include station structures and layouts; equipment and service networks; materials and production chains; crops and biological systems; crew roles, institutions and policies; orbital environments and hazards; research and technologies; scenarios, founding conditions and civilization rules.

These are candidate domains, not a promise that every subsystem will be user-extensible. Each requires an ownership and compatibility analysis before implementation.

## Staged adoption

| Stage | Direction | Status |
|---|---|---|
| 1 | Keep native content data-driven; use stable identifiers and explicit schemas where content is already defined | **Established direction**; existing implementation must be audited before claiming mod support |
| 2 | Define manifests, dependency/version rules, validation and save compatibility for external data packs | **Deferred** |
| 3 | Define safe extension contracts for bounded simulation behaviours | **Deferred** |
| 4 | Build authoring, diagnostics, packaging and distribution workflows | **Deferred** |
| 5 | Evaluate sandboxed scripting and total-conversion capabilities | **Deferred** |

## Consequences and trade-offs

- The architecture may require stronger schema discipline and more explicit contracts than a game designed only for internally authored content.
- Stable extension interfaces constrain some internal refactoring; versioning and deprecation policies will be necessary.
- Compatibility testing, migration support, security review and documentation become ongoing product responsibilities.
- A conservative data-first system will support fewer arbitrary behaviours initially, but is easier to validate, secure and keep deterministic.
- Community creativity can expand the range of experiences beyond the developers' original plans, but quality, balance and scientific credibility remain distinguishable claims.

## Non-goals and boundaries

This ADR does not:
- authorize changes to current simulation code, tick order, module boundaries, save format or dependency rules;
- establish that the current game is moddable or that any public modding interface exists;
- authorize a new milestone, release commitment or implementation branch beyond this documentation record;
- make community mods mandatory for base-game completeness;
- permit mods to silently redefine scientific claims or bypass the project's evidence standards.

Any future implementation that changes module boundaries, tick order, determinism, save format or dependency rules requires the applicable technical design, tests and a separate ADR or ADR amendment, plus owner acceptance under the repository's governance rules.

## Acceptance

The owner accepted the long-term extensibility direction on 2026-12-25. Implementation status, technical validation, milestone acceptance and release authorization remain separate and are not implied by this decision.
