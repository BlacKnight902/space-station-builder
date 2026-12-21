# SCI-REL-001 — Reliability, Hazard, Fault Detection and Recovery Model

**Status:** Specified · implementation not started · scientific validation open  
**Owner:** Environment for physical component/system state; Civilization for qualified personnel, authority and response; World coordinates exchange  
**Dependencies:** SCI-STR-001, SCI-ORB-001, SCI-PWR-001, SCI-THM-001, SCI-ATM-001, SCI-WAT-001, SCI-WST-001, SCI-HUM-001, SCI-OBS-001, HIC-001, RSA-001  
**Resolution:** component capability and system-level hazard/fault networks.

## 1. Purpose

Represent reliability as the ability of a system to perform a required function under stated conditions, not merely a component health percentage. Distinguish component condition, functional capability, availability, failure, detection, isolation, diagnosis, repair, verification and restoration. Redundancy does not guarantee resilience when components share power, cooling, software, location, operators or other common causes.

## 2. Evidence

- NASA reliability guidance identifies fault detection, isolation and recovery (FDIR) as a system design discipline and warns against assuming every fault can be handled identically: https://swehb.nasa.gov/spaces/SWEHBVC/pages/71041237/8.02%2B-%2BSoftware%2BReliability (E2 guidance).
- NASA software/system requirements describe detection, isolation and recovery to safe or degraded-stable states, with redundancy and robustness for faults that cannot be fully recovered: https://swehb.nasa.gov/spaces/SWEHBVD/pages/171508207/HR-37%2B-%2BFault%2BRecovery (E2 guidance).
- NASA-STD-5019 fracture control and NASA-STD-5009 NDE establish that some structural failures require specialized prevention, inspection and probability-of-detection evidence: https://standards.nasa.gov/standard/NASA/NASA-STD-5019 and https://standards.nasa.gov/node/249.

Failure rates and repair-time distributions are component/configuration-specific. They must not be invented from a generic “reliability” statistic.

## 3. State representation

For each component:
- Functional role and required service.
- Condition/degradation state and known damage.
- Operating mode, load, environment and duty cycle.
- Capability envelope and current derating.
- Failure modes and associated effects.
- Detectability and available diagnostic observations.
- Isolation boundaries and dependencies.
- Maintenance requirements, tools, spares, skill, access and time.
- Qualification, inspection and restoration state.

For each system: service demand, required capacity, available capacity, topology, redundancy, common-cause groups, degraded modes, hazard controls and minimum safe service.

## 4. Model form

Begin with explicit failure-mode and effects analysis and fault-tree/event-tree structures. For a required function, availability is determined from actual topology and component states, not by averaging health percentages. Series systems fail when a required path fails; parallel redundancy only survives if a valid independent path remains and shared dependencies remain available.

Probabilistic failure models may use hazard rate (lambda(t)), reliability (R(t)=exp(-int_0^tlambda(	au)d	au)), and repair/availability models only where the failure-time distribution and operating conditions are supported by data. A constant exponential failure rate is not assumed by default. Condition-based degradation and deterministic scenario faults are acceptable initial models when empirical rates are absent, provided the game labels their uncertainty and does not imply statistically calibrated risk.

Failure is distinct from detection. A component can fail before an observation reveals it. Detection probability, false alarm, missed detection, diagnostic latency and sensor failure are explicit observation properties. Isolation changes topology/capability; it does not repair the failed component.

Repair is a task requiring competent labour, access, tools, spare materials, safe conditions and elapsed time. Completion of repair work does not automatically restore service: inspection/test/commissioning is a separate transition where applicable.

## 5. Inputs and outputs

Inputs: component state, operating load, environment, damage/hazard events, topology, monitoring capability, maintenance schedules, labour/skill, spares, tools, access, authority and procedures.

Outputs: component failure/degradation; system capability and availability; fault alarms and confidence; isolation options; hazard propagation; repair tasks; residual risk; restoration/test status; and uncertainty.

## 6. Hazard-control lifecycle

For each hazard: identify initiating event; characterize severity and likelihood evidence; identify preventive controls; detect; protect/contain; isolate; respond; recover; verify restoration; and record residual risk. A risk score is a decision aid, not a physical state. Severity and probability scales must be defined and never multiplied into an apparently precise value without a defensible method.

