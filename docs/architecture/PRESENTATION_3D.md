# 3D presentation proposal

**Status:** Proposed (2026-12-10). Depends on ADR-0011 (session boundary), ADR-0012 (spatial model) and ADR-0013 (hybrid 3D and renderer), all Proposed.
**Sources reconciled:** Room Visual Bible (hybrid, rail camera, gravity rules, 13 room types, wear), Design Specs (lit-vector art, UI tray and log, ambient sound, save first) and the owner's 0.4.0 commission.

## 1. What 3D is for
3D makes the civilization tangible: you see who is where, doing what, in a room that shows its wear and its history. It does not add simulation. Every visible fact must trace to a read model or to a causal event. Anything else is decoration and is labelled as such in the code (`# decorative`).

## 2. Integration contracts

| # | Contract | Direction | Rule | Test |
|---|---|---|---|---|
| C1 | Session ownership | presentation → simulation | Presentation holds a `Session`, never the world dictionary | Lint: no `.foundation`, `.civilization` or `.environment` in presentation; no preload beyond session, views and foundation |
| C2 | Commands | presentation → simulation | Every player action is `session.issue(type, args)` and goes through `Commands` validation | Existing "UI action equals direct command" test, extended to 3D inspector actions |
| C3 | Time | presentation → simulation | Only `session.advance(n)` moves time, in whole ticks | Clock-independence test: different frame and speed patterns give the same hash |
| C4 | Read models | simulation → presentation | Read models are fresh copies, sized to the view | Mutating a returned model changes nothing (hash before equals hash after) |
| C5 | Event feed | simulation → presentation | `events_since(cursor)` returns committed events only, in order, once | Cursor test; a loaded game does not replay old cues |
| C6 | Saves | presentation ↔ simulation | `SaveStore` writes atomically; the world save holds no presentation state | Truncated-file and `.bak` recovery tests; save equality before and after opening rooms |
| C7 | Spatial keys | shared | Presentation finds rooms, equipment and people by simulation id, through `PlaceRef` | Every place in each profile has a layout or a declared fallback; every equipment id has a slot |
| C8 | Headless | simulation | The full suite runs with no scene, no renderer and no presentation folder loaded | Existing headless suites, plus one run with `presentation/` excluded |

## 3. Scene organisation

```
Main (presentation/app/main.tscn)
├── SimClock         – speed, pause, whole ticks to session.advance
├── SaveStore        – atomic files
├── EventCues        – feed cursor, cue table, dispatch
├── HUD (CanvasLayer)– time, speed, alerts, stocks, selection; always visible
├── Overview (2D)    – cutaway of the station: rooms, doors, equipment status, people markers
└── Interior (3D)    – exactly one RoomView, created on demand
    ├── RoomView     – instanced from the parts kit by the place's layout
    │   ├── Equipment slots ← read model equipment(id): health, running, worn
    │   ├── Anchors (bunks, seats, workstations, hatches)
    │   └── Rail (Path3D) + RailCamera
    └── CrewLayer    – CrewFigure per person currently in this place or travelling through its hatches
```

- **Transitions.** Overview → interior: select a room, the cutaway zooms and fades, then the room scene opens at its rail start. Return: Esc or the HUD button.
- **Loading.** Room scenes are preloaded during the overview, because 3–4 rooms are tiny. Larger stations use `ResourceLoader.load_threaded_request`. Loading never blocks or touches the simulation.
- **Shared selection** (`Selection` autoload): person, equipment or place id. Every view highlights the same selection.

## 4. Spatial model in presentation
See ADR-0012. Layout entry per place, in `presentation/layouts/<profile>.json`:

```json
{
  "L1": {"room": "farm", "scene": "res://presentation/rooms/farm.tscn",
         "cutaway": [120, 40, 180, 90],
         "anchors": {"work": ["bench1", "bench2", "rack3"], "sit": [], "sleep": [], "hatch:LD1": "hatch_w", "hatch:LD2": "hatch_e"},
         "equipment": {"recycler": "slot_a"},
         "rail": "rail_main"}
}
```

**Anchor assignment is deterministic and presentation-only.** For each person in a place:
1. take their `activity.kind` (work, sleep, meal, social, exercise, private, treatment);
2. take the anchor list for that kind;
3. sort occupants by person id and assign in order;
4. on overflow, use a free-standing spot along the rail.

The same world state gives the same picture, which makes screenshot regression possible.

## 5. Characters
- **One rigged, low-poly figure** (about 3–5k triangles), with:
  - variation from colour and suit materials, role badge, hair or helmet mesh swaps, and height scale;
  - a floating name label.
