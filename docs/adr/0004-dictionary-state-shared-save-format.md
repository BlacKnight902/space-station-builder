# ADR-0004: Plain-Dictionary state and a save format shared with JS

**Status:** **Accepted** (owner, 2026-12-10, with M1; decision O1) · Validated (Godot loads the JS save at tick 520 and continues identically to tick 2,000)

## Decision
World state is plain Dictionaries and Arrays with string keys, int, bool, null and String values, in the same shape as the JS reference. A save is `{format, savedAtTick, state}`; Godot writes it as canonical JSON (sorted keys), so the bytes are stable. Modules are scripts of static functions; state is never hidden in objects.

## Alternatives
Typed Resource or RefCounted classes give editor tooling and type checks. They were rejected for now because they break save parity with the reference and make hashing and freezing harder. This can be revisited after the reference retires.

## Consequences
Little static typing on state; the canonical-JSON assertion and the tests catch shape errors (it found the StringName-key bug). Saves are readable and diffable.
