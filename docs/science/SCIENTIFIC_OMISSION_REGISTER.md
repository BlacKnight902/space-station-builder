# Scientific Omission Register

**Version:** 0.1.0 · **Status:** Partial; populated for the first ORB-ILL-001 model only.  
**Authority:** Owner-accepted Whole-Game Systems Integration Blueprint, 18 December 2026.

## Register rules

- **Intentionally omitted:** investigated and deliberately excluded, with a replacement model, preserved/lost consequences, valid operating envelope and reconsideration trigger.
- **Unresolved/not yet specified:** insufficient evidence or no defensible model/abstraction selected. This is not an approved omission.
- **Temporary development limitation:** intended capability not yet implemented.
- **Expansion deferral:** outside the current base-game scope but reserved as an explicit future boundary.

No omission is legitimate merely because a feature is difficult or absent from code.

## Populated entries

| ID | Omitted detail | Affected model/domain | Replacement model | Preserved consequence | Lost consequence | Valid envelope | Reconsideration trigger | Status |
|---|---|---|---|---|---|---|---|---|
| OM-ORB-001-01 | Full orbit propagation and perturbations | Orbital environment | Explicit position, Sun direction, distance and epoch boundary inputs | Illumination for each supplied state | Trajectory evolution, manoeuvres, eclipse timing forecasts | One supplied state at a time | Orbit dynamics or forecasting becomes player-facing | Expansion/temporary boundary |
| OM-ORB-001-02 | Earth oblateness and terrain horizon | Eclipse geometry | Spherical opaque central body | First-order occultation | Local limb and high-precision ingress/egress differences | Spherical body and current game-scale decisions | Accuracy comparison shows material error or low-altitude surface detail enters scope | Intentional abstraction |
| OM-ORB-001-03 | Exact finite-disc overlap integral | Solar visibility | 81 deterministic equal-weight ray samples | Full light, umbra and partial eclipse | Sub-grid partial visibility precision | When power decisions tolerate quantified sampling error | Reference sweep exceeds a justified error tolerance or changes decisions | Intentional numerical approximation; error bound pending |
| OM-ORB-001-04 | Solar-cycle and transient irradiance variation | Solar resource | Nominal 1361 W/m² at 1 AU | Defensible baseline solar input | Approximately 0.1% solar-cycle variation and short-term events | Baseline power estimates where that variation is not decision-dominant | Solar weather or precision power forecasts become consequential | Intentional abstraction |
| OM-ORB-001-05 | Spectral solar irradiance | Solar resource/crops/instruments | Broadband total solar irradiance | Integrated broadband power input | Spectral effects on PV, crops and instruments | Broadband PV model only | Crop lighting or spectral-sensitive equipment is modelled | Intentional abstraction for this model only |
| OM-ORB-001-06 | Albedo and planetary infrared | Thermal/illumination | No reflected or planetary thermal contribution in direct solar output | Direct solar generation only | Secondary illumination and thermal loading | Direct photovoltaic input only | Thermal balance or reflected-light generation is implemented | Excluded from ORB-ILL-001; unresolved in thermal model |
| OM-ORB-001-07 | Atmospheric attenuation/refraction | External illumination | Vacuum direct-ray geometry | Direct unattenuated sunlight | Refraction/scattering/absorption in an atmosphere | Spacecraft outside opaque central body | Atmospheric flight or a relevant atmosphere is in scope | Intentional abstraction |
| OM-ORB-001-08 | Array temperature, ageing, radiation degradation, dust and wiring | Photovoltaic conversion | Fixed effective efficiency parameter | Area, incidence and eclipse effects | Temperature coefficient, degradation, contamination and electrical losses | Fixed-efficiency first model | Thermal/reliability/electrical models are integrated | Temporary model boundary |

## Unresolved inventory outside ORB-ILL-001

The following remain **unresolved/not yet specified**, not approved omissions:
- Orbital propagation and perturbation model selection and validation.
- Attitude dynamics and control.
- Radiation environment, shielding and dose.
- Space weather, plasma/charging, atomic oxygen and outgassing applicability.
- Debris/micrometeoroid populations and impact risk.
- External thermal boundary conditions, radiator view factors and heat rejection.
- Electrical generation/distribution/storage and power-quality/fault models.
- Structural loads, materials, joints, pressure boundaries and degradation.
- Atmosphere species/partial pressures, trace contaminants, ventilation and humidity/condensation.
- Water quality/treatment, waste streams, fire/smoke and microbial contamination.
- Crop physiology, nutrients, food quality/storage and ecological coupling.
- Human microgravity physiology, sleep/circadian, radiation health, medical capability and demographic boundaries.
- Instrument response, calibration, noise, observation selection effects and scientific data provenance.
- Computing capacity/energy/thermal limits and technology qualification/manufacturing.
- Governance, economics, labour, population cohorts, education and institutional succession.
- Sensor detection limits, communication-link physics, latency/bandwidth and knowledge access.
- Numerical solver stability, convergence, error bounds and uncertainty propagation across models.

Each unresolved item requires a model record or a future, justified omission entry. Do not relabel this list as an approved simplification.
