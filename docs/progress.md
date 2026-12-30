# Sailing Sim — Progress & Next Steps

## Completed Milestones
- **Task 1.1 (3h):** Initialized Git repo (`main`), `project.godot` (Godot 4.8 Forward Plus, 60 Hz physics), `SimulationClock` autoload, `GEMINI.md` (with pure Godot 4 GDScript & no-autobuild guardrails), and `.geminiignore`.
- **Task 1.2 (10h):** Built `VesselSpec` & sub-resources (`MassVolume` volumetric 3,000 lb lead ballast at `11,340 kg/m³`, `StandingStaySpec`, `HydroFoilSpec`, `MastSpec`, `MountedHardwareSpec` with `has_backing_plate`), `WaterSurface` (with semi-transparent `#3f90adb8` `500x500` `PlaneMesh`), damped multi-point `BuoyancyBody3D`, and dual-mode Orbit / CAD Photo (`P` + `LMB` pan / `RMB` orbit / `Scroll` dolly / `WASD+QE`) `VesselCamera`. Verified upright waterline equilibrium in Godot 4.8.

## Next Milestone (Gantt Fork — Pick Either Track)
- **Task 1.3 (12h — Critical Path):** Ericson 28+ 3D Greybox & Rigging in Blender (`LOA 28.5ft`, `LWL 24.17ft`, `Beam 10.5ft`, `Draft 4.8ft`, deck-stepped mast, balanced spade rudder, and `Hardpoint_` / `Softpoint_` / `DeckZone_` / `Chainplate_` / `MastStep_` / `RigNode_` / `Pivot_` / `Probe_Buoyancy_` sockets).
- **Task 3.1 (16h — Parallel Track):** Low-res macro world map & procedural ocean/coastline chunk streaming.
