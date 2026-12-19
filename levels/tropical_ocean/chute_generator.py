#!/usr/bin/env python3
"""Generates a long (~330m), snaky, co-op-focused Track01_CanyonSlide.tscn."""
import math
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_TSCN = os.path.join(ROOT, "scenes", "tracks", "Track01_CanyonSlide.tscn")

STEP = 9.0
DECK_LEN = 11.2  # overlaps adjacent segments cleanly on curves


def fmt(v: float) -> str:
    s = f"{v:.5f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def xform_yaw_pitch(yaw: float, pitch: float, x: float, y: float, z: float) -> str:
    cy, sy = math.cos(yaw), math.sin(yaw)
    cp, sp = math.cos(pitch), math.sin(pitch)
    # Basis = RotY(yaw) * RotX(pitch)
    bx_x, bx_y, bx_z = cy, 0.0, -sy
    by_x, by_y, by_z = sy * sp, cp, cy * sp
    bz_x, bz_y, bz_z = sy * cp, -sp, cy * cp
    vals = (bx_x, by_x, bz_x, bx_y, by_y, bz_y, bx_z, by_z, bz_z, x, y, z)
    return "Transform3D(" + ", ".join(fmt(v) for v in vals) + ")"


def fw(yaw: float, pitch: float = 0.0):
    cp = math.cos(pitch)
    return (-math.sin(yaw) * cp, math.sin(pitch), -math.cos(yaw) * cp)


def rt(yaw: float):
    return (math.cos(yaw), 0.0, -math.sin(yaw))


class ChuteBuilder:
    def __init__(self):
        self.x, self.y, self.z = 0.0, 0.0, 2.0
        self.yaw = 0.0
        self.steps = []  # dicts with pos, yaw, pitch, hw, L, R

    def add_segment(self, count: int, hw: float, turn_deg: float = 0.0, pitch_deg: float = 0.0, left: str = "safe", right: str = "safe"):
        pitch = math.radians(pitch_deg)
        for _ in range(count):
            t = math.radians(turn_deg)
            ymid = self.yaw + t * 0.5
            fx, fy, fz = fw(ymid, pitch)
            mx = self.x + fx * (STEP * 0.5)
            my = self.y + fy * (STEP * 0.5)
            mz = self.z + fz * (STEP * 0.5)
            self.steps.append({
                "x": mx, "y": my, "z": mz,
                "yaw": ymid, "pitch": pitch,
                "hw": hw, "L": left, "R": right,
            })
            self.x += fx * STEP
            self.y += fy * STEP
            self.z += fz * STEP
            self.yaw += t


