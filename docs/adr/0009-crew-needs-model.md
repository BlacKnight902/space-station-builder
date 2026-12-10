# ADR-0009: Crew needs model

**Status:** D1–D4 **Accepted** (owner, 2026-12-10) · implementation in stage 1, "an ordinary month"

Design source: the Crew Life and Needs Design doc (Claude Docs), sections "Individual needs", "Daily life", "Decision-making" and "Decisions needed from the owner".

## Decisions accepted by the owner
- **D1, the need set.** Six needs (rest, food, safety, belonging, purpose, privacy) plus fitness in low gravity. Each is an integer from 0 to 1000, with bands comfortable (600+), fine (350–599), strained (150–349) and critical (below 150).
- **D2, morale.** Morale is derived from individual needs, never stored. A person's mood is the average of their needs with the lowest counted three times. Station morale is the average mood.
- **D3, player control.** The player sets priorities, rotas, offices and orders (overtime, rationing). Direct control of individuals is reserved for emergencies.
- **D4, named stories.** Everyone is a named individual.

## Consequences
- Daily life is opt-in through a `life` block in the founding data. Without it, nothing about people changes, so the JavaScript reference scenarios stay bit-identical. Readiness Q7 is unaffected: the reference is frozen as reference v1.
- The duty rota is an institution held in data (`kind: "rota"`), so it can be changed without code.
- Free-time choices are held for 60 minutes. A free activity is re-chosen when the hold ends or a rota block ends.
- Each order that strains a need is an event, and band changes (`need.strained`, `need.critical`, `need.recovered`) name it as their cause.

## Still open
D5–D8 (departures, families, realism level, later slices) are not decided.
