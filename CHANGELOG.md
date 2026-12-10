# Changelog

Versions follow [Semantic Versioning](https://semver.org/). The save format has
its own integer version (`FORMAT_VERSION`); see CONTRIBUTING.md.

## 0.1.0 (2026-12-10): foundation

Implementation and tests complete. Architectural validation and owner acceptance pending.

### Added
- JavaScript prototype "Station slice v1" preserved byte-for-byte as the reference implementation, with Node and browser runners and golden fixtures.
- Godot 4.7.2 simulation in `godot/sim`, one folder per concern, bit-exact with the JS reference on every shared scenario (per-tick state hashes).
- Headless test suites: primitives, lint (dependency table and determinism bans), the ten architecture checks, differential tests, extensibility, presentation smoke test.
- Read-only Mission Control and crew views; a minimal Godot console.
- CI: JS checks and fixture drift, Godot suites, determinism matrix on four platforms.
- `air.low` / `air.restored` events (Godot only): life-support overload is now a recorded cause. Inert on all reference scenarios. Pending acceptance (ADR-0007).

### Changed (relative to the JS reference, behaviour-preserving)
- Founding conditions, hazards and institutions are data (`godot/data`), not code.
- Warden behaviour reads any door-warden office a person holds, not a hard-coded `warden-D1`.
- Agency is called by World after Civilization's step, not from inside it.

Save format: 1 (unchanged, shared with the JS reference).
