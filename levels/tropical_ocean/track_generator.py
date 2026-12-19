#!/usr/bin/env python3
"""Generates Fart-Together-style track scenes (.tscn) for the FART RAFT Godot project.

Conventions (matched to the existing Track01/Track02 scenes):
  * Track starts at the origin heading -Z. Raft spawns at (0, 0.55, 0).
  * Walls are 10 m pieces, long axis = local Z. A wall with yaw theta faces forward = (-sin t, -cos t).
  * Existing components are instanced from res://scenes/tracks/components/ and res://scenes/obstacles/.
"""
import math, os, json, sys
import numpy as np

# ----------------------------------------------------------------------------- constants
WALL_LEN = 10.0
SAFE_HALF_T = 0.6       # TrackWallSafe box is 1.2 thick (real value)
NEEDLE_HALF_T = 1.1     # NeedleWall HazardArea is 2.2 thick (real kill zone)
WALL_T = 2 * SAFE_HALF_T
STEP = 8.0              # centre-line step; < WALL_LEN so walls overlap on bends
RAFT_R = 2.6            # raft is 4.2 x 4.6 -> treat as disc with some rotation room
ROCK_R = 2.5            # assumed RockObstacle radius (validator only)
NEED_LANE = 5.2         # min free lane (m) required for a barrier "window" to count as open
BARRIER_HALF = 5.1      # NeedleWall hazard trigger is 10.2 m long
BARRIER_SPIN_HALF = 5.25  # worst-case lateral reach of a spinning bar (length 10.2, kill zone 2.2 thick)

# scenery already inside TropicalOcean.tscn: (x, z, radius at water level incl. margin)
SCENERY = [(18, -22, 3.4), (-20, -16, 3.0), (-38, -84, 4.2), (-36, -45, 12.0), (48, -28, 20.0)]

OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")


def fw(yaw):  # forward unit vector (x, z)
    return (-math.sin(yaw), -math.cos(yaw))


def rt(yaw):  # right unit vector (x, z)
    return (math.cos(yaw), -math.sin(yaw))


def fmt(v):
    s = "%.6g" % v
    return "0" if s in ("-0", "-0.0") else s


def xform(yaw, x, y, z):
    c, s = math.cos(yaw), math.sin(yaw)
    return "Transform3D(%s)" % ", ".join(fmt(v) for v in (c, 0, s, 0, 1, 0, -s, 0, c, x, y, z))


