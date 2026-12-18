# SCI-NUM-001 — Numerical Methods, Units, Conservation and Reproducibility

**Status:** Specified · implementation policy partially exists · scientific validation open  
**Owner:** World for deterministic execution and canonical state; each model owner for numerical method and local error budget  
**Dependencies:** EVD-001, CRA-001, VCS-001 and every scientific model  
**Resolution:** shared numerical governance, with domain-specific solvers.

## 1. Purpose

Define how scientific models use units, numerical representations, timesteps, rounding, solvers, uncertainty and reproducibility without violating the established deterministic simulation architecture. A model can be physically plausible but numerically wrong; a deterministic solver can be reproducibly wrong. Both physical validity and numerical credibility must be assessed.

## 2. Evidence and standards

NASA-STD-7009B establishes model/simulation practices including credibility, verification, validation and uncertainty: https://standards.nasa.gov/standard/NASA/NASA-STD-7009 (E2 process standard). NASA systems engineering guidance distinguishes verification from validation and recommends lifecycle validation under representative conditions: https://science.nasa.gov/wp-content/uploads/2023/04/nasa_systems_engineering_handbook_0.pdf (E2 process guidance). These standards inform governance; SSB's exact numerical policy is an engineering design decision.

## 3. Units and state representation

- SI is the canonical physical unit system unless a model justifies another unit.
- Every stored field and public interface documents dimension, scale, signedness, range and rounding.
- Distinguish power W from energy J; mass kg from mass flow kg/s; temperature K from temperature difference; pressure Pa from partial pressure; absorbed dose Gy from equivalent dose Sv; concentration basis and reference conditions.
- Reference frames, coordinate handedness, origin, epoch, time scale and transformation provenance are explicit for orbital/position data.
- Gameplay abstractions carry names/labels that prevent them being mistaken for SI measurements.
- Conversions occur at named boundaries and have tests.

## 4. Deterministic arithmetic policy

Authoritative World state remains deterministic under the existing integer/fixed-point and canonical serialization rules. Floating-point may be used in independent test oracles and analysis tools, not silently introduced into authoritative state. Any proposal for authoritative floating-point computation requires a separate architecture decision and cross-platform evidence.

Each fixed-point field defines scale (S), so stored integer (q) represents (x=q/S). Multiplication/division rounding modes are explicit. Fractional repeated flows use carried remainders or a balanced allocator; never discard fractions every tick without quantifying drift. Integer overflow bounds are proven from the operating envelope.

Stable ordering is required for transfers, allocation, event emission and reductions. A result must not depend on dictionary iteration, hash order, platform-specific transcendental functions or thread scheduling.

## 5. Time integration and solver selection

Every model documents its natural timescale, simulation timestep, update order, solver, stability/accuracy constraints and substepping policy. A one-minute World tick does not imply every physical process is accurately resolved at one-minute intervals. Fast processes may require an analytic update, bounded substeps or an aggregate response curve. Slow processes may be integrated at coarser cadence only if causal ordering is preserved.

For explicit Euler integration:
[
x_{n+1}=x_n+Delta t,f(x_n,t_n)
]
the method is conditionally stable and first-order accurate. A model must derive or test a maximum stable/accurate (Delta t); it cannot assume the global tick is always safe. Implicit or exact updates may be preferable for stiff/linear subsystems, but must remain deterministic and independently verified.

## 6. Conservation and error budgets

Each model defines applicable conserved quantities, boundary terms, numerical residuals and allowed tolerances. Report both physical imbalance and numerical residual. An unexplained residual is a defect, not an acceptable gameplay loss.

Error budget separates parameter, initial/boundary, model-form, discretization, rounding and solver errors. Uncertainty is not a substitute for numerical error; both are reported. Error tolerance is selected from decision consequences and validation data, not from convenience.

## 7. Verification and validation

Verification: dimensional analysis; analytic limiting cases; conservation; convergence/timestep refinement; fixed-point quantization and rounding; overflow; determinism across supported platforms; save/load; long-horizon drift; order invariance where mathematically required; and comparison to an independent higher-precision oracle.

Validation: compare model outputs with empirical or engineering reference data within a stated envelope. Independently quantify uncertainty and numerical error. A test oracle is not empirical validation. Record data provenance, reference version, metrics, residuals and applicability.

## 8. Omission and risk policy

A model may use an aggregate approximation rather than a high-resolution solver only when it preserves the relevant causal outcomes and is validated for that purpose. Numerical precision must not exceed evidence quality. Unresolved numerical stability or conservation errors block the affected model from verified status.

## 9. Status

The project already has deterministic integer/fixed-point architecture and cross-platform tests. This specification makes scientific numerical policy explicit. It does not certify every existing model or solver; each domain must satisfy the requirements independently.
