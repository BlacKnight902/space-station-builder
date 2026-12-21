# SCI-WAT-001 — Water Quantity, Quality and Recovery Model

**Status:** Specified · implementation not started · scientific validation open  
**Authoritative owner:** Environment  
**Cross-domain contracts:** SCI-ATM-001, SCI-WST-001, SCI-HUM-001, SCI-AGR-001, SCI-PWR-001, SCI-THM-001, SCI-REL-001, SCI-OBS-001  
**Resolution:** storage and processing network with quality-bearing water lots  
**Intended use:** water availability, potable safety, treatment, recycling, contamination, agricultural and industrial demand.

## 1. Purpose

Represent water as a conserved material inventory whose quantity, quality, location, accessibility, temperature, ownership and process history affect whether it can be used. A single “water” stock is inadequate: brine, condensate, greywater, urine, contaminated process water and potable water are not interchangeable.

The model covers collection, storage, transfer, treatment, purification, recovery, consumption, evaporation, leakage, contamination and residuals. It does not simulate individual molecules.

## 2. Evidence and source claims

- NASA's ISS Water Recovery System collects wastewater streams including urine and cabin humidity condensate, processes them through filtration and catalytic oxidation, monitors conductivity and reprocesses off-specification water. NASA reports approximately 90% recovery for the station system described on the page; this is configuration-specific engineering evidence, not a universal design constant: https://www.nasa.gov/reference/environmental-control-and-life-support-systems-eclss/ (E2).
- NASA Ames describes water recovery technology development including reverse osmosis, forward osmosis, electrolysis and biofilm mitigation: https://www.nasa.gov/ames/space-biosciences/water-recovery-systems/ (E2/E3 depending on the technology and operating maturity).
- NASA life-support taxonomy identifies supply, storage, wastewater processing, brine processing and microbial control as water management functions: https://ntrs.nasa.gov/api/citations/20190031953/downloads/20190031953.pdf (E2 taxonomy).
- Applicable potable-water acceptance criteria must be sourced by mission context and exact current standard; the game must not infer drinking safety from a generic purity percentage.

## 3. State variables

Each water lot or homogeneous tank contains:
- Water mass (m_w), kg.
- Temperature, K.
- Location and tank identity.
- Phase: liquid, vapour, ice or mixed only if the chosen model supports it.
- Quality vector of tracked constituents, expressed as mg/kg, mg/L or mol/kg with density conversions explicit.
- Microbial/biological burden as a separate typed measurement, not merged with dissolved chemical concentration.
- Provenance and processing history.
- Availability state: accessible, reserved, isolated, quarantined or unusable.

Tracked contaminant classes must be selected from evidence and use cases: dissolved salts, organic contaminants, volatile compounds, particulates, metals, microbial burden and process-specific residuals. “Quality” is a vector with limits, not one arbitrary score.

## 4. Conservation and process equations

Water mass balance over a tick:
[
Delta M_w = M_{mathrm{in}}-M_{mathrm{out}}+M_{mathrm{generated}}-M_{mathrm{consumed}}-M_{mathrm{leaked}}-M_{mathrm{vented}}.
]
Every process must account for water in product, reject, brine, vapour, sludge and other residual streams. A recovery process cannot create water. A process may transform contaminants without destroying mass; chemical reaction products must be represented in the appropriate stream.

For a well-mixed tank, contaminant mass is (m_j=C_j m_w) under a consistent concentration basis. Mixing two lots conserves both water mass and each tracked contaminant mass. Treatment is represented by a species-specific removal fraction or throughput curve with explicit uncertainty and residual destination:
[
m_{j,mathrm{out}} = m_{j,mathrm{in}}(1-eta_j), quad
m_{j,mathrm{removed}} = m_{j,mathrm{in}}eta_j.
]
The removed mass is credited to spent filter, concentrate, brine, sludge, gas or another identified sink. Do not set quality to potable without a mass balance and all required constituent limits.