# ----------------------------------------------------------------------------- track model
class Track:
    def __init__(self, tid, number, name, subtitle, difficulty):
        self.tid, self.number, self.name, self.subtitle, self.difficulty = tid, number, name, subtitle, difficulty
        self.cx, self.cz, self.yaw = 0.0, 2.0, 0.0
        self.steps = []
        self.walls, self.cps, self.obst, self.coins, self.movers = [], [], [], [], []
        self.finish = None
        self._n = {}
        self.cp_count = 0
        self.gate_rows = []   # for window validation

    # ---- naming
    def nm(self, base):
        self._n[base] = self._n.get(base, 0) + 1
        return "%s%d" % (base, self._n[base])

    # ---- geometry helpers
    def pt(self, k, lat=0.0, along=0.0):
        st = self.steps[k]
        f, r = fw(st["yaw"]), rt(st["yaw"])
        return (st["mid"][0] + r[0] * lat + f[0] * along, st["mid"][1] + r[1] * lat + f[1] * along)

    def seg(self, n, hw, hw_end=None, turn=0.0, L="safe", R="safe"):
        """Add n steps. turn = degrees of heading change PER STEP (negative = right turn)."""
        hw_end = hw if hw_end is None else hw_end
        k0 = len(self.steps)
        for i in range(n):
            t = math.radians(turn)
            ymid = self.yaw + t / 2
            f = fw(ymid)
            mid = (self.cx + f[0] * STEP / 2, self.cz + f[1] * STEP / 2)
            h = hw + (hw_end - hw) * ((i + 1) / n)
            self.steps.append(dict(mid=mid, yaw=ymid, hw=h, L=L, R=R))
            self.cx += f[0] * STEP
            self.cz += f[1] * STEP
            self.yaw += t
        return k0, len(self.steps) - 1

    # ---- objects
    def rock(self, k, lat, along=0.0):
        x, z = self.pt(k, lat, along)
        self.obst.append(("Rock", "rock", x, 0.0, z, 0.0))

    def barrel(self, k, lat, along=0.0):
        x, z = self.pt(k, lat, along)
        self.obst.append(("Barrel", "barrel", x, 0.2, z, 0.0))

    def whirl(self, k, lat, along=0.0):
        x, z = self.pt(k, lat, along)
        self.obst.append(("Whirlpool", "whirl", x, 0.0, z, 0.0))

    def coin(self, k, lat, along=0.0):
        x, z = self.pt(k, lat, along)
        self.coins.append((x, z))

    def coin_row(self, k, lats, along=0.0):
        for l in lats:
            self.coin(k, l, along)

    def cp(self, k, along=0.0):
        self.cp_count += 1
        x, z = self.pt(k, 0.0, along)
        self.cps.append((self.cp_count, x, z, self.steps[k]["yaw"]))

    def divider(self, k, lat, kind="safe"):
        x, z = self.pt(k, lat, 0.0)
        self.walls.append((kind, self.nm("Divider"), x, z, self.steps[k]["yaw"], "Walls"))

    def _mover(self, name, k, lat, along, child_yaw, **props):
        st = self.steps[k]
        x, z = self.pt(k, lat, along)
        self.movers.append(dict(name=name, x=x, z=z, yaw=st["yaw"], child_yaw=child_yaw, k=k, lat=lat, **props))

    def slider(self, k, lat, amp, period, phase=0.0, along=0.0):
        """A 10 m needle bar lying across the channel that glides left/right."""
        self._mover(self.nm("Slider"), k, lat, along, math.pi / 2, mode=0, axis=(1, 0, 0),
                    distance=amp, period=period, phase=phase)

    def spinner(self, k, lat=0.0, dps=40.0, phase=0.0, along=0.0):
        self._mover(self.nm("Spinner"), k, lat, along, 0.0, mode=1, dps=dps, phase=phase,
                    period=5.0, distance=0.0)

    def piston(self, k, lat, period=5.0, phase=0.0, ext=0.4, ramp=0.1, depth=3.5, along=0.0, row=None):
        self._mover(self.nm("Piston"), k, lat, along, math.pi / 2, mode=2, axis=(0, -1, 0), distance=depth,
                    period=period, phase=phase, ext=ext, ramp=ramp, row=row)

    def gate(self, k, period=5.0, phase=0.0, ext=0.35, along=0.0):
        """Full-width timed gate (needles rise from the water). Passable only while sunk."""
        hw = self.steps[k]["hw"]
        if 2 * hw - 10 <= 1.0:
            lats = [0.0]
        else:
            n = math.ceil((2 * hw - 10) / 10) + 1
            lats = list(np.linspace(-(hw - 5), hw - 5, n))
        row = "gate%d" % k
        for l in lats:
            self.piston(k, float(l), period, phase, ext, 0.1, 3.5, along, row=row)

    def alt_pistons(self, k, period=5.0, phase=0.0, ext=0.4, along=0.0):
        """Two pistons that take turns: one side is always open."""
        hw = self.steps[k]["hw"]
        a = hw - 5.0
        row = "alt%d" % k
        self.piston(k, -a, period, phase, ext, 0.1, 3.5, along, row=row)
        self.piston(k, +a, period, (phase + 0.5) % 1.0, ext, 0.1, 3.5, along, row=row)

    def end(self):
        f = fw(self.yaw)
        self.finish = (self.cx + f[0] * 2.0, self.cz + f[1] * 2.0, self.yaw)

    # ---- walls
    def build_walls(self):
        # back wall(s) behind the spawn, like the existing tracks
        hw0 = self.steps[0]["hw"]
        offs = [-5.0, 5.0] if hw0 <= 10 else [-10.0, 0.0, 10.0]
        for i, o in enumerate(offs):
            self.walls.append(("safe", "SafeBack%d" % (i + 1), o, 4.5, math.pi / 2, "Walls"))
        for k, st in enumerate(self.steps):
            for side, sgn, kind in (("L", -1, st["L"]), ("R", 1, st["R"])):
                if kind == "none":
                    continue
                x, z = self.pt(k, sgn * st["hw"])
                self.walls.append((kind, "%s%s%d" % ("Needle" if kind == "needle" else "Safe", side, k + 1),
                                   x, z, st["yaw"], "Walls"))


# ----------------------------------------------------------------------------- validation
def wall_rect(w):
    kind, name, x, z, yaw, _ = w
    # back walls are yawed 90 deg; local Z is the long axis for every wall
    fx, fz = -math.sin(yaw), -math.cos(yaw)
    return (x, z, fx, fz, WALL_LEN / 2, NEEDLE_HALF_T if kind == "needle" else SAFE_HALF_T)  # centre, long-axis dir, half extents


def dist_point_rect(px, pz, r):
    cx, cz, fx, fz, hl, ht = r
    dx, dz = px - cx, pz - cz
    a = dx * fx + dz * fz            # along long axis
    b = dx * (-fz) + dz * fx         # across
    qa, qb = max(abs(a) - hl, 0.0), max(abs(b) - ht, 0.0)
    return math.hypot(qa, qb)


def static_obstacles(t):
    rects = [wall_rect(w) for w in t.walls]
    rocks = [(o[2], o[4]) for o in t.obst if o[0] == "Rock"]
    return rects, rocks


def clearance(px, pz, rects, rocks):
    d = min([dist_point_rect(px, pz, r) for r in rects] + [math.hypot(px - rx, pz - rz) - ROCK_R for rx, rz in rocks])
    return d


