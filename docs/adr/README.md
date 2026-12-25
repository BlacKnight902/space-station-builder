# Architecture decision records

| ADR | Title | Status |
|---|---|---|
| [0001](0001-layered-modules-individuals-everywhere.md) | Layered modules with individuals everywhere; multi-scale deferred | **Accepted** (owner, 2026-12-10) |
| [0002](0002-js-reference-and-differential-equivalence.md) | Keep the JS prototype as an executable reference; bit-exact differential tests | **Accepted** (owner, 2026-12-10) · Validated |
| [0003](0003-integer-determinism.md) | Integer-only deterministic simulation; guarantee scope | **Accepted** (owner, 2026-12-10) · Validated (same build, same machine) |
| [0004](0004-dictionary-state-shared-save-format.md) | Plain-Dictionary state and a save format shared with JS | **Accepted** (owner, 2026-12-10) · Validated |
| [0005](0005-module-boundaries-enforced.md) | One folder per concern; dependency table enforced by lint; World runs agency | **Accepted** (owner, 2026-12-10) · Validated |
| [0006](0006-two-perspectives.md) | Mission Control and crew views as separate read-only APIs | **Accepted** (owner, 2026-12-10) · Validated |
| [0007](0007-life-support-hazard-event.md) | `air.low`: life-support overload as a recorded cause | **Accepted** (owner, 2026-12-10) · Validated (inert on reference) |
| [0008](0008-multi-habitat-format-2.md) | Multiple habitats need save format 2 | Unresolved |
| [0009](0009-crew-needs-model.md) | Crew needs model (D1–D4) | **Accepted** (owner, 2026-12-10); stage 1 accepted |
| [0010](0010-station-systems.md) | Station systems connect work, supplies, equipment and people | **Accepted** (owner, 2026-12-10) |
| [0011](0011-session-boundary-and-read-models.md) | One session boundary between the simulation and everything that shows it | **Accepted** (owner, 2026-12-10) |
| [0012](0012-spatial-model-places-layouts-geometry.md) | Spatial model: places (simulation), layouts and geometry (presentation) | **Accepted** (owner, 2026-12-10) |
| [0013](0013-3d-approach-and-renderer.md) | Hybrid 3D presentation, room by room, on the Mobile renderer | **Accepted** (owner, 2026-12-10; Mobile renderer, O3) |
| [0014](0014-persistence-safety-and-history-retention.md) | Safe saves, schema versions and history retention | Points 1–3 **Accepted** (owner, 2026-12-10); point 4 Proposed |
| [0015](0015-deterministic-work-exchange.md) | Deterministic work exchange across Civilization and Environment | **Accepted** (owner, 2026-12-18); contract implementation in progress |
| [0016](0016-extensible-community-authored-simulation-content.md) | Extensible, community-authored simulation content | **Accepted** (owner, 2026-12-25); implementation deferred |

Statuses use the vocabulary in CONTRIBUTING.md. Only the owner sets *Accepted*.
