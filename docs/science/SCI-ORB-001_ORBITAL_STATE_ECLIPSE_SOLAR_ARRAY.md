# SCI-ORB-001 — Orbital State, Eclipse and Solar-Array Input Model

**Status:** Scientific model specified; independent floating-point reference implementation added under `godot/tests/reference/` · 18 December 2026  
**Evidence class:** E1 for the two-body equations and measured solar irradiance; E2 for the eclipse-overlap and spacecraft power/thermal engineering methods; model-specific calibration remains open.  
**Owner:** Environment, with World supplying simulation time and the external celestial ephemeris boundary.  
**Scope:** Base-game orbital environment model for a station in a bound elliptic orbit around one central body, finite-disc occultation by that central body, incident solar irradiance, and solar-array electrical output.  
**Not claimed:** High-fidelity operational ephemeris, perturbed orbit prediction, full spacecraft thermal analysis, solar-array electrical circuit simulation, radiation, or space-weather modelling.

## 1. Purpose and player decisions

This model converts orbital configuration and a time-dependent solar boundary condition into:
- Station position and velocity in a defined inertial frame.
- Central-body occultation and visible solar-disc fraction.
- Solar irradiance at station distance.
- Solar-array incidence and idealized electrical power.

It supports meaningful decisions about orbit selection, array area/orientation, eclipse reserve, storage capacity and generation margin. It is an external-environment calculation. It does not itself decide station loads, battery dispatch, thermal regulation or crew policy.

## 2. Authoritative ownership and interface

- **External Environment / orbital input:** central-body gravitational parameter and radius; orbit elements; solar ephemeris vector and epoch; solar reference irradiance.
- **Environment:** evaluates the orbital model and owns physical station solar-array area, orientation, efficiency, condition and resulting generation. Future attitude/array tracking must be explicit Environment state or an explicit boundary condition.
- **World:** supplies deterministic simulation elapsed time and commits the Environment result in the existing tick. No new top-level tick phase.
- **Mission Control:** may observe orbit, eclipse forecast, irradiance, generation and uncertainty through read models. It does not own physical truth.
- **Presentation:** visualizes published values only.

The solar ephemeris vector is an explicit external boundary input in the same central-body-centred inertial frame as the propagated spacecraft position. The model must not silently assume a fixed Sun direction once long time spans or different central bodies are introduced.

## 3. Coordinates, units and time

- SI units throughout: metres, seconds, kilograms where needed, watts, watts per square metre.
- Angles are radians internally.
- The orbit is defined in a body-centred inertial (BCI) frame with a documented inertial x/y/z basis. The frame's epoch and orientation are part of the profile/source data.
- `elapsed_seconds` is simulation time relative to `epoch_seconds`. It is not a civil timestamp. Conversion from UTC/TAI/TT or a mission epoch belongs to the external ephemeris adapter and must be explicit.
- `sun_position_m` is the central-body-to-Sun position at the same epoch and in the same BCI frame.
- `spacecraft_position_m` is central-body-relative.
- All position vectors must share origin, orientation and time.

## 4. Orbital propagation model

For a bound elliptic two-body orbit:
- `mu_m3_s2`: central-body standard gravitational parameter, m³/s².
- `a_m`: semi-major axis, m.
- `e`: eccentricity, dimensionless, 0 ≤ e < 1.
- `i_rad`: inclination.
- `raan_rad`: right ascension/longitude of ascending node.
- `argument_of_periapsis_rad`: argument of periapsis.
- `mean_anomaly_epoch_rad`: mean anomaly at the orbit epoch.
- `epoch_seconds`: simulation epoch.

Mean motion:
[
n = \sqrt{\frac{\mu}{a^3}}
]

Mean anomaly:
[
M(t) = M_0 + n(t-t_0)
]

Solve Kepler's equation:
[
M = E - e\sin E
]

Perifocal position:
[
\mathbf r_{PQW} =
\begin{bmatrix}
a(\cos E-e)\\
a\sqrt{1-e^2}\sin E\\
0
\end{bmatrix}
]

Perifocal velocity is `v_PQW = sqrt(mu*a)/r * [-sin(E), sqrt(1-e^2)*cos(E), 0]`, where `r = a*(1-e*cos(E))`. Rotate both position and velocity to BCI with the conventional `R3(RAAN) R1(inclination) R3(argument_of_periapsis)` transformation. The reference implementation uses a bounded Newton solve and rejects non-convergence rather than publishing an invalid state. It is deliberately outside authoritative `sim/` code because the accepted simulation architecture prohibits floating-point/trigonometric calculations in authoritative state. Production integration requires a deterministic fixed-point implementation or an explicitly approved, separately validated boundary-data strategy.

**Applicability:** bound elliptic two-body motion over the interval where neglected perturbations remain below the scenario's required position/illumination error. The model does not include J2/oblateness, third-body gravity, drag, solar-radiation pressure, thrust, attitude dynamics, relativistic corrections or orbit determination uncertainty. These are explicit omissions, not hidden accuracy claims. For a low orbit around an oblate body, propagation error accumulates; use a qualified ephemeris or a higher-order propagator when the scenario's forecast horizon or accuracy requirement demands it.

