# Habitat bunks and skeletal crew presentation

**Status:** Implemented on a feature branch; runtime validation and owner acceptance pending.  
**Branch:** `feat/bunks-and-rigged-crew`  
**Base:** `de5a0616d655184a2d773a3c54218d63ddee9335`

## Scope

- Replace the habitat's flat mattress slabs with eight individually identified berths.
- Keep berth definitions in presentation layout data, not simulation state.
- Allocate one available berth to each sleeping crew member deterministically.
- Place the sleeping figure relative to the berth's foot-end anchor, mattress height and yaw.
- Replace independent primitive pivots with a reusable `Skeleton3D` hierarchy and bone-attached geometry.
- Keep treatment (`lie`) distinct from bunk sleep (`sleep`).

## Presentation contract

Each berth in a room layout has an ID, room-local centre position, yaw and sleep-pose height. `Layouts.assign()` reserves each berth at most once per room sync and returns its ID and transform data with the crew placement. The simulation remains unaware of beds and skeletons.

The current procedural rig has root, spine, head, upper/lower arm and upper/lower leg bones. Geometry is attached to the bones, with procedural pose curves for locomotion and activities. This is a skeletal rig, not yet a continuous skin-weighted production character mesh; that remains a future art-quality upgrade without changing the identity or placement contract.

## Acceptance checks still required

1. Godot 4.7.2 headless editor import and full repository test suite.
2. Visual check of all eight berths at 1280x720 on the N100 target.
3. Confirm no bunk intersects the scrubber/recycler, wall, ceiling or medbay furniture.
4. Confirm eight simultaneous sleepers receive unique berth IDs and stable positions across repeated syncs.
5. Confirm ninth and later sleepers do not overlap occupied berths and are rendered standing/idle until capacity exists.
6. Confirm waking, treatment, walking, selection, follow, room transitions and save/load remain functional.
7. Record actual laptop frame rate and visual defects; do not substitute headless CI for visual acceptance.

## Limitations

The rig uses bone-attached procedural meshes to avoid introducing unreviewed external art assets. It establishes a real skeletal animation hierarchy but is not the final skinned character asset pipeline. No simulation data schema or save format is changed.
