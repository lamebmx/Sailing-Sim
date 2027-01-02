# Sailing Sim — Progress & Next Steps

## Completed Milestones
- **[x] Task 1.1 (3h):** Initialized Git repo (`main`), `project.godot` (Godot 4.8 Forward Plus, 60 Hz physics), `SimulationClock` autoload, `GEMINI.md`, and `.geminiignore`.
- **[x] Task 1.2 (10h):** Built `VesselSpec` & sub-resources, `WaterSurface`, damped multi-point `BuoyancyBody3D`, and dual-mode Orbit / CAD Photo `VesselCamera`.
- **[x] Task 1.2b (10h):** Dual-fluid (water + air) continuous mesh-triangle fluid solver operating on `Hull_CanoeBody` with exact triangle clipping, hydrostatic pressure, dynamic stagnation, separation factor, and ITTC-1957 skin shear.
- **[x] Task 2.1a (8h):** 1600N auxiliary diesel propulsion + geometry-exact AABB keel grounding with critically damped normal force and smooth sandbar friction.
- **[x] Task 3.1a/b/c (24h):** Scalable 64km+ deterministic world map, synoptic macro environment (wind/current/fetch), 3x3 Floating-Origin WorldStreamer, depth-aware hydrodynamics, and Nautical Chart Minimap & Telemetry HUD with K-held Controls Overlay and Y/U seed controls.
- **[x] Task 1.3b (Blender Tweak Reminder):** Lower `Keel_Fin` ~11 inches in Blender to the full 4.8–5.0 ft draft during the upcoming topsides pass.
- **Task 1.4a & 1.4b (16h):** Implemented Startup Main Menu (`main_menu.tscn`) with first-run seed persistence in `user://last_seed.cfg`. Upgraded Lab 1 Cockpit Controls & Rope Hardware (`cockpit_hardware_lab.tscn`) with view-independent 3D world-axis mouse dragging (`on_interact_drag(world_delta: Vector3)`), robust left-click release handling in `LabCameraRig`, thick 0.014m CylinderMesh ropes with full-span colliders, mid-span sweating mechanics, Right-Click bitter-end Figure-8 knot popups, and visible 3D slider rails with contrasting grab knobs on every Magic Spring Box.


## Upcoming Milestones & Modular Subsystem Labs
- **Task 1.3 (12h — Critical Path):** Ericson 28+ 3D Greybox & Rigging in Blender (`LOA 28.5ft`, `LWL 24.17ft`, `Beam 10.5ft`, `Draft 4.8ft`, deck-stepped mast, balanced spade rudder, and hardpoint/softpoint sockets).
- **Task 1.4c (Lab 2 — Mast, Standing Rigging & Sails — `sail_rig_lab.tscn`):** Isolated test rig with 4 stations (Mainsail/Halyard foil, Genoa car lead, slab reefing line, turnbuckle tensioner).
- **Task 1.4d (Lab 3 — Hatches, Portlights & Companionway — `cabin_openings_lab.tscn`):** Isolated test rig with 4 stations (deck hatch, opening portlight, sliding companionway, galley cupboard latch).
- **Task 2.3b (Refined Rigging Interaction):** Implement click-and-drag physical rope/lever interaction model (speed = force, distance = travel) for sheets, halyards, and control lines.
