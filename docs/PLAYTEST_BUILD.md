# First Playtest Build — Engineering Record

**Candidate:** SSB 0.4.0 playtest-pre1  
**Status:** Merged 0.4.0 playtest candidate; not a public release, milestone acceptance, or owner walkthrough acceptance.  
**Engine:** Godot 4.7.2 standard.  
**Primary target:** Linux x86_64 (Lubuntu / Intel N100).  
**Supplemental target:** Windows x86_64.

## Purpose

Produce a reproducible, downloadable executable for the existing 0.4.0 connected lunar-station slice. The build is intended to let the owner inspect the actual exported application rather than relying on editor runs or screenshots.

This does not claim the later full playable loop is complete. The current 0.4.0 scenario begins with an established four-room station; empty-foundation construction and the full build-from-first-minute loop remain later work.

## Source and scope

The build branch is stacked on the runtime and benchmark work:
- PR #15: deterministic work exchange and maintenance vertical slice.
- PR #16: AC14/AC15 benchmark tooling and AC16 walkthrough checklist.
- PR #21: double-tier habitat bunks and procedural skeletal crew rig, merged into `main` at `cb4e58c52e0fcc4d2897ab6a04907bdaaa86b2dc`.
- This branch: actual lunar-scenario maintenance integration, Mission Control offer presentation, export presets, packaging and smoke tests.

The science-model PRs remain separate and unintegrated. Their isolated kernels are not included as authoritative gameplay systems by this build.

## Implemented build additions

- Export presets for Linux/X11 x86_64 and Windows Desktop x86_64.
- Checksum-verified Godot 4.7.2 desktop release-template installer.
- CI export pipeline that imports the project, runs the full Godot regression suite, exports both platforms, validates the Linux startup and checks the Windows PE executable/PCK.
- Platform ZIP packages with a build manifest, README, owner walkthrough checklist and SHA-256 checksums.
- Double-tier habitat bunks and the procedural skeletal crew rig are included in this refreshed candidate; visual fit and animation still require owner playtest.
- The actual lunar founding scenario now enables work exchange for the water recycler only, with maintenance kits stocked. Power and CO₂ scrubber retain their existing aggregate maintenance path.
- Mission Control presents eligible work offers as authorization orders. The equipment inspector displays task state, target condition and blockers.
- A focused integration suite verifies the actual lunar scenario: engineer routing to the recycler post, offer visibility, player authorization and physical work history.

## Reproducible local export

Use the pinned Godot editor and matching release templates:

```bash
GODOT="$(bash tools/ci/get_godot.sh linux-x86_64 /tmp/ssb-godot)"
GODOT_VERSION=4.7.2 bash tools/ci/install_playtest_templates.sh
"$GODOT" --headless --path godot --import
"$GODOT" --headless --path godot -s tests/run_tests.gd
mkdir -p build/linux build/windows
"$GODOT" --headless --path godot --export-release "Linux/X11" "$PWD/build/linux/SpaceStationBuilder.x86_64"
"$GODOT" --headless --path godot --export-release "Windows Desktop" "$PWD/build/windows/SpaceStationBuilder.exe"
```

The canonical CI workflow is `.github/workflows/ci.yml`; the export job is gated to the first-playtest-candidate pull request. It downloads and verifies official Godot artifacts, then caches only the required platform release templates. It validates the SHA-256 manifests and ZIP archives, and includes the owner walkthrough in both packages. It does not publish a GitHub Release.

## Build acceptance gates

| Gate | Required evidence | Status |
|---|---|---|
| Project import | Pinned Godot 4.7.2 import succeeds | Pass — exact PR-head CI run 50653442890 |
| Full regression | All registered Godot suites pass | Pass — exact PR-head CI run 50653442890 |
| Linux export | Executable and PCK exist and are non-empty | Pass — exact PR-head CI run 50653442890 |
| Windows export | PE executable and PCK exist and are non-empty | Pass — exact PR-head CI run 50653442890 |
| Linux startup | Exported executable exits cleanly after headless startup smoke | Pass — exact PR-head CI run 50653442890 |
| Package integrity | ZIPs and SHA-256 manifests created | Pass — exact PR-head CI run 50653442890 |
| N100 graphical run | Real Lubuntu N100 run with resolution/FPS/visual observations | Owner playtest required |
| Windows graphical run | Real Windows 11 run | Owner playtest required |
| AC14/AC15 measurements | Raw reports from N100 and Windows; no fabricated measurements | Separate hardware benchmark gate |
| AC16 walkthrough | Owner walkthrough and explicit outcome recorded | Owner acceptance required |
| O10 milestone review | Pending / accepted / conditional / changes / deferred / waived recorded by owner | Owner decision required |

A green CI build proves import, tests, export and the defined smoke check only. It does not prove graphical quality, performance on the N100, scientific validity, or milestone acceptance.

## Release boundary

The artifact is a temporary GitHub Actions artifact attached to a workflow run in this public repository. Repository readers can download it, so it is not a private distribution even though it is not a public release. Its configured retention period is 14 days. No public release, version tag, milestone acceptance, ADR acceptance or scientific-validation claim is created by this record. The candidate CI run succeeded and uploaded artifact `SSB-0.4.0-playtest-pre1-6ac7f0647d8629a5e81889ccfe5f253d447551f4` (artifact ID `17377316187`, 66,676,258 bytes, expires 3 January 2027). It is downloadable from [Actions run 50653442890](https://github.com/BlacKnight902/space-station-builder/actions/runs/50653442890). This completes the automated build/package gate; graphical owner playtest, AC14/AC15 hardware measurements, AC16 and O10 remain open.