Treatment throughput is limited by equipment capacity, power, consumables, temperature, fouling and condition. Recovery fraction is a measured/parameterized result, not a universal constant. Rejected water remains an inventory and may be reprocessed, stored, isolated or disposed of.

## 5. Inputs and outputs

**Inputs:** crew consumption and excretion boundary; food moisture and crop uptake; humidity condensate; process wastewater; tank capacity; pipe network; treatment equipment and consumables; power/thermal conditions; leak rates; contamination sources; sensor data; mission standards.

**Outputs:** accessible potable mass; non-potable mass by quality class; contaminant concentrations; tank levels; process throughput; recovery yield; reject/brine/residual streams; shortages; contamination warnings; demand forecasts; and uncertainty.

Environment receives aggregate water demand and metabolic/waste streams from Civilization through World snapshots. It returns available quality classes and physical exposure/shortage conditions. It does not decide individual consumption priorities.

## 6. Quality and safety semantics

Potability is a threshold decision across the complete required constituent set and treatment assurance, not a weighted average. A lot that fails any required limit is not potable for that use. Different uses (drinking, hygiene, crop irrigation, cooling, cleaning, industrial processing) may have different specifications. These must be independently sourced and labelled.

Quarantine, retesting, reprocessing and release are distinct states. A sensor result has uncertainty and can be stale or faulty. The actual water quality remains authoritative state; player/crew knowledge is observation with provenance and confidence.

## 7. Cross-domain causal chains

- Crew intake, metabolism, urine and perspiration couple to SCI-HUM-001 and SCI-WST-001.
- Cabin humidity condensate and evaporation couple to SCI-ATM-001 and SCI-THM-001.
- Crop transpiration, irrigation and nutrient solution couple to SCI-AGR-001.
- Water processing, pumps, heating and disinfection consume SCI-PWR-001 energy and may add heat under SCI-THM-001.
- Process residuals and brine couple to SCI-WST-001.
- Leaks, contamination and treatment degradation couple to SCI-REL-001.
- Conductivity, microbial and contaminant measurements couple to SCI-OBS-001.

## 8. Numerical requirements

Use integer mass and constituent inventories with fixed, documented scales. Keep density and concentration conversions explicit and temperature-dependent where required. Use carried remainders for fractional process yields. Transfers conserve total mass and contaminant mass; transformations account for reaction products and residuals. Tank capacity, pipe capacity and process throughput are distinct limits. Do not equate total inventory with usable inventory.

No silent deletion for “consumption”: water consumed by people must leave the station inventory through a metabolic boundary, with resulting water in urine, perspiration, breath and waste streams represented consistently. Water incorporated into crops, food, products or stored waste remains in those systems until an explicit transfer.

## 9. Failure modes and uncertainty

Contamination; cross-connection; tank leak; pump failure; frozen/overheated line; filter breakthrough; membrane fouling; microbial growth; sensor drift; treatment bypass; brine accumulation; power loss; insufficient treatment consumables; inaccessible tank; and common-cause contamination of multiple stores.

Unknowns include stream composition under SSB operating assumptions, process-specific recovery rates, filter life, microbial growth and biofilm behaviour, and exact quality limits for each use. Do not import ISS's reported recovery percentage as an unqualified parameter for all stations.

## 10. Verification and validation

Verification cases:
1. Closed-loop water mass conservation over all connected compartments and stores.
2. Mixing preserves water and each contaminant mass.
3. Treatment removal is credited to explicit residual inventories.
4. Recovery yield never exceeds process input or capacity.
5. Multiple sequential treatments preserve provenance and cumulative contaminant balance.
6. Leakage, venting, consumption and phase changes balance at system boundary.
7. Zero power, saturated filters, failed sensors and quarantined lots behave correctly.
8. No negative mass, capacity overflow, integer overflow or order-dependent allocation.
9. Deterministic replay and save/load round trip preserve all water lots and process history.

