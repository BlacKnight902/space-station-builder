# SCI-ATM-001 — Atmosphere Composition and Revitalization Model

**Status:** Specified · implementation not started · scientific validation open  
**Authoritative owner:** Environment  
**Cross-domain contracts:** SCI-HUM-001 (crew metabolic boundary), SCI-WAT-001 (water/humidity), SCI-PWR-001 (electrical supply), SCI-THM-001 (temperature), SCI-REL-001 (equipment capability), SCI-OBS-001 (measurements)  
**Resolution:** compartment gas-species inventory plus connected ventilation network  
**Intended use:** station operations, crew exposure, life-support capacity, emergency response and forecasts. Not a clinical or flight-certification model.

## 1. Purpose and scope

Represent cabin atmosphere as a physical inventory of gas species in explicit pressure compartments. Predict total and partial pressure, humidity, ventilation transfer, contaminant accumulation, oxygen supply, carbon-dioxide removal, leakage and isolation consequences. A single scalar “air” or “pressure” value is insufficient: equal total pressure can conceal oxygen deficiency, elevated carbon dioxide, toxic contaminants or unsafe humidity.

Model only species and processes that can change habitability, equipment function, fire risk, crop growth, corrosion or player decisions. Fine CFD and molecular dynamics are not required where a validated compartment/network model preserves those consequences.

## 2. Evidence and source claims

- NASA describes ECLSS as managing pressure, oxygen, ventilation, carbon dioxide, trace contaminants, water and waste as coupled subsystems. E2 engineering evidence: https://www.nasa.gov/reference/environmental-control-and-life-support-systems-eclss/
- NASA identifies atmosphere revitalization requirements including oxygen supply, carbon-dioxide removal, trace contaminant control, particulate/microbial control and ventilation. E2: https://www.nasa.gov/reference/crew-systems/
- NASA JSC life-support capabilities include carbon-dioxide removal, oxygen generation, trace-contaminant monitoring and control, water recovery and distribution. E2: https://www.nasa.gov/reference/jsc-life-support-subsystems/
- Human exposure limits and operational thresholds must be transcribed from applicable, current human-system standards and mission profiles before they become authoritative gameplay limits. NASA-STD-3001 Volumes 1 and 2 are relevant sources, but SSB must record the exact applicable requirement, revision, units and tailoring: https://standards.nasa.gov/standard/NASA/NASA-STD-3001_VOL_1 and https://standards.nasa.gov/standard/NASA/NASA-STD-3001_VOL_2.

Evidence classes are assigned per claim. The existence and broad function of ECLSS subsystems are E2; ideal-gas relations and species mass balance are E1 within their assumptions; any SSB-specific thresholds, metabolic rates or simplified process performance remain E3/E4 until sourced and calibrated.

## 3. State variables and units

For each compartment:
- Geometric free volume, (V), m³; occupied/displaced volume is explicitly accounted for.
- Gas inventory (n_i), mol, for each tracked species (i).
- Gas temperature (T), K, supplied by SCI-THM-001.
- Total pressure (P), Pa, and species partial pressure (p_i), Pa.
- Relative humidity, %, derived from water-vapour partial pressure and saturation vapour pressure at (T).
- Contaminant and particulate inventories, with species-specific mass or molar units.
- Compartment integrity/leak conductance and isolation state.
- Ventilation edge flow, mol/s, direction and capacity.

The current pure integer kernel represents gas inventory in µmol and derives pressure in mPa from volume in L and temperature in mK. Environment adapters must convert mPa to Pa explicitly; the kernel does not yet define the authoritative compartment state schema.

Minimum tracked species are O₂, N₂, CO₂ and H₂O vapour. Additional trace species, particulates and microbial burden are separate typed inventories where evidence and gameplay require them. Do not hide trace contaminants inside a generic “air quality” scalar.

## 4. Governing relations

For an ideal-gas compartment:
[
P = rac{n_{mathrm{tot}}RT}{V}, qquad
p_i = rac{n_iRT}{V}, qquad n_{mathrm{tot}}=sum_i n_i.
]
Use absolute pressure and kelvin. The ideal-gas approximation is suitable for the intended cabin pressure/temperature envelope; document and test the envelope.

For each species and compartment:
[
rac{dn_i}{dt} =
sum dot n_{i,mathrm{in}}-sum dot n_{i,mathrm{out}}
+dot n_{i,mathrm{crew}}+dot n_{i,mathrm{process}}
-dot n_{i,mathrm{leak}}.
]
Transfers between compartments conserve species inventory. Chemical conversion must debit reactants and credit products with stoichiometry; it cannot simply increase oxygen or delete carbon dioxide. Processes may be represented by bounded throughput and efficiency only when their material outputs/residuals are explicit.

