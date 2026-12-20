# Space Station Builder

A civilization simulation whose first home is a space station. The civilization is the protagonist: individuals with identity, memory and relationships, the households and institutions they form, and the environment they survive in. The player works from **Mission Control**; the **crew experience** what reaches them, late and uncertain.

This repository holds two implementations of the same simulation:

| | Path | Role |
|---|---|---|
| **Godot 4.7.2** | [godot/](godot/) | The game. Simulation (godot/sim) runs and is tested with no rendering or UI. |
| **JavaScript reference** | [reference/js/](reference/js/) | The original browser prototype ("Station slice v1"), preserved unchanged. It is the behavioural oracle for differential tests. |

**Current milestone status:** 0.1.0–0.3.0 are owner-accepted. The owner authorized implementation of the defined SSB milestone programme on 17 December 2026 for final review. O10 (the 0.4.0 owner review after step 1) remains pending; no explicit completion or waiver is recorded. The owner separately authorized work-exchange/maintenance and AC14–AC16 implementation. Current main includes governance correction PR #11 and build-controller PR #13. PR #15 is ready for independent review but remains unmerged; PR #16 is also ready for independent review, stacked on PR #15. It contains AC14/AC15 benchmark tooling and the AC16/O10 owner checklists. CI, N100/Windows measurements, architectural validation, O10 review, AC16 execution and final owner acceptance remain separate gates. Do not treat authorization, draft code or historical CI as milestone acceptance. See [docs/MILESTONES.md](docs/MILESTONES.md) for gate-by-gate status and evidence.

## Run it

```bash
# The Godot console (Mission Control cutaway, causal log, crew knowledge)
~/Applications/godot/Godot_v4.7.2-stable_linux.x86_64 --path godot
# Start at a given minute, e.g. just after the breach
~/Applications/godot/Godot_v4.7.2-stable_linux.x86_64 --path godot -- --tick=560
# Crew life, stage 1: needs, the duty rota and daily life, with overtime and rationing buttons
~/Applications/godot/Godot_v4.7.2-stable_linux.x86_64 --path godot -- --month
# The connected station: supplies, equipment wear and maintenance, resupply ships
~/Applications/godot/Godot_v4.7.2-stable_linux.x86_64 --path godot -- --station
```

Or open godot/project.godot in the Godot 4.7.2 editor and press F5.

## Test it

```bash
tools/test.sh                       # all Godot suites, headless (~2 minutes)
tools/test.sh --suite=differential  # just the JS-vs-Godot comparison
node reference/js/tools/run_checks.cjs slice-1   # the JS reference's 10 checks
python3 tools/devserver.py          # then open http://127.0.0.1:8765/reference/js/index.html
```

GODOT=/path/to/godot tools/test.sh selects another Godot binary. CI runs the configured suites and determinism checks on Linux x86-64, Linux ARM64 and Windows; macOS is manual.

## Build controller

Use the unified local command entry point with `bash tools/ssb.sh doctor`, `bash tools/ssb.sh test`, or `bash tools/ssb.sh full`. Once the benchmark tooling PR merges, `bash tools/ssb.sh benchmark` will run the reproducible AC14/AC15 suite. See [the build-controller guide](docs/BUILD_TOOLKIT.md) for the full command list and export/benchmark boundaries.

## Documentation

- [Architecture specification and module dependency diagram](docs/architecture/ARCHITECTURE.md)
- [Base-game systems architecture](docs/architecture/BASE_GAME_SYSTEMS_ARCHITECTURE.md)
- [First-tranche subsystem contracts](docs/architecture/SUBSYSTEM_CONTRACTS_BASE_GAME.md)
- [Claude development handoff](docs/CLAUDE_HANDOFF.md)
- [JavaScript-to-GDScript migration map](docs/architecture/MIGRATION_MAP.md)
- [Architecture decision records](docs/adr/)
- Reports: [source preservation](docs/reports/SOURCE_PRESERVATION.md), [differential testing](docs/reports/DIFFERENTIAL_TESTING.md), [determinism](docs/reports/DETERMINISM.md), [implementation readiness](docs/reports/IMPLEMENTATION_READINESS.md)
- [Milestones and evidence gates](docs/MILESTONES.md), [contributing and governance](CONTRIBUTING.md), [changelog](CHANGELOG.md)

## Layout

```
godot/
  sim/          simulation, one folder per concern (no rendering, no scene tree)
  data/         profiles, founding conditions, names (data, not code)
  presentation/ console and app scenes; read models only, via sim/world/session.gd
  tests/        headless suites and runner
reference/
  js/           preserved prototype + Node runners
  scenarios/    scenario scripts shared by both implementations
  fixtures/     golden outputs exported from the JS reference
docs/           architecture, ADRs, reports, milestones
tools/          test runner, dev server, CI helpers
```
