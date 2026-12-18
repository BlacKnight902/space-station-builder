#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT="${GODOT:-godot}"
OUT="${BENCH_OUT:-$ROOT/artifacts/bench/$(date -u +%Y%m%dT%H%M%SZ)}"
POPULATIONS="${BENCH_POPULATIONS:-8,100,250,500}"
TICKS="${BENCH_TICKS:-300}"
WARMUP="${BENCH_WARMUP:-30}"
FRAMES="${BENCH_FRAMES:-300}"
WARMUP_FRAMES="${BENCH_WARMUP_FRAMES:-120}"
RENDER_MODE="${BENCH_RENDER:-auto}"

if ! command -v "$GODOT" >/dev/null 2>&1; then
  echo "Godot executable not found: $GODOT" >&2
  echo "Set GODOT=/path/to/Godot_v4.7.2-stable_linux.x86_64 and retry." >&2
  exit 2
fi

mkdir -p "$OUT"
if ! command -v python3 >/dev/null 2>&1; then
  echo "Python 3 is required to generate the Markdown report." >&2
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
} > "$OUT/environment.txt"
HAS_DISPLAY=0
if [[ -n "${DISPLAY:-}" || -n "${WAYLAND_DISPLAY:-}" ]]; then
  HAS_DISPLAY=1
fi

echo "SSB AC14/AC15 benchmark"
echo "Commit: $COMMIT"
echo "Godot: $GODOT_VERSION"
echo "Output: $OUT"

# Import resources once before either benchmark mode.
"$GODOT" --headless --editor --path "$ROOT/godot" --quit

# Deterministic simulation, persistence, phase timing and memory measurements.
timeout 1500 "$GODOT" --headless --path "$ROOT/godot" \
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
      echo "BENCH_RENDER=always requires an active X11 or Wayland display." >&2
      exit 3
    fi
    timeout 900 "$GODOT" --path "$ROOT/godot" \
      --script res://tests/bench_render.gd -- \
      "--output=$OUT/render.json" \
      "--commit=$COMMIT" \
      "--warmup-frames=$WARMUP_FRAMES" \
      "--sample-frames=$FRAMES"
    RENDER_STATUS="completed"
    ;;
  auto)
    if [[ "$HAS_DISPLAY" -eq 1 ]]; then
      timeout 900 "$GODOT" --path "$ROOT/godot" \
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
  "godot_version": "$GODOT_VERSION",
  "created_utc": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "simulation": "simulation.json",
  "render": "$RENDER_STATUS",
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

python3 "$ROOT/tools/bench_report.py" \
  --simulation "$OUT/simulation.json" \
  --render "$OUT/render.json" \
  --manifest "$OUT/manifest.json" \
  --environment "$OUT/environment.txt" \
  --raw-dir "$OUT" \
  --repo-root "$ROOT" \
  --output "$ROOT/docs/reports/PERFORMANCE.md"

echo "Benchmark complete. Raw results: $OUT"
echo "Generated report: $ROOT/docs/reports/PERFORMANCE.md"