def build_track_1():
    b = ChuteBuilder()
    # 1. Start straight & snaky S-bend warmup (~72m)
    b.add_segment(2, hw=10.0, turn_deg=0.0, left="safe", right="safe")
    b.add_segment(3, hw=10.0, turn_deg=14.0, left="safe", right="needle")
    b.add_segment(3, hw=10.0, turn_deg=-18.0, left="needle", right="safe")
    b.add_segment(2, hw=10.0, turn_deg=8.0, left="safe", right="safe")

    # 2. Hammer & Roller Gauntlet (~72m)
    b.add_segment(3, hw=10.0, turn_deg=-15.0, left="needle", right="safe")
    b.add_segment(5, hw=10.0, turn_deg=0.0, left="safe", right="safe")

    # 3. Snaky Open-Edge Downhill Drop (~81m, drops ~12.5m)
    b.add_segment(3, hw=10.5, turn_deg=12.0, pitch_deg=-9.0, left="open", right="open")
    b.add_segment(3, hw=10.5, turn_deg=-16.0, pitch_deg=-9.0, left="open", right="open")
    b.add_segment(3, hw=10.5, turn_deg=8.0, pitch_deg=-9.0, left="safe", right="safe")

    # 4. Wide Basin + Hairpin U-Turn (~81m)
    b.add_segment(3, hw=13.5, turn_deg=0.0, left="safe", right="safe")
    b.add_segment(6, hw=10.5, turn_deg=-26.0, left="needle", right="safe")  # ~156 deg U-turn!

    # 5. Final Crossfire Snaky Sprint (~54m)
    b.add_segment(3, hw=10.0, turn_deg=10.0, left="needle", right="needle")
    b.add_segment(3, hw=10.0, turn_deg=0.0, left="safe", right="safe")

    # Collect scene nodes & subresources
    sub_res = []
    sub_id_counter = 1

    def add_box_res(mat_id: str, sx: float, sy: float, sz: float):
        nonlocal sub_id_counter
        mid = f"BoxMesh_{sub_id_counter}"
        cid = f"BoxShape_{sub_id_counter}"
        sub_id_counter += 1
        sub_res.append(f'[sub_resource type="BoxMesh" id="{mid}"]\nmaterial = SubResource("{mat_id}")\nsize = Vector3({fmt(sx)}, {fmt(sy)}, {fmt(sz)})\n')
        sub_res.append(f'[sub_resource type="BoxShape3D" id="{cid}"]\nsize = Vector3({fmt(sx)}, {fmt(sy)}, {fmt(sz)})\n')
        return mid, cid

    water_decks = []
    walls = []
    bumpers = []
    obstacles = []
    checkpoints = []
    coins = []
    waypoints = []
    cliffs = []

    # Back wall at start
    walls.append(('SafeBack', 'ExtResource("2_safe_wall")', xform_yaw_pitch(math.pi * 0.5, 0.0, 0.0, 0.0, 6.5)))

    # Cache water box shapes by half-width
    water_cache = {}
    for idx, st in enumerate(b.steps):
        hw = st["hw"]
        key = round(hw, 2)
        if key not in water_cache:
            water_cache[key] = add_box_res("ShaderMaterial_water", hw * 2.0, 0.8, DECK_LEN)
        mid, cid = water_cache[key]
        xf = xform_yaw_pitch(st["yaw"], st["pitch"], st["x"], st["y"] - 0.45, st["z"])
        water_decks.append((idx, mid, cid, xf))

        # Waypoints
        waypoints.append((idx, xform_yaw_pitch(0.0, 0.0, st["x"], st["y"], st["z"])))

        # Side walls
        rx, _, rz = rt(st["yaw"])
        for side_name, side_sign, kind in (("L", -1.0, st["L"]), ("R", 1.0, st["R"])):
            if kind == "open":
                continue
            wx = st["x"] + rx * (hw * side_sign)
            wz = st["z"] + rz * (hw * side_sign)
            wy = st["y"]
            ext = 'ExtResource("2_safe_wall")' if kind == "safe" else 'ExtResource("3_needle_wall")'
            walls.append((f"{side_name}{idx}", ext, xform_yaw_pitch(st["yaw"], st["pitch"], wx, wy, wz)))

        # Canyon cliff flanks every 4 steps
        if idx % 4 == 1:
            for side_name, side_sign in (("L", -1.0), ("R", 1.0)):
                cx = st["x"] + rx * ((hw + 14.0) * side_sign)
                cz = st["z"] + rz * ((hw + 14.0) * side_sign)
                cy = st["y"] - 10.0
                cliffs.append((f"Cliff{side_name}{idx}", xform_yaw_pitch(st["yaw"], 0.0, cx, cy, cz)))

    # Place bumpers, obstacles, checkpoints, coins at key step indices
    def step_pos(idx: int, lat: float = 0.0, dy: float = 0.0):
        st = b.steps[idx]
        rx, _, rz = rt(st["yaw"])
        return st["x"] + rx * lat, st["y"] + dy, st["z"] + rz * lat, st["yaw"]

    # Bumpers on S-curves & U-turn (tucked near walls so center stays wide open)
    for b_idx, lat in ((3, -7.8), (6, 7.8), (10, -7.8), (27, 8.2), (30, 8.2)):
        px, py, pz, pyaw = step_pos(b_idx, lat, 0.0)
        bumpers.append((f"Bumper{b_idx}", xform_yaw_pitch(pyaw, 0.0, px, py, pz)))

    # Obstacles
    # Section 1: Mine in S-bend
    px, py, pz, pyaw = step_pos(5, 0.0, 0.0)
    obstacles.append(("MineS1", 'ExtResource("8_mine")', xform_yaw_pitch(pyaw, 0.0, px, py, pz), ""))

    # Section 2: 2 Swinging Hammers (spaced out, readable rhythm) + side Roller
    px, py, pz, pyaw = step_pos(12, 0.0, 8.8)
    obstacles.append(("Hammer1", 'ExtResource("7_hammer")', xform_yaw_pitch(pyaw, 0.0, px, py, pz), "speed = 1.1\namplitude = 1.05\n"))
    px, py, pz, pyaw = step_pos(15, 5.2, 0.0)
    obstacles.append(("Roller1", 'ExtResource("10_roller")', xform_yaw_pitch(pyaw, 0.0, px, py, pz), ""))
    px, py, pz, pyaw = step_pos(17, 0.0, 8.8)
    obstacles.append(("Hammer2", 'ExtResource("7_hammer")', xform_yaw_pitch(pyaw, 0.0, px, py, pz), "speed = 1.1\namplitude = 1.05\nphase_offset = 3.14\n"))

    # Section 3: Downhill Snake Mines
    for m_idx, lat, ph in ((19, -3.5, 0.0), (21, 3.5, 1.5), (23, -2.5, 2.8), (25, 2.5, 4.0)):
        px, py, pz, pyaw = step_pos(m_idx, lat, 0.0)
        obstacles.append((f"SlopeMine{m_idx}", 'ExtResource("8_mine")', xform_yaw_pitch(pyaw, 0.0, px, py, pz), f"phase_offset = {ph}\n"))

    # Section 4: Wide Basin 2 Spinning Crosses (spaced well apart) + U-turn Mine
    px, py, pz, pyaw = step_pos(27, -6.2, 0.0)
    obstacles.append(("Cross1", 'ExtResource("9_cross")', xform_yaw_pitch(pyaw, 0.0, px, py, pz), ""))
    px, py, pz, pyaw = step_pos(29, 6.2, 0.0)
    obstacles.append(("Cross2", 'ExtResource("9_cross")', xform_yaw_pitch(pyaw, 0.0, px, py, pz), "speed = -1.5\n"))
    px, py, pz, pyaw = step_pos(32, -1.5, 0.0)
    obstacles.append(("UTurnMine", 'ExtResource("8_mine")', xform_yaw_pitch(pyaw, 0.0, px, py, pz), ""))

    # Section 5: Crossfire Finale (side Roller + wide-swing Hammer)
    px, py, pz, pyaw = step_pos(36, -5.2, 0.0)
    obstacles.append(("RollerEnd", 'ExtResource("10_roller")', xform_yaw_pitch(pyaw, 0.0, px, py, pz), "speed = -2.2\n"))
    px, py, pz, pyaw = step_pos(38, 0.0, 8.8)
    obstacles.append(("HammerEnd", 'ExtResource("7_hammer")', xform_yaw_pitch(pyaw, 0.0, px, py, pz), "speed = 1.2\namplitude = 1.05\n"))

    # Checkpoints (3 checkpoints)
    for cp_num, c_idx in enumerate((10, 18, 26, 34), start=1):
        px, py, pz, pyaw = step_pos(c_idx, 0.0, 0.0)
        checkpoints.append((cp_num, xform_yaw_pitch(pyaw, 0.0, px, py, pz), pyaw))

    # Coins
    for c_idx, lat in ((2, 0.0), (4, 3.0), (8, -3.0), (14, 0.0), (20, 0.0), (24, 0.0), (29, 0.0), (33, 2.5), (37, 0.0)):
        px, py, pz, pyaw = step_pos(c_idx, lat, 0.85)
        coins.append((f"Coin{c_idx}", xform_yaw_pitch(pyaw, 0.0, px, py, pz)))

    # Finish gate at last step
    fx, fy, fz, fyaw = step_pos(len(b.steps) - 1, 0.0, 0.0)

    # Assemble .tscn
    lines = [
        '[gd_scene load_steps=20 format=3]\n',
        '[ext_resource type="Shader" path="res://assets/shaders/chute_water.gdshader" id="1_water_shader"]',
        '[ext_resource type="PackedScene" path="res://scenes/tracks/components/TrackWallSafe.tscn" id="2_safe_wall"]',
        '[ext_resource type="PackedScene" path="res://scenes/tracks/components/NeedleWall.tscn" id="3_needle_wall"]',
        '[ext_resource type="PackedScene" path="res://scenes/tracks/components/chute/BouncyBumper.tscn" id="4_bumper"]',
        '[ext_resource type="PackedScene" path="res://scenes/tracks/components/TrackCheckpoint.tscn" id="5_checkpoint"]',
        '[ext_resource type="PackedScene" path="res://scenes/tracks/components/FinishLineGate.tscn" id="6_finish"]',
        '[ext_resource type="PackedScene" path="res://scenes/tracks/components/chute/SwingingHammer.tscn" id="7_hammer"]',
        '[ext_resource type="PackedScene" path="res://scenes/tracks/components/chute/SpikedMine.tscn" id="8_mine"]',
        '[ext_resource type="PackedScene" path="res://scenes/tracks/components/chute/SpikedCross.tscn" id="9_cross"]',
        '[ext_resource type="PackedScene" path="res://scenes/tracks/components/chute/SpikedRoller.tscn" id="10_roller"]',
        '[ext_resource type="PackedScene" path="res://scenes/obstacles/CollectibleCoin.tscn" id="11_coin"]\n',
        '[sub_resource type="ShaderMaterial" id="ShaderMaterial_water"]',
        'shader = ExtResource("1_water_shader")',
        'shader_parameter/water_color = Color(0.11, 0.58, 0.92, 1)',
        'shader_parameter/shallow_color = Color(0.24, 0.78, 0.98, 1)',
        'shader_parameter/foam_color = Color(0.92, 0.98, 1, 1)',
        'shader_parameter/flow_speed = 0.7\n',
        '[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_rock"]',
        'albedo_color = Color(0.84, 0.45, 0.28, 1)',
        'roughness = 0.88\n',
        '[sub_resource type="BoxMesh" id="BoxMesh_cliff"]',
        'material = SubResource("StandardMaterial3D_rock")',
        'size = Vector3(14.0, 24.0, 26.0)\n',
    ]
    lines.extend(sub_res)

    lines.append('[node name="Track01_CanyonSlide" type="Node3D" groups=["chute_track"]]\n')
    lines.append('[node name="ChuteWater" type="StaticBody3D" parent="."]')
    lines.append('collision_layer = 8')
    lines.append('collision_mask = 0\n')
    for idx, mid, cid, xf in water_decks:
        lines.append(f'[node name="DeckMesh{idx}" type="MeshInstance3D" parent="ChuteWater"]')
        lines.append(f'transform = {xf}')
        lines.append(f'mesh = SubResource("{mid}")\n')
        lines.append(f'[node name="DeckCol{idx}" type="CollisionShape3D" parent="ChuteWater"]')
        lines.append(f'transform = {xf}')
        lines.append(f'shape = SubResource("{cid}")\n')

    lines.append('[node name="CanyonCliffs" type="Node3D" parent="."]\n')
    for name, xf in cliffs:
        lines.append(f'[node name="{name}" type="MeshInstance3D" parent="CanyonCliffs"]')
        lines.append(f'transform = {xf}')
        lines.append('mesh = SubResource("BoxMesh_cliff")\n')

    lines.append('[node name="Walls" type="Node3D" parent="."]\n')
    for name, ext, xf in walls:
        lines.append(f'[node name="{name}" parent="Walls" instance={ext}]')
        lines.append(f'transform = {xf}\n')

    lines.append('[node name="Bumpers" type="Node3D" parent="."]\n')
    for name, xf in bumpers:
        lines.append(f'[node name="{name}" parent="Bumpers" instance=ExtResource("4_bumper")]')
        lines.append(f'transform = {xf}\n')

    lines.append('[node name="Obstacles" type="Node3D" parent="."]\n')
    for name, ext, xf, extra in obstacles:
        lines.append(f'[node name="{name}" parent="Obstacles" instance={ext}]')
        lines.append(f'transform = {xf}')
        if extra:
            lines.append(extra.rstrip())
        lines.append('')

    lines.append('[node name="Checkpoints" type="Node3D" parent="."]\n')
    for cp_num, xf, cyaw in checkpoints:
        lines.append(f'[node name="Checkpoint{cp_num}" parent="Checkpoints" instance=ExtResource("5_checkpoint")]')
        lines.append(f'transform = {xf}')
        lines.append(f'checkpoint_index = {cp_num}')
        lines.append('override_respawn_yaw = true')
        lines.append(f'respawn_yaw = {fmt(cyaw)}\n')

    lines.append('[node name="FinishLineGate" parent="." instance=ExtResource("6_finish")]')
    lines.append(f'transform = {xform_yaw_pitch(fyaw, 0.0, fx, fy, fz)}\n')

    lines.append('[node name="Coins" type="Node3D" parent="."]\n')
    for name, xf in coins:
        lines.append(f'[node name="{name}" parent="Coins" instance=ExtResource("11_coin")]')
        lines.append(f'transform = {xf}\n')

    lines.append('[node name="Waypoints" type="Node3D" parent="."]\n')
    for idx, xf in waypoints:
        lines.append(f'[node name="WP{idx}" type="Node3D" parent="Waypoints"]')
        lines.append(f'transform = {xf}\n')

    with open(OUT_TSCN, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
    print(f"Generated {OUT_TSCN} ({len(b.steps)} segments, ~{len(b.steps) * STEP:.0f}m)")


if __name__ == "__main__":
    build_track_1()
