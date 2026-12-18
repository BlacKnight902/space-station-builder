# SPI-001: Spatial and Infrastructure Engineering Baseline

**Version:** 0.1.0 · **Status:** Draft baseline; only the coordinate/state contract for ORB-ILL-001 is specified in detail.  
**Authority:** Owner-accepted SSB scientific realism standard, 18 December 2026.

## Purpose

Ensure spatial and physical infrastructure models use explicit geometry, coordinate frames, units, state ownership, valid operating envelopes and testable physical relationships.

## Coordinate and state contract

- Every spatial vector must identify its origin, axes, handedness, units and epoch.
- Position and velocity are state vectors relative to a named centre and frame.
- Orientation/normal vectors must identify the frame in which they are expressed.
- A transformation between frames must be explicit, time-aware where required, and tested for inverse/orthogonality properties.
- Never compare or combine vectors from different frames or epochs without a documented transformation.
- Simulation time and physical epoch are distinct. Any mapping between game ticks and physical epochs must be explicit.
- The current ORB-ILL-001 boundary requires station position, Sun direction and array normal to share one declared frame and TDB epoch. The current implementation preserves `frame_id` and `epoch_tdb_seconds`; upstream state generation and frame transformation are not yet implemented.

## Units and numerical representation

- SI units are authoritative for physical quantities.
- Every field name or schema must state its unit or reference a typed schema.
- Fixed-point values must declare scale and rounding/truncation rule.
- Integer overflow bounds must be derived from the operating envelope and tested.
- Do not store physical angles, lengths, rates or energy as unexplained gameplay integers.
- Visual scale and grid coordinates are not physical dimensions unless an explicit conversion exists.

## Infrastructure requirements

Every structural/service model must eventually define:
- Topology, dimensions, materials, joints and load paths.
- Pressure boundaries, structural and environmental loads.
- Electrical, thermal, fluid and data-service networks.
- Capacity, availability, delivered quantity/quality, losses and fault states.
- Degradation, inspection, maintenance, repair, commissioning and safe shutdown.
- Spatial access, isolation, maintenance clearance and human factors.
- Interfaces and authoritative owner for every mutable state.

## ORB-ILL-001 spatial contract

- `station_position_m`: metres from the central-body centre.
- `sun_direction_q`: unit direction from the central body toward the Sun, Q1,000,000.
- `array_normal_q`: outward array normal, Q1,000,000.
- `frame_id`: required identifier for the common body-centred inertial frame.
- `epoch_tdb_seconds`: required epoch, seconds past J2000 TDB.
- All state inputs must refer to the same epoch and frame.
- The model uses a spherical opaque body with radius in metres. It does not apply ellipsoid or terrain corrections.

## Scope still open

This baseline does not yet specify structural mechanics, pressure vessel design, materials qualification, general service networks, thermal/radiator engineering, propulsion, docking or construction tolerances. Those remain open scientific/engineering model records, not approved omissions.