## 5. Finite-disc eclipse model

Given spacecraft position (mathbf r_{sc}), Sun position (mathbf r_\odot), and central-body radius (R_B):
[
\mathbf s = \mathbf r_\odot-\mathbf r_{sc}, \qquad
\mathbf b = -\mathbf r_{sc}
]

The apparent angular radii are:
[
\alpha_\odot=\arcsin(R_\odot/\|\mathbf s\|), \qquad
\alpha_B=\arcsin(R_B/\|\mathbf b\|)
]

The angular separation is:
[
\delta=\arccos\left(\frac{\mathbf s\cdot\mathbf b}{\|\mathbf s\|\|\mathbf b\|}\right)
]

The occulting body can eclipse the Sun only when it lies between the spacecraft and Sun. The visible fraction is one minus the overlap area of the two apparent circular discs divided by the solar-disc area. The circle-overlap calculation handles no overlap, total occultation, the occultor wholly inside the solar disc, and partial overlap. The output is bounded to [0,1].

This finite-disc treatment is superior to a binary cylindrical shadow for partial eclipse and finite solar angular size. It assumes spherical Sun/occulting body and neglects refraction, atmospheric transmission, rings, terrain/horizon obstruction and multiple occultors. For the base-game first pass, central-body occultation is modelled; moons/rings/additional bodies require separate inputs and extension.

## 6. Solar irradiance and array output

For reference total solar irradiance (S_0) at reference distance (d_0=1\,AU), and spacecraft-Sun distance (d):
[
S(d)=S_0\left(\frac{d_0}{d}\right)^2
]

Incident array-plane flux:
[
S_{plane}=S(d)\,\max(0,\hat{n}_{array}\cdot\hat{s})\,f_{sun}
]

Idealized electrical output:
[
P_{array}=S_{plane}\,A_{array}\,\eta
]

where (hat n_{array}) is the array normal, (hat s) points from spacecraft to Sun, (A) is active cell area and (eta) is effective conversion efficiency. Efficiency may include a declared aggregate degradation factor only if the data record says so; no untracked temperature or ageing correction is allowed.

NASA reports a TSIS-1 total solar irradiance of 1361.6 ± 0.3 W/m² for the 2019 solar minimum and about 0.1% solar-cycle variation. Use a configurable reference value with provenance, not a magical immutable constant. The first implementation default is 1361.6 W/m² at 1 AU, tagged to that reference epoch; solar-cycle/short-term variability is an uncertainty/boundary extension, not simulated noise.

## 7. State, outputs and failure handling

The pure model returns:
- BCI spacecraft position.
- Eccentric anomaly and mean motion for diagnostics.
- Sun-spacecraft distance and unit direction.
- Solar-disc visible fraction.
- Irradiance before occultation and incident on the array plane.
- Array incidence cosine.
- Idealized array electrical power.

Invalid inputs (non-positive (\mu), non-positive semi-major axis, non-elliptic eccentricity, non-positive body/Sun radii or distance, zero array normal, negative area, efficiency outside [0,1], or solver non-convergence) return an explicit failure result. No silent clamping of invalid physical inputs. Geometric dot products are clamped only to protect inverse-cosine roundoff.

## 8. Numerical and deterministic policy

- Pure functions; no mutation of World, Environment or global state.
- Fixed iteration cap and tolerance for Kepler solve.
- Stable arithmetic order and no engine random calls.
- Double-precision scalar calculations as provided by Godot's GDScript float implementation.
- The test-only oracle uses `PackedFloat64Array` for vectors. Godot `Vector3` uses single-precision components and is not acceptable for high-precision orbital reference positions at astronomical scales.
- Tests compare against analytical/independent reference values with documented tolerances; do not require bit-identical transcendental results across architectures.
- This reference model is not admitted into authoritative World state. The production model must obey the repository's integer/fixed-point and deterministic simulation rules. The array conversion carries its fractional numerator remainder between ticks so repeated integer conversion does not systematically discard sub-milliwatt output. Do not copy this floating-point oracle into `sim/`.

## 9. Validation and acceptance cases

The model's implementation gate requires:
1. Circular orbit at epoch has the expected radius and position.
2. Quarter-period circular orbit has a quarter-turn position.
3. Half-period eccentric orbit reaches apoapsis.
4. Propagating one period returns to the initial state within tolerance.
5. Mean motion/period agree with Kepler's third law.
6. 1 AU irradiance returns the configured reference irradiance.
7. 2 AU irradiance is one quarter of the 1 AU value.
8. Sun-facing array produces the expected cosine-law output.
9. Back-facing array produces zero output.
10. A spacecraft on the sunlit side has full solar visibility.
11. A spacecraft behind the central body has total eclipse.
12. An occultor wholly inside the apparent solar disc produces the correct annular/partial visible fraction.
13. Tangency and no-overlap boundaries are continuous within tolerance.
14. Invalid geometry and non-convergent input fail explicitly.
15. Repeated evaluation with identical inputs returns identical outputs within the same runtime.