def validate(t):
    problems, notes = [], []
    rects, rocks = static_obstacles(t)
    # virtual cap behind the finish so the open end of the track is not counted as a leak
    fx0, fz0, fyaw = t.finish
    ff, rr = fw(fyaw), rt(fyaw)
    cap_hw = max(s["hw"] for s in t.steps) + 3
    rects.append((fx0 - ff[0] * 0.5, fz0 - ff[1] * 0.5, rr[0], rr[1], cap_hw, 0.5))
    # ---- grid
    xs = [w[2] for w in t.walls] + [o[2] for o in t.obst]
    zs = [w[3] for w in t.walls] + [o[4] for o in t.obst]
    res = 0.5
    x0, x1, z0, z1 = min(xs) - 30, max(xs) + 30, min(zs) - 30, max(zs) + 30
    nx, nz = int((x1 - x0) / res) + 1, int((z1 - z0) / res) + 1
    gx = x0 + np.arange(nx) * res
    gz = z0 + np.arange(nz) * res
    GX, GZ = np.meshgrid(gx, gz, indexing="ij")
    dmin = np.full(GX.shape, 1e9)
    for (cx, cz, fx, fz, hl, ht) in rects:
        dx, dz = GX - cx, GZ - cz
        a = dx * fx + dz * fz
        b = dx * (-fz) + dz * fx
        d = np.hypot(np.maximum(np.abs(a) - hl, 0), np.maximum(np.abs(b) - ht, 0))
        dmin = np.minimum(dmin, d)
    for (rx, rz) in rocks:
        dmin = np.minimum(dmin, np.hypot(GX - rx, GZ - rz) - ROCK_R)
    free = dmin >= RAFT_R

    def cell(x, z):
        return int(round((x - x0) / res)), int(round((z - z0) / res))

    # ---- flood fill from spawn
    sx, sz = cell(0.0, 0.0)
    if not free[sx, sz]:
        problems.append("spawn blocked (clearance %.2f)" % dmin[sx, sz])
    seen = np.zeros(free.shape, bool)
    stack = [(sx, sz)]
    seen[sx, sz] = True
    while stack:
        i, j = stack.pop()
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            a, b = i + di, j + dj
            if 0 <= a < nx and 0 <= b < nz and free[a, b] and not seen[a, b]:
                seen[a, b] = True
                stack.append((a, b))
    fx_, fz_, fyaw_ = t.finish
    fi, fj = cell(fx_ - fw(fyaw_)[0] * 4.5, fz_ - fw(fyaw_)[1] * 4.5)   # just before the virtual cap
    if not seen[fi, fj]:
        problems.append("finish NOT reachable by a raft-sized disc (static layout)")
    # checkpoints reachable
    for (idx, x, z, yaw_) in t.cps:
        r_ = rt(yaw_)
        ok = False
        for lat in np.arange(-14, 14.01, 0.5):
            i, j = cell(x + r_[0] * lat, z + r_[1] * lat)
            if 0 <= i < nx and 0 <= j < nz and seen[i, j]:
                ok = True
                break
        if not ok:
            problems.append("checkpoint %d: no reachable lane across its line" % idx)
    # leaks: reachable cells far from the track centre line
    cl = np.array([(s["mid"][0], s["mid"][1]) for s in t.steps])
    far = np.full(GX.shape, 1e9)
    for (cx, cz) in cl:
        far = np.minimum(far, np.hypot(GX - cx, GZ - cz))
    maxhw = max(s["hw"] for s in t.steps)
    leak = seen & (far > maxhw + 14)
    if leak.any():
        problems.append("track LEAKS: raft can escape through a gap (%d cells)" % int(leak.sum()))
    # narrowest reachable corridor
    notes.append("min clearance along path %.1f m" % float(dmin[seen & (far < 3)].min()))

    # ---- coins
    for (x, z) in t.coins:
        c = clearance(x, z, rects, rocks)
        if c < 1.2:
            problems.append("coin at (%.1f,%.1f) too close to an obstacle (%.2f)" % (x, z, c))

    # ---- scenery clearance (sample along every wall)
    for w in t.walls:
        kind, name, x, z, yaw, _ = w
        fxx, fzz = -math.sin(yaw), -math.cos(yaw)
        for a in (-5, 0, 5):
            px, pz = x + fxx * a, z + fzz * a
            for (sx_, sz_, sr) in SCENERY:
                if math.hypot(px - sx_, pz - sz_) < sr + 1.0:
                    problems.append("%s overlaps scenery at (%d,%d)" % (name, sx_, sz_))
                    break
    for o in t.obst:
        for (sx_, sz_, sr) in SCENERY:
            if math.hypot(o[2] - sx_, o[4] - sz_) < sr:
                problems.append("%s inside scenery at (%d,%d)" % (o[1], sx_, sz_))

    # ---- moving hazards: is there always a passable window?
    rows = {}
    for m in t.movers:
        rows.setdefault((m["k"], round(m["x"], 1), round(m["z"], 1)) if m["mode"] != 2 else m.get("row"), []).append(m)
    for key, ms in rows.items():
        k = ms[0]["k"]
        hw = t.steps[k]["hw"]
        if ms[0]["mode"] == 1:   # spinners: worst case lane each side
            for m in ms:
                lane = hw - SAFE_HALF_T - BARRIER_SPIN_HALF - abs(m["lat"])
                lane2 = hw - SAFE_HALF_T - BARRIER_SPIN_HALF + abs(m["lat"])
                worst = max(lane, lane2)
                if worst < NEED_LANE - 0.01:
                    problems.append("spinner step %d: side lane only %.1f m (< %.1f)" % (k, worst, NEED_LANE))
                else:
                    notes.append("spinner step %d side lane %.1f m" % (k, worst))
            continue
        period = ms[0]["period"]
        T = np.linspace(0, period, 400, endpoint=False)
        open_ = []
        for tt in T:
            bars = []
            for m in ms:
                if m["mode"] == 0:
                    c = m["lat"] + m["distance"] * math.sin(2 * math.pi * (tt / m["period"] + m["phase"]))
                    bars.append((c - BARRIER_HALF, c + BARRIER_HALF))
                else:
                    u = (tt / m["period"] + m["phase"]) % 1.0
                    ext, ramp = m["ext"], m["ramp"]
                    if u < ext: r = 0.0
                    elif u < ext + ramp:
                        q = (u - ext) / ramp; r = q * q * (3 - 2 * q)
                    elif u < 1 - ramp: r = 1.0
                    else:
                        q = (u - (1 - ramp)) / ramp; r = 1 - q * q * (3 - 2 * q)
                    if r < 0.5:
                        bars.append((m["lat"] - BARRIER_HALF, m["lat"] + BARRIER_HALF))
            lo = -hw + (NEEDLE_HALF_T if t.steps[k]["L"] == "needle" else SAFE_HALF_T)
            hi = hw - (NEEDLE_HALF_T if t.steps[k]["R"] == "needle" else SAFE_HALF_T)
            pts = sorted([(lo, lo)] + [(max(a, lo), min(b, hi)) for a, b in bars if b > lo and a < hi] + [(hi, hi)])
            best, cur = 0.0, lo
            for a, b in pts:
                best = max(best, a - cur)
                cur = max(cur, b)
            open_.append(best >= NEED_LANE)
        open_ = np.array(open_)
        frac = open_.mean()
        # longest contiguous open window (circular)
        dbl = np.concatenate([open_, open_])
        run = best_run = 0
        for v in dbl:
            run = run + 1 if v else 0
            best_run = max(best_run, run)
        best_run = min(best_run, len(open_))
        secs = best_run / len(T) * period
        notes.append("hazard row step %d: open %.0f%% of time, longest window %.1f s" % (k, frac * 100, secs))
        if frac < 0.30 or secs < 1.6:
            problems.append("hazard row step %d too tight: open %.0f%%, window %.1f s" % (k, frac * 100, secs))

    return problems, notes


