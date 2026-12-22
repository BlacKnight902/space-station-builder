# VCS-001: Validation and Calibration Suite

**Version:** 0.1.0 · **Status:** Draft baseline; validation hierarchy established, domain reference suite incomplete.  
**Authority:** Owner-accepted SSB scientific realism standard, 18 December 2026.

## Purpose

Separate software correctness from scientific validity. Every model must be verified against its specification and independently validated against observations, analytical solutions or demonstrated engineering references appropriate to its claim.

## Required evidence levels

1. **Static/schema checks:** units, types, bounds, ownership and dependencies.
2. **Unit verification:** equations, algorithms, edge cases, conservation and numerical behaviour.
3. **Analytical reference cases:** closed-form or independently calculated results.
4. **Empirical/engineering validation:** comparison with measurements, flight data, laboratory/operational tests or qualified engineering references.
5. **Integrated validation:** coupled causal chains, timing, failure, recovery and uncertainty propagation.
6. **Reproducibility:** source versions, datasets, model versions, seeds, environment, commands, logs and raw outputs preserved.

Synthetic tests prove only that implementation behaves as the test says. They do not prove the test's model represents reality.

## Required model validation record

- Model ID/version and source commit.
- Requirement and claim under test.
- Reference dataset/tool/source version and applicability.
- Test conditions, operating envelope and initial state.
- Metric, units, expected result and tolerance with justification.
- Actual result, residual/error distribution and uncertainty.
- Pass/fail/inconclusive status and limitations.
- Reproduction command and retained raw evidence.

## ORB-ILL-001 verification cases

The initial headless suite checks:
- 1 AU nominal irradiance.
- Inverse-square scaling at 0.5 AU.
- Fully sunlit, umbra and partial solar-disc cases.
- Panel incidence and back-facing array.
- Input bounds, frame/epoch provenance and deterministic repeat.
- Output power cannot exceed incident power on active area.

These are analytical/synthetic checks. They are not yet run in this branch and do not independently validate the sampled eclipse fraction.

## ORB-ILL-001 scientific validation still required

- Compare eclipse ingress/egress and solar-disc visibility against independent high-precision geometry, with exact ephemeris kernels, frame, epoch and body shape recorded.
- Sweep geometry across solar angular radius, altitude, orbital phase and impact parameter; quantify error of the 81-ray estimate against a converged reference.
- Compare irradiance at multiple distances against the inverse-square reference and a documented solar-irradiance source.
- Compare array output against independently calculated incidence/efficiency cases.
- Define tolerances from numerical and physical uncertainty, not convenience.
- Preserve raw cases, calculations and results.

## Scope still open

No whole-game reference suite, calibration set or empirical validation corpus is complete. Existing deterministic replay, differential and gameplay tests remain valuable software evidence but do not substitute for scientific validation.
