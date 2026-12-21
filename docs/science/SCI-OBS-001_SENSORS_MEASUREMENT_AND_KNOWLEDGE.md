# SCI-OBS-001 — Sensors, Measurement, Calibration and Knowledge Model

**Status:** Specified · implementation not started · scientific validation open  
**Owner:** Environment owns physical instruments/signals; Civilization owns interpretation, knowledge and institutional records; World coordinates information exchange  
**Dependencies:** all physical model domains; EVD-001, HIC-001, VCS-001  
**Resolution:** instrument and measurement record, not omniscient state copying.

## 1. Purpose

Separate authoritative physical state from what an instrument measures, what an individual observes, what an institution knows, what a forecast predicts and what a decision authorizes. A sensor must not return perfect ground truth by default. Data has a measurement model, calibration state, uncertainty, sampling time, processing delay, transmission path, provenance and failure modes.

## 2. Evidence and standards

NASA-STD-7009B requires model/simulation credibility to account for uncertainty, validation conditions, metrics and errors: https://standards.nasa.gov/standard/NASA/NASA-STD-7009 (E2 process source). NASA's Advanced Plant Habitat demonstrates that environmental monitoring uses multiple sensors and imaging as part of controlled operations: https://science.nasa.gov/biological-physical/focus-areas/plant-biology/hardware/ (E2 example). Instrument accuracy, calibration interval and drift must come from the selected instrument specification or calibration dataset, not generic assumptions.

## 3. Measurement contract

A measurement record contains:
- Sensor ID, type, measured quantity and units.
- Target/location and sampling geometry.
- Sample timestamp and time base.
- True signal reference only within the simulator's internal test oracle; it is not exposed to the observer.
- Measured value, quantization/resolution, uncertainty or covariance, detection limit and valid range.
- Calibration parameters, calibration date/age, drift model and correction version.
- Noise/interference model and environmental sensitivity.
- Latency, processing, compression, storage and communication provenance.
- Health state: nominal, degraded, saturated, biased, failed, stale or unavailable.
- Observer and access authority.

## 4. Measurement model

A generic measurement equation is:
[
y = h(x,	heta)+b(t)+epsilon
]
where (x) is the physical state, (h) is the sensor response, (	heta) are calibration/sensitivity parameters, (b(t)) is systematic bias/drift and (epsilon) is random measurement error. The noise distribution and error bounds must match instrument evidence. Do not assume Gaussian noise without justification.

Quantization is a separate operation from noise. Saturation/clipping, detection thresholds, hysteresis, deadbands and cross-sensitivity are explicit when relevant. A sensor can report a plausible but biased value; failure is not always a missing reading.

Calibration updates the transformation from signal to reported value. It does not rewrite historical measurements. Calibration consumes standards/reference material, time, qualified labour and access as appropriate. Calibration uncertainty propagates to derived measurements.

## 5. Information lifecycle

1. Physical state exists in the authoritative owner module.
2. Sensor samples it at a defined cadence and location.
3. Measurement is transformed with calibration, uncertainty and sensor health.
4. Local processing may filter, average, classify or reject data; the transformation is recorded.
5. Communication introduces availability, delay and possible loss.
6. Individual/institution interprets the received record using prior knowledge and confidence.
7. Forecasts combine measurements with model assumptions and state their horizon/uncertainty.
8. Decisions cite the information available at decision time.

Mission Control may have privileged ground-truth views as an explicit interface privilege, but crew knowledge and institutional knowledge remain distinct. A failed sensor does not alter physical state; a physical event does not become known until observed or communicated.

## 6. Verification and validation

Verification: exact units; known calibration transfer; bias/drift; noise and quantization; saturation; missing/stale samples; delayed/lost communication; calibration-history immutability; derived uncertainty propagation; observer permission; deterministic sampling and replay.

Validation: reproduce selected instrument response curves and calibration datasets for represented sensors; compare measurement error and drift to manufacturer/engineering data; validate sampling geometry and environment-specific sensitivity; independently review uncertainty model and declared use.

**Acceptance gate:** every sensor that affects a consequential decision must have a source-backed response/uncertainty/latency/failure model and preserve observation versus truth boundaries.

## 7. Status

Specified at model-contract level. Existing research/knowledge abstractions are not yet a general measurement and instrument model.

## Research refinement — agricultural root-zone and water-treatment observations — 21 December 2026

NASA's PWM work describes monitoring/control variables including nutrient-solution pH, electrical conductivity and dissolved oxygen; NASA's PH-07 work measured controlled substrate-moisture conditions and assessed plant/microbiome outcomes (SRC-AGR-004, SRC-AGR-005). These support adding root-zone moisture and, where the selected hardware uses nutrient solution, pH, electrical conductivity and dissolved-oxygen observations to the candidate sensor catalogue.

These variables are not mandatory sensors for every crop chamber. Sensor selection must follow the process and the player's actual equipment. Preserve calibration, drift, range, resolution, sampling interval, failure and uncertainty. An observation is not the underlying water or root-zone state; stale or faulty readings must not silently become authoritative truth.


## Research refinement — greenhouse compartment and crop-specific observations — 21 December 2026

The greenhouse architecture requires observations to be scoped to the quantity and physical level being measured:
- Environmental-compartment instruments may measure temperature, humidity, CO2, O2, airflow and relevant trace contaminants such as ethylene.
- Crop-batch observations may include canopy/leaf temperature, growth stage, biomass or health indicators where the selected instrument supports them.
- Root-zone instruments may measure moisture and oxygen, with pH, electrical conductivity and dissolved oxygen where nutrient-solution hardware makes those quantities relevant.
- Control-system state (valve, fan, pump, scrubber, light bank) is not equivalent to a sensor measurement of the resulting physical condition.

APH's extensive sensor suite and independent root-module moisture/O2 sensors support multi-level monitoring, but do not establish that every crop or every compartment needs every sensor. Select instruments according to the process, risk and player decision. Preserve location, scope, sampling cadence, calibration, uncertainty, latency and failure state. Do not treat one chamber reading as proof that all root zones or crop canopies share identical conditions.
