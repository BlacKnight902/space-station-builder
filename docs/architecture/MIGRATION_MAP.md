# JavaScript to GDScript migration map

Source: `reference/js/sim.js` (Station slice v1). Target: `godot/sim`.
Equivalence is **Validated** for every row marked "exact" by the differential suite
(per-tick canonical state hashes on 9 shared runs, plus cross-implementation save/load).

## 1. Language and runtime mapping

| JavaScript | GDScript | Why it matters |
|---|---|---|
| `Math.imul(a, b) >>> 0` | `Bits.imul32` (16-bit halves, masked) | GDScript ints are signed 64-bit; a naive product overflows |
| `x >>> n`, `>>> 0` | `(x & 0xFFFFFFFF) >> n`, `& 0xFFFFFFFF` | values are kept in the uint32 domain, so `>>` equals `>>>` |
| `Math.floor(a / b)` on non-negatives | `a / b` on ints | |
| `Math.trunc((a - b) / k)` | `(a - b) / k` on ints | GDScript integer division truncates toward zero, as `Math.trunc` does |
| `str.charCodeAt(i)` | UTF-16 code units from `to_utf16_buffer()` | FNV hashes match for non-ASCII text too |
| `JSON.stringify` key order | `Canon.canon`, sorted keys | hashes and saves never depend on insertion order |
| `JSON.parse` numbers | `JsonData.normalize`: whole floats become ints | Godot parses every JSON number as float |
| `Object.keys(o).sort()` | `keys(); sort()` | identical ordering (both sort by UTF-16 code unit for ASCII ids) |
| object insertion order (`Object.values`) | Dictionary insertion order, or sorted keys | the lint bans `.values()` in `sim/` |
| `deepFreeze` (throws on write) | `Snapshot.frozen` (`make_read_only` at every level) | Godot reports a script error and leaves the value unchanged |
| exceptions (`throw`) for bad saves | `{ok: false, error}` results | no exceptions in GDScript |
| module object (`Env`, `Civ`) | script with static functions, loaded by `preload` | `class_name` is avoided: headless `-s` runs do not need an import step |
| `obj.newKey = v` | `d["newKey"] = v` | dot-assignment of a new key makes a `StringName` key (found by the canonical-JSON assertion) |

## 2. Symbol map

| JS (`sim.js`) | Godot | Equivalence |
|---|---|---|
| `FORMAT_VERSION`, `DAY`, `STREAMS` | `foundation/foundation.gd` | exact |
| `Foundation.fnv`, `canon`, `hash` | `foundation/bits.gd` `fnv1a`; `foundation/canon.gd` `canon`, `hash_of` | exact (vectors) |
| `Foundation.create` | `foundation/foundation.gd` `create` | exact |
| `Foundation.rand` | `foundation/rng.gd` `next` | exact (vectors) |
| `Foundation.mint` | `foundation/ids.gd` `mint` | exact |
| `Foundation.emit`, `commit`, `find` | `history/event_log.gd` | exact |
| (inline `chainDepth` in Checks) | `history/causality.gd` `trace`, `consequences` | exact |
| `PROFILES` | `data/profiles.json` + `environment/profiles.gd` | exact (data) |
| `Env.create`, `doorBetween`, `region` | `environment/environment.gd` | exact |
| `Env.validate`, `Env.apply` | `environment/environment.gd` `validate`, `apply` | exact |
| `Env.step` | `environment/environment.gd` `step` | exact, plus `air.low` (section 3) |
| `Env.conditions` | `environment/environment.gd` `conditions` | exact; `hazardEvent` falls back to `airLow` |
| `CREW`, relationships, duty rota, Earth pool in `Civ.create` | `data/founding_breach_slice.json` | exact (data) |
| `FIRST`, `LAST`, `ROLE_WORK` | `data/names.json` | exact (data) |
| `Civ.create` | `civilization/civilization.gd` `create(f, cond, founding)` | exact |
| `Civ.newPerson`, `able` | `individual/individual.gd` | exact |
| `Civ.occupancy`, `relocate`, `arrive` | `civilization/population.gd` | exact |
| `Civ.validate`, `Civ.apply` | `civilization/civilization.gd` | exact |
| `Civ.neighbours`, `nextHop` | `contracts/navigation.gd` | exact |
| `Civ.propose` | `agency/decisions.gd` `propose` | exact |
| `Civ.perceive`, `remember` | `individual/individual.gd` | exact |
| `Civ.step` part 1 (inbox) | `civilization/civilization.gd` `step` | exact |
| `Civ.step` part 2 (bodies) | `individual/physiology.gd` `step` | exact |
| `Civ.step` part 3 (decisions, one function) | `agency/decisions.gd`: `_flee_breach`, `_warden_duty`, `_flee_low_pressure`, `_repair`, `_rescue`, `_routine` | exact |
| `Object.values(civ.institutions)[0]`, `'warden-D1'` | `civilization/institutions.gd` `warden_post` (any warden office the person holds) | exact on shared scenarios; generalised |
| `World.create` (hard-coded profile, breach at 500, crew) | `world/world.gd` `create(seed, founding)` | exact; scenario is data |
| `World.issue`, `World.execute` | `commands/commands.gd` | exact |
| `World.tick` | `world/world.gd` `tick` | exact; agency runs as its own phase (same order) |
| `World.quickHash`, `fullHash`, `run`, `replayTo` | `world/world.gd` | exact |
| `World.save`, `World.load` | `persistence/persistence.gd` | same format; Godot writes canonical JSON |
| `Checks.run` (10 checks) | `tests/suites/test_architecture.gd` | same scenarios and thresholds; verdicts compared |
| `index.html` console | `presentation/console.gd` + `world/views.gd` | functional subset (no timeline scrubber yet) |

## 3. Deliberate differences

| Difference | Effect on shared scenarios | Record |
|---|---|---|
| `air.low` / `air.restored` events and the optional `airLow` field on places | none: reference air never falls below 8,353 (threshold 7,000), proven by the differential suite | ADR-0007 (Proposed) |
| Godot saves are canonical JSON; JS saves are insertion-order JSON | none: both load in Godot and hash identically | ADR-0004 |
| Snapshot writes: JS throws; Godot errors and ignores | none | ADR-0005 |

## 4. Reference quirks reproduced on purpose (Established; candidates for change)

These are behaviours of the prototype kept exactly so the differential tests hold. Changing any of them is a design decision for the owner.

1. A repair continues to completion after the repairer dies or leaves (the lunar probe shows a repair finishing 99 ticks after its engineer died).
2. A person who is not a warden never closes a door, even to save themselves.
3. People do not perceive air quality; only pressure and alarms drive flight.
4. Arrivals always join the first household.
5. Relocation maps compartments by kind and puts the unmatched in the home compartment; hazards, repairs and the environment's history do not carry over.
6. `pressure.low` is emitted once per breach and never cleared.
