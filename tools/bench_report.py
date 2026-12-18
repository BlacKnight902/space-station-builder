#!/usr/bin/env python3
"""Generate the SSB 0.4.0 AC14/AC15 Markdown report from raw benchmark JSON."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any


PHASES = [
    ("commands", "Commands"),
    ("work_preparation", "Work preparation"),
    ("occupancy", "Occupancy"),
    ("environment_step", "Environment"),
    ("conditions_snapshot", "Conditions"),
    ("work_execution_commit", "Work execution/commit"),
    ("civilization_step", "Civilization"),
    ("agency", "Agency"),
    ("perception_history", "Perception/history"),
]


def load_json(path: Path | None) -> dict[str, Any] | None:
    if path is None or not path.exists():
        return None
    return json.loads(path.read_text(encoding="utf-8"))


def fmt(value: Any, digits: int = 2, suffix: str = "") -> str:
    if value is None:
        return "Not measured"
    if isinstance(value, (int, float)) and value < 0:
        return "Not available"
    if isinstance(value, (int, float)):
        return f"{value:.{digits}f}{suffix}"
    return str(value)


def mb(value: Any) -> str:
    if not isinstance(value, (int, float)) or value < 0:
        return "Not available"
    return f"{value / 1048576.0:.1f} MB"


def ac14(render: dict[str, Any] | None) -> tuple[str, list[tuple[str, str, str]]]:
    if not render:
        return "Not measured (no render.json)", []
    eight = render.get("interior_8", {})
    thirty = render.get("interior_30_synthetic", {})
    overview = render.get("overview", {})
    transitions = render.get("room_transition_ms", {})
    memory = render.get("memory", {})
    peak = memory.get("process_peak_rss_bytes", -1)
    if not isinstance(peak, (int, float)) or peak < 0:
        peak = -1
    renderer = str(render.get("renderer", "unknown")).lower()
    resolution = render.get("resolution", [])
    checks = [
        ("Interior, 8 people", eight.get("average_fps"), ">=60 FPS"),
        ("Interior, 30 synthetic figures", thirty.get("average_fps"), ">=60 FPS"),
        ("Overview", overview.get("average_fps"), ">=60 FPS"),
        ("First room transition", transitions.get("first_build"), "<300 ms"),
        ("Cached room transition", transitions.get("cached_revisit"), "<300 ms"),
        ("Process memory", peak, "<600 MB"),
        ("Renderer", renderer, "Mobile"),
        ("Resolution", resolution, "1280x720"),
    ]
    rows: list[tuple[str, str, str]] = []
    measured = True
    passed = True
    for label, value, target in checks:
        if value is None or (isinstance(value, (int, float)) and value < 0):
            measured = False
            status = "Not measured"
        elif label == "Interior, 8 people":
            ok = float(value) >= 60 and int(eight.get("rendered_figures", -1)) == 8 and int(eight.get("actual_simulated_occupants", -1)) == 8
            status = "Pass" if ok else "Fail"
        elif label == "Interior, 30 synthetic figures":
            ok = float(value) >= 60 and int(thirty.get("rendered_figures", -1)) == 30 and bool(thirty.get("synthetic_figures", False))
            status = "Pass" if ok else "Fail"
        elif label == "Overview":
            ok = float(value) >= 60
            status = "Pass" if ok else "Fail"
        elif "transition" in label:
            ok = float(value) < 300
            status = "Pass" if ok else "Fail"
        elif label == "Process memory":
            ok = float(value) < 600 * 1048576
            status = "Pass" if ok else "Fail"
        elif label == "Renderer":
            ok = value == "mobile"
            status = "Pass" if ok else "Fail"
        else:
            ok = value == [1280, 720]
            status = "Pass" if ok else "Fail"
        if status == "Fail":
            passed = False
        shown = mb(value) if label == "Process memory" else str(value)
        rows.append((label, f"{shown} ({target})", status))
    if not measured:
        return "Incomplete: one or more required measurements are missing", rows
    return ("Pass against measured AC14 thresholds" if passed else "Fail: one or more AC14 thresholds missed"), rows


def generate(args: argparse.Namespace) -> str:
    simulation = load_json(args.simulation)
    render = load_json(args.render)
    manifest = load_json(args.manifest)
    environment = args.environment.read_text(encoding="utf-8") if args.environment and args.environment.exists() else "Environment capture unavailable."
    raw_dir = args.raw_dir.resolve()
    try:
        raw_rel = raw_dir.relative_to(args.repo_root.resolve())
    except ValueError:
        raw_rel = raw_dir

    lines: list[str] = [
        "# SSB 0.4.0 Performance Report",
        "",
        f"**Run:** {manifest.get('created_utc', 'unknown') if manifest else 'unknown'}  ",
        f"**Commit:** {manifest.get('commit', 'unknown') if manifest else 'unknown'}  ",
        f"**Raw evidence:** {raw_rel}",
        "",
        "> Scope: software performance and reproducibility evidence for the recorded build and hardware only. This report does not validate physical simulation models, upgrade an EVD-001 evidence class, or establish scientific calibration. AC14 thresholds are evaluated here; owner acceptance remains separate.",
        "",
        "## AC14: Rendering performance",
        "",
    ]
    ac14_status, checks = ac14(render)
    lines.append(f"**Status:** {ac14_status}")
    lines.append("")
    if checks:
        lines.extend([
            "| Scenario / measure | Measurement and target | Result |",
            "|---|---:|---|",
        ])
        for label, value, status in checks:
            lines.append(f"| {label} | {value} | {status} |")
    else:
        lines.append("No render measurements were supplied.")
    if render:
        eight = render.get("interior_8", {})
        thirty = render.get("interior_30_synthetic", {})
        overview = render.get("overview", {})
        lines.extend([
            "",
            "| Frame-time detail | 8 actual crew | 30 synthetic figures | Overview |",
            "|---|---:|---:|---:|",
            f"| P95 frame time | {fmt(eight.get('p95_frame_ms'), 2, ' ms')} | {fmt(thirty.get('p95_frame_ms'), 2, ' ms')} | {fmt(overview.get('p95_frame_ms'), 2, ' ms')} |",
            f"| Worst frame time | {fmt(eight.get('worst_frame_ms'), 2, ' ms')} | {fmt(thirty.get('worst_frame_ms'), 2, ' ms')} | {fmt(overview.get('worst_frame_ms'), 2, ' ms')} |",
            f"| Process RSS | {mb(eight.get('process_rss_bytes'))} | {mb(thirty.get('process_rss_bytes'))} | {mb(overview.get('process_rss_bytes'))} |",
        ])

    lines.extend([
        "",
        "## AC15: Simulation performance and persistence",
        "",
    ])
    if not simulation:
        lines.append("**Status:** Not measured (no simulation.json).")
    else:
        results = simulation.get("results", [])
        required = {8, 100, 250, 500}
        actual = {int(row.get("initial_population", -1)) for row in results}
        hashes_ok = all(row.get("load_ok") and row.get("load_hash_matches") for row in results)
        phases_ok = all(all(key in row.get("phase_ms_per_tick", {}) for key, _ in PHASES) for row in results)
        complete = required.issubset(actual) and hashes_ok and phases_ok
        lines.append(f"**Status:** {'Recorded; save/load hash checks passed' if complete else 'Incomplete or save/load verification failed'}. Owner review remains pending.")
        phase_headers = " | ".join(label for _, label in PHASES)
        lines.extend([
            "",
            f"| Population | Average ms/tick | {phase_headers} | Save ms | Load ms | Save size | RSS | Peak RSS | Hash match |",
            "|" + "---:|" * (2 + len(PHASES) + 6),
        ])
        for row in sorted(results, key=lambda item: int(item.get("initial_population", 0))):
            phases = row.get("phase_ms_per_tick", {})
            cells = [
                str(row.get("initial_population", "n/a")),
                fmt(row.get("average_tick_ms"), 3),
            ]
            cells.extend(fmt(phases.get(key), 3) for key, _ in PHASES)
            cells.extend([
                fmt(row.get("save_ms"), 2),
                fmt(row.get("load_ms"), 2),
                f"{row.get('save_bytes', 'n/a')} bytes",
                mb(row.get("process_rss_bytes")),
                mb(row.get("process_peak_rss_bytes")),
                "Pass" if row.get("load_ok") and row.get("load_hash_matches") else "Fail",
            ])
            lines.append("| " + " | ".join(cells) + " |")
    lines.extend([
        "",
        "## Environment",
        "",
        "### Benchmark metadata",
        "",
        "| Field | Value |",
        "|---|---|",
    ])
    source = render or simulation or {}
    for key, label in [
        ("godot_version", "Godot"),
        ("os", "Operating system"),
        ("processor", "CPU"),
        ("model", "Machine model"),
        ("renderer", "Renderer"),
        ("resolution", "Render resolution"),
    ]:
        value = source.get(key, "Not recorded")
        lines.append(f"| {label} | {value} |")
    lines.extend([
        "",
        "### System capture",
        "",
        "~~~text",
        environment.rstrip(),
        "~~~",
        "",
        "## Owner interpretation and decision",
        "",
        "- [ ] Rendering targets reviewed on the N100 acceptance machine.",
        "- [ ] Simulation scaling and dominant phases reviewed.",
        "- [ ] Save/load timing, size and hash continuity reviewed.",
        "- [ ] Raw JSON retained unchanged.",
        "- [ ] Owner records AC14/AC15 acceptance separately.",
        "",
        "**Milestone status:** Measurement report generated; owner acceptance pending.",
        "",
    ])
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--simulation", type=Path, required=True)
    parser.add_argument("--render", type=Path)
    parser.add_argument("--manifest", type=Path, required=True)
    parser.add_argument("--environment", type=Path)
    parser.add_argument("--raw-dir", type=Path, required=True)
    parser.add_argument("--repo-root", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(generate(args), encoding="utf-8")
    print(f"Performance report written: {args.output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
