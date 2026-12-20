#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT="${GODOT:-godot}"
PYTHON="${PYTHON:-}"
OUT="${BENCH_OUT:-$ROOT/artifacts/bench/$(date -u +%Y%m%dT%H%M%SZ)-$}"
POPULATIONS="${BENCH_POPULATIONS:-8,100,250,500}"
TICKS="${BENCH_TICKS:-300}"
WARMUP="${BENCH_WARMUP:-30}"
FRAMES="${BENCH_FRAMES:-300}"
WARMUP_FRAMES="${BENCH_WARMUP_FRAMES:-120}"
RENDER_MODE="${BENCH_RENDER:-auto}"
PLATFORM="$(uname -s 2>/dev/null || printf unknown)"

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

if [[ -z "${BENCH_REPORT:-}" ]]; then
  REPORT_OUT="$OUT/PERFORMANCE.md"
elif [[ "$BENCH_REPORT" = /* ]]; then
  REPORT_OUT="$BENCH_REPORT"
else
  REPORT_OUT="$ROOT/$BENCH_REPORT"
fi

if ! command -v "$GODOT" >/dev/null 2>&1; then
  echo "Godot executable not found: $GODOT" >&2
  echo "Set GODOT=/path/to/Godot_v4.7.2-stable_linux.x86_64 and retry." >&2
  exit 2
fi

if [[ -e "$OUT" ]]; then
  echo "Benchmark output path already exists; refusing to overwrite: $OUT" >&2
  exit 2
fi
mkdir -p "$OUT"
if [[ -z "$PYTHON" ]]; then
  if command -v python3 >/dev/null 2>&1; then
    PYTHON="$(command -v python3)"
  elif command -v python >/dev/null 2>&1; then
    PYTHON="$(command -v python)"
  else
    echo "Python 3 is required to generate the Markdown report." >&2
    exit 2
  fi
fi
if ! "$PYTHON" -c 'import sys; raise SystemExit(0 if sys.version_info >= (3, 10) else 1)'; then
  echo "Python 3.10 or newer is required (found: $PYTHON)." >&2
  exit 2
fi
COMMIT="$(git -C "$ROOT" rev-parse HEAD 2>/dev/null || printf 'unknown')"
GODOT_VERSION="$("$GODOT" --version)"
{
  echo "Captured UTC: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "Kernel: $(uname -a)"
  if command -v lscpu >/dev/null 2>&1; then
    lscpu | grep -E 'Architecture|CPU\(s\)|Model name|Thread|Core|Socket' || true
  fi
  if command -v free >/dev/null 2>&1; then
    free -h || true
  fi
  if [[ -r /proc/swaps ]]; then
    echo "Swap devices:"
    cat /proc/swaps
  fi
  if command -v lspci >/dev/null 2>&1; then
    echo "Display adapters:"
    lspci -nn | grep -Ei 'VGA|3D controller|Display controller' || true
  fi
  if [[ "$PLATFORM" == MINGW* || "$PLATFORM" == MSYS* || "$PLATFORM" == CYGWIN* ]]; then
    if command -v powershell.exe >/dev/null 2>&1; then
      echo "Windows hardware metadata:"
      powershell.exe -NoProfile -Command 'Get-CimInstance Win32_Processor | Select-Object Name,NumberOfCores,NumberOfLogicalProcessors; Get-CimInstance Win32_ComputerSystem | Select-Object Manufacturer,Model,TotalPhysicalMemory; Get-CimInstance Win32_VideoController | Select-Object Name,AdapterRAM,DriverVersion' || true
    fi
  fi
} > "$OUT/environment.txt"
HAS_DISPLAY=0
if [[ -n "${DISPLAY:-}" || -n "${WAYLAND_DISPLAY:-}" || "$PLATFORM" == MINGW* || "$PLATFORM" == MSYS* || "$PLATFORM" == CYGWIN* || "$PLATFORM" == Darwin ]]; then
  HAS_DISPLAY=1
fi

echo "SSB AC14/AC15 benchmark"
echo "Commit: $COMMIT"
echo "Godot: $GODOT_VERSION"
echo "Output: $OUT"

# Import resources once before either benchmark mode.
"$GODOT" --headless --editor --path "$ROOT/godot" --quit

# Deterministic simulation, persistence, phase timing and memory measurements.
run_timeout 1500 "$GODOT" --headless --path "$ROOT/godot" \
  --script res://tests/bench_simulation.gd -- \
  "--output=$OUT/simulation.json" \
  "--commit=$COMMIT" \
  "--populations=$POPULATIONS" \
  "--ticks=$TICKS" \
  "--warmup=$WARMUP"

RENDER_STATUS="skipped"
case "$RENDER_MODE" in
  never)
    echo "Render benchmark skipped by BENCH_RENDER=never."
    ;;
  always)
    if [[ "$HAS_DISPLAY" -ne 1 ]]; then
      echo "BENCH_RENDER=always requires a desktop display (X11, Wayland, Windows or macOS)." >&2
      exit 3
    fi
    run_timeout 900 "$GODOT" --path "$ROOT/godot" \
      --script res://tests/bench_render.gd -- \
      "--output=$OUT/render.json" \
      "--commit=$COMMIT" \
      "--warmup-frames=$WARMUP_FRAMES" \
      "--sample-frames=$FRAMES"
    RENDER_STATUS="completed"
    ;;
  auto)
    if [[ "$HAS_DISPLAY" -eq 1 ]]; then
      run_timeout 900 "$GODOT" --path "$ROOT/godot" \
        --script res://tests/bench_render.gd -- \
        "--output=$OUT/render.json" \
        "--commit=$COMMIT" \
        "--warmup-frames=$WARMUP_FRAMES" \
        "--sample-frames=$FRAMES"
      RENDER_STATUS="completed"
    else
      echo "Render benchmark skipped: no active X11/Wayland display."
    fi
    ;;
  *)
    echo "BENCH_RENDER must be auto, always, or never (got: $RENDER_MODE)." >&2
    exit 4
    ;;
esac

cat > "$OUT/manifest.json" <<EOF
{
  "schema": 1,
  "commit": "$COMMIT",
  "platform": "$PLATFORM",
  "host": "$(hostname 2>/dev/null || printf unknown)",
  "godot_version": "$GODOT_VERSION",
  "run_id": "$(basename "$OUT")",
  "created_utc": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "simulation": "simulation.json",
  "render": "$RENDER_STATUS",
  "report": "$REPORT_OUT",
  "parameters": {
    "populations": "$POPULATIONS",
    "ticks": $TICKS,
    "warmup_ticks": $WARMUP,
    "sample_frames": $FRAMES,
    "warmup_frames": $WARMUP_FRAMES,
    "render_mode": "$RENDER_MODE"
  }
}
EOF

"$PYTHON" "$ROOT/tools/bench_report.py" \
  --simulation "$OUT/simulation.json" \
  --render "$OUT/render.json" \
  --manifest "$OUT/manifest.json" \
  --environment "$OUT/environment.txt" \
  --raw-dir "$OUT" \
  --repo-root "$ROOT" \
  --output "$REPORT_OUT"

echo "Benchmark complete. Raw results: $OUT"
echo "Generated report: $REPORT_OUT"