Synthetic tests establish implementation correctness against the equations, not scientific validation of an actual mission. Independent validation must compare a scenario against a trusted ephemeris/propagator and an independently calculated eclipse/power reference case. Operational data is required before calling the model calibrated.

## 10. Source-to-claim register

1. O'Neil & Rovetto, NASA/TM–20210000030, *An Ontology-Based Virtual Orrery* (2021), describes six classical orbital elements and their frame/time semantics. NASA STI record: https://ntrs.nasa.gov/citations/20210000030
2. NASA Engineering and Safety Center, NESC-RP-23-01853, Volume II, Appendix B, *Keplerian Propagator* (2024), documents a two-body Keplerian propagator and independent verification approach: https://ntrs.nasa.gov/citations/20240013559
3. NASA/JPL, *Fundamentals of Orbital Mechanics*, Chapter 7, derives two-body equations and Keplerian motion: https://spsweb.fltops.jpl.nasa.gov/portaldataops/mpg/MPG_Docs/MPG%20Book/Release/Chapter7-OrbitalMechanics.pdf
4. Aziz et al., *A Smoothed Eclipse Model for Solar Electric Propulsion Trajectory Optimization* (NASA NTRS, 2017), sets out finite apparent solar/occulting-disc geometry and overlap-based eclipse conditions: https://ntrs.nasa.gov/citations/20170003689
5. NASA Goddard, *Solar Irradiance Science*, reports TSIS-1 TSI 1361.6 ± 0.3 W/m² for the 2019 solar minimum and approximately 0.1% solar-cycle variation: https://earth.gsfc.nasa.gov/climate/projects/solar-irradiance/science
6. NASA/JPL Education, *Calculating Solar Power in Space*, explains inverse-square solar irradiance and array area/efficiency dependence: https://www.jpl.nasa.gov/edu/resources/lesson-plan/calculating-solar-power-in-space/
7. NASA, *Small Spacecraft Technology State of the Art Report*, Chapter 7, *Thermal Control* (2024), identifies solar, albedo, planetary IR, generated heat, stored heat and radiative rejection as terms in spacecraft thermal balance: https://www.nasa.gov/smallsat-institute/sst-soa/thermal-control/

## 11. Explicit omissions and reconsideration triggers

- **Orbital perturbations:** two-body propagation is the initial replacement model. Reconsider for long forecast horizons, low-altitude drag-sensitive orbits, high-accuracy eclipse timing, station manoeuvres, or when J2/third-body effects change player decisions.
- **Solar ephemeris generation:** supplied as a time-tagged external boundary. Reconsider when multiple central bodies, interplanetary transfer or long campaigns require an internal ephemeris service.
- **Attitude and array articulation:** panel normal is supplied as an explicit state/boundary. Reconsider when player-controlled attitude, tracking, slew constraints or structural shadowing enter gameplay.
- **Atmospheric refraction/attenuation:** excluded for vacuum orbital cases; reconsider for atmospheric flight or edge-of-atmosphere applications.
- **Other occultors, rings and terrain:** central-body-only initial scope; reconsider for lunar polar, planetary ring or multi-moon environments.
- **Solar spectral variation and radiation:** total irradiance is sufficient for first-order array power. Spectral response, UV, particle radiation and space weather require separate models because they affect materials, biology and electronics differently.
- **Array temperature, ageing, radiation degradation, wiring, MPPT, bus losses and battery dynamics:** not included in idealized array output; must be specified before the result is treated as delivered station-bus power.
- **Thermal balance:** explicitly deferred to SCI-THM-001. Solar-array electrical output is not a thermal model. The thermal model must separately account for absorbed solar, albedo, planetary IR, internal dissipation, thermal storage and radiator rejection.

## 12. Status

**Specified:** yes, for this model boundary.  
**Reference implementation:** present in test-only reference code for orbital propagation/eclipse/irradiance geometry. **Production implementation:** integer-only solar-array conversion from already incident irradiance is present in `godot/sim/environment/solar_power.gd`; orbital propagation/eclipse is not yet authoritative production state.  
**Reference oracle:** `godot/tests/reference/orbital_illumination_reference.gd`; tests: `godot/tests/suites/test_orbital_illumination.gd`. Production conversion: `godot/sim/environment/solar_power.gd`; tests: `godot/tests/suites/test_solar_power.gd`.  
**Verified:** pending latest Godot CI.  
**Scientifically validated:** no; independent reference-case validation remains open.  
**Owner-accepted:** no new scientific model acceptance is claimed by this implementation branch.  
**Next dependency:** SCI-THM-001 thermal model and SCI-PWR-001 electrical bus/storage model before claiming the full orbital-light-to-habitat-service chain.
