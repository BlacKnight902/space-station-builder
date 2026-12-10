# JavaScript reference implementation

The browser prototype "Station slice v1", preserved exactly as published
(https://claude.ai/artifact/X2bbNbJRirPQvKBG72J21g, version `1796929251-692d`).
`index.html`, `sim.js` and `test.html` are byte-identical to that version;
`PRESERVED.sha256` records their hashes and CI checks them on every push.
**Do not edit these three files.** Behaviour changes belong in the Godot
implementation; see CONTRIBUTING.md.

## What it contains

`sim.js` is the whole simulation (UMD: `require('./sim.js')` in Node,
`window.SSB` in a browser): Foundation, Environment, Civilization, World, and
`Checks`, the ten architecture checks. `index.html` is the operator console;
`test.html` runs the checks and dumps events and people.

## Run it

| What | Command |
|---|---|
| Console in a browser | `python3 tools/devserver.py` then open http://127.0.0.1:8765/reference/js/index.html |
| Checks in a browser | http://127.0.0.1:8765/reference/js/test.html |
| Checks headless | `node reference/js/tools/run_checks.cjs [seed ...]` (exit 1 on failure) |
| Regenerate fixtures | `node reference/js/tools/export_fixtures.cjs` |
| Check fixtures for drift | `node reference/js/tools/export_fixtures.cjs --check` |
| Regenerate without Node | serve with `tools/devserver.py`, open `/reference/js/tools/export.html` |

Node 18 or later. No dependencies.

## The ten checks (seed `slice-1`, all pass)

| Check | What it does |
|---|---|
| Deterministic replay | 2,000 ticks twice from the same seed and commands; every tick hash equal |
| Save/load continuity | save at 520 mid-breach, load, run to 2,000; equal to an unbroken run |
| Save format versioning | a future-format save is refused with a clear message |
| Single owner | Environment and Civilization never reference each other; snapshots are frozen |
| Command validation | seven invalid commands rejected with the right reason, recorded, no state change |
| Causal trace | every exposure and death walks back to a root cause |
| Knowledge integrity | every memory cites an event that lists that person as an observer |
| Identity stability | ids, names, relationships, memories unchanged by save/load and relocation |
| Environment transition | the society moves to the lunar habitat profile intact |
| Offstage consistency | 60 arrivals match the pool's mix; identical draws after save/load |

## Scenarios and fixtures

`reference/scenarios/scenarios.json` holds the scenario scripts both
implementations run. `reference/fixtures/` holds the JS outputs the Godot tests
compare against: per-tick state hashes for 9 runs (`traces.json`), a save at
tick 520, the canonical final state, primitive vectors and check verdicts.
