# Space Station Builder

A civilization simulation whose first home is a space station. The civilization is the protagonist: individuals with identity, memory and relationships, the households and institutions they form, and the environment they survive in. The player works from **Mission Control**; the **crew experience** what reaches them, late and uncertain.

This repository holds two implementations of the same simulation:

| | Path | Role |
|---|---|---|
| **Godot 4.7.2** | [godot/](godot/) | The game. Simulation (godot/sim) runs and is tested with no rendering or UI. |
| **JavaScript reference** | [reference/js/](reference/js/) | The original browser prototype ("Station slice v1"), preserved unchanged. It is the behavioural oracle for differential tests. |

**Current milestone status:** 0.1.0–0.3.0 are owner-accepted. 0.4.0 ("the station becomes a place") is authorized for completion; the owner cleared the former step-1 review stop and approved progression through all defined future milestones on 17 December 2026. The inspected main source at 981c5f3 contains most 0.4.0 steps 1–7 and their headless suites, but the benchmark deliverables (AC14/AC15), architectural validation and owner walkthrough (AC16) remain outstanding. Historical CI for 981c5f3 passed the Linux x86-64 full suite and configured Windows/Linux ARM64 determinism jobs; macOS was skipped. See [docs/MILESTONES.md](docs/MILESTONES.md) for gate-by-gate status and evidence. Do not treat authorization or historical CI as milestone acceptance.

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

## Performance benchmarks (AC14 / AC15)

Run the reproducible benchmark suite from a graphical Linux session on the acceptance machine:

```bash
./tools/bench.sh
```

The runner records simulation tick and phase timings at populations 8, 100, 250 and 500; save/load duration, save size, state-hash continuity and memory; then, when an X11 or Wayland display is available, measures the 1280×720 Mobile-renderer interior (8 actual crew), 30 synthetic crew figures, overview, room transitions and process memory.

Results are written to a timestamped directory under `artifacts/bench/` (ignored by Git). Preserve `manifest.json`, `simulation.json` and `render.json` as the raw AC15 evidence. The report template is `docs/reports/0.4.0-performance-report.md`.

Useful overrides:

- `GODOT=/path/to/godot ./tools/bench.sh`
- `BENCH_RENDER=always ./tools/bench.sh` requires a graphical display.
- `BENCH_RENDER=never ./tools/bench.sh` runs simulation-only.
- `BENCH_POPULATIONS=8,100,250,500 BENCH_TICKS=300 BENCH_WARMUP=30 ./tools/bench.sh`

A headless run skips rendering in `auto` mode; it cannot establish the N100 GPU acceptance targets. Benchmark tooling and CI success do not constitute AC15 acceptance until the raw results are reviewed against the targets and the owner records a decision.
