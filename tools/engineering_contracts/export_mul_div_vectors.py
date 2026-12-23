"""Export deterministic multiply/divide reference vectors for runtime parity."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any

from tools.engineering_contracts.validate import (
    MAX_ABS_OPERAND_FIXED,
    multiply_divide_checked,
)

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "tests" / "fixtures" / "engineering" / "mul_div_golden_vectors.json"

# Inputs stay within the declared operand cap except for the explicit rejection case.
# The INT64 boundary products are exact factorizations with bounded operands.
VECTOR_CASES: tuple[dict[str, Any], ...] = (
    {"id": "operand-cap-exact", "a": MAX_ABS_OPERAND_FIXED, "b": 1, "divisor": 1},
    {"id": "operand-cap-plus-one", "a": MAX_ABS_OPERAND_FIXED + 1, "b": 1, "divisor": 1,
     "expected_error": "OPERAND_BOUND"},
    {"id": "positive-half-even-down", "a": 5, "b": 1, "divisor": 2},
    {"id": "positive-half-even-up", "a": 7, "b": 1, "divisor": 2},
    {"id": "negative-half-even-down", "a": -5, "b": 1, "divisor": 2},
    {"id": "negative-half-even-up", "a": -7, "b": 1, "divisor": 2},
    {"id": "negative-divisor-half-even", "a": 5, "b": 1, "divisor": -2},
    {"id": "int64-max-exact", "a": 153092023, "b": 60247241209, "divisor": 1},
    {"id": "int64-min-exact", "a": -(1 << 41), "b": 1 << 22, "divisor": 1},
    {"id": "int64-max-plus-one", "a": 1 << 41, "b": 1 << 22, "divisor": 1,
     "expected_error": "RESULT_INT64_OVERFLOW"},
    {"id": "zero-numerator-negative-divisor", "a": 0, "b": -3, "divisor": -7},
    {"id": "zero-divisor", "a": 1, "b": 1, "divisor": 0,
     "expected_error": "DIVISOR_ZERO"},
    {"id": "negative-a-negative-divisor", "a": -3, "b": 5, "divisor": -2},
    {"id": "negative-b-negative-divisor", "a": 3, "b": -5, "divisor": -2},
    {"id": "two-negative-operands", "a": -3, "b": -5, "divisor": 2},
)


def _error_code(exc: Exception) -> str:
    message = str(exc)
    if "MAX_ABS_OPERAND_FIXED" in message:
        return "OPERAND_BOUND"
    if "divisor cannot be zero" in message:
        return "DIVISOR_ZERO"
    if "result does not fit signed INT64" in message:
        return "RESULT_INT64_OVERFLOW"
    if "intermediate multiplication overflow" in message:
        return "INTERMEDIATE_OVERFLOW"
    return "UNEXPECTED_ERROR"


def generate_vectors() -> dict[str, Any]:
    """Evaluate the reference oracle and return a stable JSON-compatible fixture."""
    vectors: list[dict[str, Any]] = []
    for case in VECTOR_CASES:
        expected_error = case.get("expected_error")
        inputs = {key: case[key] for key in ("a", "b", "divisor")}
        try:
            result = multiply_divide_checked(**inputs, width="INT128")
        except (ValueError, OverflowError) as exc:
            actual_error = _error_code(exc)
            if expected_error != actual_error:
                raise RuntimeError(
                    f"{case['id']}: expected {expected_error!r}, got {actual_error!r}: {exc}"
                ) from exc
            vector = {"id": case["id"], "inputs": {**inputs, "width": "INT128"},
                      "expected_error": actual_error}
        else:
            if expected_error is not None:
                raise RuntimeError(
                    f"{case['id']}: expected error {expected_error!r}, got result {result}"
                )
            vector = {"id": case["id"], "inputs": {**inputs, "width": "INT128"},
                      "expected_result": result}
        vectors.append(vector)

    return {
        "contract": "SSB-ENG-001",
        "operation": "multiply_divide_checked",
        "operand_bound_abs": MAX_ABS_OPERAND_FIXED,
        "intermediate_width": "INT128",
        "result_width": "INT64",
        "rounding_mode": "ROUND_HALF_EVEN",
        "vectors": vectors,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true",
                        help="fail if the checked-in fixture differs from generated vectors")
    args = parser.parse_args()
    rendered = json.dumps(generate_vectors(), indent=2, sort_keys=True) + "\n"
    if args.check:
        if not OUTPUT.exists() or OUTPUT.read_text(encoding="utf-8") != rendered:
            print(f"FAIL: {OUTPUT.relative_to(ROOT)} is stale; run this script to regenerate it")
            return 1
    else:
        OUTPUT.parent.mkdir(parents=True, exist_ok=True)
        OUTPUT.write_text(rendered, encoding="utf-8")
    print(f"PASS: {'checked' if args.check else 'wrote'} {len(VECTOR_CASES)} multiply/divide golden vectors")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
