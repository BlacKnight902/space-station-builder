# SSB build controller

The tools/ssb.sh script is the single entry point for routine local development. It wraps the repository's existing tools/test.sh instead of replacing the test runner.

## First use

Make the script executable once:

    chmod +x tools/ssb.sh

Run the environment check:

    GODOT="$HOME/Applications/godot/Godot_v4.7.2-stable_linux.x86_64" tools/ssb.sh doctor

If Godot is already on PATH, the GODOT assignment is optional. The controller expects Godot 4.7.2 by default. Python 3.10 or newer is required for benchmark report generation.

On Windows Git Bash, set GODOT to the Windows executable path, for example:

    GODOT="/c/Users/you/Applications/Godot/Godot_v4.7.2-stable_win64.exe" tools/ssb.sh doctor

The controller and benchmark runner recognize Windows Git Bash. If GNU timeout or gtimeout is installed it bounds long-running commands; otherwise the scripts warn and continue without a watchdog. The same fallback applies on macOS systems without GNU coreutils.

## Commands

- doctor: check required tools, project files and Godot version.
- status: show branch, commit and working-tree state.
- run: launch the game; forwards remaining arguments to Godot.
- import: run a headless editor import/parse check.
- test: run the existing tools/test.sh and forward its arguments.
- validate: check diffs, the frozen JavaScript checksum, project import and all tests.
- build: export with an existing Godot export preset.
- benchmark: delegate to tools/bench.sh. Available after the AC14/AC15 benchmark PR merges.
- full: run doctor, status and validation. Hardware benchmarks are deliberately excluded.

Examples:

    tools/ssb.sh test --suite=differential
    tools/ssb.sh test --fast
    tools/ssb.sh run -- --month
    tools/ssb.sh full

For an export, first configure a preset in godot/export_presets.cfg. Then set SSB_EXPORT_PRESET to its exact name and SSB_EXPORT_PATH to a repository-relative destination. The controller fails clearly if no export preset exists. It does not invent an export configuration.

## Benchmark boundary

The benchmark command is deliberately not part of full. AC14 rendering measurements must run on the target N100 machine at 1280x720 with the Mobile renderer. AC15 simulation scaling measurements are recorded separately from GPU rendering. Neither can be replaced by a headless CI run or a different computer.

The benchmark runner creates a unique directory under artifacts/bench/ for each run. It preserves manifest metadata, environment capture, raw simulation/render JSON and a per-run PERFORMANCE.md report. It does not overwrite the canonical docs/reports/PERFORMANCE.md by default. Run each target machine with the default output and preserve both run directories. The BENCH_REPORT override writes one selected run to the target path and overwrites an existing report; do not use the same canonical path for both machines or the second run will replace the first. Consolidate the N100 and Windows run evidence only after both raw run directories have been collected. To intentionally write one selected run to the canonical report, set:

    BENCH_REPORT=docs/reports/PERFORMANCE.md tools/ssb.sh benchmark

Use BENCH_RENDER=auto (default), always or never to control the rendering portion. Windows Git Bash is treated as a desktop environment; Linux uses X11/Wayland detection. The N100/Lubuntu machine remains the primary acceptance target; Windows results are supplemental.

## Output and evidence

Logs are written outside the repository by default, under the following location:

    ${XDG_STATE_HOME:-$HOME/.local/state}/ssb/logs/

Set SSB_STATE_DIR to relocate them. Running doctor or validate is not architectural validation or owner acceptance. A successful build is not milestone acceptance.