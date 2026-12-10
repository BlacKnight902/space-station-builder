# Repository and source-preservation report

Date: 2026-12-10 · Milestone M1 · Status: Established (facts below are checkable in the repository and CI)

## 1. Repository

| Item | Value |
|---|---|
| Repository | `BlacKnight902/space-station-builder`, **private**, default branch `main` |
| First commit | `a8ea22b` "Preserve JavaScript prototype as published (Station slice v1)" |
| Licence | none yet; all rights reserved by the owner (Unresolved: choose before any sharing) |
| Governance | CONTRIBUTING.md: four-gate milestones, status vocabulary, ADR rule, versioning, determinism rules |
| Versioning | `VERSION` 0.1.0 (SemVer), save `FORMAT_VERSION` 1, CHANGELOG.md |
| Automated testing | `.github/workflows/ci.yml`: JS reference, Godot suite, four-platform determinism matrix |
| Branch protection | not available for private repos on GitHub Free; rules are by convention (Established) |

## 2. What was lost and what survives

The original Godot project lived only on the previous laptop and is not in any of the account's repositories. It is lost (Established in the direction review). What survives:

- the design documents in Claude Docs (one-pager, foundation review, specs and recap, two readiness reviews, the room visual bible, the direction review);
- the JavaScript prototype "Station slice v1", built from those documents in this rebuild and published as a Claude artifact.

## 3. Preservation of the JavaScript prototype

| File | Lines | SHA-256 |
|---|---|---|
| `reference/js/index.html` | 399 | `a18f722a99e649668050267b7c63017ee37aedd2ec02be717f630c0b1f1e7292` |
| `reference/js/sim.js` | 741 | `58e15513d21a07ccf05bca11aa372c835e32786cfaacda22046e0c9cd4040dcc` |
| `reference/js/test.html` | 23 | `48055154cc6cc4ca0ed9029577cd3873c2f7a22e024194c918526c7d3782a247` |

- **Provenance:** published artifact https://claude.ai/artifact/X2bbNbJRirPQvKBG72J21g, version `1796929251-692d`; committed byte-for-byte in `a8ea22b`.
- **Integrity:** `reference/js/PRESERVED.sha256`, checked by CI on every push (`sha256sum -c`).
- **Independently runnable:** in a browser through `tools/devserver.py`; headless through `node reference/js/tools/run_checks.cjs`. No dependencies; Node 18 or later.
- **All ten architecture checks:** included unchanged in `sim.js` (`Checks.run`). They pass headless in CI under Node 22 for seeds `slice-1`, `slice-2` and `slice-3`, and in Chromium.
- **Test scenarios:** the checks' own scenario, plus `reference/scenarios/scenarios.json` (4 scenarios, 9 seeded runs) shared with Godot.
- **Documentation and instructions:** `reference/js/README.md`.
- **Not replaced:** the Godot port lives in `godot/`; nothing in `reference/js` was modified. CONTRIBUTING.md freezes the three files.

## 4. Golden fixtures

Generated from the reference, never edited by hand, and checked for drift by CI (`export_fixtures.cjs --check`). The first CI run confirmed that fixtures exported in Chromium are byte-identical to Node's output.

| File | Bytes | Contents |
|---|---|---|
| `traces.json` | 310,761 | per-tick state hashes, checkpoint full hashes and summaries for 9 runs |
| `save_breach_slice-1_0520.json` | 7,773 | a JS save mid-breach |
| `state_breach_slice-1_2000.json` | 32,281 | canonical final state |
| `primitives.json` | 1,925 | FNV-1a, canonical JSON and RNG vectors |
| `checks_js.json` | 230 | pass/fail verdicts of the ten checks (evidence strings are locale-dependent, so excluded) |

## 5. Gaps

- No licence chosen (Unresolved).
- Branch protection needs a paid plan or a public repository (owner decision).
- The design documents remain in Claude Docs; they are not mirrored into the repository (Proposed: export them as Markdown into `docs/design/` if the owner wants a single source).