- **Identity:** `CrewFigure.person_id` is the only link. Figures are created and destroyed freely; identity lives in the simulation. The same person keeps the same colour and variation, chosen from a hash of their id. That hash is presentation-only and uses no simulation randomness.

**Animation set** (8 clips). Activity and conditions map to a clip:

| Simulation state | Clip |
|---|---|
| work | `work_bench` or `work_panel`, by anchor |
| sleep | `sleep` (bunk) or `sleep_float` (weightless) |
| meal | `eat_sit` |
| social | `talk_idle` |
| exercise | `exercise` |
| treatment | `lie` |
| travelling | `walk` or `float_glide` |
| injured | `limp` overlay |
| unconscious | `lie` |
| dead | removed, with a marker per the owner's tone decision |

**Movement.** The simulation hop is 5 ticks through an open door. The figure interpolates from its current anchor to the hatch, then to the next room's hatch. Only figures in the current room are drawn. In the overview a moving marker crosses the door.

**Gravity** (Visual Bible): spin or lunar gravity means floors and walking. Weightless means floating, a free orientation and a slow tumble. Eye height and transitions follow the Bible.

**Budget:** at most 30 animated figures per room (measured headroom: about 50 unanimated at 60 fps on the Mobile renderer). Beyond that, extra people are shown as a crowd count on the HUD. Animation rate drops for figures far from the camera.

## 6. Camera and navigation
- **Overview camera (2D):** pan and zoom over the cutaway. Click a room to enter; hover a room for its status tooltip; double-click a person marker to follow them.
- **Interior rail camera** (Visual Bible rules):
  - dolly at most about 0.5 m/s with smoothing;
  - look about ±20°;
  - no roll or head bob;
  - eye height 1.65 m with gravity, 1.45 m floating;
  - gravity transition about 3 s.
- **Rail behaviour:**
  - Mouse wheel or arrow keys move along the rail; drag looks.
  - Clicking a person or equipment frames it.
  - Each room may have 1–2 rails.
- **Follow mode** (Crew Operations): the camera follows a selected person between rooms. When they pass a hatch, the next room loads and the camera continues on that room's rail. This is the link between the two perspectives.
- **Comfort:** no camera motion while paused unless the player moves it. Settings provide reduced motion (cuts instead of dollies).

## 7. Mission Control and Crew Operations
- **One world, one identity, two ways of looking:**
  - **Mission Control** is the overview, HUD, alerts, orders and cause investigation.
  - **Crew Operations** is following a person or a room in 3D, with that person's knowledge, mood and needs.
  - They are not modes with separate rules. Both use the same session, the same selection and the same commands.
- **Mission Control knowledge (proposed for later; seam now):**

  | Information | Mission Control knows | Why |
  |---|---|---|
  | Pressure, air, power, stocks, equipment health | Instantly (telemetry) | Real stations stream telemetry |
  | Where people are | Instantly (badge tracking) | Plausible; Grounded on the ISS via crew schedules and comms |
  | Needs, mood, causes, injuries | When reported: a crew member's perception of the event, plus a comms delay | Avoids an omniscient spreadsheet; gives reports meaning |
  | Relationships, private matters | Only through reports or logs | Privacy is a need |

  In 0.4.0 Mission Control remains ground truth (ADR-0006). All Mission Control reads go through `read_models.mission_*` so the filter can be added later.
- **Inspection:**
  - **Person:** needs and bands, mood and its causes (causal links), activity and reason, what they know (`crew_member` view), relationships.
  - **Equipment:** health, running state, last maintenance and by whom (an event link), effects on air and power.
  - **Place:** pressure, air, occupants, door states.
  - **Cause chain:** any event → `because`, as a clickable chain.

## 8. Visual direction for 0.4.0
- **Lit vector in 3D (Design Specs pick B, translated):** flat-shaded, low-poly, clean materials, strong coloured light (magenta grow LEDs, amber panels), dense cable and pipe parts for clutter, labels as decals.
- **Wear** from simulation values: equipment health → lamp dimming, stains and patch decals. The emergency lamp turns on above 85% wear on any room equipment.
- **No holograms** (Visual Bible rule). Small matte screens only.
- **Rooms in the slice** (lunar habitat, recommended slice):

  | Place | Room type | Name |
  |---|---|---|
  | L1 | farm | Greenhouse |
  | L2 | workshop | Workshop and suit room |
  | L3 | common | Commons |
  | L4 | habitat + medbay | Bunks and medbay |

  The other 9 room types from the Visual Bible are deferred.

## 9. Audio
- An ambient bed per room type, mixed by ship clock (day or night) and the room's equipment wear.
- One-shot cues from events: alarm, door, repair done, meal bell.
- Space is silent; exterior sound comes through the hull.
- Cues are data (`cues/cues.json`). No audio affects state.
