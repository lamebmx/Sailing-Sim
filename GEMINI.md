# Project Overview
3D/2D hybrid physics sailing simulator built in **Godot 4** on Gentoo Linux (C++/GDExtension for heavy hydrodynamics/waves, GDScript for UI/game loop, Blender for 3D `.blend` assets).

## Reference Vessel: Ericson 28+
- Displacement: 7,500 lbs | Ballast: 3,000 lbs lead fin keel (5.0 ft draft) | Spade rudder | Fractional sloop rig.
- Physics: Strip-theory sail aerodynamics (apparent wind, twist, draft/camber, reefing, genoa cars, soft-shackle snatch-block hardpoints), NACA foil lift/stall on keel & rudder, JONSWAP/Gerstner waves with depth & trailing-edge stern suction.
- Controls: Two-tier (Automated `A/D` helm + `W/S` auto-trim with autopilot vs. Manual scroll-wheel sheets, winch mechanical advantage/load, and tiller/wheel feedback).

## Coding & Repo Conventions
- Keep physics math deterministic and decoupled from Godot scene nodes (`src/scripts/physics/`).
- Prefix Blender socket/empty hardpoints cleanly (`Hardpoint_`, `Chainplate_`, `Pivot_`).
- Never read or commit binary assets or `.env` API keys.
