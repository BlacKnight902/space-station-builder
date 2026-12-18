# SSB build controller

The new tools/ssb.sh script is the single entry point for routine local development. It wraps the repository's existing tools/test.sh instead of replacing the test runner.

## First use

Make the script executable once:

    chmod +x tools/ssb.sh

Run the environment check:

    GODOT="$HOME/Applications/godot/Godot_v4.7.2-stable_linux.x86_64" tools/ssb.sh doctor

If Godot is already on PATH, the GODOT assignment is optional. The controller expects Godot 4.7.2 by default.

## Commands

- doctor: check required tools, project files and Godot version.
- status: show branch, commit and working-tree state.
- run: launch the game; forwards remaining arguments to Godot.
- import: run a headless editor import/parse check.
- test: run the existing tools/test.sh and forward its arguments.
- validate: check diffs, the frozen JavaScript checksum, project import and all tests.
- build: export with an existing Godot export preset.
- benchmark: delegate to tools/bench.sh once AC14/AC15 tooling exists.
- full: run doctor, status and validation. Hardware benchmarks are deliberately excluded.

Examples:

    tools/ssb.sh test --suite=differential
    tools/ssb.sh test --fast
    tools/ssb.sh run -- --month
    tools/ssb.sh full

For an export, first configure a preset in godot/export_presets.cfg. Then set SSB_EXPORT_PRESET to its exact name and SSB_EXPORT_PATH to a repository-relative destination. The controller fails clearly if no export preset exists. It does not invent an export configuration.

## Benchmark boundary

The benchmark command is deliberately not part of full. AC14 rendering measurements must run on the target N100 machine at 1280x720 with the Mobile renderer. AC15 simulation scaling measurements are recorded separately from GPU rendering. Neither can be replaced by a headless CI run or a different computer. Until tools/bench.sh exists, the command reports that it is unavailable and does not claim a measurement.

## Output and evidence

Logs are written outside the repository by default, under the following location:

    \${XDG_STATE_HOME:-$HOME/.local/state}/ssb/logs/

Set SSB_STATE_DIR to relocate them. Running doctor or validate is not architectural validation or owner acceptance. A successful build is not milestone acceptance.
