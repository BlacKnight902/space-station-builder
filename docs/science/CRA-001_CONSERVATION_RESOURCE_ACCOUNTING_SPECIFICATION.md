# CRA-001 — Conservation and Resource Accounting Specification

**Status:** Foundational baseline specified · 18 December 2026  
**Owner:** Environment for physical stocks/flows/services; World for transaction ordering and atomic commitment; Civilization for person-level consumption/demand.

## 1. Purpose

Every consequential physical quantity must have an explicit accounting boundary. Mass, energy, momentum, charge and other applicable conserved quantities must not appear, disappear or change without a documented transfer, conversion, import/export, storage change, consumption or loss.

## 2. Accounting boundaries

Each model defines:
- Control volume/system boundary and external interfaces.
- Opening/closing state and interval.
- State quantities, flow quantities, units and sign conventions.
- Sources, sinks, transformations, transfers and losses.
- Storage capacity and accessible location.
- Quality/contamination/temperature/phase where it changes usability or physical behaviour.
- Numerical tolerance and treatment of rounding residuals.

Transfers between internal nodes change location, not total system quantity. External imports and exports are explicit boundary flows.

## 3. Material resource balance

For each material resource over interval (\Delta t):
[
S_{open}+P+I+R=S_{close}+C+X+L
]
where (S) is stock, (P) production, (I) imports, (R) recovered output, (C) consumption, (X) exports and (L) declared losses/residuals. Conversions must account for every input and output stream, including by-products and waste.

Quantity is not equivalent to usable quantity. A contaminated, inaccessible, incompatible or unprocessed resource cannot be treated as available to every consumer.

## 4. Energy and power

Power is a rate of energy transfer; energy is an accumulated quantity:
[
E=\int P(t)dt
]
A one-minute interval uses 60 seconds. W and J, or W and Wh, must not be conflated. Conversion losses, storage changes, curtailed generation and unserved demand must be accounted explicitly.

Thermal energy and electrical energy are related through component dissipation and conversion, but cannot be double-counted. Energy converted to heat is assigned to the receiving thermal node.

## 5. Momentum, charge and other invariants

When a model includes propulsion, collisions, rotating machinery or electrical circuits, identify applicable momentum, angular momentum and charge/current balance constraints. If the game abstraction does not model a conserved quantity directly, document the boundary and preserved consequences.

Information is not a conserved physical substance. Its provenance, transformation, timing, corruption, access and loss are nevertheless traceable.

## 6. Units and numerical policy

- SI units are canonical for physical models.
- Every variable has dimension, unit, scale and conversion definition.
- Gameplay units are explicitly labelled and never presented as physical units.
- Integer/fixed-point authoritative state declares scale, overflow bounds, rounding and remainder handling.
- Rounding residuals are carried, allocated or reported; they are not silently destroyed.
- Unit conversions and derived parameters are tested dimensionally and numerically.

## 7. Transaction rules

A physical conversion/transfer is atomic unless the model explicitly defines staged processing. A failed operation must not partially consume inputs. Every committed flow is attributable to tick, operation, source, destination, resource, amount, quality change and causal event where appropriate.

## 8. Required tests

- Balance closes for each resource and applicable conserved quantity.
- Transfers preserve system totals.
- Conversions account for outputs, by-products and residuals.
- No negative stock, impossible capacity or inaccessible consumption.
- Storage changes reconcile with charge/discharge and thermal energy.
- Rounding/quantization does not create systematic resource drift.
- Save/load continuation preserves all ledgers.
- Integrated flows close across Environment, Civilization and World boundaries.

## 9. References

- NIST Guide to SI and metrological traceability: https://www.nist.gov/metrology/metrological-traceability
- NASA Systems Engineering Handbook, systems analysis and verification: https://science.nasa.gov/wp-content/uploads/2023/04/nasa_systems_engineering_handbook_0.pdf
- NASA power systems overview, generation/storage/distribution: https://www.nasa.gov/smallsat-institute/sst-soa/power-subsystems/

**Current limitation:** this specification defines accounting requirements. The existing game-tuned water/food/power rules are not thereby physically validated; each must be reconciled to a model-specific ledger.
