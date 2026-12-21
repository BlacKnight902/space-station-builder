# VCS-001 — Verification, Validation and Calibration Suite

**Status:** Foundational baseline specified · 18 December 2026  
**Owner:** Whole-game validation governance; each model owner defines and executes its model-specific suite.

## 1. Purpose and distinct activities

- **Verification:** evidence that implementation satisfies its specification (the model is implemented correctly).
- **Validation:** evidence that the model is an adequate representation of the real phenomenon for its intended use and operating envelope.
- **Calibration:** estimation/adjustment of model parameters using designated evidence. Calibration data must be distinguished from independent validation data.
- **Qualification:** demonstration that a component/system meets specified environmental, performance and safety requirements.
- **Owner acceptance:** explicit approval by the project owner. It is not implied by any technical result.

Passing software tests does not by itself establish scientific validation.

## 2. Validation hierarchy

Use the lowest-cost evidence that can answer the question, escalating as required:
1. Dimensional analysis, invariants and analytical limiting cases.
2. Independent numerical implementation or reference calculation.
3. Published measurements and laboratory/engineering reference data.
4. Flight/operational datasets with matched configuration and conditions.
5. Integrated system scenarios and end-to-end causal chains.
6. Sensitivity, uncertainty and robustness analysis across the claimed envelope.

Synthetic test data verifies code paths and contracts. It cannot validate a physical claim unless the synthetic case itself is derived from an independent physical reference.

## 3. Model-specific validation plan

Every model record specifies:
- Intended use and decision consequences.
- Operating envelope and conditions not covered.
- Reference data/source, version, provenance and uncertainty.
- Test inputs, expected outputs and tolerances.
- Initial/boundary conditions and parameter set.
- Numerical method, solver tolerance and convergence requirements.
- Calibration/validation data separation.
- Failure/edge cases and extrapolation checks.
- Acceptance criteria, owner and review date.

## 4. Numerical and software verification

For each model:
- Unit/dimensional consistency.
- Conservation/invariant checks.
- Limiting cases and analytical solutions.
- Solver stability, convergence and precision.
- Sensitivity and parameter identifiability where applicable.
- Determinism, sorted iteration, named randomness and reproducible replay.
- Save/load continuation.
- Boundary, invalid-input, missing-data and failure handling.
- Cross-system integration and interface ownership.
- Performance at target population/station scales.

For fixed-point/integer models, test overflow bounds, quantization, rounding bias and cumulative residuals. For reference oracles using floating point, document tolerances and never let the oracle become authoritative state without separate approval.

## 5. Validation evidence and reporting

A validation report records configuration/version, environment, data, procedures, results, uncertainty, discrepancies, deviations, reviewer and status. Failed tests remain in history and are not deleted to manufacture a green result. A model is valid only within the demonstrated envelope.

## 6. Integrated causal scenarios

At minimum, validate:
- Orbit/illumination/eclipses → solar generation → storage/bus → thermal consequences → life support/crew.
- Power shortage → service allocation → atmosphere/water/thermal → health/work → institutional decisions.
- Structural/pressure failure → isolation → atmosphere/thermal → detection/authority/repair.
- Water quality failure → treatment → hygiene/food/health/waste.
- Crop failure → power/thermal/water/nutrients/atmosphere/contamination/labour/food.
- Fatigue/skill shortage → maintenance/research/operations → equipment reliability/institutional capacity.
- Communication outage/delay → knowledge/authority → command timing and local response.
- Resupply interruption → inventory → manufacturing/maintenance → dependency and resilience.

## 7. Status transitions

Track separately: proposed, specified, implemented, verified, scientifically validated, owner-accepted, superseded. A model may be implemented but not validated; scientifically validated but not yet integrated; or owner-accepted as a design while implementation remains incomplete.

## 8. References

- NASA-STD-7009B, *Standard for Models and Simulations*: https://standards.nasa.gov/standard/nasa/nasa-std-7009
- NASA Systems Engineering Handbook, verification and validation distinctions: https://science.nasa.gov/wp-content/uploads/2023/04/nasa_systems_engineering_handbook_0.pdf
- NASA Systems Modeling Handbook, requirements, verification and validation work products: https://standards.nasa.gov/standard/nasa/nasa-hdbk-1009
- NIST metrological traceability and uncertainty: https://www.nist.gov/metrology/metrological-traceability

**Current limitation:** this baseline defines validation governance. It does not claim that the model suite is populated or that any subsystem has passed scientific validation.
