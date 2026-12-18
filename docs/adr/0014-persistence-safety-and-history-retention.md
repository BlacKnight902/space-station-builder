# ADR-0014: Safe saves, schema versions and history retention

**Status:** Points 1–3 (atomic writes, save header, migration-chain policy) **Accepted** (owner, 2026-12-10, decision O6); points 1–2 are implemented in `presentation/app/save_store.gd` and covered by `test_files.gd` at main commit `981c5f3`. A migration function is not yet required because the save format remains 1; implement the chain when a state-schema migration is introduced. Point 4 (history retention) remains Proposed for 0.6.0.

## Context
- `Persistence.save(w)` returns canonical JSON text. `Persistence.load_text` accepts only `format == 1`. There is no schema check beyond that, and no upgrader.
- The console writes `user://station.json` directly with `FileAccess.open(..., WRITE)`. If the game is killed while it writes, the only save can be left truncated.
- The causal event log is append-only and saved whole. In daily-life worlds most events are `person.moved` (see `docs/architecture/ASSESSMENT_0.4.0.md` §7 for measured growth).
- ADR-0008 (multiple habitats, format 2) is Unresolved. Its option A already assumes an upgrader from format 1.

## Decision (points 1–3 accepted; point 4 proposed)
1. **Atomic writes.**
   - Save to `<name>.tmp`, flush and close.
   - Rename the existing file to `<name>.bak`.
   - Rename the temporary file into place.
   - On load: if the main file is missing or fails to parse, try `.bak`, and say so in the UI.
   - This lives in a small presentation-side `SaveStore` that owns file access. The simulation's `Persistence` stays pure text in and text out.
2. **A save header.** `{format, game_version, created_tick, seed, scenario, content_hash}`. `content_hash` covers the founding data files, so a save made with different data is flagged instead of silently diverging.
3. **Migrations are a chain of pure functions.** `migrate_1_to_2(state) -> state`, and so on, each with a fixture test: an old save, upgraded, must equal a golden file and continue deterministically. A format number only changes when the state layout changes.
4. **History retention is a simulation rule, decided by the owner, not a storage trick.** Recommended default:
   - Keep every event that is a cause of a remembered memory, an open causal chain, a death, an injury, a breach, an order or a decision of an office.
   - Fold routine movement older than N days (proposed 7) into per-person daily summaries (`moves: count, places`).
   - Folding is deterministic and happens at day boundaries, so hashes stay reproducible.
   - It changes state, and therefore hashes, only in worlds with the `life` block. Reference scenarios never run long enough to fold, which is checked.
5. **Presentation does not need old movement events.** The 3D view interpolates from current `location` and `activity`.

## Consequences
- Saves survive crashes and power loss. Old saves keep loading after format 2.
- Retention bounds save size and load time for long games. Which events count as "history worth keeping" becomes an explicit, tested rule.
- Cost: the retention rule must be reviewed whenever a new event type is added, and a lint check lists every event type with a retention class.

## Alternatives
- **Compress the save only (gzip):** helps size about 5–10× but not load time or memory. Worth adding as well, later.
- **Split the log into a separate append-only file:** better for very long games; more moving parts. Defer until measured need.
- **Never record movement as events:** loses "where was she when it happened", which perception and memory use. Rejected.
