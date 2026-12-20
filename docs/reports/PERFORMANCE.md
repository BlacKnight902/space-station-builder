# SSB 0.4.0 Performance Report

> Scope: software performance and reproducibility evidence for the recorded build and hardware only. This report does not validate physical simulation models, upgrade an EVD-001 evidence class, or establish scientific calibration. Owner acceptance remains separate.

**Status:** Measurement pending on the acceptance machine  
**Acceptance environment:** HP 15-fd0xxx, Intel N100, 4 GB RAM, Lubuntu, Godot 4.7.2, Mobile renderer, 1280×720  
**Tooling:** `tools/bench.sh`  
**Raw evidence:** attach the unmodified `manifest.json`, `simulation.json`, and `render.json` from one benchmark run.

> This document is a report template until a fresh run is completed on the acceptance machine. Existing informal FPS observations are not substituted for this run. No AC15 pass is claimed from the presence of the tooling alone.

## Acceptance targets

| Measure | Target |
|---|---:|
| Interior, 8 crew | ≥60 average FPS |
| Interior, 30 synthetic crew figures | ≥60 average FPS |
| 2D overview | ≥60 average FPS |
| First room build / transition | <300 ms |
| Cached room revisit | <300 ms |
| Process memory | <600 MB |
| Simulation populations | 8, 100, 250, 500 |
| Save/load | Successful; loaded state hash equals saved state hash |

The render run disables VSync so the measured frame rate reflects available throughput rather than the display's refresh cap. The report must retain the renderer, resolution, VSync setting and hardware metadata alongside the result.

## Environment record

| Field | Measured value |
|---|---|
| Run timestamp (UTC) | Pending |
| Git commit | Pending |
| Godot version | Pending |
| OS / kernel | Pending |
| CPU / model | Pending |
| GPU | Pending manual record |
| RAM / swap / zram | Pending manual record |
| Renderer | Pending |
| Resolution | 1280×720 target; actual value pending |
| VSync | Disabled during render test |

## Rendering results

| Scenario | Rendered figures | Average FPS | P95 frame time | Worst frame time | Process RSS |
|---|---:|---:|---:|---:|---:|
| Interior, actual crew | 8 expected | Pending | Pending | Pending | Pending |
| Interior, synthetic figures | 30 | Pending | Pending | Pending | Pending |
| Overview | N/A | Pending | Pending | Pending | Pending |

| Room transition | Measured time | Target | Result |
|---|---:|---:|---|
| First room build | Pending | <300 ms | Pending |
| Cached revisit | Pending | <300 ms | Pending |

## Simulation results

The benchmark runs a warm-up followed by a fixed measured tick count at each population size. Timings are averaged per simulation tick. The phase profile is diagnostic and external to authoritative simulation state.

| Population | Average ms/tick | Commands | Work preparation | Occupancy | Environment | Conditions | Work commit | Civilization | Agency | Perception/history |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 8 | Pending | Pending | Pending | Pending | Pending | Pending | Pending | Pending | Pending | Pending |
| 100 | Pending | Pending | Pending | Pending | Pending | Pending | Pending | Pending | Pending | Pending |
| 250 | Pending | Pending | Pending | Pending | Pending | Pending | Pending | Pending | Pending | Pending |
| 500 | Pending | Pending | Pending | Pending | Pending | Pending | Pending | Pending | Pending | Pending |

## Persistence and memory

| Population | Save time | Load time | Save size | Static memory | Process RSS | Peak process RSS | Loaded hash matches |
|---:|---:|---:|---:|---:|---:|---:|---|
| 8 | Pending | Pending | Pending | Pending | Pending | Pending | Pending |
| 100 | Pending | Pending | Pending | Pending | Pending | Pending | Pending |
| 250 | Pending | Pending | Pending | Pending | Pending | Pending | Pending |
| 500 | Pending | Pending | Pending | Pending | Pending | Pending | Pending |

## Interpretation

Complete this section only after reviewing the raw JSON:

- Does rendering meet the 60 FPS target in all three scenarios?
- Does either room transition exceed 300 ms?
- Does process memory remain below 600 MB?
- At what population does average tick cost begin to rise materially?
- Which simulation phase dominates at 100, 250 and 500 people?
- Are save/load times and file size scaling acceptably?
- Does every loaded world reproduce the saved world hash?
- Are there visible stalls, frame-time spikes or memory growth not captured by averages?

## Evidence and decision

- [ ] Raw JSON files retained unchanged.
- [ ] Hardware and software environment recorded.
- [ ] Render targets checked.
- [ ] Simulation phase results checked.
- [ ] Save/load hash equality checked at all population sizes.
- [ ] Results reviewed against the 0.4.0 specification.
- [ ] Owner acceptance recorded separately.

**AC15 status:** Pending measured results and owner review.  
**Important:** Passing the benchmark harness or CI smoke tests does not itself establish that the N100 acceptance targets pass.
