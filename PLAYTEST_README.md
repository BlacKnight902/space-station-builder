# Space Station Builder — 0.4.0 Playtest Candidate

**Build:** 0.4.0-playtest-pre1 (refreshed candidate including PR #21)  
**Status:** Non-release owner/playtest candidate. This repository is public, so the Actions artifact is accessible to repository readers; do not treat it as a private distribution.  
**Engine:** Godot 4.7.2 standard, Mobile renderer.  
**Targets:** Linux x86_64 and Windows x86_64.

## What this build contains

This is the connected lunar-habitat operations slice: an established four-room station, eight crew, daily/weekly routines, needs and relationships, equipment wear, resource stocks, alerts, Mission Control orders, 2D station overview, 3D room interiors, double-tier habitat bunks, a procedural skeletal crew rig, crew following, event causes, and save/load.

The water recycler is the first opt-in work-exchange maintenance target in this scenario. The player authorizes an eligible engineer's maintenance offer through Mission Control; the engineer moves to the maintenance post and physical work is committed through the deterministic World/Environment/Civilization pathway. Power and the CO₂ scrubber remain on the existing aggregate maintenance path in this build.

**Scope boundary:** this is a playtest of the 0.4.0 connected-station slice. It does not yet include the full build-from-an-empty-foundation construction loop, the complete scientific model integrations, the full Mission Control institutional system, or the later 0.5.0 playable loop. Those remain separate development and acceptance work.

## Launch

### Linux (Lubuntu / Ubuntu x86_64)

1. Extract the ZIP archive.
2. Open a terminal in the extracted folder.
3. Run:

   `chmod +x SpaceStationBuilder.x86_64`

   `./SpaceStationBuilder.x86_64`

The matching `SpaceStationBuilder.pck` must remain beside the executable. No Godot editor installation is required.

### Windows 11 x86_64

1. Extract the ZIP archive.
2. Keep `SpaceStationBuilder.pck` beside `SpaceStationBuilder.exe`.
3. Double-click `SpaceStationBuilder.exe`.

No Godot editor installation is required.

## Basic controls

- **Play / Pause:** start or pause simulation time. Space also toggles pause.
- **1× / 4× / 16× / 60×:** simulation speed. Keyboard keys 1–4 select the speed.
- **+1 min / +1 hour:** advance while paused.
- **Station:** return from a 3D room to the station overview. Escape also returns.
- **Click a room:** open its 3D interior.
- **Click a crew member or equipment:** inspect them and their current state.
- **Double-click a crew member / Follow / F:** follow that person between rooms.
- **Inside a room:** W/S or Up/Down dolly along the room rail; A/D or Left/Right look left/right; mouse wheel dollies; right-mouse drag adjusts the view. Escape returns to the station overview.
- **Orders (Mission Control):** open/close doors, authorize available maintenance offers, set engineer overtime and adjust meal rationing.
- **Save / Load:** save or restore the current station in the local user-data save slot.

## First playtest objectives

1. Confirm the station overview is readable and the four connected rooms are easy to understand.
2. Enter each room and inspect crew, equipment, lighting and room-specific details.
3. Inspect the double-tier bunks and crew rig. Confirm upper/lower berths are distinct, poses fit, and no visible clipping or berth overlap occurs.
4. Follow a crew member between rooms and check that movement and camera transitions remain legible.
5. Run the station at 1×, 4× and 16×; check that pausing and single-step advancement behave correctly.
6. Observe equipment wear and alerts. When the water recycler maintenance offer appears, authorize the engineer from Mission Control and observe the physical maintenance sequence.
7. Inspect the recycler before and after work. Check that its condition, task state, causal record and engineer work history agree.
8. Save, advance, reload and verify that the simulation continues consistently.
9. Watch food, water, spares and maintenance-kit stocks. Report confusing, misleading or unexplained changes.

## Performance and hardware notes

The intended primary acceptance machine is the Intel N100 Lubuntu laptop (4 GB RAM). Use a 1280×720 display/window where possible for comparison with the AC14 benchmark. The Windows 11 PC is a supplemental target. Record the machine, OS, display resolution, renderer, frame rate and any visible hitch or failure.

This build pipeline performs a Linux headless startup smoke test and verifies both exported packages. It does **not** replace a real graphical playtest on the N100 or Windows machine. The current artifact must not be described as hardware-validated until those runs are recorded.

## Optional AC14/AC15 hardware benchmark

The playtest ZIP is self-contained and does not require the Godot editor. The benchmark tooling is run from a checkout of this repository and requires the pinned Godot 4.7.2 editor plus an active desktop display for the render measurements.

On the Lubuntu N100, from the repository root:

```bash
GODOT=/path/to/Godot_v4.7.2-stable_linux.x86_64 \\
BENCH_POPULATIONS=8,50,100,250,500 \\
BENCH_RENDER=always \\
bash tools/ssb.sh benchmark
```

The tool records machine metadata, deterministic simulation timings, render FPS/frame-time samples and a Markdown report under `artifacts/bench/`. Keep the raw JSON and environment report with the results. Do not substitute old informal FPS observations for this controlled run.

## Reporting a problem

Include:
- Linux or Windows build and the commit SHA from `BUILD_MANIFEST.txt`.
- Exact steps to reproduce.
- Simulation day/time and selected room/person/equipment.
- Expected result versus observed result.
- Screenshot or short recording when the problem is visual.
- Whether the issue repeats after loading the same save.

Keep the original save before testing a suspected persistence issue.

## Integrity

Each platform folder includes `SHA256SUMS.txt`, `BUILD_MANIFEST.txt` and `OWNER_WALKTHROUGH.md`. Follow the owner walkthrough after the basic controls check. Verify the executable, PCK, README, manifest and walkthrough before running. The build artifact is a temporary GitHub Actions artifact attached to a public repository workflow; repository readers can download it, so it is not a private distribution or a signed public release.
