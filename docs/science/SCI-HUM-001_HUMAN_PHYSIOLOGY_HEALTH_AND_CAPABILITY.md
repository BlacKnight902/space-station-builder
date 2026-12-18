# SCI-HUM-001 — Human Physiology, Health and Capability Model

**Status:** Specified · implementation not started · scientific validation open  
**Owner:** Individual/Civilization for human state; Environment owns physical exposure conditions  
**Dependencies:** SCI-ATM-001, SCI-THM-001, SCI-WAT-001, SCI-AGR-001, SCI-REL-001, SCI-OBS-001, HIC-001  
**Resolution:** individual state with evidence-bounded physiological and capability aggregates.

## 1. Purpose and ethical boundary

Represent each person as an embodied individual whose health, physical capability, cognitive performance, sleep, nutrition, exercise, environmental exposure, illness/injury and recovery affect availability and life outcomes. The model supports simulation and game decisions; it is not a diagnostic or clinical tool. Do not present unsupported medical predictions as certainty.

## 2. Evidence and sources

- NASA-STD-3001 Volume 1 specifies crew-health, medical, training and performance requirements; active revision C (2023-09-15): https://standards.nasa.gov/standard/NASA/NASA-STD-3001_VOL_1 (E2 requirements source).
- NASA-STD-3001 Volume 2 Rev F (2026-07-14) covers human factors, habitability and environmental health: https://standards.nasa.gov/standard/NASA/NASA-STD-3001_VOL_2 (E2 requirements source).
- NASA identifies physical, cognitive and behavioral health effects in isolated, confined and extreme environments: https://www.nasa.gov/reference/fundamentals-of-human-health/ (E2/E3 depending on effect and mission applicability).
- NASA describes the human performance envelope as bounded by physical and cognitive limitations, affected by microgravity, g-transitions, disorientation and confinement: https://www.nasa.gov/reference/4-0-physical-characteristics-and-capabilities-vol-2/ (E2).

These standards are design/operational requirements, not a complete physiological simulator. Exact exposure limits, clinical thresholds and risk models require the applicable standard text, mission tailoring and domain review.

## 3. State variables

Each individual has separate state for:
- Demographics: age, sex-linked physiological parameters only where scientifically necessary and properly sourced, life stage and relevant individual variability.
- Health: injury, illness, chronic conditions, symptoms, functional impairment, recovery state and medical uncertainty.
- Physiological reserves: hydration, energy balance, nutrient sufficiency, sleep pressure, physical conditioning and other evidence-supported aggregates.
- Exposure history: atmosphere, temperature, radiation dose by type/quality, workload, microgravity/gravity regime, contaminants and duration.
- Capability: strength/endurance/mobility, attention, memory, decision performance and task-specific functional capacity.
- Behavioural/social health: stress, isolation, belonging, privacy, conflict and support, kept distinct from physiological disease.
- Medical resources: supplies, equipment, trained personnel, time and communication constraints.

Do not collapse health, mood, needs, skill, qualification and task capability into one “wellbeing” scalar.

## 4. Model form and interfaces

Environmental exposure is supplied by Environment as time- and location-specific measured/authoritative exposure state. Civilization owns the person's response. For an exposure (x), cumulative dose or burden is:
[
D_x(t)=int_{t_0}^{t} dot D_x(	au),d	au
]
with exposure-specific units and quality factors. Radiation dose must distinguish absorbed dose (Gy), equivalent/effective dose (Sv) where justified, radiation type/quality and shielding; do not convert these into one generic “radiation damage” unit without an explicit model.

Hydration and energy balance use intake minus expenditure/loss, with water and nutrient flows reconciled against SCI-WAT-001 and SCI-AGR-001. Sleep/recovery is a time-dependent process, not a binary bed-use flag. Exercise changes conditioning only under a calibrated dose-response model and has recovery/fatigue costs.

Task capability is an outcome of relevant physical/cognitive state, skill/qualification, equipment, environmental conditions and workload. A person's qualification does not guarantee availability or perfect performance. For uncertain medical effects, use distributions/ranges or categorical evidence-bounded states; avoid deterministic claims unsupported by data.

## 5. Inputs and outputs

Inputs: environmental exposure history; food and water quality/intake; sleep opportunities and interruptions; workload and schedule; exercise; injury/illness events; medical treatment; individual parameters; social context; and sensor/medical observations.

Outputs: health state, capability envelope, recovery needs, task availability modifiers, exposure burden, medical demand, uncertainty, and observable symptoms. Private internal state is not automatically known to Mission Control or other crew. Information is exposed through observations, conversations, examinations and records with appropriate latency/confidence.

## 6. Causal integration

- Atmosphere and thermal conditions affect exposure and physiological demand.
- Food and water quality/quantity affect hydration, nutrition and health.
- Crop nutrition is not assumed complete merely because food mass exists.
- Radiation environment and shielding affect dose; health response is a separate model with uncertainty.
- Workload, rest, exercise and social context affect capability and behavioural health.
- Medical care consumes actual people-hours, equipment, supplies and communications.
- Civilization supplies crew metabolism and occupancy boundaries to Environment; Environment does not read individual needs or private decisions.

## 7. Evidence gaps, uncertainty and omissions

Long-duration spaceflight effects vary by exposure, individual and mission profile. Human reproductive/developmental outcomes, multigenerational adaptation, complex disease progression, detailed immune/microbiome response and precise individual neurocognitive prediction are not assumed established. Do not infer medical thresholds from game balance or apply terrestrial reference values without assessing spaceflight applicability.

Candidate abstractions include aggregate physiology, functional capacity and risk categories instead of organ/brain simulation. Clinical diagnosis, treatment protocols and reproductive outcomes remain out of scope unless evidence and gameplay justify them.

## 8. Verification and validation

Verification: dimensional checks for dose and intake; exposure accumulation; no impossible negative reserves; conservation at intake/excretion interfaces; sleep/work schedule accounting; capability response boundedness; privacy/knowledge separation; deterministic progression; and save/load persistence.

Validation: compare selected submodels against NASA-STD-3001 requirements, published human spaceflight datasets and peer-reviewed studies for the applicable population and environment. Validate each outcome separately (sleep, exercise conditioning, radiation exposure, nutrition, cognition, injury recovery). Report cohort/individual applicability, uncertainty, bias and out-of-domain use. Do not claim clinical validation from game tests.

**Acceptance gate:** every health/capability effect must identify a measurable exposure or cause, source and uncertainty; thresholds must be traceable; individual variability and knowledge boundaries must be respected; independent domain review is required.

## 9. Status

A pure exposure-accounting kernel now accumulates absorbed dose (nGy) and equivalent dose (nSv) from explicit rate, duration and radiation-quality boundary inputs, with carried fractional remainders. It does not predict health effects, clinical risk or exposure limits, and is not integrated into individual state.

Specified at model-contract level. Existing needs/mood/fatigue and crew behaviour systems are not a validated human physiology model. No clinical or long-duration health validation is claimed.
