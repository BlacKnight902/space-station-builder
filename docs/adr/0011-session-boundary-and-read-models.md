# ADR-0011: One session boundary between the simulation and everything that shows it

**Status:** **Accepted** (owner, 2026-12-10, decision O6). Implementation is present at main commit `981c5f3` (Session, read models and session-backed presentation); the relevant headless regression suites passed in CI run `50104256814` on a documentation-only branch with the same simulation source. Final architectural validation and 0.4.0 milestone acceptance remain pending.

## Context
- `presentation/console.gd` holds the world dictionary itself (`var world: Dictionary`), advances it with `World.tick`, and reads `world.foundation.tick` directly.
- The lint suite checks which folders presentation may *preload*. It cannot see a script changing a dictionary it was handed. Today nothing writes to world state from presentation, but nothing prevents it.
- `world/views.gd` builds deep copies on every call, and `mission(w)` copies everyone. That is fine for 8 people on a 2D console; a 3D view refreshing at frame rate, or 1,000 people, makes it the wrong shape.
- 3D adds several consumers at once: a cutaway, room scenes, character views, inspectors, audio and notifications. Each would otherwise reach into the world in its own way.

## Decision
1. **`world/session.gd`, a plain `RefCounted`.** It is the only object presentation holds. It owns the world, and is the only way to:
   - advance time: `advance(ticks)`;
   - issue commands: `issue(type, args)`;
   - save and load: `save_text()`, `load_text()`;
   - read state: read models and `events_since(cursor)`.

   Presentation never receives the world dictionary.
2. **Read models are narrow and on demand.**
   - `station()`: overview of places, doors, equipment, stocks, headcount per place and alerts.
   - `room(place)`: occupants with their activity and travel target, plus the equipment in that place.
   - `person(id)`: the existing crew and mission person views.
   - `because(event)`, `record(limit)`.

   Each returns a fresh copy, and its cost scales with what it shows, not with the whole population. All Mission Control data goes through one function, so a later "reported, not true" filter (owner decision on Mission Control's knowledge) can be inserted in one place.
3. **A presentation event feed, not a second event system.** `events_since(cursor)` returns copies of committed causal events after a cursor. Presentation maps event types to visual, audio and notification cues through a data table. Presentation-only happenings (camera moved, room opened) never enter the causal log.
4. **The clock lives in presentation; outcomes do not depend on it.**
   - A presentation `SimClock` node turns real time into whole ticks: speed, pause, at most N ticks per frame.
   - The world's result depends only on seed, founding data, command log and tick count.
   - Commands are stamped with the next tick, so how many frames pass between ticks cannot change the outcome. This property is already true and becomes a tested contract.
5. **Lint extensions.**
   - Presentation may preload only `world/session.gd` and `world/views.gd`, plus `foundation` constants.
   - Presentation sources may not contain `.foundation`, `.civilization` or `.environment` property access on world data.
   - `sim/` may never preload `presentation/` (already enforced).

## Consequences
- The console is refactored onto the session, with the same behaviour. Its presentation test proves a UI action equals a direct command, and it keeps that role.
- Read models can later be cached per tick without changing callers.
- Costs: one indirection, and a small API to keep stable.

## Alternatives considered
- **Expose the world and trust reviews.** Rejected: the 3D layer will have many authors and scenes, and the boundary would erode silently.
- **Immutable full snapshots every tick.** Rejected for now: copying everything every tick wastes work at scale, and presentation needs a single room, not the world. Snapshotting stays available for the World's internal Environment ↔ Civilization exchange, where it already exists.
- **Signals emitted from the simulation.** Rejected: signals tie the simulation to Godot objects and to the order of node callbacks. A pull-based feed keeps the simulation plain data.
