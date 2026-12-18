# EVD-001 — Scientific Evidence and Uncertainty Register

**Status:** Foundational baseline specified · 18 December 2026  
**Owner:** Whole-game scientific governance; each model owner maintains its own claims and sources.  
**Purpose:** ensure every scientific claim and model parameter has traceable evidence, applicability, uncertainty and revision history.

## 1. Evidence classes

Assign evidence class to individual claims, not to an entire document or subsystem.

- **E1 — Established science:** well-supported physical law, measured constant, replicated observation or mature scientific consensus within a stated domain.
- **E2 — Demonstrated engineering:** measured or flight/operationally demonstrated engineering behaviour under documented conditions.
- **E3 — Plausible extrapolation:** defensible projection beyond directly demonstrated conditions, with assumptions and uncertainty explicit.
- **E4 — Unresolved research:** evidence is incomplete, conflicting, sparse or not sufficient to determine a reliable model.
- **E5 — Speculation:** conjectural scenario or hypothesis not established by available evidence.

Evidence class does not describe implementation quality. A model can be coded and tested while its assumptions remain E3/E4. A deterministic test does not upgrade an evidence class.

## 2. Claim and source records

Each consequential claim receives a stable claim ID and records:
- Exact claim and intended use.
- Model/parameter and authoritative owner.
- Evidence class and rationale.
- Source title, author/organization, exact version/revision/date, section/table/figure/page, URL or stable dataset identifier.
- Source type: primary measurement, operational/flight data, peer-reviewed study, technical standard, engineering report, textbook/synthesis or secondary explanation.
- Conditions, population, environment, configuration and operating envelope to which the evidence applies.
- Reported uncertainty, limitations, systematic effects and known disagreement.
- How the source value was transformed, fitted, interpolated or extrapolated into the model.
- Review date, supersession status and next review trigger.

A bibliography without a claim-to-source mapping is not sufficient. A source's institutional authority does not make an extrapolation from it valid.

## 3. Uncertainty taxonomy

Keep separate:
- Measurement uncertainty: uncertainty in observed values.
- Parameter uncertainty: uncertainty in model parameters.
- Numerical uncertainty/error: solver, discretization, precision and rounding.
- Model-form uncertainty: uncertainty due to omitted or simplified mechanisms.
- Initial/boundary-condition uncertainty: uncertainty in supplied starting state or external inputs.
- Forecast uncertainty: propagation of the above over time and scenario assumptions.
- Decision uncertainty: incomplete information available to a crew/institution, which is not itself physical uncertainty.

Do not collapse uncertainty into an unexplained “confidence” percentage. State the quantity, unit, interval/distribution or qualitative basis, time horizon and correlation assumptions.

## 4. Evidence rules

1. Prefer primary measurements and operational data for empirical claims; use standards for requirements and engineering constraints; use peer-reviewed synthesis for broader interpretation.
2. Check source version, publication date and applicable environment.
3. Separate measured value from nominal, design, guaranteed, worst-case and illustrative values.
4. Preserve uncertainty when converting units or deriving parameters.
5. Do not transfer Earth laboratory conditions to orbital, lunar or other environments without justification.
6. Do not use a single operational example as a universal law.
7. Conflicting credible sources remain visible until reconciled.
8. If evidence is unavailable, classify E4 or E5 rather than inventing a precise value.
9. Revisit claims when source revisions, new measurements, operating envelope or game scope changes.

## 5. Acceptance and audit

A claim is evidence-complete only when its source, applicability, uncertainty, transformation and review history are recorded. Every model record must link to its claims. Evidence review is independent of implementation review, code verification, scientific validation and owner acceptance.

## 6. References

- NASA-STD-7009B, *Standard for Models and Simulations*, establishes credibility considerations across model/simulation lifecycle: https://standards.nasa.gov/standard/nasa/nasa-std-7009
- NIST, *Metrological Traceability: FAQs and Policy*, explains documented reference chains and uncertainty: https://www.nist.gov/metrology/metrological-traceability
- NIST TN 1297, *Guidelines for Evaluating and Expressing the Uncertainty of NIST Measurement Results*: https://www.nist.gov/pml/nist-technical-note-1297

**Current limitation:** this baseline defines the evidence-control process. It does not itself populate all SSB model claims or constitute scientific validation.