# ----------------------------------------------------------------------------- scene writer
HEAD = """[gd_scene load_steps=10 format=3]

[ext_resource type="PackedScene" path="res://scenes/tracks/components/TrackWallSafe.tscn" id="1_safe_wall"]
[ext_resource type="PackedScene" path="res://scenes/tracks/components/NeedleWall.tscn" id="2_needle_wall"]
[ext_resource type="PackedScene" path="res://scenes/tracks/components/TrackCheckpoint.tscn" id="3_checkpoint"]
[ext_resource type="PackedScene" path="res://scenes/tracks/components/FinishLineGate.tscn" id="4_finish"]
[ext_resource type="PackedScene" path="res://scenes/obstacles/RockObstacle.tscn" id="5_rock"]
[ext_resource type="PackedScene" path="res://scenes/obstacles/FloatingBarrelObstacle.tscn" id="6_barrel"]
[ext_resource type="PackedScene" path="res://scenes/obstacles/WhirlpoolHazard.tscn" id="7_whirlpool"]
[ext_resource type="PackedScene" path="res://scenes/obstacles/CollectibleCoin.tscn" id="8_coin"]
[ext_resource type="Script" path="res://scripts/gameplay/hazard_mover.gd" id="9_mover"]

"""


def write_scene(t, path):
    L = [HEAD, '[node name="%s" type="Node3D"]\n' % t.tid]
    for grp in ("Walls", "Checkpoints", "Obstacles", "Hazards", "Coins"):
        L.append('\n[node name="%s" type="Node3D" parent="."]\n' % grp)
    for kind, name, x, z, yaw, _ in t.walls:
        res = "2_needle_wall" if kind == "needle" else "1_safe_wall"
        L.append('\n[node name="%s" parent="Walls" instance=ExtResource("%s")]\ntransform = %s\n' % (name, res, xform(yaw, x, 0, z)))
    for idx, x, z, yaw in t.cps:
        L.append('\n[node name="Checkpoint%d" parent="Checkpoints" instance=ExtResource("3_checkpoint")]\n'
                 'transform = %s\ncheckpoint_index = %d\noverride_respawn_yaw = true\nrespawn_yaw = %s\n'
                 % (idx, xform(yaw, x, 0, z), idx, fmt(yaw)))
    fx, fz, fy = t.finish
    L.append('\n[node name="FinishLineGate" parent="." instance=ExtResource("4_finish")]\ntransform = %s\n' % xform(fy, fx, 0, fz))
    res_map = {"rock": "5_rock", "barrel": "6_barrel", "whirl": "7_whirlpool"}
    cnt = {}
    for base, kind, x, y, z, yaw in t.obst:
        cnt[base] = cnt.get(base, 0) + 1
        L.append('\n[node name="%s%d" parent="Obstacles" instance=ExtResource("%s")]\ntransform = %s\n'
                 % (base, cnt[base], res_map[kind], xform(yaw, x, y, z)))
    for m in t.movers:
        L.append('\n[node name="%s" type="Node3D" parent="Hazards"]\ntransform = %s\nscript = ExtResource("9_mover")\n'
                 % (m["name"], xform(m["yaw"], m["x"], 0, m["z"])))
        mode = m["mode"]
        if mode != 0:
            L.append("mode = %d\n" % mode)
        if mode in (0, 2):
            L.append("axis = Vector3(%s, %s, %s)\n" % tuple(fmt(v) for v in m["axis"]))
            L.append("distance = %s\n" % fmt(m["distance"]))
        L.append("period = %s\n" % fmt(m["period"]))
        if m["phase"]:
            L.append("phase = %s\n" % fmt(m["phase"]))
        if mode == 1:
            L.append("spin_degrees_per_second = %s\n" % fmt(m["dps"]))
        if mode == 2:
            L.append("extended_ratio = %s\nramp_ratio = %s\n" % (fmt(m["ext"]), fmt(m["ramp"])))
        L.append('\n[node name="Needle" parent="Hazards/%s" instance=ExtResource("2_needle_wall")]\ntransform = %s\n'
                 % (m["name"], xform(m["child_yaw"], 0, 0, 0)))
    for i, (x, z) in enumerate(t.coins):
        L.append('\n[node name="Coin%d" parent="Coins" instance=ExtResource("8_coin")]\ntransform = %s\n' % (i + 1, xform(0, x, 0, z)))
    with open(path, "w") as f:
        f.write("".join(L))


