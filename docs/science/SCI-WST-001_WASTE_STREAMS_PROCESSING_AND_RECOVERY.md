# SCI-WST-001 — Waste Streams, Processing and Resource Recovery Model

**Status:** Specified · implementation not started · scientific validation open  
**Authoritative owner:** Environment  
**Cross-domain contracts:** SCI-HUM-001, SCI-ATM-001, SCI-WAT-001, SCI-AGR-001, SCI-PWR-001, SCI-THM-001, SCI-MFG-001, SCI-REL-001, SCI-OBS-001  
**Resolution:** typed material streams, storage and process network  
**Intended use:** safe collection, containment, processing, recovery, residual management and resource accounting.

## 1. Purpose and boundary

Represent waste as physical material flows with composition, contamination, location, hazard class, processing state, recoverable fractions and residual destinations. “Waste” is not a sink that removes resources from the simulation. Waste may be stored, treated, stabilized, recycled, converted or exported, but every mass transfer and conversion must be accounted for.

Include metabolic waste, wastewater residuals, crop residues, food waste, packaging, maintenance scrap, spent filters, contaminated materials and process byproducts when they materially affect safety, storage, resource security or player decisions. Exact stream taxonomy can be expanded without changing the conservation contract.

## 2. Evidence and sources

- NASA ECLSS describes waste management as a core life-support function alongside water recovery and air revitalization: https://www.nasa.gov/reference/environmental-control-and-life-support-systems-eclss/ (E2).
- NASA technology taxonomy includes waste collection, processing, resource recovery, residual storage, trash volume reduction/stabilization and metabolic waste management: https://ntrs.nasa.gov/api/citations/20190031953/downloads/20190031953.pdf (E2 taxonomy).
- NASA's water recovery programme describes supercritical water oxidation as a developing treatment approach with stated high-temperature/high-pressure operating conditions; this is not assumed to be installed or mature station capability: https://www.nasa.gov/ames/space-biosciences/water-recovery-systems/ (E2 for the reported research programme; applicability to SSB is E3/E4).

These sources establish subsystem functions and candidate processes, not universal yield, safety, power or maturity values. SSB-specific process parameters require configuration-specific evidence.

## 3. State representation

Each stream lot records:
- Total mass, kg, and where relevant volume, m³, with density basis.
- Composition vector by material class or species mass.
- Water content, dry matter and phase where relevant.
- Location, container capacity, accessibility and containment state.
- Hazard/contamination classification and provenance.
- Age, degradation, biological activity or process condition where relevant.
- Recoverable fractions and the evidence/uncertainty behind them.
- Processing history and residual routing.

Initial classes may include aqueous waste, urine, faecal/biological solids, food/crop biomass, packaging/polymer, metal, glass/ceramic, spent media/filter, mixed trash and hazardous/contaminated waste. A class is not a chemical species; composition details are required where a process depends on them.

## 4. Conservation and processing

For a closed station boundary:
[
Delta M_{mathrm{station}} =
M_{mathrm{import}}-M_{mathrm{export}}.
]
Internal transfers between inventories, compartments and equipment cancel in the station-wide balance. For each process:
[
M_{mathrm{feed}} =
M_{mathrm{product}}+M_{mathrm{residual}}+M_{mathrm{emission}}+Delta M_{mathrm{process inventory}}.
]
Any apparent mass deficit must be explained by a measured external boundary or a documented transformation with stoichiometric products. Energy use is separately accounted for in SCI-PWR-001; mass and energy are not interchangeable.

Recovery yield is process- and feed-specific:
[
m_{mathrm{recovered},j} le m_{mathrm{feed},j}
]
for a conserved material (j), subject to contamination, purity, equipment capacity and process efficiency. Recovered material enters a new inventory with a quality grade and provenance; it is not automatically equivalent to virgin material. Reprocessing loops must not duplicate mass.

Biological decomposition, oxidation, pyrolysis, compaction, sterilization and sorting are separate process classes. Each has inputs, outputs, residuals, energy/heat requirements, throughput, emissions, hazards and operating constraints. Do not assume that waste mass disappears because a process is labelled “recycling”.

## 5. Storage and hazard behaviour

