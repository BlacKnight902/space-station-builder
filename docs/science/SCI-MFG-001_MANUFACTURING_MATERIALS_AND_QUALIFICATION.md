# SCI-MFG-001 — Manufacturing, Materials and Process Qualification Model

**Status:** Specified · implementation not started · scientific validation open  
**Owner:** Environment for physical production assets, material inventories and part state; Civilization for skills, design knowledge, process control and institutional qualification  
**Dependencies:** SCI-PWR-001, SCI-THM-001, SCI-WST-001, SCI-STR-001, SCI-REL-001, SCI-OBS-001, HIC-001  
**Resolution:** feedstock lots, process routes, equipment and produced part lots.

## 1. Purpose

Represent manufacturing as a constrained transformation of qualified feedstock through a defined process, equipment, labour and quality-control chain. Research knowledge does not automatically confer industrial capability. A design is not a manufactured part; a manufactured part is not necessarily qualified; recovered material is not automatically equivalent to virgin material.

## 2. Evidence

- NASA-STD-6030 (revalidated 3 April 2026) defines additive-manufacturing requirements for spaceflight systems, including design, fabrication and testing: https://standards.nasa.gov/standard/NASA/NASA-STD-6030 (E2 standard).
- NASA's scope notes that in-space additive manufacturing is included but requires significant tailoring: https://standards.nasa.gov/node/2739 (E2).
- NASA structural and fracture-control standards require material/process and inspection evidence for safety-critical hardware: https://standards.nasa.gov/standard/nasa/nasa-std-5001 and https://standards.nasa.gov/standard/NASA/NASA-STD-5019 (E2).

These standards do not imply that all additive processes or feedstocks are mature for arbitrary in-space production. SSB must represent a specific process/material capability and its qualification envelope.

## 3. State variables

Feedstock lot: material identity, composition, mass, purity/contamination, provenance, recovered/virgin status, storage state and qualification.

Process: route, equipment, operating parameters, energy/thermal demand, throughput, tooling, consumables, operator qualification, process capability, defect modes and calibration.

Part lot: design revision, material/process provenance, geometry/class, mass, measured properties, defect/inspection record, acceptance state, allowable use and traceability.

## 4. Model form

Each process is a directed transformation:
[
	ext{feedstock}+	ext{energy}+	ext{consumables}+	ext{labour}
ightarrow 	ext{product}+	ext{scrap}+	ext{emissions}+	ext{residuals}.
]
Mass of each conserved element/material is balanced across input, output and process inventory. Energy and heat are accounted for in SCI-PWR-001/SCI-THM-001. Process yield is feedstock- and parameter-specific, bounded by input mass and qualified equipment capacity.

A process capability record defines valid material composition, geometry, parameter window, environmental conditions, equipment state, operator qualification and inspection method. Outside that envelope, the output is unqualified or rejected. Defect probability may be modeled statistically only with process-specific data; otherwise use explicit deterministic quality states and label them uncalibrated.

Qualification has separate stages: design verification; process qualification; equipment/material qualification; operator qualification; production inspection; part acceptance; and service-life/repair compatibility. A successful print or assembly is not proof of structural capability.

## 5. Inputs and outputs

Inputs: design revision; material lots; process route; machine capability/condition; energy; heat rejection; consumables; tooling; labour/skills; operating parameters; environmental conditions; inspection resources.

Outputs: part lot and properties; yield; scrap/residuals; process time; energy/heat; defects; qualification and inspection state; traceability; and uncertainty.

## 6. Causal integration

- Material quality and structure requirements derive from SCI-STR-001.
- Process degradation and equipment failure derive from SCI-REL-001.
- Power/thermal requirements derive from SCI-PWR-001 and SCI-THM-001.
- Scrap, spent consumables and emissions flow to SCI-WST-001/SCI-ATM-001.
- Qualified operators and institutional process knowledge derive from Civilization/HIC-001.
- Inspection and process sensors use SCI-OBS-001.

## 7. Uncertainty and omissions

Do not assume arbitrary raw materials can be refined into any desired alloy/polymer/ceramic. Ore extraction, refining, alloy chemistry, powder handling, microstructure, residual stress, porosity, anisotropy, fatigue and vacuum compatibility are separate process concerns. They may be abstracted by qualified material/process envelopes only when the retained capability, quality, failure and repair consequences remain valid.

## 8. Verification and validation

Verification: mass/element balance; capacity and process parameter bounds; feedstock compatibility; no unqualified part used in a qualified role; process and part revision traceability; scrap/residual accounting; power/thermal accounting; operator qualification; and deterministic reproducibility.

Validation: compare represented processes with NASA-STD-6030/6033 requirements and selected process qualification/test datasets; validate material properties and defect distributions only for the exact process/material envelope; verify inspection coverage and part acceptance criteria. Sensitivity analysis must cover feedstock quality, process drift and equipment condition.

**Acceptance gate:** every manufacturing recipe must identify feedstock, process window, equipment, labour, outputs/residuals, quality evidence and qualified use. Research completion alone never unlocks unrestricted manufacturing.

## 9. Status

Specified at model-contract level. No general manufacturing capability or material qualification system is implemented or scientifically validated.
