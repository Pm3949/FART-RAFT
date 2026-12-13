# FART RAFT — Project Audit & Implementation Plan

## 1. Audit: What Exists Right Now

### Core & Config
- `project.godot`: Godot 4.7, Mobile renderer, Jolt Physics, landscape viewport (`1280x720`), `quit_on_go_back=false`, inputs (`move_forward`, `move_backward`, `move_left`, `move_right`, `fart_propel`, `fart_boost`, `jump`).
- `scripts/gameplay/game_session_state.gd` (`SessionState`): Static session state with `ConfigFile` save/load (`user://fart_raft_save.cfg`), `FART_COLOR_PRESETS`, `best_times`, `total_coins`, `total_xp`, `sfx_enabled`, `show_mobile_controls`, `auto_follow_camera`.

### Physics, Ocean & Raft
- `scripts/physics/ocean_wave_system.gd` (`OceanWaveSystem`) + `assets/shaders/stylized_ocean.gdshader` + `scenes/environments/TropicalOcean.tscn`: Synchronized sine-wave shader and deterministic wave height/normal/drift sampling.
- `scripts/raft/raft_controller.gd` (`RaftController`) + `scenes/raft/Raft.tscn`: `RigidBody3D` raft with 6 buoyancy probes, water drag, upright stabilization, collision trauma signal, 4 `CornerZones` pads, and 4 selectable models (`wooden`, `flamingo`, `shark`, `tube`) via `GlbAutoFit` (`scripts/gameplay/glb_auto_fit.gd`).

### Characters & Propulsion
- `scripts/player/player_controller.gd` (`PlayerController`) + `scripts/player/fart_propulsion.gd` (`FartPropulsion`): Single-player movement clamped to raft bounds, stamina/boost, gas-empty accident impulse, colored fart particles, procedural animations.
- 8 character scenes in `scenes/characters/`:
  - Original procedural 3D: `PenguinCharacter.tscn`, `PigCharacter.tscn`, `FrogCharacter.tscn`, `CatCharacter.tscn`.
  - GLB-wrapped: `ShibaCharacter.tscn`, `MonkeyCharacter.tscn`, `PandaCharacter.tscn`, `RedPandaCharacter.tscn`.

### Tracks, Hazards & Audio
- `scripts/gameplay/raft_trigger.gd` (`RaftTrigger`): Base `Area3D` trigger for `raft` group.
- `TrackCheckpoint`, `NeedleWallHazard`, `FinishLineGate`, `WhirlpoolHazard`, `CollectibleCoin`, `FloatingBarrel`.
- `TrackDefinition` + `TrackMatchCoordinator` (`scripts/gameplay/track_match_coordinator.gd`): Loads `Track01_SunnyLagoon.tscn` and `Track02_SpikyRapids.tscn`, tracks checkpoints/coins/time, handles win/fail.
- `GameAudioController` (`scripts/gameplay/game_audio_controller.gd`): Pooled 10-player WAV SFX (`assets/audio/*.wav`).

### Camera & UI
- `ThirdPersonCameraRig` (`scripts/camera/third_person_camera.gd`): Smooth follow, right-drag orbit, speed-based zoom, trauma shake, victory orbit.
- `HomeScreen.tscn` + `home_screen.gd`: Live 3D ocean/raft showcase, mode/track select, character/raft/fart-color selection, settings.
- `PrototypeHUD.tscn` + `prototype_hud.gd` + `MobileControls.tscn` + `mobile_controls.gd`: Multi-touch virtual joystick + FART/BOOST/JUMP buttons, stamina bar, timer, coins, checkpoints, pause menu, win/fail modal.

---

## 2. Gap Analysis: What Is Missing

