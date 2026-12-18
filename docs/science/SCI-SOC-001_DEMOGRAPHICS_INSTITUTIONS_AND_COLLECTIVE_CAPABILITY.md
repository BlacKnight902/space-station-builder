# SCI-SOC-001 — Demographics, Institutions and Collective Capability Model

**Status:** Specified · implementation not started · scientific validation open  
**Owner:** Civilization  
**Dependencies:** SCI-HUM-001, SCI-MFG-001, SCI-OBS-001, HIC-001; Environment supplies resource, facility and hazard constraints  
**Resolution:** individuals as primary units; households, teams and institutions are explicit relations and organizations.

## 1. Purpose

Represent how individuals form households, teams and institutions; how population composition changes; and how collective capability emerges from people, skills, health, time, knowledge, resources, authority and relationships. Institutions must not generate labour, research, production or resilience without actual people and material capability.

The model is descriptive, not prescriptive. It must not assume one political system, culture, family structure or social hierarchy is universal or optimal.

## 2. Evidence basis

Demographic projections require age-structured accounting of births, deaths and migration, with uncertainty in fertility and mortality assumptions. The UN World Population Prospects methodology provides a reference framework for population components and projection uncertainty: https://population.un.org/wpp/ (E1/E2 demographic methodology, with applicability to small isolated settlements requiring care). Human capability and crew performance constraints must remain grounded in SCI-HUM-001 and NASA human-system standards rather than generic productivity assumptions.

Institutional performance, trust, legitimacy, culture and cooperation are context-dependent social phenomena. Their model forms and parameterization require relevant peer-reviewed evidence and scenario-specific calibration; they are not universal physical constants.

## 3. State variables

Individual records remain authoritative and include age/life stage, health, skills, qualifications, knowledge, relationships, household membership, institutional roles, preferences and availability. Group records include membership, purpose, rules, authority, resources, facilities, procedures, institutional memory, training pipeline, succession and current capability.

Population state includes cohort counts by relevant age/life-stage categories, births, deaths, arrivals, departures, and uncertainty. Avoid demographic aggregates that erase individuals when the accepted architecture requires person-level identities.

Institutional capacity is computed from available qualified people-hours, equipment/facilities, materials, energy, information and valid authority. A department label alone creates no capacity.

## 4. Model form

Population accounting:
[
N_{t+1}=N_t+B_t-D_t+I_t-E_t
]
where births, deaths, immigration and emigration are explicit individual creation/retirement/transfer events. For age-structured forecasts, cohort transitions use age-specific rates or explicit individual-level events. Fertility and mortality parameters must be sourced, population-specific and uncertain; do not extrapolate modern Earth demographic rates to a tiny isolated station without justification.

Institutional task capacity:
[
C_{mathrm{task}} le min(C_{mathrm{qualified labour}}, C_{mathrm{equipment}}, C_{mathrm{materials}}, C_{mathrm{energy}}, C_{mathrm{information}}, C_{mathrm{authority}}).
]
This bottleneck form is an operational capacity bound, not a complete theory of institutions. Actual assignments, absences, rest, training, conflicts, access and coordination determine realizable output.

Education and skill development require qualified mentors/instructors, time, practice, materials, assessment and demonstrated competence. Institutional memory requires recorded knowledge, redundancy of qualified people, training and accessible records. Succession is a process, not an automatic title transfer.

## 5. Inputs and outputs

Inputs: individual life/health state; arrivals/departures; household and relationship changes; education/training; task results; institutional rules and authority; resource/facility constraints; observations and communications; and external resupply/mission boundary.

Outputs: population structure; household/team/institution membership; qualified coverage; collective capability; education and succession state; cooperation/conflict events; institutional resilience; and forecasts with uncertainty.

## 6. Causal integration

- Health and life-stage changes use SCI-HUM-001.
- Skills/qualifications govern work and manufacturing under SCI-MFG-001.
- Physical facilities, energy and materials constrain institutions through Environment snapshots.
- Communications and measurement latency shape what institutions know.
- Relationships, trust and conflict affect coordination but do not alter physical resource balances without a causal action.
- Governance and policy issue commands through the shared Mission Control/command gateway.

## 7. Uncertainty and omissions

A full simulation of every conversation, legal process, cultural norm, geopolitical actor or macroeconomic mechanism is not required. However, the abstraction must preserve population change, individual agency, household/team formation, actual labour capacity, skill transmission, authority, institutional memory, cooperation/conflict and succession where those affect the game.

Small-population demographic forecasts are highly sensitive to individual events. Avoid false precision in percentage rates. Fertility, pregnancy, birth outcomes and child development must not be modelled as deterministic or clinically certain without strong evidence and owner-approved scope. Generational development requires dedicated research and review.

## 8. Verification and validation

Verification: exact population ledger; no duplicate identities; valid household/institution membership; capacity never exceeds available qualified labour/resources; training consumes time and has prerequisites; authority and succession transitions are valid; knowledge access and communication delays respected; and deterministic replay.

Validation: compare demographic submodels against suitable demographic methods and data while explicitly addressing small-population limits. Validate institutional/work-capacity mechanisms with relevant empirical studies or calibrated scenarios, not anecdotal universal rules. Use sensitivity analysis and scenario ensembles for small-population uncertainty.

**Acceptance gate:** institutions must be composed of people and real capability; population changes must be explicit; skills and authority must be earned/assigned through valid processes; uncertainty must be visible; and social outcomes must not be encoded as a universal political prescription.

## 9. Status

A pure institutional capacity kernel now bounds task throughput by the minimum of qualified people-hours, equipment, materials, energy, information and authority. A separate population ledger accounts explicit births, deaths, arrivals and departures. These are accounting primitives only: no fertility/mortality rates, social behaviour or institutional performance claims are calibrated, and neither kernel is integrated into Civilization state.

Specified at model-contract level. Existing population, household, relationship and institution systems are partial foundations, not a validated demographic/institutional capability model.
