# Space Station Builder

Civilization simulation set on a space station. Public repository, owner-governed (see CONTRIBUTING.md).
Engine: Godot 4.7.2 (GDScript, "mobile" renderer). Version in `VERSION` (0.3.0 accepted; 0.4.0 in progress).

## Layout
- `godot/sim/` simulation, one folder per concern. No rendering, no scene tree, no engine objects.
- `godot/data/` profiles, founding conditions, names (data, not code).
- `godot/presentation/` console and app scenes; read models only, via `sim/world/session.gd`.
- `godot/tests/` headless suites; `tools/ci/` holds the suite files, `tools/test.sh` runs them.
- `reference/js/` preserved JS prototype (byte-checked by `PRESERVED.sha256`; never edit).
- `docs/` architecture, ADRs, reports, milestones.

## Run
Binary: `~/Applications/godot/Godot_v4.7.2-stable_linux.x86_64` (override with `GODOT=`).
- Editor/game: open `godot/project.godot`, F5 (main scene `presentation/app/main.tscn`).
- CLI: `$GODOT --path godot -- --month` (or `--station`, `--tick=560`).

## Test
- `tools/test.sh` all suites headless (~2 min); `tools/test.sh --suite=differential` for one.
- `node reference/js/tools/run_checks.cjs slice-1` for the JS reference.
- CI: `.github/workflows/ci.yml` (JS checks, Godot suite, cross-platform determinism).

## Rules that bite
- Integer-only determinism (ADR-0003): no floats in sim state, one seeded RNG.
- Module boundaries are enforced by `test_lint.gd`; architectural changes need an ADR.
- Save format: bump `FORMAT_VERSION` in `sim/foundation/foundation.gd` for incompatible changes.
- Only the owner accepts ADRs or milestones. Finishing code or tests is not acceptance.
- `main` must stay green. Update `CHANGELOG.md` with behaviour changes.
- Low-RAM machine: run one Godot process at a time; prefer a single suite over the full run.


## Claude context and project handoff

Before substantive work, read [docs/CLAUDE_HANDOFF.md](docs/CLAUDE_HANDOFF.md). It is the repository-local, self-contained summary of owner-approved direction, scientific baselines, subsystem contracts, Mission Control, crew vocalization, reported implementation/test state, hardware constraints, open questions and authorization gates.

Also read the linked architecture/contract documents, relevant ADRs and milestone specifications. The handoff is dated context, not a substitute for source inspection. Verify current code, branch, tests, CI and milestone status before making claims.

The richer living record is maintained in Notion: https://app.notion.com/p/438bbafc88eb81f0a6dbe395877b02d1. Notion access is optional and must never be assumed. All essential project context needed for repository work is copied into `docs/CLAUDE_HANDOFF.md`.

When a material owner decision or verified implementation/test result changes, update `docs/CLAUDE_HANDOFF.md` in the same documentation change where practical. Preserve dated evidence and status distinctions. Do not infer implementation authorization from design approval alone. The owner's explicit 17 December 2026 SSB development mandate authorizes implementation of the defined milestone programme for final review. It does not establish that the 0.4.0 O10 owner review after step 1 was completed or waived; O10 remains pending. The owner separately authorized the specific 18 December work-exchange/maintenance and AC14–AC16 tasks, which may proceed without implying a general O10 waiver. Architectural validation, final milestone acceptance and release authorization remain separate owner gates.
