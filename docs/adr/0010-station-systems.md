# ADR-0010: Station systems connect work, supplies, equipment and people

**Status:** Proposed · implemented and tested in 0.3.0 · awaiting owner acceptance

Owner request (2026-12-10): "Make sure everything connects to each other logically, setting up additional factors when appropriate. Make sure the station runs like a realistic one, before we switch to 3D next."

## Decision (implemented, pending acceptance)
Station systems live in the environment (`sim/environment/systems.gd`) because they are physical. They are installed only when the founding data has a `station` block, so the reference scenarios and the stage 1 month are unchanged.

The loop is: **people → work → equipment and stocks → conditions → people.**

| Factor | Driven by | Feeds into |
|---|---|---|
| Equipment wear (scrubber, power, water recycler) | Time: about 40–60 condition points a day | Below 300 a unit is degraded (half output); at 0 it fails and needs a spare |
| Maintenance | Engineers' effort, routed to the most worn unit | Condition; a failed unit consumes a spare to restart |
| Work effort | Rest and mood (4 when well, down to 1 when exhausted) | Maintenance and food growing |
| Food | Stock; greenhouse work grows about a quarter of the diet; meals consume it | Meals; a missed meal names the stock event behind it |
| Water | Stock; 4 L per person a day; the recycler recovers 93% (80% degraded, 0% failed) | Meals and food growing stop without water |
| Spares | Stock; used by breach patches and failed units | Repairs wait for the next ship |
| Power | Supply scaled by the power unit's state | Without power: no scrubbing, no repressurising, no growing |
| Air | The scrubber's state and headcount | `air.low` names the failing unit as its cause |
| Resupply | A ship every 30 days with food, water and spares | Stocks; `supply.arrived` |
| Healing | Medic at work (1 per 10 min), sleep (1 per hour), else 1 per 4 hours | The injured (below 70) go to the medic, are fed there, and stay until 90 |
| Crowding | Headcount above the habitat's beds | Privacy; strained privacy names the arrival |
| Week | The rota has a rest day every 7th day | Purpose dips, nobody works |

Labour and meals reach the environment in the World's frozen snapshot, the same way occupancy does, so Environment and Civilization still never import each other.

## Consequences
- Every shortage and failure has a cause chain: hunger → `meal.missed` → `stock.empty` → `stock.low`; harm → `person.exposed` → `air.low` → `equipment.failed` → `equipment.degraded`.
- Rates are deterministic (no randomness was added), so faults come from neglect, not chance. Random faults would need a new RNG stream; adding one changes every reference hash, so it needs its own decision.

## Open
- The rates are game-tuned approximations (ISS figures where known: 4 L water a day, ~93% recovery, cargo every 1–2 months), not engineering values.
- Random faults, the remaining crises, traits and wants belong to stages 2 and 3.
