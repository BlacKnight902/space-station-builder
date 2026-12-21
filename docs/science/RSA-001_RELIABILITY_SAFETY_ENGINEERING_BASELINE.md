# RSA-001 — Reliability and Safety Engineering Baseline

**Status:** Foundational baseline specified · 18 December 2026  
**Owner:** Environment for physical hazards/equipment/fault containment; Civilization for human response and institutional authority; World for event order and state commitment.

## 1. Purpose

Represent failure, exposure, detection, containment, repair and recovery as causal engineering processes. Reliability is not a random failure-rate meter, and safety is not a single health threshold.

## 2. System and hazard definition

Each safety/reliability model records:
- System boundary, functions, dependencies and operating envelope.
- Hazard, initiating conditions and exposure pathway.
- Severity, likelihood/rate basis, uncertainty and affected entities.
- Detection method, coverage, threshold, false alarm/missed detection behaviour and latency.
- Isolation/containment barriers and common-cause vulnerabilities.
- Safe state, emergency response, repair/recovery and residual risk.

Use FMEA/FMECA, fault trees, event trees or equivalent structured methods where the system complexity and decision consequences justify them. Do not claim formal certification from a lightweight gameplay hazard list.

## 3. Reliability quantities

Define the metric and denominator:
- Failure probability per demand.
- Failure rate per operating hour/cycle.
- Reliability over a stated mission duration.
- Availability with explicit repair/logistics assumptions.
- Mean time between failures and mean time to repair only where the statistical assumptions are appropriate.

Do not treat failure rate as universal across operating conditions. Record exposure time, configuration, duty cycle, environment, maintenance state and censoring/data limitations.

## 4. Degradation and maintenance

A component model specifies wear/degradation mechanism, condition state, performance curve, failure threshold, inspection/detection, maintenance action, required skill/tools/spares/time, repair success and post-repair state. Maintenance cannot restore condition without an accounted repair process or replacement.

Redundancy must be evaluated for common-cause failures, shared power/thermal/control paths, maintenance errors and environmental exposure. Two identical components on one failed bus are not independent backups.

## 5. Hazard response and human factors

Response depends on detection, information quality, authority, training, access, workload, available tools, power, supplies and time. Distinguish physical hazard state from crew observation, knowledge, forecast and decision. Emergency powers and authority remain governed by Mission Control and Civilization policies.

## 6. Risk and uncertainty

Risk estimates are conditional on model scope and evidence. Keep severity, likelihood, exposure, uncertainty and acceptability separate. Unknown likelihood is not zero likelihood. Do not fabricate precise probabilities where no evidence supports them; use bounded/qualitative treatment with explicit uncertainty.

## 7. Tests and validation

- Fault injection for each declared failure mode.
- Detection threshold/latency and sensor-failure tests.
- Isolation and common-cause scenarios.
- Redundancy and degraded-capacity tests.
- Repairability, labour/skill/spares/time tests.
- Emergency response under communication delay and incomplete information.
- Recovery and restart tests with residual hazards.
- Reliability metrics checked against their defined denominators and source data.
- Integrated hazard chains verified from initiating condition to downstream consequence.

## 8. References

- NASA Systems Engineering Handbook, verification/validation and product realization: https://science.nasa.gov/wp-content/uploads/2023/04/nasa_systems_engineering_handbook_0.pdf
- NASA-STD-7009B, model/simulation credibility and uncertainty: https://standards.nasa.gov/standard/nasa/nasa-std-7009
- NASA human-rating guidance, system-level safety, human interaction and safe recovery principles: https://www.nasa.gov/human-rating-guidance/

**Current limitation:** this baseline establishes reliability/safety evidence requirements. Existing deterministic wear and scripted hazard rules remain gameplay abstractions until their mechanisms, operating envelopes and reference evidence are specified.
