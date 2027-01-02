# Project Overview
3D/2D hybrid physics sailing simulator built in **Godot 4** on Gentoo Linux (C++/GDExtension for heavy hydrodynamics/waves, GDScript for UI/game loop, Blender for 3D `.blend` assets).

## Session Startup & Progress Tracking
- **Read `PROGRESS.md` First:** At the start of every task, read `PROGRESS.md` to confirm the current milestone, completed sub-tasks, and active files.
- **Verify Roadmap Section Alignment:** Before writing code, confirm which numbered section/sub-task in `PROGRESS.md` the user's request aligns with. If the request skips prerequisite dependencies or spans multiple roadmap sections, ask a concise clarifying question on section alignment before editing files.
- **Auto-Update `PROGRESS.md`:** Before finishing any turn that modifies code or scenes, update `PROGRESS.md` to mark completed sub-tasks `[x]`, log newly created/modified files, and set the next active sub-task.
- **Mandatory Pre-Edit Clarification Gate:** Before editing any `.gd` or `.tscn` file, pause and ask the user 1–2 concise clarifying questions whenever:
  1. A physical behavior could be modeled in two ways (e.g., world-anchored water vs. vessel-centered water, or hull drag vs. thrust tuning).
  2. An assumption about units, coordinate signs (`-Z` forward, `+Y` up), or existing parameter values is not explicitly confirmed in `PROGRESS.md`.
  3. A requested change touches a subsystem that may interact with or overwrite previously calibrated physics.

## Reference Vessel: Ericson 28+
- **Dimensions & Specs**: LOA 28.5ft, LWL 24.17ft, Beam 10.5ft, Draft 4.8ft, Displacement 7,500 lbs, Ballast 3,000 lbs lead fin keel (density 11,340 kg/m³). Rig: I 33.5ft, J 12.83ft, P 34.75ft, E 11.17ft, deck-stepped mast with `MastPartners_` support.
- **Physics**: Strip-theory sail aerodynamics (apparent wind, twist, draft/camber, reefing, genoa cars, soft-shackle snatch-block hardpoints), NACA foil lift/stall on keel & rudder (`HydroFoilSpec`), JONSWAP/Gerstner waves (`WaterSurface`), and multi-point buoyancy (`BuoyancyBody3D`).
- **Rigging & Hardware**: Standing rigging stays (`StandingStaySpec`), mounted deck hardware (`MountedHardwareSpec` with `has_backing_plate`), and `MastSpec` sub-resources supporting single-mast sloops and multi-mast rigs.
- **Controls**: Two-tier (Automated `A/D` helm + `W/S` auto-trim with autopilot vs. Manual scroll-wheel sheets, winch mechanical advantage/load, and tiller/wheel feedback).

## Node Prefix Conventions
Blender socket and empty hardpoints must be prefixed cleanly:
- `Hardpoint_` (e.g. sheets, blocks)
- `Softpoint_` (e.g. soft shackle attachment points)
- `Chainplate_` (e.g. `Chainplate_Stemhead`, `Chainplate_Stern`, `Chainplate_Port_Upper`)
- `MastStep_` (e.g. `MastStep_Main`)
- `MastPartners_` (e.g. `MastPartners_Main`)
- `RigNode_` (e.g. `RigNode_Masthead`, `RigNode_Spreader_Port`)
- `Pivot_` (e.g. `Pivot_Rudder_Main`)
- `DeckZone_` (e.g. `DeckZone_SideDeck_Port`, `DeckZone_CockpitBridge`)
- `Mass_` (e.g. `Mass_BallastLead`, `Mass_Engine_Diesel`)
- `Probe_Buoyancy_` (e.g. `Probe_Buoyancy_Bow`, `Probe_Buoyancy_Stern`)

## Coding & Repo Conventions
- Keep physics math deterministic and decoupled from Godot scene nodes (`src/scripts/physics/`).
- Never read or commit binary assets or `.env` API keys.

## Godot 4 `.tscn` Text Format Rules
- **SubResource & ExtResource Syntax:** Whenever creating or editing `.tscn` files directly, ALWAYS quote sub-resource IDs in headers (`[sub_resource type="..." id="MyId"]`) and ALWAYS wrap references in `SubResource("MyId")` or `ExtResource("MyId")`—never assign bare unquoted identifiers like `sky = Sky_lab` or `environment = Environment_lab`.
- **Headless Scene Parse Verification:** After modifying any `.tscn` file, verify it loads cleanly without parse errors (e.g., `godot --headless --quit` or checking resource references) before finishing the turn.


## Strict Implementation Rules
- **Clarify Instead of Guessing or Stalling:** If any requirement, physical parameter, node layout, or API detail is ambiguous or underspecified, stop and ask concise clarifying questions before writing code—never guess, silently substitute defaults, or loop in circles.
- **No Scope Creep:** Implement strictly what is requested in the current task. Leave future physics (aerodynamics, foil lift/stall, standing rigging tension, wear/damage) as documented data fields or stub interfaces—never invent unrequested gameplay systems or placeholder formulas.
- **No Automatic Builds or Launches:** Never run build tools, compilers, or engine checks (`godot`, `godot4`, `dotnet build`, `scons`, `cmake`, `make`) automatically. Write and edit files cleanly, then stop so the user can run builds and inspect errors manually.
- **Verify Godot 4 APIs & Scene Syntax:** Use valid Godot 4.x GDScript 2.0 syntax (`@export`, `class_name`, typed arrays `Array[Resource]`) and valid `.tscn` text format.
- **Preserve Physical Constants:** Never alter Ericson 28+ dimensions (`4.8 ft` draft, `7,500 lbs` displacement, `3,000 lbs` lead ballast at `11,340 kg/m³`), deck-stepped rig setup, or node prefix conventions unless explicitly instructed.
- **Strict Godot 4 GDScript APIs (No Unity Bleeding):** Never use Unity APIs (`get_point_velocity()`, `transform.forward`, `Time.deltaTime`, `GetComponent`). Always use pure Godot 4.x methods and properties (e.g., `linear_velocity + angular_velocity.cross(offset)`, `-global_transform.basis.z`, `get_node()`).
