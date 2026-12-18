# RSA-001: Reliability and Safety Engineering Baseline

**Version:** 0.1.0 · **Status:** Draft baseline; hazard taxonomy and evidence gates established, quantitative hazard models remain open.  
**Authority:** Owner-accepted SSB scientific realism standard, 18 December 2026.

## Purpose

Represent failure as a traceable physical and operational process, not a random penalty or unexplained event. Safety models must account for hazard initiation, exposure, detection, information, authority, response, containment and recovery.

## Mandatory hazard record

Each hazard must record:
- Stable ID, hazard and affected assets/people.
- Initiating conditions and causal mechanism.
- Exposure pathway and affected state variables.
- Severity, likelihood basis and uncertainty, without fabricated precision.
- Detection method, coverage, thresholds, latency and failure modes.
- Containment/isolation and redundancy.
- Human response requirements: information, training, authority, access, workload and equipment.
- Recovery, repairability, spares, time, residual risk and validation evidence.
- Cross-system dependencies and accountable owner.

## Reliability rules

- Distinguish component failure rate, mission reliability, availability, maintainability and system-level risk.
- State operating conditions and exposure time for every rate.
- Model common-cause failures where redundancy shares power, thermal, software, location or maintenance dependencies.
- Degradation and maintenance must be causally linked to duty, environment, inspection and repair.
- Deterministic scripted failures are test scenarios, not empirical failure-rate evidence.
- A hazard control is not effective merely because the UI reports it.

## Initial ORB-ILL-001 hazard interfaces

The illumination model itself is not a complete hazard model. Its outputs may contribute to:
- Unexpected or prolonged eclipse causing generation shortfall.
- Incorrect ephemeris/frame/epoch causing false sunlight forecasts.
- Array pointing or obstruction reducing generation.
- Numerical/sample quantization changing a threshold decision.
- Failure of the downstream power bus or storage system despite adequate incident sunlight.

Each requires a separate hazard record when power, thermal or life-support dependencies are implemented. No risk probabilities or safety thresholds are assigned by ORB-ILL-001 v0.1.

## Scope still open

Quantitative structural, decompression, fire, radiation, thermal, electrical, contamination, medical, collision, reliability and emergency-response models remain to be specified and validated. This baseline is not a certification or claim of acceptable real-world station safety.