Storage capacity is finite. Accumulation affects access, hygiene, fire loading, microbial growth, odour/volatile emissions, contamination risk and available work area as supported by evidence. Containment failure creates explicit flows to atmosphere, water, surfaces or external space. A hazardous stream cannot be mixed with a clean stream without an explicit contamination transfer.

Waste lots can be:
- Uncollected.
- Collected and contained.
- Quarantined.
- Awaiting processing.
- Processing.
- Stabilized.
- Recovered into a quality-bearing resource.
- Stored as residual.
- Exported/disposed through an explicit boundary.

Collection and processing require labour, equipment, power, consumables, access and time. Civilization supplies aggregate labour availability and qualifications; Environment owns physical process execution and outcomes.

## 6. Coupling

- Human metabolism and hygiene create waste streams through SCI-HUM-001.
- Water treatment creates brine, concentrate, spent media and sludge through SCI-WAT-001.
- Atmosphere filtration and CO₂ processing create spent sorbents and byproducts through SCI-ATM-001.
- Crop harvest and pruning create biomass streams through SCI-AGR-001.
- Manufacturing and maintenance create scrap, offcuts, failed parts and spent consumables through SCI-MFG-001.
- Processing consumes power and may reject heat through SCI-PWR-001 and SCI-THM-001.
- Storage/processing failure and contamination spread couple to SCI-REL-001.
- Sensors and sampling couple to SCI-OBS-001.

## 7. Assumptions, uncertainties and omissions

Use aggregate composition classes where detailed chemistry is not required for the decision. Do not assume a single recovery percentage for all waste or all feedstock. Microbial ecology, pathogen survival, reaction kinetics, toxic emissions and process-specific yields remain unresolved until supported by selected technologies and evidence. Do not represent an unqualified technology as routine capability.

Full molecular reaction networks, detailed fluid dynamics, organism-level ecology and every packaging constituent may be omitted only where the retained stream model preserves mass, contamination, hazard and recoverability consequences. The omission register must name the validity envelope and reconsideration trigger.

## 8. Verification and validation

Verification:
1. Station-wide and process-level mass balance closes for every stream.
2. Internal transfers cancel; imports/exports are explicit.
3. Processing yields cannot exceed feedstock or capacity.
4. All products, emissions, residuals and process inventory changes are recorded.
5. Contamination transfers are explicit and cannot be silently erased by mixing.
6. Storage capacity, access, containment and hazard transitions are tested.
7. Recovery quality/provenance is retained and cannot be promoted to virgin-grade by a label.
8. Power, heat and labour requirements couple to their owning systems.
9. Deterministic ordering, save/load and long-run conservation are tested.

Validation:
- Compare selected stream and process models with documented spaceflight waste-management engineering data.
- Calibrate only the processes actually represented in the game and within their stated feedstock/operating envelope.
- Test sensitivity to composition, moisture, storage duration, contamination, equipment degradation and recovery efficiency.
- Independent review against NASA-STD-7009B model credibility principles.

**Acceptance gate:** no waste process is scientifically accepted until it closes its mass balance, accounts for emissions/residuals, has a defined feedstock and operating envelope, and demonstrates validated recovery quality.

## 9. Status

Specified at model-contract level. No production waste-stream network, process kinetics or scientific validation is claimed. Existing waste abstractions remain incomplete until mapped to these stream and balance contracts.

## Research refinement — biological wastewater conditioning and biofilm residuals — 21 December 2026

NASA's managed-microbial Aeration Module work treats organic loading in condensate and urine distillate before downstream physical-chemical treatment. It is a technology-development effort using representative wastewater recipes, targeting TRL 4 to 5; possible plant-system reuse of effluent is being evaluated. It is not an operationally qualified waste-processing pathway. Sources: SRC-WAT-002 and SRC-WAT-003.

Where a biological treatment process is represented, account for feedstock composition, oxygen input, process energy/heat, treated liquid, biomass, separated solids, off-gas and all residuals. Do not make organic mass disappear through a generic “biological processing” action. Biofilm removed from equipment, spent media and treatment sludge remain explicit waste/residual streams with appropriate contamination and handling state.

**Scope restraint:** the base game needs typed waste and residual accounting plus player-relevant contamination/maintenance consequences, not individual microbial populations or detailed reactor chemistry. Any treated output routed to agriculture or potable storage must pass the separate SCI-WAT-001 quality gate.