1. **Version Control**: Project is not yet a git repository (`git init` needed to commit after each step).
2. **`PlayerInput` Abstraction (Step 2)**: Input is currently read directly in `PlayerController` (`Input.get_vector` + `_touch_*`). Needs a unified `PlayerInput` provider (`{aim: Vector2, fart: bool, boost: bool, slap: bool}`) supporting Touch, Keyboard, Gamepad, Network, and Bot.
3. **Multi-Seat Shared Raft (Step 3)**: Currently only 1 free-roaming player exists on the raft. Need 4 corner seats on `Raft.tscn`, per-seat `PlayerController` + `FartPropulsion`, combined force application from all 4 seats at their seat positions, and per-player gas meters + gas accidents.
4. **Slap Mechanic (Step 4)**: Missing `slap` input action, teammate targeting/range check, slap cooldown, comedic physical nudge, and brief fart stun/cooldown on the target.
5. **Touch HUD Upgrades (Step 5)**: Missing **SLAP** button in `MobileControls.tscn` and **per-player gas bars** (4-seat HUD) in `PrototypeHUD.tscn`.
6. **AI Bots (Step 6)**: Missing bot `PlayerInput` provider to fill empty seats in Solo Practice and take over disconnected seats.
7. **Host-Authoritative ENet Multiplayer & Lobby (Step 7)**: Missing `ENetMultiplayerPeer` transport, Lobby screen (Host, Join by room code, Ready-up, Character & Fart color selection), client input RPCs, host physics simulation, snapshot broadcast + client interpolation, and disconnect-to-bot handoff.
8. **Team Race Mode (Step 8)**: Missing multi-raft spawning (2–4 rival rafts, up to 16 players) and raft-to-raft collision/bumping (`collision_mask` layer 2).
9. **3+ Tracks, Difficulty & Leaderboards (Step 9)**: Only 2 tracks exist; need Track 3+ (with moving needle walls, narrow passages, whirlpool gauntlets), Easy/Normal/Hard difficulty settings, and a Leaderboard UI reading `SessionState.best_times`.
10. **Polish, Cosmetics & Android Export (Step 10)**: Missing hats/glasses unlockable with coins, Low/Medium/High graphics quality presets, and Android `export_presets.cfg` + export checklist.

---

## 3. Ordered Execution Plan (Commit After Each Step)

1. **Audit & `PLAN.md`** *(current step — initialize git after approval)*.
2. **`PlayerInput` Abstraction**: Define `PlayerInput` interface + `PlayerInputData` (`aim`, `fart`, `boost`, `slap`), implement Touch, Keyboard, and Gamepad providers, and add headless input unit tests.
3. **Multi-Seat Shared Raft & Gas System**: Add 4 corner seats to `Raft.tscn`, support 4 seated players per raft with combined force/torque at seat positions, per-player gas meters, and gas accidents; add headless force + gas tests.
4. **Slap Mechanic**: Add `slap` action, slap cooldown, teammate nudge + fart stun, slap animation/SFX; test headless.
5. **Touch HUD**: Add SLAP button to `MobileControls.tscn` and 4-player gas bars + timer/coins/checkpoints to `PrototypeHUD.tscn`.
6. **AI Bots**: Implement `BotPlayerInput` that steers toward checkpoints/finish while avoiding hazards, filling empty seats in Solo Practice.
7. **Multiplayer Lobby & ENet Networking**: Build `NetworkTransport` interface + `ENetMultiplayerManager` (host-authoritative physics, client input RPCs, snapshot interpolation, disconnect -> bot takeover) and `LobbyScreen.tscn` (Host, Join by room code, Ready, Character/Fart color).
8. **Team Race Mode**: Support 2–4 rival rafts on the same course (up to 16 players) with raft-to-raft bumping and race placement.
9. **Tracks 3+, Difficulty & Leaderboards**: Add `Track03` (moving needle walls, narrow channels, whirlpools/barrels), Easy/Normal/Hard difficulty scaling, and Leaderboard panel.
10. **Polish & Android Export**: Hats/glasses cosmetic shop with coins, Low/Medium/High graphics presets, screen shake/particles/SFX polish, and `export_presets.cfg` + Android export checklist.
