# Contributing and governance

## Authority

The project owner holds final authority over architectural acceptance and
implementation authorization. Work moves through four separate milestones
(docs/MILESTONES.md):

1. **Implementation**: the code exists.
2. **Testing**: automated tests for it exist and pass in CI.
3. **Architectural validation**: evidence shows the design holds (differential results, lint, scale and extensibility probes), written up in a report.
4. **Owner acceptance**: the owner accepts it. Only the owner moves an ADR to *Accepted*.

Finishing one milestone never implies the next.

## Decision status vocabulary

Used in ADRs, reports and reviews:

| Status | Meaning |
|---|---|
| Established | Fact about the current code or data, checkable now |
| Proposed | Recommended, possibly implemented, not accepted |
| Unresolved | Open question; needs a decision or more evidence |
| Validated | Supported by automated evidence (named test or report) |
| Accepted | Accepted by the owner (date recorded) |

An exploratory recommendation is never promoted to Accepted by a contributor.

## Branches and review

- `main` is always green: every suite passes in CI.
- Work happens on branches and lands through pull requests.
- An architectural change (anything touching module boundaries, the tick order, the save format, determinism rules or the dependency table in `godot/tests/suites/test_lint.gd`) needs an ADR in `docs/adr/` in the same PR.
- GitHub Free does not offer branch protection on private repositories, so these rules are by convention. CI still runs on every push and PR.

## Versioning

- **Code**: Semantic Versioning in `VERSION` and `CHANGELOG.md`. 0.x while the foundation is being validated.
- **Save format**: `FORMAT_VERSION` in `godot/sim/foundation/foundation.gd` (and the JS reference). Bump it for any change to saved state that an older build cannot read. Additive optional fields that older builds ignore safely (for example `airLow`, present only while active) do not need a bump, but must be listed in the changelog. Loaders refuse unknown versions with a clear message.
- **Fixtures**: `reference/fixtures` are generated, never hand-edited.

## The JavaScript reference

- `reference/js/index.html`, `sim.js` and `test.html` are frozen (CI checks `PRESERVED.sha256`).
- Runners, fixtures and docs around them may change.
- When Godot behaviour must deliberately diverge from the reference, the divergence needs an ADR. Then either (a) show it is inert on every shared scenario (as ADR-0007 does), or (b) mark the affected scenarios as reference-v1 regression scenarios and add Godot-only goldens for the new behaviour.

## Determinism rules (enforced by `test_lint.gd`)

Inside `godot/sim/`:

- Integers only. No floats, float maths or float literals. Fractions are fixed-point integers (gravity in thousandths of g, pressure in units of 0.1%).
- Randomness only from named streams (`Rng.next(f, "stream", n)`), never `randi`, `randf` or `RandomNumberGenerator`.
- No wall clock, `OS`, `Time` or scene tree.
- Iterate dictionaries in sorted key order wherever order can affect state.
- Add dictionary keys with `d["key"] = v`, not `d.key = v`. Dot-assignment of a new key creates a `StringName` key; canonical JSON rejects it.

## Tests

```bash
tools/test.sh                          # everything
tools/test.sh --suite=lint,primitives  # a subset
tools/test.sh --fast                   # one seed per scenario
```

A suite that stops on a script error fails (`ran to completion`). New behaviour comes with tests; new shared behaviour comes with a scenario in `reference/scenarios/scenarios.json` when the JS reference can run it.
