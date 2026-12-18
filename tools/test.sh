#!/usr/bin/env bash
# Runs the Godot headless test suite.
#   GODOT=/path/to/godot tools/test.sh [--suite=name,name] [--fast]
# Defaults to ~/Applications/godot/Godot_v4.7.2-stable_linux.x86_64.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-$HOME/Applications/godot/Godot_v4.7.2-stable_linux.x86_64}"

timeout_bin() {
  if command -v timeout >/dev/null 2>&1 && timeout --version 2>&1 | grep -qi "GNU coreutils"; then
    printf "%s" "timeout"
    return 0
  fi
  if command -v gtimeout >/dev/null 2>&1 && gtimeout --version 2>&1 | grep -qi "GNU coreutils"; then
    printf "%s" "gtimeout"
    return 0
  fi
  return 1
}

run_timeout() {
  local seconds="$1"; shift
  local timer
  if timer="$(timeout_bin)"; then
    "$timer" "$seconds" "$@"
  else
    echo "WARNING: timeout utility unavailable; running without a watchdog." >&2
    "$@"
  fi
}
# A GDScript compile error leaves Godot running, so every call has a time limit.
run_timeout 300 "$GODOT" --headless --path "$ROOT/godot" --import >/dev/null 2>&1 || true
run_timeout 120 "$GODOT" --headless --path "$ROOT/godot" -s tests/compile_all.gd
run_timeout 1200 "$GODOT" --headless --path "$ROOT/godot" -s tests/run_tests.gd -- "$@"
