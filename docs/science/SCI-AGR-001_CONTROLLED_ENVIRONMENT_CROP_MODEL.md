# SCI-AGR-001 — Controlled-Environment Crop and Food Production Model

**Status:** Specified · implementation not started · scientific validation open  
**Owner:** Environment (physical crop systems and harvest); Civilization (agronomic knowledge, labour, food acceptance and distribution)  
**Dependencies:** SCI-ORB-001, SCI-PWR-001, SCI-THM-001, SCI-ATM-001, SCI-WAT-001, SCI-WST-001, SCI-HUM-001, SCI-OBS-001  
**Resolution:** crop batch / growth chamber, not individual cell or molecular simulation.

## 1. Purpose

Predict crop development, biomass, harvest timing, edible yield, nutritional quality, resource demand and failure risk from the actual controlled environment. Crop production is not a timer that creates food. It is a biological process constrained by species/cultivar, seed viability, light, photoperiod, temperature, CO₂, O₂, humidity, root-zone water, nutrient availability, substrate, microbial conditions and labour/equipment.

## 2. Evidence

- NASA's Veggie system uses LED lighting, plant pillows, growth media, fertilizer and water delivery; root-zone air/water balance matters in microgravity: https://www.nasa.gov/exploration-research-and-technology/growing-plants-in-space/ (E2).
- NASA's Advanced Plant Habitat controls and monitors light, temperature, humidity, water and atmosphere, with sensor-rich automated environmental control: https://science.nasa.gov/biological-physical/focus-areas/plant-biology/hardware/ (E2).
- NASA plant biology reports that light, water, nutrients, temperature, humidity, CO₂ and atmospheric conditions affect growth; microgravity changes fluid distribution and plant response: https://science.nasa.gov/biological-physical/focus-areas/plant-biology/focus-areas/ (E2/E3 depending on extrapolation to SSB configuration).
- NASA describes crop light spectrum and quality affecting growth, nutritional composition and other traits: https://www.nasa.gov/missions/station/ways-the-international-space-station-helps-us-study-plant-growth-in-space/ (E2).

Evidence for each species/cultivar and yield parameter must be recorded separately. ISS experiment outcomes are not generic universal crop constants.

## 3. State and units

Each crop batch records species/cultivar, seed count and viability, developmental stage, age/time since germination, plant density, projected canopy area, root-zone volume/substrate, dry biomass kg, edible biomass kg, water content, nutrient inventory by element/ion, health/stress state, contamination, and harvest fraction.

Environmental inputs include photosynthetic photon flux density (µmol photons m⁻² s⁻¹), daily light integral (mol photons m⁻² d⁻¹), spectrum or documented aggregate light recipe, photoperiod, air temperature K, humidity, CO₂/O₂ partial pressure, root-zone temperature, water availability, nutrient concentration, pH, electrical conductivity, and air/water delivery. Power and thermal loads are explicit.

## 4. Model form

Use a calibrated, species-specific growth response model, not a universal yield timer. A tractable aggregate form is:
[
rac{dB}{dt} = mu_{max} f_L f_T f_C f_W f_N f_O f_H B
]
where (B) is dry biomass (kg), (mu_{max}) is a fitted growth rate (s⁻¹ or d⁻¹), and each dimensionless response (f_kin[0,1]) represents a documented environmental limitation. The multiplicative form is a chosen model structure, not a biological law; validate interactions and avoid double-counting stress.

Photosynthetic carbon uptake must be bounded by absorbed usable light, CO₂ supply, temperature and species response. For a simplified calibrated model, net carbon gain is:
[
Delta m_C = mathrm{RUE}	imes mathrm{DLI}	imes A_{mathrm{canopy}}	imes Delta t
]
where radiation-use efficiency (RUE) is species/configuration-specific and the light metric must be defined consistently. Convert carbon gain to biomass using documented carbon fraction and allocate to roots, stems, leaves, fruit and edible fraction using stage-dependent coefficients. Respiration debits biomass/carbon and returns CO₂ and water to atmosphere/water boundaries. Nutrient uptake debits nutrient inventories; nutrients do not vanish.

Water uptake and transpiration must be bounded by root-zone supply, plant demand and chamber humidity. Harvest transfers edible biomass to food storage and residue to SCI-WST-001. Spoilage after harvest belongs to food storage/quality accounting, not crop growth.

## 5. Inputs and outputs

Inputs: seed/planting data; crop genotype profile; light and photoperiod; atmosphere; thermal environment; water and nutrient quality; root-zone delivery; microbial/contamination state; chamber capacity; power; labour/maintenance; and calibration profile.

