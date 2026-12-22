# ORB-ILL-001: Direct solar illumination, occultation and photovoltaic input

**Version:** 0.1.0  
**Status:** Specified; implementation committed to `feat/scientific-orbital-illumination`; automated execution and integration pending.  
**Domain owner:** Environment.  
**Orchestration owner:** World.  
**Observation/decision owner:** Mission Control.  
**Presentation:** read-only rendering of Environment/World outputs.  
**Parent standard:** Whole-Game Systems Integration Blueprint, scientific realism and model-boundary standard (owner-accepted 18 December 2026).  
**Implementation:** `godot/sim/environment/orbital_illumination.gd`.  
**Tests:** `godot/tests/suites/test_orbital_illumination.gd`.

## 1. Purpose and decisions preserved

Calculate the direct solar illumination available to a station at a supplied orbital state, account for occultation by a spherical central body including partial solar-disc visibility, and estimate direct photovoltaic array output.

The model supports decisions about:
- Available solar generation during sunlight, partial eclipse and umbra.
- Array area, efficiency and orientation trade-offs.
- Battery and load scheduling once storage and demand models are connected.
- Forecasting power constraints when an upstream ephemeris/trajectory model supplies future states.

This model does not calculate an orbit or decide station attitude. Those are upstream physical state inputs.

## 2. Evidence and constants

