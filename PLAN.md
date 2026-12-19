# FART RAFT — Exact 4-Seat Fart Physics Audit & Plan

## 1. Project Audit (Current State vs. Target Spec)

### What Already Exists
- **Engine & Config**: `project.godot` (Godot 4.7, Mobile renderer, Jolt Physics, landscape `1280x720`, `quit_on_go_back=false`).
- **Session & Persistence**: `SessionState` (`scripts/gameplay/game_session_state.gd`) with `ConfigFile` save/load, `FART_COLOR_PRESETS`, `best_times`, `auto_follow_camera`, `show_mobile_controls`, difficulty, cosmetics.
- **Ocean & Tracks**: `OceanWaveSystem` + 12 playable tracks (`Track01`–`Track12` via `TrackCatalog`) + `TrackMatchCoordinator` + `RaftTrigger` hazards (`NeedleWallHazard`, `WhirlpoolHazard`, `FloatingBarrel`, `CollectibleCoin`, `TrackCheckpoint`, `FinishLineGate`).
- **Raft & Seats**: `Raft.tscn` has 4 cardinal `SeatMarkers` (`(0,0,+1.2)`, `(0,0,-1.2)`, `(-1.2,0,0)`, `(1.2,0,0)`) and 4 selectable raft models via `GlbAutoFit`.
- **Audio & Camera**: `GameAudioController` (pooled `AudioStreamPlayer`s) and `ThirdPersonCameraRig`.
- **Networking**: `NetworkManager` (`ENetMultiplayerPeer`, room codes, `LobbyScreen.tscn`).

### Gaps to Close (Steps 2–8)
1. **Exact Seat Force/Torque Math (Step 2)**:
   - Replace current directional-aim `apply_fart_thrust` with the exact seat physics:
     - `o_w = raft.global_basis * seat_local_position.normalized()`
     - `F = -o_w * thrust * p` applied at `raft.global_basis * seat_local_position`
     - `fwd = flat direction from raft toward next checkpoint/finish`, `right = fwd.cross(Vector3.UP)`
     - `yaw = steer_torque * p * o_w.dot(right)` applied as `raft.apply_torque(Vector3.UP * yaw)`
   - Expose `thrust`, `steer_torque`, `linear_damp`, `angular_damp`, `max_speed` as `@export` on `RaftController` (clamping horizontal speed to `max_speed`).
   - Add headless unit tests for all 5 expected results (BACK, FRONT, LEFT, RIGHT, and 90° rotated raft).
2. **Dynamic Role HUD Hints (Step 3)**:
   - Compute `a = o_w.dot(fwd)` and `b = o_w.dot(right)` live:
     - `a < -0.7` -> `"ACCELERATE"`
     - `a > 0.7` -> `"BRAKE"`
     - `|b| > 0.7` -> `"STEER LEFT"` (`b > 0`) / `"STEER RIGHT"` (`b < 0`)
     - otherwise -> `"ASSIST"`
   - Display icon + text next to the player's FART button (and per-seat indicators) updating live as the raft rotates.
3. **AI Bots (Step 4)**:
   - Bots only decide *when* to fart (`{fart_pressed, power}`) based on their live `a`/`b` role, distance to next hazard, and raft heading error toward the next checkpoint.
4. **Gas, Accidents & Slap (Step 5)**:
   - Per-player gas meter + gas accident at zero (weak random-direction fart, screen shake, funny sound, cooldown).
   - Slap mechanic (small nudge + brief fart block on teammate, cooldown) + small SLAP button on mobile HUD.
5. **Track-Direction Camera (Step 6)**:
   - Camera follows the track direction (`fwd` toward next checkpoint/finish), not the raft's own heading, so players keep sight of the course when the raft spins (`SessionState.auto_follow_camera`).
6. **Online Multiplayer Sync (Step 7)**:
   - Update client-to-host RPC payload to `{seat, fart_pressed, power, slap}` and host-to-client snapshot interpolation.
7. **On-Device Debug Tuning Panel & Play-Test Notes (Step 8)**:
   - Add collapsible mobile slider panel for `thrust`, `steer_torque`, `linear_damp`, `angular_damp`, `max_speed`, plus documented play-test tuning notes.

---

## 2. Ordered Steps (Commit + Headless Test After Each)
1. Audit + `PLAN.md` *(current step)*.
2. Seat system + exact `o_w / F / yaw` force model + `@export` tuning + 5 headless tests.
3. Dynamic role HUD hints (`ACCELERATE`, `BRAKE`, `STEER LEFT`, `STEER RIGHT`, `ASSIST`).
4. Role-based AI bots.
5. Gas, accidents, and slap mechanic + mobile SLAP button.
6. Track-direction follow camera.
7. Online multiplayer `{seat, fart_pressed, power, slap}` RPCs + lobby.
8. Debug tuning panel (sliders) + play-test notes.