Ventilation flow is constrained by edge capacity and pressure/flow model. Mixing is an explicit compartment assumption; a flow edge does not imply instantaneous global homogenization. Leak flow must depend on pressure differential and a documented effective conductance/orifice model, or be supplied as a measured boundary rate.

Humidity is derived from water-vapour partial pressure and saturation vapour pressure at compartment temperature. Condensation transfers water from gas inventory to a liquid condensate inventory owned by the water system. It is not a loss unless the condensate is explicitly vented, leaked or discarded.

## 5. Inputs and outputs

**Inputs:** compartment volume and connections; initial species inventories; thermal state; crew count/activity metabolic boundary; equipment throughput, consumables and condition; water vapour/condensate transfers; external leak or vent boundary; power allocation; filter/sorbent state; sensor readings and uncertainty.

**Outputs:** total and partial pressures; oxygen and carbon-dioxide availability; humidity; contaminant levels; ventilation flow; scrubber/generator loading; condensate production; unsafe-condition flags; crew exposure boundary; demand and resource use; uncertainty and data age.

Environment receives aggregate occupancy/activity and metabolism rates from Civilization through frozen World snapshots. It must not inspect individual needs, moods or private decisions. Civilization receives exposure and environmental measurements through observations, not omniscient physical state, except Mission Control's authorized ground-truth view.

## 6. Coupling and causal requirements

- Crew metabolism consumes O₂ and produces CO₂, water vapour and heat. The metabolic boundary is supplied by SCI-HUM-001 and must conserve elemental mass at the interface.
- CO₂ removal and O₂ generation consume electrical power and may consume/produce water, sorbents, hydrogen or residual streams. Couple to SCI-PWR-001, SCI-WAT-001 and SCI-WST-001.
- Ventilation and fans consume power; gas temperature and humidity couple to SCI-THM-001.
- Plant photosynthesis/respiration and transpiration couple to SCI-AGR-001. Crop chambers may have distinct atmosphere compartments.
- Leaks, fire, toxic release and microbial contamination are hazards managed through SCI-REL-001.
- Sensors report observations with calibration, uncertainty, latency and failure state under SCI-OBS-001. Observation is not authoritative state.

## 7. Numerical and conservation rules

Authoritative simulation quantities use the project's integer/fixed-point conventions. Choose canonical scales (for example µmol, mPa, mK) only after range and overflow analysis. Keep all unit conversions explicit. Do not round each transfer independently in a way that creates or destroys material; use carried remainders or a balanced allocation method. Each tick must reconcile species inventories, boundary flows, chemical conversion and residuals.

No negative inventory is permitted. If a requested process exceeds available reactant, power or capacity, it is limited and the unmet demand is reported. A numerical clamp must never silently create a physically impossible state.

## 8. Failure modes and player-relevant consequences

Oxygen depletion; CO₂ accumulation; pressure loss; excessive or insufficient humidity; toxic/trace contaminant accumulation; particulate or microbial burden; fan/pump failure; filter breakthrough/saturation; valve failure; compartment isolation; sensor drift/failure; insufficient power; and common-cause loss of shared life-support equipment.

Detection, isolation, response and recovery are distinct. A failed sensor does not itself change the atmosphere. A failed scrubber changes removal capability; the atmosphere changes through the resulting species balance.

## 9. Assumptions, uncertainties and omissions

Assume compartment-level mixing only within a validated envelope. Local plumes, stratification, crew breathing-zone exposure, fire/smoke transport and detailed ventilation CFD are not represented unless a scenario makes them decision-relevant. Microbial species are initially aggregate burden categories, not organism-level ecology. Biological response to exposures is owned by SCI-HUM-001.

Thresholds, crew metabolic rates, trace-gas source terms, filter breakthrough curves and leak coefficients are unresolved until tied to specific sources or test data. They must not be guessed from game balance.

## 10. Verification and scientific validation

Required verification:
1. Ideal-gas unit tests and dimensional checks.
2. Single-species closed-compartment invariance at fixed volume/temperature.
3. Multi-compartment transfer conservation.
4. CO₂/O₂ process stoichiometry and elemental balance.
5. Leak and vent boundary accounting.
6. Humidity/condensation water balance.
7. Saturated filter, zero-power and failed-valve cases.
8. No negative inventories, overflow, nondeterminism or order-dependent transfer results.
9. Cross-platform deterministic replay and save/load continuity.