# ----------------------------------------------------------------------------- the tracks
def track03():
    t = Track("Track03_LazyZigzag", 3, "Lazy Zigzag", "Gentle S-bends. Learn to fart in sync.", 1)
    t.seg(2, 9.5)                                   # 0-1
    t.seg(3, 9.5, turn=6); t.seg(3, 9.5, turn=-6)   # 2-4, 5-7
    t.seg(3, 9.5, turn=-6); t.seg(3, 9.5, turn=6)   # 8-10, 11-13
    t.seg(3, 9.5)                                   # 14-16
    t.cp(1); t.cp(8); t.cp(14)
    for k, lat in ((3, -4.5), (6, 4.5), (9, -4.5), (12, 4.5)):
        t.rock(k, lat)
    for k, lats in ((4, (3.0,)), (7, (-3.0,)), (10, (3.0, 5.5)), (13, (-3.5,))):
        for l in lats:
            t.barrel(k, l)
    t.alt_pistons(16, period=6.0)                   # tiny teaser of the moving hazards to come
    for k, l, a in ((2, 0, 0), (4, -2, 0), (6, 0, 4), (8, 3, 0), (10, -2, 0), (12, 0, 4), (14, 2, 0)):
        t.coin(k, l, a)
    t.end(); return t


def track04():
    t = Track("Track04_BarrelAlley", 4, "Barrel Alley", "A floating junkyard. Plough through it.", 2)
    t.seg(2, 8.5)                                   # 0-1
    t.seg(3, 8.5, turn=5); t.seg(3, 8.5, turn=-5)   # 2-4, 5-7
    t.seg(3, 8.5, turn=-5); t.seg(3, 8.5, turn=5)   # 8-10, 11-13
    t.seg(4, 8.5)                                   # 14-17
    t.cp(1); t.cp(10); t.cp(15)
    for l in (-5.5, -2.0, 1.5, 5.0): t.barrel(3, l)
    for l in (-6.0, -3.0, 0.0, 3.0, 6.0): t.barrel(6, l, 2)
    t.whirl(9, 0.0)
    for l in (-4.5, -1.5, 2.0, 5.0): t.barrel(12, l)
    t.rock(14, -5.5); t.rock(14, 5.5)
    t.barrel(17, 0.0); t.barrel(17, 3.0)
    for k, l, a in ((2, 0, 0), (4, 3, 0), (7, -5, 4), (9, 5.5, 0), (11, 0, -3), (13, -2, 0), (16, 5, 0)):
        t.coin(k, l, a)
    t.end(); return t