Outputs: developmental stage; biomass components; harvest window and expected range; edible yield and nutritional profile; water/nutrient uptake; O₂/CO₂ and heat exchange; labour demand; stress and disease risk; failed/partial harvest; and uncertainty.

## 6. Causal integration

- Orbit/eclipse/solar input and artificial grow lights determine photon supply through SCI-ORB-001 and SCI-PWR-001.
- Light and plant heat affect SCI-THM-001.
- CO₂/O₂ and humidity exchange affect SCI-ATM-001.
- Irrigation, nutrient solution and transpiration affect SCI-WAT-001.
- Residues, root media and contaminated biomass affect SCI-WST-001.
- Crew labour, skill and harvest decisions come from Civilization via World snapshots; plants do not gain labour automatically.
- Crop consumption and nutrition affect SCI-HUM-001.
- Sensor observations and calibration belong to SCI-OBS-001.

## 7. Failure modes, uncertainty and omissions

Seed non-viability; nutrient deficiency/toxicity; waterlogging/drought; root-zone gas limitation; light insufficiency/excess; photoperiod mismatch; temperature/humidity stress; CO₂ limitation; contamination/pathogens; pollination failure for relevant crops; equipment/power failure; and labour/harvest delay.

Do not claim all crops are suitable for microgravity or all edible biomass is nutritionally complete. Pollination, microbiome, cultivar genetics, plant disease and multi-generation adaptation may need separate models where the chosen crop requires them. Detailed leaf-level radiative transfer, individual-cell biology and full plant morphology are candidate omissions only if yield, quality, safety and player decisions remain valid.

## 8. Verification and validation

Verification: zero-light/no-water/no-nutrient boundary cases; monotonic response only within justified response regions; no biomass creation without carbon input; carbon/nutrient/water balance; stage transition and harvest bounds; plant death and contamination; crop density/chamber capacity; deterministic growth and save/load; and sensitivity to tick size.

Validation: reproduce independent controlled-environment crop datasets for selected species; compare time-to-stage, biomass, edible yield, water use and nutrient uptake over the declared range; calibrate against NASA/peer-reviewed experiment data where compatible; hold out independent experiments for validation; quantify parameter and model-form uncertainty.

**Acceptance gate:** each playable crop requires its own evidence-backed parameter profile, environmental response, mass/element accounting, harvest quality, and validation range. A single generic crop profile does not satisfy the gate.

## 9. Status

A pure resource-balance kernel now limits a supplied calibrated potential-growth value by available CO₂, water and nutrients using integer mass accounting. It does not yet calculate potential growth from light/temperature/atmosphere response curves, photosynthetic O₂ output, crop stage, edible yield or nutritional quality, and is not integrated into station state.

Specified at model-contract level. Existing grow timer/harvest logic remains a gameplay abstraction and is not scientifically validated.

## Research refinement — root-zone water, aeration and moisture stress — 21 December 2026

Recent NASA evidence strengthens the existing requirement to model root-zone water and gas conditions separately from total irrigation volume.

- NASA's PWM 5/6 ISS demonstrations varied root-module geometry, flow rates, channel fill levels and analog root density, and investigated passive capillary delivery, bubble separation, gas diversion, aeration and nutrient/water delivery. The 2026 conference paper is explicit that the ISS ebb-and-flow demonstration used simulated roots and simulated nutrient solution; lettuce growth in printed root modules was demonstrated in ground tests over 28 days. Do not claim that this ISS demonstration established a complete crop-growth response. Sources: SRC-AGR-003 and SRC-AGR-004.
- NASA's PH-07 ISS study examined moisture treatments in red romaine lettuce. Its preliminary report describes impaired growth under flood, drought and repeated wilt treatments compared with controls; microbial, nutritional and food-safety analyses were still underway in the report. Its small experimental design and preliminary status limit generalization. Source: SRC-AGR-005.

**Model requirements:** keep supplied irrigation, root-zone retained water, root-accessible water, drainage/recovery and loss distinct. Represent moisture/saturation and aeration as separate conditions. Where the growth hardware supports nutrient solution, pH, electrical conductivity and dissolved oxygen may be sensed and controlled. For reduced-gravity systems, capillary geometry, wetting, gas-liquid separation and bubble management replace assumed gravity drainage. Couple sustained waterlogging, deficit and repeated wilting to species/cultivar-specific growth and quality response only within calibrated evidence ranges.

**Scope restraint:** these are model/specification requirements for player-operated crop systems. Do not add full CFD, root-scale fluid simulation or a detailed microbiome model to the starter game. A validated aggregate root-zone state and equipment failure model are sufficient until a player-facing decision requires greater resolution. Existing growth-kernel potential remains a calibrated input; this evidence does not validate its growth response or yield parameters.
