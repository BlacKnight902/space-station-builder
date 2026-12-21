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


## Research refinement — greenhouse, environmental-compartment and crop-batch architecture — 21 December 2026

The controlled-environment evidence supports independently managed growing environments within a shared agricultural facility, but does not support a mandatory one-greenhouse-per-crop design.

**Required hierarchy and ownership:**

1. **Agricultural facility / greenhouse structure:** the physical enclosure, structural boundaries, access, shared services and equipment locations. Environment owns its physical state.
2. **Environmental compartment:** a defined atmosphere/thermal/airflow zone with explicit boundaries and ventilation or exchange links. Environment owns gas inventories, temperature, humidity, circulation, contaminant loads, control equipment and isolation state under SCI-ATM-001/SCI-THM-001.
3. **Crop batch:** a species/cultivar and developmental-stage population with density, canopy, biomass, health, production and resource demand. Environment owns physical crop state; Civilization owns agronomic knowledge, worker actions and institutional records.
4. **Root-zone module:** a separately represented water/nutrient/aeration delivery and retention system associated with one or more crop batches. It tracks root-accessible water, retained water, aeration/oxygen, nutrient state and relevant contamination independently of the shoot-zone atmosphere.
5. **Sensors and control loops:** observations and actuators attach to the physical quantity and scope they actually measure or affect. A root-zone sensor does not imply independent atmospheric control; a chamber sensor does not imply every crop has identical local conditions.

**Model requirements:**
- A greenhouse may contain one or more environmental compartments; a compartment may contain multiple compatible crop batches and root-zone modules.
- Crop batches consume light, water, nutrients and CO2, exchange O2, water vapour and heat, and may emit trace gases such as ethylene. Crop-specific and developmental-stage-specific source/sink terms must be supported where they materially affect plant health, crew exposure, equipment or other crops.
- Atmospheric exchange between compartments is an explicit, capacity-limited flow or leakage relationship. Do not assume instantaneous station-wide mixing. Isolation, recirculation, filtration/scrubbing and shared cabin-air connections are distinct configurations.
- Each crop batch uses a sourced/calibrated response profile. Different batches may share a compartment when their environmental requirements and emissions are compatible within a documented operating envelope. A mismatch may create measurable yield/quality penalties or justify zoning; it must not automatically force separation.
- Root-zone modules retain their own moisture, aeration, nutrient and delivery state. Separate root-zone control can exist inside a shared atmospheric compartment, as demonstrated by the APH root-module design; it must not be misrepresented as independent atmosphere control.
- Shared power, water, nutrient preparation, waste processing, thermal rejection and maintenance can serve multiple compartments. Local equipment and compartment controls draw from those shared capacities and remain exposed to shared-service failures.

**Evidence and limitations:** NASA's Advanced Plant Habitat is one environmentally controlled growth chamber with extensive monitoring and control. Its removable science carrier includes four independently controllable root modules with moisture and subsurface oxygen sensing; this demonstrates root-zone modularity, not four independent atmospheres. NASA's closed-chamber crop studies show ethylene levels vary by species and growth stage and rise during rapid canopy expansion; tomato ripening can produce a pronounced increase. These findings support crop-generated atmospheric loads and compartment-level contaminant accounting, but do not by themselves establish universal phytotoxic thresholds or crop-pair incompatibility rules. See SRC-AGR-006 through SRC-AGR-008.

**Scope restraint:** do not add full CFD, leaf-scale microclimate simulation or mandatory per-crop atmosphere isolation to the starter game. Begin with well-mixed compartment inventories, explicit exchange edges, crop-batch source/sink terms and root-zone modules. Increase resolution only when a player-facing decision or validation result requires it. The number and grouping of compartments should emerge from crop compatibility, hazard containment, facility cost and operational trade-offs.


## Research refinement — crop compatibility is multidimensional — 21 December 2026

Crop compatibility must not be represented as a single binary species-pair property. At minimum, assess three separable dimensions:

1. **Shoot-zone / environmental compatibility:** whether crop batches can share the same light field, photoperiod, temperature, humidity/VPD, CO2, airflow and contaminant-control envelope without unacceptable compromise.
2. **Root-zone / hydraulic compatibility:** whether batches can share irrigation, substrate, nutrient formulation, drainage recovery and recirculation without unacceptable differences in water delivery, nutrient uptake, root exudate accumulation or pathogen transfer.
3. **Spatial / temporal compatibility:** whether canopy height, shading, density, root volume, access, pollination, growth stage and planting/harvest schedules allow productive coexistence.

**Evidence:**
- Controlled-environment crop response depends jointly on temperature, VPD, CO2, light intensity/spectrum/photoperiod and root-zone water/nutrients/oxygen. Relative humidity alone is an incomplete representation of plant water stress; VPD is more directly related to transpiration and water/nutrient uptake. Leaf temperature may differ from air temperature. See SRC-AGR-009 and SRC-AGR-010.
- Tomato–lettuce greenhouse intercropping is not categorically compatible or incompatible. A four-experiment study found tomato yield/classification largely unaffected while lettuce yield fell; land-use efficiency exceeded 1 in some seasonal/scheduling configurations. A separate greenhouse experiment found lettuce photosynthesis about 55% lower under intercropping, with cultivar and transplant timing effects. These results identify shading, canopy geometry, cultivar and planting schedule as important determinants; they do not support a universal compatibility label. See SRC-AGR-011 and SRC-AGR-012.
- FAO greenhouse guidance describes relay intercropping of leafy vegetables/herbs such as lettuce, green onion and basil with high-value vegetables such as tomato as a possible practice, while emphasizing spatial distribution, plant density, architecture, planting/harvest schedule, fertilization and crop protection. This is agricultural guidance, not a spaceflight validation. See SRC-AGR-013.
- Closed hydroponic solution reuse can accumulate phytotoxic root exudates; hydraulic connectivity can distribute root pathogens and waterborne viruses. Crop-specific uptake and substrate interactions alter individual ion concentrations, so pH and EC alone do not fully characterize nutrient suitability. See SRC-AGR-014 and SRC-AGR-015.

**Model implications:**
- Compatibility is a function of crop identity/cultivar, developmental stage, biomass/canopy, density, position, shared compartment setpoints, local light availability, airflow, root-zone configuration and sanitation/treatment capability.
- Support a compatibility envelope or performance penalty, not a universal yes/no species table. Crop pairs may be compatible for one stage or schedule and poor for another.
- Model light competition and canopy shading before adding speculative allelopathy or complex interspecies signalling. Shading is directly demonstrated and player-relevant.
- Shared nutrient loops are a separate design decision from shared atmosphere. They require nutrient reconditioning, contaminant/pathogen monitoring and treatment; independently plumbed root zones may still share a central water-preparation service.
- Use VPD (with air/leaf temperature assumptions explicit) as a more physiologically meaningful moisture metric than RH alone. RH remains a measurable state and is needed for condensation/disease processes.
- Do not hardcode the numerical ranges in cited general guidance as universal crop optima. They are crop-, cultivar-, stage-, hardware- and study-specific starting evidence requiring calibration.

**Scope restraint:** base-game compatibility should initially use crop-specific environmental response profiles, shared-compartment constraints, canopy/light competition, stage/schedule effects, root-zone separation or sharing, and aggregate sanitation risk. Do not introduce a giant static companion-plant chart, detailed allelopathic chemistry or pathogen species ecology without direct player relevance and adequate evidence. Earth greenhouse co-cultivation results are transferable evidence, not proof of performance in microgravity or a closed orbital facility.