def track05():
    t = Track("Track05_PistonPassage", 5, "Piston Passage", "Spikes rise from the water. Switch sides!", 3)
    t.seg(2, 9.0)                                   # 0-1
    t.seg(3, 9.0, turn=4); t.seg(3, 9.0, turn=-4)   # 2-4, 5-7
    t.seg(3, 9.0, turn=-4); t.seg(3, 9.0, turn=4)   # 8-10, 11-13
    t.seg(3, 9.0); t.seg(3, 9.0); t.seg(2, 9.0)     # 14-16, 17-19, 20-21
    t.cp(1); t.alt_pistons(4, period=5.5)
    t.cp(6); t.alt_pistons(9, period=5.0, phase=0.25)
    t.rock(11, -5.5); t.rock(12, 5.5)
    t.cp(13); t.alt_pistons(15, period=4.5, phase=0.5)
    t.cp(17); t.alt_pistons(19, period=4.0)
    t.barrel(21, 0)
    for k, l, a in ((3, 0, 0), (4, 6, 0), (7, -4, 0), (9, 0, 4), (11, 4, 0), (15, -6, 0), (19, 6, 0), (21, -3, 0)):
        t.coin(k, l, a)
    t.end(); return t


def track06():
    t = Track("Track06_ForkInTheRiver", 6, "Fork in the River", "Pick a lane. Both have teeth.", 3)
    t.seg(3, 10.0)                                  # 0-2
    t.seg(4, 10.0)                                  # 3-6  (the fork)
    for k in range(3, 7):
        t.divider(k, 0.0, "needle")
    t.seg(2, 10.0)                                  # 7-8
    t.seg(3, 10.0, turn=-6); t.seg(3, 10.0, turn=6) # 9-11, 12-14
    t.seg(2, 10.0); t.seg(2, 10.0); t.seg(2, 10.0)  # 15-16, 17-18, 19-20
    t.cp(2); t.cp(8); t.cp(12); t.cp(18)
    t.barrel(3, -5.5); t.whirl(5, -5.5)            # left lane: wet and chaotic
    t.piston(5, 5.0, period=4.5)                   # right lane: a timed spike gate
    t.gate(10, period=5.0)
    t.rock(14, -5.5)
    t.alt_pistons(16, period=5.0)
    t.barrel(20, 0.0)
    for k, l, a in ((1, 0, 0), (3, -6, 0), (4, 6, 0), (6, -6, 0), (8, 3, 0), (12, 0, 4), (14, 4, 0), (17, -4, 0), (19, 3, 0)):
        t.coin(k, l, a)
    t.end(); return t


def track07():
    t = Track("Track07_WhirlpoolWaltz", 7, "Whirlpool Waltz", "The sea wants to dance. Spikes are the floor.", 4)
    t.seg(2, 11.0)                                           # 0-1
    t.seg(4, 11.0, turn=3, L="needle", R="safe")             # 2-5
    t.seg(2, 11.0)                                           # 6-7
    t.seg(4, 11.0, turn=-3, L="safe", R="needle")            # 8-11
    t.seg(2, 11.0)                                           # 12-13
    t.seg(5, 11.0, L="needle", R="needle")                   # 14-18
    t.seg(3, 11.0); t.seg(2, 11.0)                           # 19-21, 22-23
    t.cp(1); t.cp(7); t.cp(13); t.cp(20)
    t.whirl(3, -4.0); t.whirl(5, 3.0)
    t.whirl(9, 4.0); t.whirl(11, -3.0); t.rock(10, 0.0)
    t.whirl(15, 0.0); t.whirl(17, 0.0); t.barrel(16, -3.0); t.barrel(16, 3.0)
    t.gate(21, period=5.5)
    for k, l, a in ((2, 0, 0), (4, -1, 0), (8, 0, 0), (11, 1, 4), (15, 6, 0), (17, -6, 0), (19, 0, 0), (23, 0, 0)):
        t.coin(k, l, a)
    t.end(); return t


def track08():
    t = Track("Track08_SweeperSquare", 8, "Sweeper Square", "Giant spinning needle bars. Hug the wall.", 4)
    t.seg(2, 11.5)                                   # 0-1
    t.seg(3, 11.5)                                   # 2-4
    t.seg(2, 11.5, 8.5)                              # 5-6  neck
    t.seg(1, 8.5)                                    # 7
    t.seg(3, 8.5, 11.5)                              # 8-10
    t.seg(3, 11.5)                                   # 11-13
    t.seg(2, 11.5, 8.5)                              # 14-15
    t.seg(1, 8.5)                                    # 16
    t.seg(3, 8.5, 11.5)                              # 17-19
    t.seg(4, 11.5, turn=-4)                          # 20-23
    t.seg(2, 11.5)                                   # 24-25
    t.cp(1); t.cp(5); t.cp(14); t.cp(22)
    t.spinner(3, 0.0, dps=38)
    t.gate(7, period=5.0)
    t.spinner(12, 0.0, dps=-45)
    t.alt_pistons(16, period=4.5)
    t.spinner(21, 0.0, dps=42, phase=0.25); t.spinner(23, 0.0, dps=-42)
    for k, l, a in ((1, 0, 0), (3, 8.3, 0), (9, 0, 0), (12, -8.3, 0), (18, 0, 0), (21, -8.3, 0), (23, 8.3, 0), (25, 0, 0)):
        t.coin(k, l, a)
    t.end(); return t


