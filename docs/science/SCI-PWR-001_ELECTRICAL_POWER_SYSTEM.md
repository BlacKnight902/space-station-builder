# SCI-PWR-001 — Electrical Power Generation, Storage and Distribution

**Status:** Specified; integer-only solar-array conversion, aggregate bus allocation and battery energy ledger implemented on branch `science/orbital-illumination-v1` · 18 December 2026  
**Owner:** Environment. World retains deterministic orchestration; Mission Control owns commands and policy, not physical electrical state.  
**Dependencies:** SCI-ORB-001 for available solar-array generation; SCI-THM-001 for battery/electronics thermal consequences.  
**Evidence:** E1/E2 engineering principles; selected technology parameters remain mission/design-specific and must be sourced individually.

## 1. Purpose and player decisions

Model the station electrical system as a finite physical service, not a scalar “powered” flag. The model must let the player choose generation capacity, storage, redundancy, distribution topology, reserve policy and load priorities, while exposing shortages and their causal origins.

## 2. Boundary and ownership

Environment owns:
- Generators and their physical operating envelopes.
- Batteries, state of charge, usable capacity, power limits, charge/discharge efficiency and degradation.
- Buses, converters, protection, switches, feeders and distribution capacities.
- Loads, operating modes, priority classes, minimum service and shed/restart rules.
- Electrical energy accounting and electrical losses.

External Environment supplies orbital/illumination boundary data. SCI-ORB-001's ideal array output is an upstream generation potential, not yet station-bus power. Production integer-only modules now (a) convert already incident plane irradiance (mW/m²), active cell area (cm²) and efficiency (permille) into milliwatts, and (b) allocate bus power to loads through aggregate path capacity/efficiency, charge/discharge a bounded battery store, and close an energy ledger in mJ. They do not calculate upstream orbital/illumination geometry or represent a complete multi-bus network. Civilization supplies frozen demand requests from people and activities; it does not mutate electrical equipment. World orders the update and commits the result.

## 3. Quantities and units

- Power: W (instantaneous rate of energy transfer).
- Energy: J or Wh, with explicit conversion (1\,Wh=3600\,J). Do not mix them.
- Voltage: V; current: A; resistance: Ω; capacity: W or A as applicable.
- Battery stored energy: J, plus state-of-charge fraction or integer permille.
- Time: simulation seconds for energy integration; any one-minute World tick must be represented as exactly 60 s in this model.
- Efficiency and availability are dimensionless [0,1].
- All power/energy terms must be signed or explicitly typed as input, output, storage, loss or unmet demand. Integer conversion routines retain fractional remainders across steps; rounding residuals are part of the energy ledger.

## 4. Physical model

### 4.1 Generation

Each generator publishes potential output and delivered output separately:
[
P_{delivered}=P_{potential}\,f_{condition}\,f_{temperature}\,f_{orientation}\,f_{degradation}
]
Only factors actually specified for the generator may be applied. SCI-ORB-001 supplies incident solar flux and ideal array output. Cell temperature, radiation ageing, wiring, MPPT and conversion losses must be added as explicit model factors before calling it station-bus power.

### 4.2 Loads and distribution

A load request defines requested power, minimum safe power, priority, operating mode, connection node and allowable interruption. A distribution path defines capacity, efficiency/loss, protection state and connectivity. The delivered power is limited by generation/storage, path capacity, protection and deterministic allocation policy.

Do not claim a consumer is powered merely because station generation exceeds aggregate demand. A disconnected consumer, failed feeder, open switch or overloaded converter can prevent delivery.

### 4.3 Storage

For a battery with stored energy (E), capacity (E_{max}), charge efficiency (eta_c), discharge efficiency (eta_d), charge power (P_c), discharge power (P_d), and step (Delta t):
[
E_{t+1}=E_t+\eta_c P_c\Delta t-\frac{P_d\Delta t}{\eta_d}
]
subject to (0\le E\le E_{max}), charge/discharge power limits, temperature limits, state-of-charge limits, and charge/discharge exclusivity unless the selected chemistry/system explicitly supports a more detailed operating mode. Clamping at a capacity limit must account for rejected/unused energy; energy may not disappear.

A battery cannot supply more energy than stored or more power than its discharge limit. Battery state is not “percentage charge” alone: usable capacity, power capability, ageing, temperature and fault state matter.

### 4.4 Allocation and load shedding

Use explicit deterministic policy:
1. Preserve life-critical and safety loads within validated operating limits.
2. Honour minimum power and declared priority tiers.
3. Allocate remaining service according to a documented rule (priority, proportional, or scheduled).
4. Shed loads only through explicit state transitions and events.
5. Record unmet demand, the limiting upstream cause, duration and affected consumers.

The exact allocation algorithm is a model decision and must be independently tested for order invariance. Do not let dictionary iteration decide who receives power.

## 5. Conservation/accounting

For each interval:
[
E_{generation}+E_{storage,discharged}+E_{imports}
=E_{loads}+E_{storage,charged}+E_{distribution,loss}+E_{conversion,loss}+E_{curtailed}
]
Battery energy change is reconciled separately. No generation, load, loss, curtailment or storage change may be unaccounted. Electrical energy dissipated as heat is an input to SCI-THM-001 with an explicit component heat fraction; it must not be counted twice.

## 6. Degradation, reliability and safety

Model, as evidence and scope require:
- Array degradation and loss of strings/cells.
- Battery capacity fade, resistance/power fade, cycle/calendar ageing, temperature dependence and state-of-charge operating limits.
- Overcharge, over-discharge, short circuit, isolation, thermal runaway/fire hazards and protection trips.
- Converter/bus/feeder failure, voltage/current limits, overload, fault isolation and restart.
- Redundancy and common-cause failures; redundancy is not perfect if components share a bus, thermal zone, controller or environment.

