#!/usr/bin/env bash
# SSB development controller. Run from any directory: tools/ssb.sh <command>.
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT="$ROOT/godot"
TOOLS="$ROOT/tools"
STATE="${SSB_STATE_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/ssb}"
EXPECTED="${SSB_GODOT_VERSION:-4.7.2}"
GODOT="${GODOT:-}"
mkdir -p "$STATE/logs"
RUN_ID="$(date -u +%Y%m%dT%H%M%SZ)"
LOG="$STATE/logs/$RUN_ID.log"
CMD="${1:-help}"

log() { printf '[%s] %s\n' "$(date -u +%H:%M:%S)" "$*"; }
die() { log "ERROR: $*"; exit 1; }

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
    log "WARNING: timeout utility unavailable; running without a watchdog."
    "$@"
  fi
}

project_check() {
  [[ -f "$PROJECT/project.godot" ]] || die "Missing $PROJECT/project.godot"
  git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1 || die "Not a Git repository: $ROOT"
}

find_godot() {
  if [[ -z "$GODOT" ]]; then
    if [[ -x "$HOME/Applications/godot/Godot_v${EXPECTED}-stable_linux.x86_64" ]]; then
      GODOT="$HOME/Applications/godot/Godot_v${EXPECTED}-stable_linux.x86_64"
    elif command -v godot >/dev/null 2>&1; then
      GODOT="$(command -v godot)"
    elif command -v godot.exe >/dev/null 2>&1; then
      GODOT="$(command -v godot.exe)"
    elif [[ -x "$HOME/Applications/godot/Godot_v${EXPECTED}-stable_win64.exe" ]]; then
      GODOT="$HOME/Applications/godot/Godot_v${EXPECTED}-stable_win64.exe"
    else
      die "Godot not found. Set GODOT=/path/to/godot."
    fi
  elif [[ ! -x "$GODOT" ]]; then
    GODOT="$(command -v "$GODOT")" || die "Godot not found: $GODOT"
  fi
}

help() {
  cat <<'HELP'
SSB development commands:
  doctor       Check tools, project files and Godot version
  status       Show Git branch, commit and working-tree state
  run          Launch the game; forwards remaining arguments to Godot
  import       Headless editor import/parse check
  test         Run existing tools/test.sh; forwards test arguments
  validate     Diff checks + frozen JS checksum + import + full test suite
  build        Export with an existing preset (SSB_EXPORT_PRESET/PATH)
  benchmark    Run tools/bench.sh when AC14/AC15 tooling exists
  full         doctor + status + validate (does not run hardware benchmarks)

Environment:
  GODOT=/path/to/godot
  SSB_GODOT_VERSION=4.7.2
  SSB_EXPORT_PRESET="Linux/X11" SSB_EXPORT_PATH="build/game.x86_64"
  SSB_STATE_DIR=/path/to/logs
HELP
}

doctor() {
  project_check; find_godot
  local version
  version="$("$GODOT" --version 2>&1 | head -n 1)"
  [[ "$version" == *"$EXPECTED"* ]] || die "Expected Godot $EXPECTED; found $version"
  for tool in git node; do command -v "$tool" >/dev/null || die "Missing required command: $tool"; done
  if ! command -v python3 >/dev/null 2>&1 && ! command -v python >/dev/null 2>&1; then die "Missing required command: Python 3"; fi
  command -v sha256sum >/dev/null || command -v shasum >/dev/null || die "Need sha256sum or shasum"
  [[ -x "$TOOLS/test.sh" ]] || die "tools/test.sh missing or not executable"
  [[ -f "$ROOT/PRESERVED.sha256" ]] || die "PRESERVED.sha256 missing"
  if ! timeout_bin >/dev/null 2>&1; then log "No GNU timeout/gtimeout found; bounded commands will run without a watchdog."; fi
  log "Environment OK: Godot $version"
}

status() {
  project_check
  log "Branch: $(git -C "$ROOT" branch --show-current)"
  log "Commit: $(git -C "$ROOT" rev-parse HEAD)"
  git -C "$ROOT" status --short
}

import_project() {
  project_check; find_godot
  log "Headless editor import/parse check (not gameplay validation)."
  run_timeout 300 "$GODOT" --headless --editor --path "$PROJECT" --quit
}

test_project() {
  project_check; find_godot
  (cd "$ROOT" && GODOT="$GODOT" "$TOOLS/test.sh" "$@")
}

validate() {
  project_check
  git -C "$ROOT" diff --check
  git -C "$ROOT" diff --cached --check
  if command -v sha256sum >/dev/null; then
    (cd "$ROOT" && sha256sum --check PRESERVED.sha256)
  else
    (cd "$ROOT" && shasum -a 256 --check PRESERVED.sha256)
  fi
  import_project
  test_project
  log "Validation passed."
}

build_project() {
  project_check; find_godot
  local preset="${SSB_EXPORT_PRESET:-}" dest="${SSB_EXPORT_PATH:-}"
  [[ -n "$preset" && -n "$dest" ]] || die "Set SSB_EXPORT_PRESET and repository-relative SSB_EXPORT_PATH."
  [[ "$dest" != /* && "$dest" != *".."* ]] || die "Export path must be repository-relative and cannot contain '..'."
  local config="$PROJECT/export_presets.cfg"
  [[ -f "$config" ]] || die "No export presets configured at $config"
  grep -Fq "name=\"$preset\"" "$config" || die "Preset not found: $preset"
  mkdir -p "$ROOT/$(dirname "$dest")"
  (cd "$PROJECT" && run_timeout 600 "$GODOT" --headless --path "$PROJECT" --export-release "$preset" "$ROOT/$dest")
}

benchmark() {
  find_godot
  [[ -x "$TOOLS/bench.sh" ]] || die "AC14/AC15 tooling is not installed yet (expected tools/bench.sh). No benchmark was run."
  (cd "$ROOT" && GODOT="$GODOT" "$TOOLS/bench.sh" "$@")
}

main() {
  case "$CMD" in
    help|-h|--help) help ;;
    doctor) doctor ;;
    status) status ;;
    run) project_check; find_godot; exec "$GODOT" --path "$PROJECT" "${@:2}" ;;
    import) import_project ;;
    test) shift; test_project "$@" ;;
    validate) validate ;;
    build) build_project ;;
    benchmark) shift; benchmark "$@" ;;
    full) doctor; status; validate ;;
    *) help; die "Unknown command: $CMD" ;;
  esac
}

exec > >(tee -a "$LOG") 2>&1
log "SSB command: $CMD | repo: $ROOT"
main "$@"
