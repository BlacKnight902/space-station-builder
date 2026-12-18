# Scientific model catalogue and baseline index

**Version:** 0.1.0 · **Status:** Initial baseline set established; whole-game specification incomplete.  
**Governing authority:** Owner-accepted Whole-Game Systems Integration Blueprint, 18 December 2026.

## Canonical baseline records

| ID | Record | Current scope/status |
|---|---|---|
| EVD-001 | [Scientific Evidence and Uncertainty Register](EVD-001-scientific-evidence-and-uncertainty.md) | Evidence classes, uncertainty taxonomy and first ORB-ILL-001 source claims; whole-game source matrix incomplete |
| SPI-001 | [Spatial and Infrastructure Engineering Baseline](SPI-001-spatial-and-infrastructure-engineering-baseline.md) | Frame/unit/state contract and ORB-ILL-001 spatial boundary; structural/service engineering remains open |
| CRA-001 | [Conservation and Resource Accounting](CRA-001-conservation-and-resource-accounting.md) | Power/irradiance/energy distinctions and solar generation boundary; whole-station balances remain open |
| RSA-001 | [Reliability and Safety Engineering Baseline](RSA-001-reliability-and-safety-engineering-baseline.md) | Hazard/reliability record requirements; quantitative domain models remain open |
| HIC-001 | [Human and Institutional Capability Baseline](HIC-001-human-and-institutional-capability-baseline.md) | Human/institutional capability requirements; biological and social model records remain open |
| VCS-001 | [Validation and Calibration Suite](VCS-001-validation-and-calibration-suite.md) | Validation hierarchy and ORB-ILL-001 test plan; independent reference corpus incomplete |

## Model records

| Model ID | Model | Owner | Status |
|---|---|---|---|
| ORB-ILL-001 | [Direct solar illumination, occultation and photovoltaic input](models/ORB-ILL-001-direct-solar-illumination.md) | Environment | Specified; code and tests on isolated branch; execution/integration/independent validation pending |

## Mandatory status vocabulary

Track each model and requirement separately as: architecturally covered; specified; implemented; verified; scientifically validated; owner-accepted; intentionally excluded; unresolved/not yet investigated. These statuses are not interchangeable.

A source register entry does not establish a complete model. A model record does not establish implementation. A passing software test does not establish scientific validation. Owner acceptance is a separate governance decision.

## Completion rule

The catalogue is complete only when every consequential item in the Whole-Game Systems Integration Blueprint's scientific domain inventory is linked to a model record, explicit boundary condition, documented omission or unresolved work item, with source evidence and validation appropriate to its claims. The initial records in this v0.1 set do not satisfy whole-game closure.
