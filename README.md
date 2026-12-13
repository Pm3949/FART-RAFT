# FART RAFT

**One Raft. Four Players. Total Chaos.**

A mobile-first 3D multiplayer party game built in **Godot 4.7.2** (GDScript).

## Current Status: Milestone 1 — Playable 3D Prototype

Implemented in Milestone 1:
- Godot 4.7 Mobile-renderer project setup (`1280x720` landscape, expandable aspect, Jolt 3D physics).
- Stylized tropical ocean (`TropicalOcean.tscn`) with synchronized vertex/fragment wave shader (`stylized_ocean.gdshader`) and deterministic wave height/drift sampling (`OceanWaveSystem`).
- Physics-based buoyant wooden raft (`Raft.tscn`, `RaftController`) with 6-point wave buoyancy probes, water drag, upright stabilization, wave drift, and torque-aware fart thrust.
- Original stylized 3D **Penguin** character (`PenguinCharacter.tscn`, `PlayerController`) with procedural idle/waddle/jump/fart animations and water-fall respawn.
- Modular **Fart Propulsion** (`FartPropulsion`) with hold-to-propel, boost multiplier, stamina drain/overheat lockout/recharge, and `GPUParticles3D` fart cloud puffs.
- Smooth third-person follow camera (`ThirdPersonCameraRig`) with right-drag orbit, speed-based dynamic distance, and collision-shake hook.
- Prototype HUD (`PrototypeHUD.tscn`) showing stamina, status, raft speed, and controls.

## Controls (Desktop Prototype)
- **W / A / S / D** or **Arrow Keys**: Move character & steer propulsion direction
- **Space** or **F**: Hold to Fart Propel
- **Shift**: Hold with Fart Propel to Boost
- **E**: Jump
- **Right Mouse Drag**: Orbit Camera

## Running the Game
1. Open **Godot 4.7.x** and import `project.godot` in this folder, then press **F5** (Play).
2. Or run from terminal:
   ```powershell
   Godot_v4.7.2-stable_win64.exe --path .
   ```
