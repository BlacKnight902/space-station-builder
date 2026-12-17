# ADR-0012: Spatial model, with places, layouts and geometry kept apart

**Status:** **Accepted** (owner, 2026-12-10, decision O6). The 0.4.0 presentation-layout implementation and headless layout tests are present at main commit `981c5f3`; the regression suite passed in CI run `50104256814` on a documentation-only branch with the same simulation source. Final architectural validation and 0.4.0 milestone acceptance remain pending.

## Context
The simulation's space is a graph:
- **Places** (compartments) have an id, kind, name, pressure, air and breach state.
- **Doors** join two places and are open or closed.
- **Profiles** (`data/profiles.json`) define the places, doors, gravity, and which place holds the scrubber, power and dock.
- **People** store a single `location` (a place id), and occupancy is derived each tick.
- **Equipment** (0.3.0) is placed by kind.

There are no distances, positions, beds, workstations or room types. The Room Visual Bible describes 13 room types for the lost earlier game; the current simulation has 3 to 4 places per profile.

## Decision
Three concepts, three owners:

| Concept | Owner | Holds | Never holds |
|---|---|---|---|
| **Place** (room, compartment, corridor) | Simulation (environment; profiles in data) | id, kind, name, physical state, doors, which equipment is in it | meshes, positions, cameras |
| **Layout** | Presentation data (`presentation/layouts/<profile>.tres` or JSON), keyed by profile and place id | room type (from the Visual Bible list), cutaway rectangle and module grouping, interior scene path, anchors: bunks, seats, workstations, equipment slots, hatch points per door, camera rail | any value the simulation reads |
| **Geometry** | Presentation scenes (`presentation/rooms/*.tscn`, built from a shared parts kit) | meshes, lights, materials, rails | state |

Rules:
1. **Location stays on the person** as the single source of truth. Occupancy stays a derived snapshot. There is no separate occupancy store, because it would be a second copy of the same fact.
2. **The simulation never reads layout or geometry.** Presentation assigns a person to an anchor deterministically from their activity and place, with ties broken by person id. Which bunk a sleeper is drawn in is presentation's choice.
3. **When spatial facts start to change outcomes,** such as walking distance, hatch throughput or congestion, those facts move into profile data as simulation values: connection `length` and `throughput`, place `beds`. They never move into scenes. That is a later milestone with its own regression plan, because it changes travel timing and therefore hashes.
4. **Every place reference goes through one helper** (`PlaceRef`) in presentation and read models. ADR-0008 option A (`{habitat, place}`) then changes one function rather than every scene.
5. **Damaged or inaccessible places are simulation state** (pressure, breach, `enterable`, door state). Presentation shows it; layouts carry no damage.

## Answers to the brief's spatial questions
- **Station or habitat?** A habitat is one pressurised place graph with its own environment and systems, the unit ADR-0008 multiplies. "Station" is the player-facing name for the inhabited structure. It can be a single habitat now, and a set of habitats joined by docks later. One concept in the simulation, two names in the UI.
- **Are rooms authoritative?** Places are. Rooms-as-scenes are presentation, linked to places by id only.
- **Movement between locations** stays a simulation hop through an open door (5 ticks). Presentation interpolates the figure along the hatch path during those ticks.
- **Accessibility and travel cost:** door state and pressure now; connection length and throughput later, as data.
- **Changing connections:** relocation already rebuilds the place graph. Damage closes doors or makes places unenterable. Construction, later, adds places and doors through commands, so layouts must tolerate unknown places by falling back to a generic room.
- **Multiple habitats:** ADR-0008 option A, keyed resources and environments per habitat. Not needed for 0.4.0.

## Consequences
- 0.4.0 needs no change to simulation state or hashes. A richer slice profile is data only.
- Layouts become a content asset that must be validated against profiles: every place has a layout entry or a declared fallback, and every equipment kind has a slot.
