#!/usr/bin/env bash
# Runs the Godot headless test suite.
#   GODOT=/path/to/godot tools/test.sh [--suite=name,name] [--fast]
# Defaults to ~/Applications/godot/Godot_v4.7.2-stable_linux.x86_64.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-$HOME/Applications/godot/Godot_v4.7.2-stable_linux.x86_64}"
# A GDScript compile error leaves Godot running, so every call has a time limit.
timeout 300 "$GODOT" --headless --path "$ROOT/godot" --import >/dev/null 2>&1 || true
timeout 120 "$GODOT" --headless --path "$ROOT/godot" -s tests/compile_all.gd
timeout 1200 "$GODOT" --headless --path "$ROOT/godot" -s tests/run_tests.gd -- "$@"