def track09():
    t = Track("Track09_NeedleSqueeze", 9, "Needle Squeeze", "A narrow, bendy canyon with timed gates.", 4)
    t.seg(2, 7.5)                                    # 0-1
    t.seg(3, 7.5, 6.2, turn=-9)                      # 2-4
    t.seg(3, 6.2, turn=9)                            # 5-7
    t.seg(3, 6.2, turn=9)                            # 8-10
    t.seg(3, 6.2, turn=-9)                           # 11-13
    t.seg(2, 6.2, L="needle", R="safe")              # 14-15
    t.seg(3, 6.2, turn=-9, L="safe", R="needle")     # 16-18
    t.seg(3, 6.2, turn=9, L="needle", R="safe")      # 19-21
    t.seg(3, 6.2, 7.5)                               # 22-24
    t.seg(2, 7.5)                                    # 25-26
    t.cp(3); t.cp(9); t.cp(15); t.cp(17); t.cp(23)
    t.gate(7, period=5.0)
    t.gate(12, period=4.6, phase=0.3)
    t.gate(20, period=4.2, phase=0.6)
    for k, l, a in ((1, 0, 0), (4, 1, 0), (6, -1, 0), (9, 0, 0), (11, 1, 0), (14, 0, 0), (17, 0, 0), (22, 0, 0), (26, 0, 0)):
        t.coin(k, l, a)
    t.end(); return t


def track10():
    t = Track("Track10_HairpinHorror", 10, "Hairpin Horror", "A full U-turn. Everybody lean the same way!", 5)
    for _ in range(5):
        t.seg(3, 8.0)                                # 0-14
    t.seg(10, 8.0, turn=-18)                         # 15-24  the U-turn
    t.seg(2, 8.0); t.seg(3, 8.0); t.seg(2, 8.0)      # 25-26, 27-29, 30-31
    t.cp(2); t.cp(5); t.cp(11); t.cp(14); t.cp(16); t.cp(24); t.cp(29)
    t.alt_pistons(7, period=5.0)
    t.rock(18, -3.0); t.whirl(21, 0.0)
    t.gate(23, period=5.0)
    t.alt_pistons(27, period=4.5)
    t.gate(30, period=4.8, phase=0.4)
    for k, l, a in ((2, 0, 0), (5, 2, 0), (9, -2, 0), (13, 0, 0), (17, 0, 0), (20, 0, 0), (22, 0, 0), (26, 0, 0), (29, 0, 0), (31, 0, 0)):
        t.coin(k, l, a)
    t.end(); return t


def track11():
    t = Track("Track11_CrossfireCanyon", 11, "Crossfire Canyon", "Bars from every side. Keep the rhythm.", 5)
    t.seg(2, 9.0)                                    # 0-1
    t.seg(2, 9.0)                                    # 2-3
    t.seg(3, 9.0, turn=5)                            # 4-6
    t.seg(3, 9.0, turn=-5)                           # 7-9
    t.seg(2, 9.0); t.seg(2, 9.0)                     # 10-11, 12-13
    t.seg(3, 9.0, turn=-5)                           # 14-16
    t.seg(2, 9.0)                                    # 17-18
    t.seg(3, 9.0, turn=5)                            # 19-21
    t.seg(3, 9.0)                                    # 22-24
    t.cp(1); t.cp(5); t.cp(10); t.cp(17); t.cp(22)
    t.slider(3, 0.0, 5.0, 5.2)
    t.slider(6, 0.0, 5.0, 5.2, 0.5)
    t.alt_pistons(8, period=4.0)
    t.slider(11, 0.0, 5.0, 4.8, 0.25)
    t.gate(13, period=4.2)
    t.slider(15, 0.0, 5.0, 4.8)
    t.alt_pistons(18, period=3.8)
    t.slider(20, 0.0, 5.0, 4.6, 0.5)
    t.rock(23, -5.5); t.rock(24, 5.5)
    for k, l, a in ((1, 0, 0), (4, 0, 0), (7, 0, 4), (12, 0, 0), (16, 0, 4), (19, 0, -4), (22, 0, 0), (24, 0, 0)):
        t.coin(k, l, a)
    t.end(); return t


def track12():
    t = Track("Track12_GasGiant", 12, "Gas Giant", "Everything at once. The final exam.", 5)
    t.seg(2, 10.0)                                   # 0-1
    t.seg(3, 10.0, turn=6); t.seg(3, 10.0, turn=-6)  # 2-4, 5-7
    t.seg(3, 10.0, 7.2)                              # 8-10
    t.seg(3, 7.2, turn=-10); t.seg(3, 7.2, turn=10)  # 11-13, 14-16
    t.seg(3, 7.2, 11.5)                              # 17-19
    t.seg(3, 11.5)                                   # 20-22
    t.seg(4, 11.5, L="needle", R="needle")           # 23-26
    t.seg(2, 11.5)                                   # 27-28
    t.seg(3, 11.5, 9.0, turn=-8)                     # 29-31
    t.seg(3, 9.0, turn=8)                            # 32-34
    t.seg(2, 9.0, 7.0)                               # 35-36
    t.seg(3, 7.0); t.seg(2, 7.0, 9.0)                # 37-39, 40-41
    t.cp(1); t.cp(6); t.cp(8); t.cp(15); t.cp(20); t.cp(28); t.cp(34); t.cp(37)
    t.rock(3, -5.5); t.barrel(4, 3.0)
    t.alt_pistons(7, period=5.0)
    t.gate(10, period=5.0)
    t.spinner(21, 0.0, dps=40)
    t.whirl(24, -2.0); t.whirl(26, 2.0)
    t.slider(30, 0.0, 5.0, 4.8)
    t.alt_pistons(33, period=4.0)
    t.gate(36, period=4.2, phase=0.5)
    for k, l, a in ((1, 0, 0), (4, -3, 0), (7, 3, 0), (11, 0, 0), (21, 8.5, 0), (25, 0, 0), (28, 0, 0), (32, 0, 0), (38, 0, 0), (41, 0, 0)):
        t.coin(k, l, a)
    t.end(); return t


