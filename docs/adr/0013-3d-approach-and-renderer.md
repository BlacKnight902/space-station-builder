# ADR-0013: Hybrid 3D presentation, room by room, on the Mobile renderer

**Status:** **Accepted** (owner, 2026-12-10, decision O6). The hybrid app, room presentation and headless scene tests are present at main commit `981c5f3`; the regression suite passed in CI run `50104256814` on a documentation-only branch with the same simulation source. AC14 target-hardware performance evidence and final architectural validation remain pending. Renderer: Mobile with Compatibility fallback; minimum spec: the N100 class at 1280×720, 60 fps (O3).

## Context
- **Room Visual Bible** (Claude Doc, 2026): hybrid. 3D interiors on a slow rail camera; the exterior cutaway stays 2D and data-driven; 3D only reads simulation values.
- **Design Specs** (earlier) chose a "layered 2D cutaway" and called full 3D "far more cost". The Bible supersedes it, but this was never recorded.
- The owner's 0.4.0 commission asks for 3D interiors, a rail interior camera, a 2D cutaway exterior and visible individuals.
- The likely development and target machine is this Intel N100 PC with Alder Lake-N integrated graphics and 3.5 GB RAM. Vulkan 1.4 and OpenGL 4.6 both work on it.

## Measured on this machine (2026-12-10, Godot 4.7.2, 1280×720, vsync off)
- **Scene:** one 30 m module with walls, 24 racks and 6 omni lights. Each figure is 3 meshes (capsule, head, tool) moving along the module.
- **Heavy settings:** 3 shadowed lights, SSAO and glow.
- **Budget settings:** no shadows, no SSAO, glow kept.

| Renderer | Settings | 8 figures | 50 figures | 200 figures |
|---|---|---|---|---|
| Compatibility (OpenGL) | heavy | 45 fps | – | 23 fps |
| Mobile (Vulkan) | heavy (SSAO not available) | 52 fps | – | 28 fps |
| Forward+ (Vulkan) | heavy | 29 fps | – | 18 fps |
| Compatibility | budget | 89 fps | 77 fps | 54 fps |
| Mobile | budget | 87 fps | 72 fps | 46 fps |
| Forward+ | budget | 46 fps | 41 fps | 30 fps |

Values are averages over 5 seconds; the 5th-percentile frame rate was within 4 fps of the average in every run. Process memory was 210–390 MB. The test projects lived outside the repository and were deleted.

**What this shows:** Forward+ cannot hold 60 fps on this hardware even with one room and 8 people. Mobile and Compatibility can, with budget lighting, up to about 50 visible figures. Real-time shadows cost about half the frame rate. Character count matters more than room geometry.

## Decision
1. **Hybrid presentation.**
   - Exterior and station overview: a 2D cutaway (`Control`/`Node2D`), drawn from read models. It is the default, Mission Control's home.
   - Interiors: one 3D room scene at a time (plus, optionally, its neighbours seen through open hatches), loaded on selection.
   - Room scenes are built from a shared parts kit (racks, hatches, pipes, lights, clutter, equipment) with a layout per place (ADR-0012).
2. **Renderer:** Mobile by default, with Godot's automatic fallback to Compatibility on machines without Vulkan.
   - Author with baked or unshadowed lights.
   - One optional shadowed key light per room.
   - No SDFGI, VoxelGI, SSR or volumetrics.
   - Quality settings may raise this later on stronger machines.
   - Mobile over Compatibility: they performed about the same here; Mobile keeps the Vulkan path, more lights per view and better tools, while Compatibility remains the safety net.
3. **Performance floor (proposed minimum spec):** this machine class at 1280×720, at least 60 fps average, with one interior showing up to 30 figures, and at least 30 fps in the cutaway at the largest supported population.
4. **Rail camera, not free flight.** A per-room `Path3D` rail with look limits from the Visual Bible: at most about 0.5 m/s, about ±20° look, no roll, about 3 s gravity transitions. A different spline is not an architectural change.
5. **Characters:** one low-poly, rigged figure, varied by colour, suit, role badge and name label. A handful of looping animations (idle, walk, work, sleep, eat, sit, float) are chosen from activity, not from simulation physics. Distant or off-room people are never instanced; the cutaway shows them as markers.
6. **Nothing in 3D decides anything.** No physics bodies affect state. Navigation meshes are presentation-only. Animation never reports completion to the simulation.

## Alternatives
- **Continuous 3D station (walk anywhere):** most spectacle, but the cost grows with the whole station and every person is always potentially visible. It fails the measured budget above 50 people per view and makes a 1,000-person station a rendering problem instead of a presentation choice. Rejected for now. Rooms can later be stitched into a continuous view without changing the simulation.
- **Pure 2D layered cutaway:** cheapest; the Visual Bible found it "keeps reading as flat". Kept as the overview, not the interior.
- **Forward+:** best features, unaffordable on the target machine (measured).
- **Compatibility as the default:** equally fast here, with the widest hardware reach; fewer lights per mesh and fewer tools. A reasonable alternative if the owner wants the widest reach (decision O3).

## Consequences
- Scene memory and draw cost are bounded by a single room.
- Large stations stay navigable through the 2D overview.
- The cost is a scene transition between cutaway and interior, which must be fast (target under 300 ms on this machine) and must preserve selection and context.
