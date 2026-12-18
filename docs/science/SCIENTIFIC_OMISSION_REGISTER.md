# SSB Scientific Omission Register

**Authority:** Whole-Game Systems Integration Blueprint, owner-accepted scientific realism and model-boundary standard (18 December 2026).  
**Purpose:** distinguish deliberate model abstraction from unresolved work.  
**Critical rule:** an uninvestigated or unfinished phenomenon is **unresolved**, not an approved omission.

## Entry status

- **Proposed:** candidate abstraction; not yet accepted as a scientific omission.
- **Accepted omission:** replacement model, preserved/lost consequences, valid operating envelope and reconsideration trigger are documented and explicitly accepted.
- **Reopened:** new evidence, scenario or gameplay changes invalidate the prior justification.

No entry below is marked Accepted omission merely by appearing in this register.

## Register

| ID | Detail not modelled at full fidelity | Replacement model / retained consequences | Lost or limited consequences | Validity boundary | Reconsideration trigger | Owner | Status |
|---|---|---|---|---|---|---|---|
| OMIT-ORB-001 | J2/oblateness, third-body gravity, drag, solar-radiation pressure and thrust perturbations | Two-body elliptic propagator in SCI-ORB-001 reference model | Long-horizon phase/position error; secular precession; drag-driven decay; manoeuvre trajectory changes | Short/medium propagation intervals where errors do not change eclipse, generation or player decisions; exact limits require reference comparison | Long forecast horizon, low orbit, orbit maintenance, manoeuvres or error exceeds stated tolerance | External Environment / Environment | Proposed |
| OMIT-ORB-002 | Internally generated Sun/planet ephemerides | Time-tagged external ephemeris boundary in a shared inertial frame | No internally predicted solar motion, seasonal geometry or ephemeris uncertainty | Only while a valid source ephemeris is supplied for the simulation epoch and central body | Multi-body/multi-destination campaign or no authoritative ephemeris source | External Environment | Proposed |
| OMIT-ORB-003 | Full attitude dynamics and articulated array tracking | Explicit panel normal as a time-tagged boundary/state input | No slew rates, momentum management, pointing constraints, flexible dynamics or self-shadowing | Fixed/known attitude and panel orientation | Player-controlled attitude, deployables, pointing missions or array obstruction changes power materially | Environment | Proposed |
| OMIT-ORB-004 | Spectral solar variability and detailed cell spectral response | Configurable total solar irradiance and aggregate array efficiency | Wavelength-dependent cell response, UV effects, spectral degradation | First-order broadband power calculations; not suitable for material/biological radiation effects | Solar spectrum materially changes array or crop/material outcomes | External Environment / Environment | Proposed |
| OMIT-ORB-005 | Array temperature, radiation ageing, wiring, MPPT, conversion losses and bus regulation | Idealized array-plane electrical output in SCI-ORB-001 reference model | Delivered bus power can differ from array output; thermal/ageing/operating-point coupling omitted | Only as an upstream ideal source term, never labelled delivered station power | Electrical bus and thermal integration work begins | Environment | Proposed |
| OMIT-ORB-006 | Atmospheric refraction/attenuation and non-spherical terrain/horizon obstruction | Vacuum, spherical central-body occultation | Limb transmission, terrain horizons and non-spherical shadow shape | Vacuum orbital scenarios with spherical central body | Atmospheric flight, irregular body or terrain-dependent illumination | External Environment | Proposed |
| OMIT-ORB-007 | Multiple occultors, rings and detailed moon shadowing | Single central-body occultor | Additional eclipse events and partial shading | Scenarios where no secondary body/ring can occult the Sun | Lunar polar, ringed-planet or multi-moon scenario | External Environment | Proposed |
| OMIT-THM-001 | CFD and molecule-level heat transfer | Future lumped thermal-node and network model | Local gradients, fluid circulation and transient hotspots below node resolution | Only where compartment/equipment aggregate nodes preserve all decision-relevant thermal limits | Local temperature gradients change safety, crop growth, equipment life or player decisions | Environment | Proposed |
| OMIT-ATM-001 | Molecular gas dynamics and full CFD | Future species/partial-pressure and compartment ventilation network | Fine spatial mixing and transient local concentration fields | Well-mixed compartment assumption only where sensors/geometry justify it | Stratification, local contaminant plume or ventilation layout affects exposure | Environment | Proposed |
| OMIT-STR-001 | Full finite-element structural simulation for every piece | Future load-path/capacity/failure envelope model | Local stress concentrations and detailed deformation | Structural abstractions only within validated loading envelope | Large structures, dynamic loads, fatigue or failure consequences require finer analysis | Environment | Proposed |
| OMIT-HUM-001 | Full organ/brain/clinical simulation and unsupported reproductive predictions | Evidence-bounded aggregate physiology/health models with explicit uncertainty | Individual diagnosis and poorly established spaceflight reproductive/developmental effects | Only supported human/operational evidence envelope; unknowns remain uncertain | New authoritative evidence or gameplay requires those phenomena | Civilization / Individual | Proposed |
| OMIT-REL-001 | Particle-by-particle debris and radiation transport | Statistical exposure/hazard and shielding models | Exact track-level event geometry and stochastic microphysics | Only within documented population/material/geometry assumptions | Collision avoidance, shielding layout or dose outcomes require detailed transport | External Environment / Environment | Proposed |
| OMIT-SOC-001 | Simulating every conversation, legal process and Earth institution | Aggregate institutional, household, economic and communication models | Individual language nuance and full geopolitical detail | Only while aggregate variables preserve player-relevant institutional behaviour | External politics, law, trade or cultural processes become core gameplay | Civilization | Proposed |
| OMIT-NUM-001 | Bitwise-identical transcendental floating-point scientific solver across all hardware | Integer/fixed-point authoritative state; floating-point independent oracle for comparison only | Some oracle values differ within numerical tolerance across hardware | Authoritative World state remains deterministic and follows existing lint/contracts | Any production model proposes floating-point state or changes reference hashes | World / model owner | Proposed |

## Open issues, not omissions

- Exact applicability bounds for OMIT-ORB-001 have not yet been quantified against a trusted propagator.
- The solar ephemeris adapter and its time/frame conversion contract are not yet specified.
- The fixed-point production strategy for orbital position and eclipse geometry is unresolved.
- SCI-PWR-001 and SCI-THM-001 are not yet specified; their absence is unfinished work, not an omission.
- No entries have yet been explicitly owner-accepted as omissions.

## Acceptance rule

An omission may be accepted only after its replacement model and retained/lost consequences are explicit, its validity envelope is tested, and its reconsideration trigger is recorded. If evidence shows that the approximation changes a meaningful outcome inside the claimed envelope, reopen the entry and revise the model.
