# Development Progress — Ericson 28+ Sailing Sim (Godot 4)
*Roadmap Architecture: 79h Critical Path | 127h Total Parallel Effort*

---

## Phase 1: Foundation, Buoyancy & Vessel Greybox (Critical Path: 0h – 25h)

### 1.1 Repo & Git Setup (3h | Critical Path: 0h – 3h)
- [x] **1.1a Project Skeleton & Git Baseline**: Godot 4 project directories (`assets/`, `src/scenes/`, `src/scripts/`), `.gitignore`, and initial Git commit.
- [x] **1.1b Core Data Specs & Sim Clock**: `VesselSpec`, `MassVolume`, `MastSpec`, `StandingStaySpec`, `HydroFoilSpec`, and `SimulationClock` (`1.0x` physics time scale).

### 1.2 Test Water & Buoyancy (10h | Critical Path: 3h – 13h | Unlocks `1.3` & `3.1`)
- [x] **1.2a Water Surface & Wave Field**: `WaterSurface` (`gentle_swell` wave state, `1025.0 kg/m³` ocean density, glossy ripple normal-map material).
- [x] **1.2b Multi-Probe Buoyancy & Mass Trim**: `BuoyancyBody3D` (`buoyancy_body.gd`) with 8 hull-snapped `Probe_Buoyancy_*` nodes, anisotropic heave/sway/surge damping, and Z-corrected compartment masses (`3,293.1 kg` / `7,260 lbs` baseline).
- [x] **1.2c Reference Channel Markers**: `FloatingBuoy` (`floating_buoy.gd`) heave-only anchored channel buoys in `main.tscn`.

### 1.3 Ericson 28+ Greybox & Rig (12h | Critical Path: 13h – 25h | Unlocks `2.1`)
- [x] **1.3a Underwater Canoe Body & Hydrofoils**: `assets/models/ericson28_greybox.glb` (`Hull_CanoeBody`, NACA `Keel_Fin`, balanced `Pivot_Rudder_Main -> Rudder_Spade`, `Mass_*` & `Probe_Buoyancy_*` sockets).
- [ ] **1.3b Molded Topsides, Cabin Trunk & Cockpit**: Sheerline flare, cabin trunk, cockpit coamings (`>= 2°` mold-release draft), and `DeckZone_*` markers.
- [ ] **1.3c Deck-Stepped Mast, Boom & Standing Rigging**: `MastStep_Main`, `MastPartners_Main`, `RigNode_*` spreaders/masthead, `Chainplate_*` sockets, and `Hardpoint_*` / `Softpoint_*` deck hardware.

---

## Phase 2: Aero/Hydro Physics, Waves & Controls (25h – 57h)

### 2.1 Aero & Hydro Foil Physics (18h | Critical Path: 25h – 43h | Unlocks `2.2`, `2.3`, `4.1`)
- [x] **2.1a Keel & Rudder 3D Hydrofoil Solver + Aux Diesel**: `src/scripts/physics/hull_hydrodynamics.gd` (continuous 3D foil chord/normal lift & stall polar for `Keel_Fin` and `Rudder_Spade` in forward/reverse, quadratic hull drag, `2600 N` Universal diesel).
- [ ] **2.1b Clutch-Pulse Transmission & Prop Wash**: Separate Forward/Neutral/Reverse gear clutch-pulse from throttle RPM, uncapped `-1.0` reverse thrust, and prop-wash slipstream tuning.
- [ ] **2.1c Strip-Theory Sail Aerodynamics**: Mainsail and headsail 3D foil solvers (apparent wind, camber/twist, reefing, genoa car lead, heeling torque, and heave-to stall balance).
- [ ] **2.1d Standing Rigging Load & Hardware Stress**: Dynamic shroud/stay tension solver (`StandingStaySpec`) and backing-plate load checks (`MountedHardwareSpec`).

### 2.2 Waves, Currents & Drag (10h | Parallel Track: 43h – 53h | Unlocks `5.1`)
- [ ] **2.2a Wave Orbital Velocity & Surfing**: Feed `WaterSurface` orbital `water_velocity` into `HullHydrodynamics` and `BuoyancyBody3D` for wave-crest surfing and trough rudder flow reversal.
- [ ] **2.2b Regional Currents & Tidal Flow**: Spatial current vectors (`get_current_at(world_pos)`) derived from `WorldMapData` synoptic/coastal flow affecting leeway, drift, and ground track.
- [ ] **2.2c Hull Fouling & Wetted-Surface Drag**: Dynamic hull skin-friction scaling from marine growth and heel angle.
- [ ] **2.2d Dynamic Shoaling & Sediment Shift**: Time/storm-driven seabed sandbar migration (`get_depth_at(world_pos, sim_time)`) while keeping `WorldMapData.nav_aids` buoys pinned at their original charted coordinates (allowing silted channels or grounded buoys).

