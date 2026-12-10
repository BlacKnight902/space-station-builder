# Implementation-readiness assessment

Date: 2026-12-10 · Milestone M1 (version 0.1.0) · Prepared for owner decision. Nothing here is accepted until the owner says so.

## 1. Verdict

| Question | Answer | Basis |
|---|---|---|
| Is the JavaScript prototype preserved and independently runnable? | **Yes** | SOURCE_PRESERVATION.md; CI checks hashes and runs the 10 checks under Node |
| Does the Godot project import and run on this PC (Godot 4.7.2, Lubuntu)? | **Yes** | `tools/test.sh` passes locally; the console runs (`--path godot`) |
| Does the Godot simulation reproduce the prototype? | **Yes, bit for bit**, on 9 runs over 4 scenarios, including cross-implementation save/load | DIFFERENTIAL_TESTING.md |
| Does the simulation run and test without rendering or UI? | **Yes** | all suites headless; lint keeps the scene tree out of `sim/` |
| Are the nine concerns separated, with enforced boundaries? | **Yes** | ARCHITECTURE.md; `test_lint.gd` dependency table |
| Is it ready to be the foundation for the next vertical slice? | **Yes, conditionally**, once Q1 to Q3 are decided | sections 3 and 4 |
| Is it ready for multiple habitats, hundreds of people, or long horizons? | **No, not yet**: 250 people cost 13 ms per tick and 1,000 did not complete | section 4 |

Recommendation (Proposed): accept M1 as the foundation. Decide Q1 to Q3, then authorize M2 with a scope that tests the limits in section 4.

## 2. What was challenged, and what was found

The brief asked to challenge assumptions and to fix root causes, not symptoms. Findings, in order of importance:

1. **Harm without a cause (fixed, pending Q1).** 60 founders in 3 compartments, or a sealed compartment without a scrubber, suffocate. The reference has no hazard for air, so the harm had no recorded cause, which breaks a core principle. Root cause: the environment models scrubber capacity but publishes only breaches as hazards. Fix: an environment-owned `air.low` event (ADR-0007), proven inert on the reference.
2. **One door warden cannot protect a compartment with two doors (open, Q3).** On the lunar chain L2–L1–L3–L4, a breach in L1 needs both doors sealed. One warden on LD2 cannot reach the safe side without crossing the breach, and nobody else closes doors, so all eight die. With a warden per door, the doors are sealed, but sealing LD1 strands four people in the workshop with no scrubber; they die 500 ticks later, during the repair. The reference's slice hides this because its breached room is a dead end. This is a design question (doctrine), not a bug.
3. **Hard-coded scenario, crew, office and layout (fixed).** The reference hard-codes the profile, the tick-500 breach, eight people, two relationships, the office id `warden-D1` and "first institution". These are now data (`godot/data`), and the warden behaviour reads any warden office a person holds. Validated by the 60-person, lunar and second-warden probes.
4. **Civilization called agency (fixed).** A dependency cycle in the reference's structure. The World now runs agency as its own phase, in the same order.
5. **Silent test failures (fixed).** A GDScript runtime error aborts a function without failing the process. The runner now fails any suite that does not reach its last line. It also caught that nodes are not readied before the main loop starts.
6. **StringName keys (fixed).** `dict.newKey = v` creates a `StringName` key, which would make saves differ from live state. The canonical-JSON assertion found it; the rule is now in CONTRIBUTING.md.
7. **Repairs finish without the repairer (open, Q4).** Inherited from the reference: a repair completed 99 ticks after its engineer died.
8. **One habitat (open, Q2).** The state cannot hold two habitats (ADR-0008).

## 3. Decisions needed from the owner

| # | Decision | Options | Recommendation |
|---|---|---|---|
| Q1 | Accept `air.low` (ADR-0007)? **Answered 2026-12-10: Accepted with M1.** | accept / revise / remove | Accept: it closes a principle-level gap at no cost to equivalence |
| Q2 | Multi-habitat state | A: `environments{}` + `{habitat, place}` locations, format 2 · B: global place ids · C: defer | A, in M2, with a format-1 upgrader |
| Q3 | Emergency doctrine for compartments with several doors | (a) one warden per door, set in data (works today) · (b) anyone may seal a door to a known breach when no able person is left inside · (c) institutions assign emergency roles dynamically | (a) now; design (c) in M2 so the civilization, not a script, decides |
| Q4 | Repairs without the repairer | keep (abstracted crew effort) / require presence (pause when absent) | Require presence, in M2, as a deliberate divergence from the reference |
| Q5 | Cross-platform determinism | target (CI evidence) / requirement (blocks merge) | Target now; requirement only if lockstep multiplayer or shared replays are planned |
| Q6 | Licence and branch protection | choose a licence; paid plan or public repo for protection | Owner's call |
| Q7 | When does the JS reference stop being the oracle? | at the first deliberate, non-inert divergence / never | At Q4 (or equivalent): freeze current fixtures as "reference v1" regression scenarios and add Godot goldens |

## 4. Limits that are known but not yet measured

| Limit | Evidence today | Suggested M2 test |
|---|---|---|
| Population scale | Measured on this PC (Godot 4.7.2, headless, first 60 ticks, everyone alive): 8 people 0.26 ms/tick, 60 people 1.06 ms/tick, 250 people 13.1 ms/tick. Growth is worse than linear (roughly quadratic). A 1,000-person run was killed by the system before finishing (exit 137, cause not yet investigated). | Profile and fix before M2 grows the population: perception visits every person for every event, the inbox is one list scanned every tick, and the rescue and warden behaviours scan everyone for every person. Target: 1,000 people under 5 ms/tick. |
| Long horizon | 2,400 ticks | 100,000-tick soak in the determinism matrix (nightly) |
| Save size | 8 KB at tick 520; the event log grows without bound | dormancy policy; measure saves at 10^5 ticks |
| Behaviour quality | fixed priority list of 6 behaviours | doctrine scenarios (Q3) as tests |
| Console | functional subset (no timeline scrubber, no lunar cutaway styling) | presentation work is deliberately behind the simulation |

## 5. Milestone status

| Gate | Status |
|---|---|
| Implementation | Done |
| Testing | Done (local; CI per DIFFERENTIAL_TESTING.md) |
| Architectural validation | Evidence submitted in these reports; awaiting owner review |
| Owner acceptance | **Pending** |