BUILDERS = [track03, track04, track05, track06, track07, track08, track09, track10, track11, track12]


def render(tracks, path):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from matplotlib.patches import Polygon, Circle
    n = len(tracks)
    cols = 5
    rows = math.ceil(n / cols)
    fig, axes = plt.subplots(rows, cols, figsize=(cols * 4.2, rows * 7.2))
    axes = np.array(axes).reshape(-1)
    for ax, t in zip(axes, tracks):
        for w in t.walls:
            cx, cz, fx, fz, hl, ht = wall_rect(w)
            nx_, nz_ = -fz, fx
            pts = [(cx + fx * a + nx_ * b, cz + fz * a + nz_ * b) for a, b in ((-hl, -ht), (hl, -ht), (hl, ht), (-hl, ht))]
            ax.add_patch(Polygon(pts, closed=True, fc="#d94b4b" if w[0] == "needle" else "#7a8a99", ec="none"))
        for o in t.obst:
            col = {"rock": "#555", "barrel": "#c98a3a", "whirl": "#3aa0d9"}[o[1]]
            ax.add_patch(Circle((o[2], o[4]), {"rock": ROCK_R, "barrel": 0.9, "whirl": 3.5}[o[1]], fc=col, alpha=0.7, ec="none"))
        for m in t.movers:
            col = {0: "#ff9f1c", 1: "#e71d36", 2: "#9b5de5"}[m["mode"]]
            fx_, fz_ = -math.sin(m["yaw"] + m["child_yaw"]), -math.cos(m["yaw"] + m["child_yaw"])
            ax.plot([m["x"] - fx_ * 5, m["x"] + fx_ * 5], [m["z"] - fz_ * 5, m["z"] + fz_ * 5], color=col, lw=3, alpha=0.9)
            if m["mode"] == 1:
                ax.add_patch(Circle((m["x"], m["z"]), 5, fill=False, ec=col, ls="--"))
        for (x, z) in t.coins:
            ax.plot(x, z, "o", color="#ffd60a", ms=3)
        for (i, x, z, _) in t.cps:
            ax.plot(x, z, "s", color="#06d6a0", ms=6)
        ax.plot(0, 0, "k^", ms=9)
        fx_, fz_, _ = t.finish
        ax.plot(fx_, fz_, "*", color="#06d6a0", ms=16, mec="k")
        for (sx, sz, sr) in SCENERY:
            ax.add_patch(Circle((sx, sz), sr, fc="#e8d9a0", alpha=0.4, ec="none"))
        ax.set_aspect("equal")
        ax.set_title("%02d %s  (difficulty %d)" % (t.number, t.name, t.difficulty), fontsize=9)
        ax.grid(alpha=0.2)
    for ax in axes[n:]:
        ax.axis("off")
    fig.suptitle("Top view (start = black triangle, finish = star).  Red = needle wall, orange = slider, purple = piston/gate, dashed = spinner", fontsize=10)
    fig.tight_layout()
    fig.savefig(path, dpi=70)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    tracks, bad = [], 0
    for b in BUILDERS:
        t = b()
        t.build_walls()
        probs, notes = validate(t)
        xs = [s["mid"][0] for s in t.steps]
        print("== %s  steps=%d  length~%dm  x[%d..%d]  z[%d..%d]  cps=%d coins=%d movers=%d" % (
            t.tid, len(t.steps), len(t.steps) * STEP, min(xs), max(xs),
            min(s["mid"][1] for s in t.steps), max(s["mid"][1] for s in t.steps), len(t.cps), len(t.coins), len(t.movers)))
        for n in notes: print("   note:", n)
        for p in probs:
            print("   PROBLEM:", p)
            bad += 1
        write_scene(t, os.path.join(OUT_DIR, t.tid + ".tscn"))
        tracks.append(t)
    render(tracks, os.path.join(OUT_DIR, "tracks_overview.png"))
    meta = [dict(id=t.tid.lower(), name=t.name, subtitle=t.subtitle, difficulty=t.difficulty, file=t.tid + ".tscn") for t in tracks]
    json.dump(meta, open(os.path.join(OUT_DIR, "meta.json"), "w"), indent=1)
    print("\nTOTAL PROBLEMS:", bad)
    return bad


if __name__ == "__main__":
    sys.exit(1 if main() else 0)
