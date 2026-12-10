# ADR-0007: `air.low`, life-support overload as a recorded cause

**Status:** **Accepted** (owner, 2026-12-10, with M1; decision O1) · Validated as inert on every reference scenario

## Context
The extensibility suite put 60 founders in the 3-compartment outpost. Breathing outpaced the single scrubber, people were harmed, and their exposure events had no cause: the reference only records breaches as hazards. The same happened on the lunar profile when sealing a door cut the workshop off from the scrubber. Principle 5 (every consequence has a recorded cause) failed outside the reference's comfort zone.

## Decision (implemented, pending acceptance)
When a place's air falls below 7,000 (70%), the environment emits `air.low`. Its truth records the air level, the occupants in the connected region and the scrubber capacity. The place carries `airLow` (the event id) while the hazard lasts, and physiology uses it as the cause of exposure when there is no breach. At 8,000 it emits `air.restored` and removes the field.

## Why it does not break equivalence
Across all 9 reference runs the lowest air is 8,353, so the event never fires and `airLow` never exists; the differential suite confirms identical hashes. The field is optional, so format 1 stands.

## Open
Whether people should perceive air (reference quirk 3) and whether `air.low` should feed agency is a separate decision.