Validation:
- Reproduce published ECLSS water processor mass-flow and quality cases where data are available.
- Calibrate treatment rates and recovery fractions against configuration-specific measured engineering data.
- Validate quality classification against the exact mission-relevant drinking/use standards.
- Perform uncertainty/sensitivity analysis for influent composition, fouling, microbial burden, sensor uncertainty, recovery efficiency and demand.
- Independently assess model credibility for each use, consistent with NASA-STD-7009B.

**Acceptance gate:** a production implementation is not scientifically accepted until mass and contaminant balances close, use-specific quality criteria are traceable, process residuals are explicit, and validation data cover the declared operating envelope.

## 11. Status

Specified at model-contract level. No production quality-bearing water network or scientific validation is claimed. Existing scalar water stocks remain partial gameplay abstractions.

## Research refinement — microbial burden, biofilm and biological pretreatment — 21 December 2026

NASA's 2026 work adds evidence that biofilm is a material water-recovery reliability problem and that biologically mediated wastewater conditioning is under investigation.

- NASA's Aeration Module work proposes controlled aerobic microbial treatment of organic loads in humidity condensate and urine distillate upstream of physical-chemical recovery. Testing uses representative wastewater recipes; the stated development objective is to move the module from TRL 4 to 5. Potential reuse of effluent in plant systems is being evaluated, not established as operational practice. Source: SRC-WAT-002.
- NASA's Biofilm Test Stand presentation reports comparison of 17 mitigation techniques in smaller-scale ISS-like conditions, with attention to efficacy, complexity and integration. This is comparative development evidence, not a universal ranking or proof of flight qualification. Source: SRC-WAT-003.
- NASA describes biofilm as a cause of clogging, equipment damage and reduced recovery-system efficiency. Source: SRC-WAT-004.

**Model requirements:** microbial burden, organic loading, biofilm accumulation and dissolved chemical contaminants are distinct quantities. Biofilm may reduce flow capacity and treatment performance, increase maintenance and consumable demand, and damage equipment. Biological pretreatment must have explicit feed conditions, process outputs, biomass/residual handling and failure/containment behaviour. Biologically conditioned effluent is not automatically potable or crop-safe; release for each use requires downstream treatment and quality criteria.

**Scope restraint:** use an aggregate microbial/biofilm state and observable process consequences. Do not simulate individual species, community ecology or biofilm fluid mechanics in the base game. The Aeration Module is a conditional advanced technology, not standard starter equipment. Do not import its proposed performance as an established recovery parameter.


## Research refinement — crop-specific recirculation and compatibility — 21 December 2026

Root-zone compatibility is independent of atmospheric compatibility. A shared nutrient-water loop can couple otherwise separate crop batches through both chemistry and biology:
- Crop-specific nutrient uptake, evapotranspiration, source-water chemistry and substrate exchange change pH, EC and individual ion concentrations. pH and EC alone are insufficient to establish that recovered solution remains suitable for every connected crop.
- Reuse can accumulate root exudates with phytotoxic effects (autotoxicity), depending on crop, concentration and time.
- Hydraulic connectivity can distribute root pathogens and waterborne viruses across connected crops. Treatment efficacy depends on the target organism, dose, water quality, flow and verification; no universal disinfection setting is established here.
- Closed-loop reuse can reduce water/fertilizer losses but requires monitoring, treatment, nutrient reconditioning and sometimes managed partial renewal.

**Architecture implication:** support independent root-zone loops, shared loops, and shared central water/nutrient preparation with locally isolated return loops as distinct configurations. Do not equate shared water source with shared recirculation. Record loop membership and physical flow paths explicitly. See SRC-AGR-014 and SRC-AGR-015.

**Scope restraint:** model aggregate water/nutrient chemistry and microbial/contamination state with traceable flows and treatment; do not simulate individual microbial taxa or root-exudate chemistry in the starter game. Do not assign quantitative compatibility or infection probabilities without configuration-specific validation.