Required validation:
- Compare pressure/partial-pressure calculations with independently calculated reference cases.
- Compare selected ventilation, gas exchange and ECLSS process envelopes against published engineering data and test reports.
- Validate each chosen contaminant/crew exposure limit against exact current standard requirements and documented mission tailoring.
- Sensitivity analysis for volume, crew metabolic rates, leak rate, mixing, sensor uncertainty and process degradation.
- Independent review of model credibility for each intended use, following NASA-STD-7009B principles: https://standards.nasa.gov/standard/nasa/nasa-std-7009.

**Acceptance gate:** no production implementation is scientifically accepted until all tracked species have units, source terms, sinks, process stoichiometry, boundaries, calibrated parameters, validation cases and explicit limitations.

## 11. Status

Specified at model-contract level. No production atmosphere species-network implementation or scientific validation is claimed. Existing scalar pressure/air-quality gameplay variables remain legacy abstractions until explicitly migrated and differentially/regression tested.

## Research refinement — integrated oxygen recovery process boundary — 21 December 2026

NASA's 2026 system-of-systems study proposes evaluating Sabatier, reverse water-gas shift (RWGS) and Bosch options within a complete ECLSS architecture, comparing resource recovery, system complexity and mission-level mass demand. This is an integrated evaluation approach, not evidence that each process is operationally deployed. Source: SRC-ATM-002.

NASA's 2025 S-Bosch study models coupled reactions and includes species, momentum and energy balances, solid-carbon deposition, reactor void reduction, permeability changes and catalyst degradation. The report states that kinetic parameters taken from literature still require experimental determination for model validation. Source: SRC-ATM-003. NASA's SCOR project describes continuous Bosch and hydrogen-recovery technology development, including brassboard hardware and kinetic models; do not confuse these development deliverables with flight-qualified operational performance. Source: SRC-ATM-004.

**Model requirements:** oxygen recovery is a coupled material-conversion process, not a percentage bonus. Define the interface flows for CO2, hydrogen, water, oxygen, solid carbon and process residuals, with explicit cross-domain energy and heat exchanges. Recovery claims must distinguish theoretical limits, model predictions, laboratory/ground tests, brassboard demonstrations, flight demonstrations and operational qualification. No theoretical 100% recovery value may be used as an achieved gameplay rate without configuration-specific evidence.

**Scope restraint:** detailed reaction kinetics and reactor internals belong to a later technology path. For current gameplay, preserve mass/energy boundaries and the effects of available recovery equipment without simulating chemistry the player cannot design or operate.


## Research refinement — greenhouse environmental compartments and crop atmospheric exchange — 21 December 2026

Agricultural atmosphere must be represented as part of the station's compartment network, not as a single global greenhouse condition. SCI-AGR-001 defines the greenhouse/crop/root-zone hierarchy; this model owns the physical atmosphere and exchange.

**Requirements:**
- A greenhouse may contain one or more atmosphere compartments. Each has its own gas-species inventories, volume, temperature input, humidity, contaminant inventory, ventilation connections, control equipment and isolation state.
- Crop batches are located in a specific atmosphere compartment and contribute species-specific, stage-dependent exchange terms where supported: CO2 uptake/release, O2 release/consumption, transpired water vapour, sensible/latent heat boundary terms, and trace-gas emissions such as ethylene.
- Crop emissions are source terms, not decorative crop attributes. Their accumulation depends on biomass, developmental stage, compartment volume, ventilation/exchange, leakage and removal equipment. Do not assign a universal emission rate or toxicity threshold without a source and applicable configuration.
- Explicitly represent shared cabin-air, recirculated, filtered, scrubbed and isolated configurations. A compartment boundary is not necessarily a hermetic seal; exchange edges and equipment determine the actual transfer.
- Local temperature/humidity/light controls and root-zone control may differ in scope. Do not infer independent atmospheric control from independently controlled root modules.
- Shared environmental services remain Environment-owned networks. Their capacity, allocation, failure and maintenance consequences must propagate to all dependent compartments.

**Evidence boundary:** NASA's Advanced Plant Habitat demonstrates one controlled growth chamber with extensive environmental monitoring/control and independently controlled root modules. NASA closed-chamber studies demonstrate that ethylene production differs by crop and developmental stage and may rise sharply during rapid growth or tomato ripening (SRC-AGR-006 through SRC-AGR-008). This justifies tracking relevant crop atmospheric loads and the option to manage compartments separately. It does not establish universal crop injury thresholds, an optimal number of zones, or a requirement for complete atmospheric isolation.

**Scope restraint:** begin with deterministic well-mixed compartment inventories and explicit flow edges. Detailed plume transport, canopy CFD and spatially resolved concentration fields remain omissions unless the player must make a decision that depends on them or validation shows the aggregate model is inadequate.