Include common-cause failure, cascading failures, latent failures, maintenance-induced faults, human error, loss of monitoring, inaccessible equipment, unavailable spares and degraded emergency response.

## 7. Causal integration

Physical failure consequences occur in the owning subsystem: power loss in SCI-PWR-001, heat loss in SCI-THM-001, atmosphere loss in SCI-ATM-001, water contamination/loss in SCI-WAT-001, pressure breach in SCI-STR-001/SCI-ATM-001. Civilization supplies qualified human response, not direct physical repair. World sequences immutable offers/results. Mission Control commands remain on the shared validated gateway. Observations are governed by SCI-OBS-001.

## 8. Uncertainty and omissions

Do not claim quantitative failure probability without component-specific evidence. The initial game may use deterministic failure scenarios, condition thresholds and sourced maintenance intervals while probabilistic calibration is pending. Full reliability block diagrams at every wire/fastener level may be omitted if shared dependencies, service capability, fault propagation and repair consequences are retained.

## 9. Verification and validation

Verification: series/parallel network cases; common-cause failure; latent and undetected faults; sensor false/missed alarm; isolation containment; repair prerequisites; interruption/resumption; verification after repair; degraded-mode capacity; no capability from failed dependencies; deterministic fault replay and persistence.

Validation: compare selected failure modes and maintenance processes with component engineering data, published flight/ground reliability evidence, inspection standards and operational lessons. Validate only failure modes in the declared configuration and environment. Perform fault-tree sensitivity, diagnostic coverage and uncertainty assessment.

**Acceptance gate:** system capability must derive from physical component state and dependencies; fault detection must not be omniscient; repairs require actual resources/qualified labour; and failure probabilities must be empirically supported or explicitly uncalibrated.

## 10. Status

Specified at model-contract level. Existing wear, maintenance and breach mechanics are partial implementation abstractions and do not yet establish a complete reliability/safety model.

## Research refinement — biofilm and advanced recovery equipment failure modes — 21 December 2026

NASA's 2026 biofilm research documents flow-path clogging, equipment damage and reduced water-recovery efficiency, while comparing multiple mitigation techniques under smaller-scale ISS-like test conditions (SRC-WAT-003, SRC-WAT-004). NASA's proposed Aeration Module is still in development and evaluates compatibility with existing recovery systems (SRC-WAT-002). NASA's S-Bosch model identifies carbon/graphite deposition, reduced reactor void volume and permeability, and catalyst degradation as process-specific concerns (SRC-ATM-003).

Where corresponding equipment is available to the player, include biofilm-related restriction/fouling, treatment derating, detection latency, maintenance and residual-risk consequences. For advanced carbon-forming reactors, include deposition, catalyst degradation and process-path restriction only when the relevant technology is implemented. Do not assign failure probabilities without component-specific evidence. Detection, isolation, cleaning/repair and verification after restoration remain separate lifecycle steps.

**Scope restraint:** the current reliability kernel's generic dependency and common-cause logic does not yet constitute a validated fouling or reactor-degradation model. These are future domain refinements, not evidence that such behaviour is implemented.


## Research refinement — agricultural compartment containment and shared-service failures — 21 December 2026

Where greenhouse zoning is implemented, reliability analysis must distinguish local containment from shared infrastructure dependencies.

- Local failures may include fan/pump failure, valve misposition, sensor drift, lighting failure, nutrient-delivery blockage, filter/scrubber exhaustion, contamination or loss of compartment control.
- Isolation can limit contaminant or atmosphere transfer only if the relevant boundaries, valves and bypass paths actually support it. A displayed “isolated” state must correspond to physical topology and equipment capability.
- Compartments may still share power buses, thermal rejection, water preparation, nutrient supply, waste processing, data/control or maintenance access. Those shared dependencies create common-cause or cascading failure paths.
- Detection, diagnosis, isolation, degraded operation, repair and requalification remain separate. A failed sensor may conceal a deteriorating compartment; isolation may protect other zones while reducing available growing capacity.
- Do not assign crop-disease or ethylene failure probabilities from the existence of these mechanisms. Rates and thresholds require configuration-specific evidence.

This is an architectural failure-analysis requirement, not a claim that compartment isolation or automated containment is currently implemented in SSB.
