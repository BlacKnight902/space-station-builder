# EVD-001: Scientific Evidence and Uncertainty Register

**Version:** 0.1.0 · **Status:** Draft baseline; domain coverage and source-to-claim records are incomplete.  
**Authority:** Whole-Game Systems Integration Blueprint, owner-accepted scientific realism standard, 18 December 2026.

## Purpose

Prevent SSB from presenting assumptions, extrapolations, game tuning or software tests as established science. Every consequential scientific claim and parameter must be traceable to evidence, conditions and uncertainty.

## Evidence classes

- **E1 — Established science:** repeatedly observed or strongly supported physical/biological principles, with an applicable source and operating regime.
- **E2 — Demonstrated engineering:** measured/tested capability under specified engineering conditions. It does not automatically generalize beyond those conditions.
- **E3 — Plausible extrapolation:** defensible extension beyond direct evidence; assumptions and uncertainty must be explicit.
- **E4 — Unresolved research:** material disagreement, missing data or unvalidated model.
- **E5 — Speculation:** hypothetical future capability or unknown physics; never presented as established.

Evidence class is assigned to a claim, not to an entire document or subsystem. A test passing does not upgrade a claim's evidence class.

## Source quality and traceability

Each claim record must include:
- Claim ID and exact claim.
- Model IDs and affected decisions.
- Source title, author/agency, publication date, version/DOI/URL, page/section/table or dataset identifier.
- Source type: primary measurement, peer-reviewed synthesis, engineering test/standard, operational record, or secondary explanation.
- Applicable conditions and operating envelope.
- Parameter value, unit, uncertainty and provenance where relevant.
- Known limitations, conflicts and contrary evidence.
- Evidence class and reviewer/status.

Prefer primary data, authoritative technical standards and peer-reviewed literature. Secondary explanations may orient research but should not be the sole support for consequential parameters.

## Uncertainty categories

Keep separate:
1. Measurement uncertainty.
2. Parameter uncertainty.
3. Numerical/discretization error.
4. Model-form/structural uncertainty.
5. Forecast/initial-state uncertainty.
6. Operational/availability uncertainty.
7. Gameplay abstraction or tuning uncertainty.

Do not combine them into one confidence number without a documented method. Forecast confidence is not physical truth.

## Initial traceable claims for ORB-ILL-001

| Claim | Source | Supported statement | Class / limitation |
|---|---|---|---|
| Nominal total solar irradiance is 1361 W/m² | Prša et al. (2016), IAU 2015 Resolution B3, DOI 10.1088/0004-6256/152/2/41 | Nominal solar conversion constant used as a defined reference value | E1 reference convention; not an invariant measured Sun |
| Solar irradiance varies | NASA GSFC Solar Irradiance Science, https://earth.gsfc.nasa.gov/climate/projects/solar-irradiance/science | Space measurements show variability; TSIS-1 reported 1361.6 ± 0.3 W/m² for 2019 solar minimum and approximately 0.1% solar-cycle variation | E1; time-varying irradiance excluded from ORB-ILL-001 v0.1 |
| Eclipse shadows include umbra and penumbra | NASA Science, https://science.nasa.gov/eclipses/geometry/ | Finite source and occulting body produce total and partial occultation regions | E1 geometry; NASA page explains eclipse geometry, while ORB-ILL-001 implements a spherical ray approximation |
| Coordinate frames require axes and origin | NASA/JPL NAIF SPICE Definitions, https://naif.jpl.nasa.gov/pub/naif/self_training/individual_docs/16_frames_and_coordinate_systems.pdf | Position/orientation values require declared reference frame and center | E1 engineering convention; exact mission frame/time transformations remain upstream |

## Mandatory rule

A parameter without traceable provenance is provisional. If a source does not support the precise claim or operating regime, narrow the claim, downgrade its evidence class or mark it unresolved. Never invent a citation, precision, calibration result or validation outcome.

## Scope still open

This v0.1 baseline establishes evidence discipline and the first orbital-illumination source entries. It does not yet contain a populated evidence register for every orbital, structural, life-support, human, agricultural, research, economic or governance model. Those entries are mandatory before whole-game scientific closure.
