# SCI-THM-001 — Spacecraft and Habitat Thermal Model

**Status:** Specified; integer thermal-node/radiation/conduction production module implemented on branch `science/orbital-illumination-v1` · 18 December 2026  
**Owner:** Environment. External Environment supplies solar/orbital/planetary boundary conditions.  
**Dependencies:** SCI-ORB-001 for solar geometry and eclipse; SCI-PWR-001 for component electrical dissipation; structure/material model for thermal capacitance, conductance and optical properties.  
**Evidence:** E1/E2 established heat-transfer laws and spacecraft thermal engineering methods; all equipment/material parameters require traceable source data.

## 1. Purpose and player decisions

Thermal state is a physical consequence of external illumination, planetary heating, internal equipment/crew heat, thermal mass, insulation, conductive paths and radiator capability. The model must support decisions about radiator area/orientation, insulation, equipment placement, heat transport, power allocation, heater use and safe operating schedules.

A scalar “temperature” without heat storage, sources, paths and rejection capacity is not a thermal model.

## 2. Boundary and ownership

Environment owns station thermal nodes, thermal connections, radiators, heaters, heat sources, thermal storage and temperature-dependent equipment constraints. External Environment supplies solar irradiance, eclipse, central-body/planetary albedo and infrared boundary conditions. Civilization supplies crew occupancy/activity heat as a frozen aggregate demand/source; it does not own physical thermal state. World preserves existing tick ordering and commits thermal results. Mission Control observes temperatures, forecasts and uncertainty, and issues commands through the shared gateway.

## 3. State variables and units

- Temperature (T): kelvin (K), absolute.
- Heat transfer rate (Q): watts (W).
- Thermal energy (U): joules (J).
- Thermal capacitance (C): joules per kelvin (J/K).
- Thermal conductance (G): watts per kelvin (W/K).
- Area: m²; emissivity/absorptivity/view factor: dimensionless [0,1].
- Stefan–Boltzmann constant: (\sigma=5.670374419\times10^{-8}\,W\,m^{-2}\,K^{-4}).
- Time step: seconds; one SSB minute is exactly 60 seconds.
- All boundary fluxes, surface normals and view factors must be defined in the same reference frame and epoch.

## 4. Thermal network model

Represent the station as physically meaningful thermal nodes: equipment, compartments, structural zones, radiators, batteries and other components whose temperatures have distinct operating limits. Nodes exchange heat through explicit thermal conductances. Do not use render meshes as thermal state. A first integer-only production module now stores thermal energy in mJ, derives temperature in mK, applies aggregate inter-node conductance, computes net radiative exchange with a bounded integer Stefan–Boltzmann approximation, and reports operating-limit violations without clipping. Its current numerical envelope is 0–500 K, radiator area up to 100 m² per node, and a 0.01 K internal temperature quantum for the radiative fourth-power calculation; the quantization/truncation error must be compared against each model's decision tolerance. It is not yet integrated into Environment/World.

For node (i):
[
C_i\frac{dT_i}{dt} =
Q_{solar,i}+Q_{albedo,i}+Q_{planetIR,i}+Q_{internal,i}
+\sum_j G_{ij}(T_j-T_i)-Q_{rad,i}-Q_{other,i}
]

A first-order discrete model may use a bounded/implicit update; explicit Euler is acceptable only when its stability/error envelope is established for the chosen time step, node capacitances and conductances. Numerical instability must not be disguised by clipping temperatures.

### 4.1 Direct solar absorption

[
Q_{solar}=\alpha_s S(d) A_{proj} f_{sun}
]
where (\alpha_s) is solar absorptivity, (S(d)) is incident solar irradiance from SCI-ORB-001, (A_{proj}) is projected area normal to the Sun, and (f_{sun}) is the visible solar fraction.

### 4.2 Planetary albedo and infrared

Albedo heating depends on solar irradiance at the planet, planetary reflectance/albedo, geometry, surface orientation and the node's view factor to the illuminated planet. Planetary infrared heating depends on planetary thermal emission, spectral/IR absorptivity and view factor. These are not interchangeable with direct sunlight and must not be omitted for low orbits when consequential.

For the first model boundary, the external environment may supply time-tagged incident albedo and planetary IR flux at the station surface, with geometry/view-factor provenance. This is a boundary condition, not an assumption that those fluxes are zero.

### 4.3 Internal heat generation

Internal heat sources include electrical losses and component dissipation from SCI-PWR-001, crew metabolic heat, lighting, machinery, chemical/biological processes and heaters. Each source declares the fraction of input energy converted to heat and its destination node. Mechanical work or exported energy must not be counted as local heat unless dissipated there.

### 4.4 Conduction and internal exchange

[
Q_{ij}=G_{ij}(T_j-T_i)
]
Conductive/convective aggregate links require a physical path and a defined conductance. Internal atmosphere convection may be represented by an effective conductance or zone model. External vacuum does not support ordinary convective heat transfer; do not apply Earth-like ambient convection to exposed spacecraft surfaces.

### 4.5 Radiative rejection

For a radiator exchanging radiation with an effective sink:
[
Q_{rad}=\epsilon\sigma A F(T^4-T_{sink}^4)
]
where emissivity (\epsilon), radiator area (A), effective view factor (F), radiator temperature (T) and sink temperature (T_{sink}) are explicit. A radiator pointed at a warm planet, Sun or another station surface cannot be treated as if it sees unobstructed deep space. Use view factors and external radiative loads.

### 4.6 Thermal storage and control

[
\Delta U=C\Delta T
]
Heaters, louvers, pumps, heat pipes, fluid loops and phase-change storage are equipment with power, capacity, failure and maintenance constraints. They cannot create or destroy energy. Control logic must respect temperature limits, response times, sensor uncertainty and available power.