### 2.3 Two-Tier Controls & Autopilot (14h | Parallel Track: 43h – 57h | Unlocks `3.2`)
- [ ] **2.3a Tier-1 Assisted Helm & Auto-Trim**: `A/D` helm + `W/S` automated sheet trim for casual cruising.
- [ ] **2.3b Tier-2 Manual Sheets, Winches & Tiller/Wheel**: Scroll-wheel sheet easing/grinding, winch mechanical advantage/load feedback, and raw helm physics.
- [ ] **2.3c Tiller/Wheel Autopilot & Wind Vane**: Compass-heading hold and apparent-wind-angle (AWA) vane steering modes.

---

## Phase 3: World Map, Streaming & Progression (13h – 65h)

### 3.1 Low-Res World Map & Streaming (16h | Parallel Track: 13h – 29h | Unlocks `3.2` — **ACTIVE**)
- [ ] **3.1a Scalable Seeded World Map (`WorldMapData`)**: Deterministic `512x512` bathymetry/elevation chart (`map_size_km` scalable from `32 km` to `512+ km`) enforcing `~80%` navigable water, connected-component topological cleanup at `mean_water + max_tide` (pruning sub-minimum landmass specks and guaranteeing closed-loop coastlines/sea lanes), persistent charted `nav_aids` coordinates, and precomputed directional wind-fetch (`fetch_km`).
- [ ] **3.1b Synoptic Macro Weather & Fetch Hooks**: Macro pressure/wind fronts, North-to-South latitude gradient, and regional current layer on `WorldMapData` with `sample_macro_environment(chart_pos_m, sim_time)` for local downscaling.
- [ ] **3.1c Floating-Origin `3x3` Sector Streamer & Bathymetry**: `src/scripts/world/world_streamer.gd` tracking double-precision `vessel_chart_pos` with automatic Floating-Origin recentering every `2,000m`, streaming deterministic `1,000m x 1,000m` terrain/seabed chunks, spawning charted `FloatingBuoy` nav aids, and feeding `get_depth_at(world_pos)` into `HullHydrodynamics` for shallow-water squat and keel grounding.

### 3.2 3-Tier Difficulty & Time Scale (8h | Parallel Track: 57h – 65h | Unlocks `5.1`)
- [ ] **3.2a 3-Tier Realism Presets**: Arcade/Cruiser, Club Racer, and Offshore Passage realism toggles (rig failure, grounding damage, wind shifts).
- [ ] **3.2b Multi-Rate Passage Time Compression**: Safe `1x`–`24x` celestial/weather/passage time scaling in `SimulationClock` without destabilizing `1.0x` rigid-body physics.

---

## Phase 4: Nomad Career, Wear & Vessel Upgrades (43h – 67h)

### 4.1 Salvage, Wear & Inspections (14h | Parallel Track: 43h – 57h | Unlocks `4.2`)
- [ ] **4.1a Component Wear & Fatigue Tracking**: Chafe, UV/load fatigue on running rigging, standing stays, sails, and diesel hours.
- [ ] **4.1b Marine Salvage & Flotsam Recovery**: Recoverable floating gear, spare hardware, and coastal salvage contracts.
- [ ] **4.1c Haul-Out & Rigging Inspection UI**: Pre-passage inspection checklist, bottom paint condition, and stay tension diagnostics.

### 4.2 Boat Upgrades & Swapping (10h | Parallel Track: 57h – 67h | Unlocks `5.1`)
- [ ] **4.2a Hardware, Sail & Engine Upgrades**: Swappable sails, self-tailing winches, folding prop, and diesel upgrades driven by `VesselSpec`.
- [ ] **4.2b Multi-Vessel Switching**: Dockside vessel swapping across multiple `VesselSpec` configurations.

---

## Phase 5: Optimization & Native C++ Hydrodynamics (67h – 79h)

### 5.1 Profiling & C++ GDExtension (12h | Critical Path: 67h – 79h)
- [ ] **5.1a Frame-Time & Physics Profiling**: Profile multi-probe buoyancy, strip-theory sail strips, and wave sampling under heavy seas.
- [ ] **5.1b C++ GDExtension Hydro/Wave Core**: Port hot-path Gerstner/JONSWAP wave and foil integration loops to C++ GDExtension on Gentoo Linux.