- The IAU 2015 nominal solar and planetary conversion constants include nominal total solar irradiance (S_0=1361\;W\,m^{-2}), nominal solar radius (R_\odot=6.957\times10^8\;m), nominal Earth equatorial radius (R_\oplus=6.3781\times10^6\;m), and exact astronomical unit (1\;AU=149597870700\;m). The nominal values are conversion conventions, not claims that the Sun or Earth are perfectly invariant spheres. [IAU 2015 nominal constants, Prša et al. 2016](https://doi.org/10.1088/0004-6256/152/2/41).
- NASA's measured total solar irradiance record reports approximately 1361 W/m² and variability of about 0.1% over the solar cycle; TSIS-1 reported 1361.6 ± 0.3 W/m² for the 2019 solar minimum. SSB uses the IAU nominal 1361 W/m² baseline in this first model, not a fabricated time-varying solar forecast. [NASA GSFC Solar Irradiance Science](https://earth.gsfc.nasa.gov/climate/projects/solar-irradiance/science).
- NASA's eclipse geometry reference distinguishes the umbra and penumbra and explains complete versus partial solar-disk occultation. [NASA Science: Eclipse Geometry](https://science.nasa.gov/eclipses/geometry/).
- NASA/JPL NAIF defines a reference frame by three mutually orthogonal unit directions and an associated origin; state and orientation use must declare their frame. ORB-ILL-001 therefore requires all vectors in the same body-centred inertial frame. [NAIF SPICE Definitions](https://naif.jpl.nasa.gov/pub/naif/self_training/individual_docs/16_frames_and_coordinate_systems.pdf).

## 3. Resolution and operating envelope

**Resolution class:** component/geometric model with a deterministic finite-ray approximation.

**Operating envelope:**
- One spherical opaque central body.
- Station position, solar direction and panel normal are supplied in one common body-centred inertial frame.
- Position components and body radius are at most 100,000,000 m.
- Central-body-to-Sun distance is 0.1 to 10 AU.
- Solar angular-size input is the small-angle tangent ratio (R_\odot/d_\odot), scaled in parts per million, in the range 1 to 100,000 ppm.
- Array active area is 0 to 1,000,000 m².
- Array conversion efficiency is 0 to 1,000 permille.
- All authoritative inputs and outputs are integers. Vectors use Q1,000,000 fixed-point direction components. Irradiance is W/m² and array output is W.

Out-of-envelope or malformed input is rejected with a reason. It is not silently clamped into a plausible-looking result.

## 4. Inputs and authoritative ownership

| Input | Meaning | Unit/representation | Source/owner |
|---|---|---|---|
| station_position_m | Station position from central-body centre | 3-vector, m | Upstream orbital state, Environment |
| frame_id | Common body-centred inertial frame identifier for all three vectors | Non-empty string | Upstream frame contract |
| epoch_tdb_seconds | Epoch for all supplied geometric state | Integer seconds past J2000 TDB | Upstream ephemeris/time contract |
| sun_direction_q | Direction from central body toward Sun | Unit 3-vector, Q1e6 | Ephemeris/boundary input |
| array_normal_q | Array outward normal | Unit 3-vector, Q1e6 | Station attitude/array pointing |
| body_radius_m | Spherical occulting-body radius | m | Body constants/profile |
| sun_distance_m | Central-body-to-Sun distance | m | Ephemeris/boundary input |
| solar_radius_ratio_ppm | (R_\odot/d_\odot\times10^6) | ppm | Sun constants and ephemeris |
| array_area_m2 | Active photovoltaic area | m² | Equipment configuration |
| array_efficiency_permille | Effective conversion efficiency | permille | Equipment configuration/evidence |

The module is a pure Environment calculation. It does not import Civilization, World, Mission Control or Presentation. World remains responsible for supplying a frozen upstream state and committing resulting state/events in the established deterministic tick order.

## 5. Equations and algorithm

### 5.1 Direct irradiance

At Sun distance (d):

[
F(d)=S_0\left(\frac{1\;AU}{d}\right)^2
]

The implementation uses integer fixed-point ratio arithmetic and floors the result to integer W/m². (S_0=1361\;W/m²) is the nominal baseline.

### 5.2 Finite solar-disc visibility

The Sun is treated as a finite angular disc, not a point source. The code builds a deterministic tangent basis perpendicular to the supplied solar direction and samples 81 equal-weight directions on a 9-by-9 grid inside the solar-disc approximation.

For station position \(r\), normalized ray direction \(u_i\), and spherical body radius \(R_b\):

[
b_i=r\cdot u_i,\qquad c=r\cdot r-R_b^2
]
[
\Delta_i=b_i^2-c
]

A sample ray is occulted when (b_i<0) and (Delta_i\ge0). Otherwise it is visible. The visible-sample fraction estimates direct solar-disk visibility, resolving full sunlight, full umbra and partial penumbra. The returned fraction is quantized to 81 samples.

### 5.3 Array incidence and power

For normalized panel normal \(n\) and solar direction \(s\):

[
\mu=\max(0,n\cdot s)
]
[
P_{array}=F(d)\;A\;\eta\;\mu\;V
]

where (A) is active area, \(\eta\) is conversion efficiency, and (V) is the sampled visible fraction. The implementation applies integer permille scaling and truncation at each documented stage. The result is direct photovoltaic output in W, not stored energy.

## 6. Outputs

- Direct solar irradiance (W/m²).
- Number of visible solar-disc samples and total samples.
- Visibility estimate (permille).
- Panel incidence (permille).
- Direct array electrical power (W).
- Method identifier.

No output is a battery state, energy reserve, net bus power, thermal equilibrium or delivered consumer power. Those belong to their own Environment models and interfaces.

## 7. Assumptions and uncertainty

- The central body is an opaque sphere. Earth oblateness, terrain, rings, atmospheres and local horizon obstruction are excluded from this model.
- Solar-disc sampling is a numerical approximation, not an exact overlap integral. The 81-sample grid has visible-fraction quantization and geometric sampling error; no formal worst-case error bound is claimed. Increase sample density or use an analytically validated disc-overlap method if downstream power decisions are sensitive to this error.
- Direction vectors are normalized internally using integer arithmetic. Fixed-point rounding and ray-grid discretization introduce numerical error near grazing occultation boundaries.
- Solar irradiance uses a nominal value. Solar-cycle and short-term irradiance variation are not represented in v0.1.0.
- Distance is central-body-to-Sun, not station-to-Sun. This is a controlled approximation for the stated planetary-orbit envelope; reconsider for highly extended systems or closer stellar orbits.
- Panel efficiency is a fixed equipment parameter. Temperature, radiation degradation, ageing, spectral response, wiring/conversion losses, dust and pointing jitter are not modelled here.
- The output is instantaneous direct generation. It does not integrate energy over the tick; the downstream power model must multiply by elapsed seconds and account for storage/conversion losses.

## 8. Explicit omissions and reconsideration triggers

| Omitted phenomenon | Replacement/current boundary | Preserved consequence | Reconsider when |
|---|---|---|---|
| Orbit propagation and perturbations (two-body, J2, drag, third-body, SRP) | Position/velocity supplied as explicit upstream state | Illumination is calculated correctly for supplied state | Orbit evolution, forecasts, manoeuvres or multi-orbit operations become playable |
| Attitude dynamics and control | Array normal supplied as explicit state | Panel incidence affects generation | Player controls attitude, pointing or momentum management |
| Earth oblateness/terrain | Spherical opaque occultor | First-order central-body eclipse | High-fidelity eclipse timing or low-altitude/local terrain effects matter |
| Solar-cycle and transient irradiance variability | Nominal 1361 W/m² | Baseline energy input | Solar weather or high-precision power forecasting becomes consequential |
| Spectral irradiance | Integrated total solar irradiance | Broadband panel input | Crop lighting, instrument response or spectral-sensitive PV is simulated |
| Albedo and planetary infrared | Excluded from direct solar generation | No reflected-light generation is claimed | Thermal balance or secondary illumination is implemented |
| Atmospheric attenuation/refraction | Vacuum line-of-sight | Direct unattenuated sunlight outside opaque body | Atmospheric flight or a relevant tenuous environment is in scope |
| Array temperature, degradation, dust and wiring | Fixed efficiency parameter | Area/efficiency/orientation/eclipse effects | Thermal and reliability models are integrated |
| Exact solar-disc integration | 81 deterministic ray samples | Full, partial and zero direct visibility | Quantization materially changes a decision or validation error exceeds target |

These are deliberate v0.1.0 boundaries. They are not declarations that the wider orbital-environment domain is complete.

## 9. Validation plan and current evidence

Automated checks are registered in `test_orbital_illumination.gd`:
- 1 AU nominal irradiance and array conversion.
- Inverse-square scaling at 0.5 AU.
- Fully visible solar disc.
- Fully occulted solar disc.
- Partial-disc visibility.
- Back-facing panel.
- Invalid body, vector, distance and efficiency inputs.
- Deterministic repeat and output bound.

These tests are analytical/synthetic software checks. They verify code behaviour against the stated equations and geometry; they do not independently validate the physical model against flight data or a trusted ephemeris.

**Still required before scientific validation:** compare eclipse ingress/egress and visible fraction against an independent high-precision geometry implementation (e.g. SPICE/NAIF geometry with documented kernels and frame/time conventions), quantify sampling error over a parameter grid, and compare solar flux/power calculations against independent reference calculations. Record the test data, source/kernel versions, error metrics and operating envelope.

## 10. Status and next interfaces

- Specification: this v0.1.0 model record is specified.
- Implementation: source exists on the isolated development branch.
- Verification: pending Godot compile and headless suite execution.
- Scientific validation: pending independent geometry/reference comparison.
- Integration: pending Environment profile and World tick contract.
- Owner acceptance: not requested by this document; model implementation does not change milestone acceptance.

Next dependent models: orbital state/propagation (or explicit ephemeris provider), attitude/array pointing, Environment power generation/storage/distribution, eclipse-aware thermal response, and Mission Control observation/forecast presentation.