Technology chemistry and parameters must be chosen per equipment record. Do not use one generic battery curve for all chemistries.

## 7. Observability and player-facing decisions

Mission Control may expose:
- Generation potential versus delivered bus power.
- Bus voltage/current where modelled.
- Battery stored/usable energy, state of charge, charge/discharge power and health.
- Load requests, delivered power, unmet power and priority.
- Feeder capacity, outages, isolation and losses.
- Forecast reserve and uncertainty, with assumptions and time horizon.
- Root cause of a shortage (eclipse, array incidence, degraded generation, storage limit, overload, disconnected path, failed converter or competing demand).

Knowledge/observation must be separated from authoritative electrical state.

## 8. Validation cases

- Unit/dimension checks for W, J, Wh, V and A.
- Conservation of energy over every step, including conversion and distribution losses.
- No battery overcharge, over-discharge or power-limit violation.
- Charge/discharge efficiency tests with analytical energy results.
- Solar input follows SCI-ORB-001 and eclipse zeroes direct array generation.
- Disconnected or isolated consumers receive no service.
- Deterministic allocation is independent of input dictionary order.
- Priority and minimum-service guarantees hold.
- Fault isolation prevents current/service through an isolated path.
- Load shedding and restoration are causal and reproducible.
- Save/load continuation preserves energy ledgers.
- Reference comparisons against a selected flight/engineering system only after chemistry, topology and operating conditions are matched.

Synthetic tests verify code against the specification. They do not validate a chosen battery chemistry or real spacecraft design.

## 9. Sources and claims

1. NASA Small Spacecraft Systems Virtual Institute, *State-of-the-Art: Power Systems* (2026), describes EPS as generation, storage and distribution, with photovoltaic/RTG generation, battery storage and PMAD: https://www.nasa.gov/smallsat-institute/sst-soa/power-subsystems/
2. NASA Science, *Basics of Space Flight, Chapter 11: Onboard Systems*, describes photovoltaic generation, main-bus distribution, load switching, battery charging in sunlight and discharge during eclipse: https://science.nasa.gov/learn/basics-of-space-flight/chapter11-3/
3. NASA, *New Solar Arrays to Power NASA's International Space Station Research*, provides an operational example of orbital-day generation and storage for eclipse: https://www.nasa.gov/missions/station/new-solar-arrays-to-power-nasas-international-space-station-research/
4. NASA NTRS, *International Space Station Lithium-Ion Battery Status*, documents ISS battery replacement, design life, depth-of-discharge and eclipse charge/discharge context: https://ntrs.nasa.gov/citations/20200000004
5. NASA Engineering and Safety Center, RP-06-108, *Design, Development, Test, and Evaluation Considerations for Safe and Reliable Human Rated Spacecraft Systems*, discusses EPS energy balance, worst-case and end-of-life design: https://ntrs.nasa.gov/citations/20080019636

## 10. Explicit omissions and triggers

- Circuit-level switching transients, electromagnetic compatibility and detailed power electronics: aggregate converter/bus models initially; revisit when fault or voltage quality gameplay requires it.
- Cell electrochemistry: chemistry-specific aggregate battery performance maps initially; revisit if battery design/manufacturing is player-controlled.
- Detailed thermal runaway propagation: safety/thermal hazard model with conservative envelopes initially; revisit when battery chemistry and fire response become gameplay.
- AC waveform and harmonics: DC bus model for initial station electrical system; revisit if AC distribution is introduced.
- Full wiring harness and connector physics: feeder capacity/resistance/reliability aggregate; revisit when construction scale makes topology/repair meaningful.

## 11. Status

Specified; production integer modules implement array conversion from supplied incident flux (`godot/sim/environment/solar_power.gd`), one aggregate bus and battery/load accounting (`godot/sim/environment/electrical_power.gd`). Tests: `godot/tests/suites/test_solar_power.gd` and `godot/tests/suites/test_electrical_power.gd`. The modules implement deterministic priority load allocation, per-load path capacity/efficiency, battery charge/discharge limits and an energy ledger. These modules are not yet integrated into Environment/World. Multi-bus topology, circuit protection/fault isolation, voltage/current dynamics, chemistry-specific ageing, thermal coupling, system reliability, independent engineering reference validation and owner acceptance remain open. SCI-PWR-001 cannot be closed until SCI-ORB-001 is integrated or its outputs are provided through a validated boundary, SCI-THM-001 receives waste heat, and a defined reference electrical architecture is selected.

## Research refinement — power-system trade-offs in advanced oxygen recovery — 21 December 2026

NASA's 2026 system-of-systems oxygen-recovery study explicitly compares recovery technology in the context of full ECLSS resource performance, system complexity and mission-level mass demand (SRC-ATM-002). This supports the existing requirement that advanced life-support technologies be evaluated against the station power system rather than rewarded solely for a higher oxygen-recovery fraction.

When advanced Sabatier/RWGS/Bosch or hydrogen-recovery processes become player-operable, their parameter profiles must include evidence-backed electrical loads, operating duty, startup/shutdown behaviour and any auxiliary loads. Compare recovered oxygen and consumable savings against electrical demand, equipment mass, thermal rejection, maintenance and reliability. Do not assign a numeric load from the cited system-level presentation; obtain process-specific measured or qualified data first.

**Scope restraint:** this is an interface and technology-evaluation requirement. It does not justify detailed reactor simulation or additional power-management gameplay before such equipment is available to the player.