## 5. Coupling and conservation

For each node and interval:
[
U_{t+1}-U_t=E_{absorbed}+E_{internal}+E_{conducted,in}-E_{radiated}-E_{conducted,out}-E_{exported}
]
Internal conduction transfers cancel when the whole station is summed. Electrical power dissipated as heat is accounted once. Solar energy converted to electricity and solar energy absorbed as heat must be separated by the array/material energy partition. No unexplained temperature reset or instantaneous equilibration.

## 6. Operating limits and failures

Each node/equipment record must define:
- Survival and operating temperature ranges.
- Temperature-dependent performance or derating.
- Sensor location, accuracy, response and failure state.
- Thermal inertia and response times.
- Insulation and radiator condition/degradation.
- Heater/cooler power draw and control policy.
- Overheat, freeze, thermal cycling and thermal-gradient failure criteria.
- Isolation, safe shutdown, recovery and maintenance actions.

Unknown limits are unresolved, not guessed from a generic human comfort range.

## 7. Player-facing information

Mission Control reports actual sensor readings separately from modelled hidden state, forecast temperature/range, confidence, rate of change, heat source/sink attribution, radiator capacity, heater demand, thermal margin and likely consequences. The player can change heat-producing schedules, power priorities, radiator orientation/availability, insulation, equipment placement and thermal-control hardware.

## 8. Validation cases

- Dimensional/unit checks for every heat-flow term.
- Zero-source/zero-gradient equilibrium.
- One-node radiation-only equilibrium against analytical Stefan–Boltzmann solution.
- Direct solar heating scales with projected area, absorptivity, irradiance and eclipse fraction.
- Radiator rejection increases with temperature and area as predicted.
- Planet-view-factor changes affect absorbed planetary radiation.
- Conduction conserves total energy between two isolated nodes.
- Whole-system energy balance closes within documented numerical tolerance.
- Thermal capacity prevents instantaneous temperature jumps.
- Stable response under worst-case step sizes and high conductance.
- Power loss disables powered thermal equipment and produces plausible consequences.
- Save/load continuation reproduces the same thermal state under the accepted numeric policy.
- Reference comparisons use a documented spacecraft/habitat thermal case with matched geometry, optical properties, heat loads and operating conditions.

Synthetic tests verify the implementation against equations. They do not validate a spacecraft design without independent data.

## 9. Sources and claims

1. NASA Small Spacecraft Technology State of the Art, Chapter 7, *Thermal Control* (2024), describes solar, albedo, planetary IR, internal generation, stored heat and radiative rejection balance, and thermal technologies: https://www.nasa.gov/smallsat-institute/sst-soa/thermal-control/
2. NASA NTRS, *A Smoothed Eclipse Model for Solar Electric Propulsion Trajectory Optimization* (2017), provides finite-disc eclipse geometry for incident solar availability: https://ntrs.nasa.gov/citations/20170003689
3. NASA NTRS, *Spacecraft Thermal Control* technical material, documents Stefan–Boltzmann radiation, radiator area/emittance and insulation effects: https://ntrs.nasa.gov/citations/20010091676
4. NASA NTRS, *Thermal Control* and spacecraft design reference, including steady-state heat balance examples: https://ntrs.nasa.gov/citations/19980004694

## 10. Explicit omissions and triggers

- Full CFD and local fluid dynamics: lumped nodes/effective conductances initially; revisit when local gradients alter safety, crops, equipment or decisions.
- Finite-element thermal stress: temperature limits and aggregate structural coupling initially; revisit for fatigue/thermal deformation gameplay.
- Spectral radiative transfer and wavelength-resolved material behaviour: broadband solar/IR absorptivity/emissivity initially; revisit when material/coating selection requires it.
- Detailed fluid-loop hydraulics and phase-change microphysics: equipment capacity/efficiency maps initially; revisit when the player designs these systems.
- Fine-grained spacecraft surface mesh/view factors: explicit aggregate radiator/surface view factors initially; revisit for articulated station geometry or shadowing decisions.
- External atmospheric convection: omitted for vacuum orbital environments; reopen for atmospheric flight or a body with a meaningful atmosphere.

## 11. Status

Specified at aggregate network-model level. Integer-only production code exists in `godot/sim/environment/thermal_network.gd` for thermal-energy state updates, aggregate conduction and bounded radiative exchange (0–500 K; up to 100 m² radiator area per node; 0.01 K radiative calculation quantum). The module is not yet integrated into Environment/World. Tests: `godot/tests/suites/test_thermal_network.gd`. Verification is pending latest CI. No independent scientific validation or owner acceptance is claimed. This model must be connected to SCI-ORB-001 and SCI-PWR-001 before claiming an integrated orbit-to-thermal-to-power chain.

## Research refinement — process heat and thermal integration for oxygen recovery — 21 December 2026

NASA's S-Bosch modelling work includes reactor energy balances, temperature-dependent reaction kinetics, carbon deposition and catalyst degradation (SRC-ATM-003). The 2026 system-of-systems study also evaluates oxygen recovery as part of the complete ECLSS rather than an isolated component (SRC-ATM-002).

For any future player-operable high-temperature recovery process, define process heat input, thermal storage, heat rejection, operating temperature envelope, startup/shutdown transients and thermal interactions with adjacent equipment. Heat demand and rejection must be included in the whole-system comparison alongside material recovery, electrical demand, mass and maintenance. The cited research does not supply a validated SSB reactor heat profile; no numerical setpoint or load should be inferred from its abstract.

**Scope restraint:** retain this as an advanced-technology interface requirement. Do not introduce high-temperature reactor simulation into the current base-game loop.
