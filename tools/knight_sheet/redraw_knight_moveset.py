#!/usr/bin/env python3
"""Redraw all 26 Red-Cape Knight moveset sheets (133 frames, 104x64) in godot/art/knight/.

Pure Python standard library only (zero external dependencies: no numpy, no PIL).
Style: Blasphemous-inspired gothic dark-steel knight with tattered crimson cape,
closed rounded iron helm, bronze-hilted longsword, heavy silhouette readable at
480x270 Nearest. Strictly binary alpha (0 or 255), zero text/VFX clutter, grounded
animations aligned to y=59, safe border margin (no pixel on x=0/103 or y=0/63).
"""
import json
import math
import os
import struct
import sys
import zlib

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "..", "godot", "art", "knight")
FW, FH = 104, 64
PIVOT_X, GROUND_Y = 52, 59

# --- Palette (matched to godot/art/knight_red_cape.png identity) ---
OUTLINE      = (17, 13, 24, 255)      # #110D18 crisp gothic silhouette
VISOR_DARK   = (11, 8, 16, 255)       # #0B0810 helmet visor slit

# Front armor steel-violet ramp (dark -> bright specular)
ARMOR_FRONT = [
    (28, 24, 41, 255),   # #1C1829 deep shadow
    (42, 37, 58, 255),   # #2A253A dark steel-violet
    (61, 59, 82, 255),   # #3D3B52 mid steel
    (79, 85, 104, 255),  # #4F5568 upper steel
    (142, 152, 171, 255),# #8E98AB rim highlight
    (197, 206, 222, 255),# #C5CEDE specular glint
]

# Back limbs armor ramp (1 step darker for crisp leg/arm separation)
ARMOR_BACK = [
    (20, 16, 30, 255),
    (30, 26, 44, 255),
    (44, 40, 60, 255),
    (58, 60, 78, 255),
    (96, 104, 122, 255),
    (138, 146, 166, 255),
]

# Tattered crimson cape ramp (5 tones)
CAPE_DEEP   = (54, 10, 21, 255)       # #360A15
CAPE_DARK   = (94, 18, 34, 255)       # #5E1222
CAPE_MID    = (138, 31, 51, 255)      # #8A1F33
CAPE_BRIGHT = (184, 45, 68, 255)      # #B82D44
CAPE_RIM    = (216, 64, 88, 255)      # #D84058

# Bronze/antique gold hilt & clasp
GOLD_DARK   = (112, 72, 22, 255)
GOLD_MID    = (168, 116, 36, 255)
GOLD_BRIGHT = (200, 146, 50, 255)     # #C89232
GOLD_SPEC   = (236, 192, 98, 255)

# Longsword steel
BLADE_DARK   = (79, 85, 104, 255)
BLADE_MID    = (142, 152, 171, 255)
BLADE_BRIGHT = (197, 206, 222, 255)
BLADE_EDGE   = (238, 244, 255, 255)

# Air-dash crisp opaque shadow-violet trail (alpha 255 ONLY)
SHADOW_DEEP   = (34, 16, 54, 255)
SHADOW_MID    = (74, 34, 110, 255)
SHADOW_BRIGHT = (122, 58, 176, 255)


def clamp(v, lo, hi):
    return lo if v < lo else (hi if v > hi else v)


def deg2rad(a):
    return a * math.pi / 180.0


def linspace(a, b, n):
    if n <= 1:
        return [float(a)]
    step = (b - a) / (n - 1)
    return [a + step * i for i in range(n)]


def write_png_rgba(path, w, h, rgba_buf):
    """Write 8-bit RGBA PNG using only struct + zlib."""
    def make_chunk(tag, data):
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    stride = w * 4
    raw = bytearray((stride + 1) * h)
    for y in range(h):
        dst = y * (stride + 1)
        src = y * stride
        raw[dst] = 0  # Filter type 0: None
        raw[dst + 1:dst + 1 + stride] = rgba_buf[src:src + stride]

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw), 6)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")
        f.write(make_chunk(b"IHDR", ihdr))
        f.write(make_chunk(b"IDAT", idat))
        f.write(make_chunk(b"IEND", b""))


def solve_ik_2bone(root, target, l1, l2, bend_sign=1.0):
    """2-bone analytical IK for knees and elbows."""
    dx = target[0] - root[0]
    dy = target[1] - root[1]
    dist = math.hypot(dx, dy)
    if dist < 1e-4:
        return (root[0] + l1 * 0.5, root[1] + l1 * 0.5)
    max_d = max(0.5, l1 + l2 - 0.15)
    min_d = abs(l1 - l2) + 0.15
    d = clamp(dist, min_d, max_d)
    cos_a = clamp((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
    base_ang = math.atan2(dy, dx)
    ang = base_ang - bend_sign * math.acos(cos_a)
    return (root[0] + math.cos(ang) * l1, root[1] + math.sin(ang) * l1)


class PixelCanvas:
    """Discrete RGBA pixel-art canvas (pure Python bytearray) with directional metallic shading."""

    def __init__(self, w=FW, h=FH):
        self.w = w
        self.h = h
        self.buf = bytearray(w * h * 4)

    def _set(self, ix, iy, col):
        o = (iy * self.w + ix) * 4
        b = self.buf
        b[o] = col[0]
        b[o + 1] = col[1]
        b[o + 2] = col[2]
        b[o + 3] = col[3]

    def px(self, x, y, col, margin=2):
        ix = int(round(x))
        iy = int(round(y))
        if margin <= ix < self.w - margin and margin <= iy < self.h - margin:
            self._set(ix, iy, col)

    def shaded_capsule(self, p0, p1, r0, r1, ramp, light=(0.55, -0.83)):
        x0, y0 = p0
        x1, y1 = p1
        rmax = max(r0, r1) + 1.2
        xmin = max(2, int(math.floor(min(x0, x1) - rmax)))
        xmax = min(self.w - 3, int(math.ceil(max(x0, x1) + rmax)))
        ymin = max(2, int(math.floor(min(y0, y1) - rmax)))
        ymax = min(self.h - 3, int(math.ceil(max(y0, y1) + rmax)))
        vx, vy = x1 - x0, y1 - y0
        v2 = vx * vx + vy * vy
        lx, ly = light
        n_ramp = len(ramp)
        for iy in range(ymin, ymax + 1):
            for ix in range(xmin, xmax + 1):
                if v2 < 1e-5:
                    t = 0.0
                    cx, cy = x0, y0
                else:
                    t = clamp(((ix - x0) * vx + (iy - y0) * vy) / v2, 0.0, 1.0)
                    cx = x0 + vx * t
                    cy = y0 + vy * t
                r = r0 + (r1 - r0) * t
                dx, dy = ix - cx, iy - cy
                d2 = dx * dx + dy * dy
                if d2 <= r * r:
                    rn = max(r, 0.5)
                    nx, ny = dx / rn, dy / rn
                    nz = math.sqrt(max(0.0, 1.0 - min(1.0, d2 / (rn * rn))))
                    lit = (nx * lx + ny * ly) * 0.72 + nz * 0.42
                    idx = int(clamp((lit + 0.55) / 1.48 * n_ramp, 0, n_ramp - 1))
                    self._set(ix, iy, ramp[idx])

    def shaded_ellipse(self, cx, cy, rx, ry, angle_deg, ramp, light=(0.55, -0.83)):
        rmax = max(rx, ry) + 1.5
        xmin = max(2, int(math.floor(cx - rmax)))
        xmax = min(self.w - 3, int(math.ceil(cx + rmax)))
        ymin = max(2, int(math.floor(cy - rmax)))
        ymax = min(self.h - 3, int(math.ceil(cy + rmax)))
        ca = math.cos(deg2rad(-angle_deg))
        sa = math.sin(deg2rad(-angle_deg))
        lx, ly = light
        n_ramp = len(ramp)
        rx2 = max(rx * rx, 0.25)
        ry2 = max(ry * ry, 0.25)
        for iy in range(ymin, ymax + 1):
            for ix in range(xmin, xmax + 1):
                dx, dy = ix - cx, iy - cy
                ux = dx * ca - dy * sa
                uy = dx * sa + dy * ca
                q = (ux * ux) / rx2 + (uy * uy) / ry2
                if q <= 1.0:
                    nx = dx / max(rx, 0.5)
                    ny = dy / max(ry, 0.5)
                    nlen = math.hypot(nx, ny)
                    if nlen > 1.0:
                        nx /= nlen
                        ny /= nlen
                    nz = math.sqrt(max(0.0, 1.0 - min(1.0, q)))
                    lit = (nx * lx + ny * ly) * 0.75 + nz * 0.42
                    idx = int(clamp((lit + 0.55) / 1.48 * n_ramp, 0, n_ramp - 1))
                    self._set(ix, iy, ramp[idx])

    def draw_cape(self, sh, top_mid, top_end, bot_end, bot_mid, wave_phase=0.0, tattered=True):
        """Render flowing tattered crimson cape using Bezier top & bottom curves."""
        steps = 28
        top_pts = []
        bot_pts = []
        for i in range(steps + 1):
            u = i / steps
            inv = 1.0 - u
            wave = math.sin(u * 4.5 - wave_phase) * (1.6 * u)
            tx = inv * inv * sh[0] + 2 * inv * u * top_mid[0] + u * u * top_end[0]
            ty = inv * inv * sh[1] + 2 * inv * u * top_mid[1] + u * u * top_end[1] + wave * 0.7
            bx = inv * inv * (sh[0] - 1.5) + 2 * inv * u * bot_mid[0] + u * u * bot_end[0]
            by = inv * inv * (sh[1] + 2.5) + 2 * inv * u * bot_mid[1] + u * u * bot_end[1] + wave
            top_pts.append((tx, ty))
            bot_pts.append((bx, by))

        for i in range(steps):
            t0, t1 = top_pts[i], top_pts[i + 1]
            b0, b1 = bot_pts[i], bot_pts[i + 1]
            u = i / steps
            if tattered and u > 0.78:
                notch = math.sin(u * 38.0 + wave_phase * 0.5)
                if u > 0.90 and notch > 0.15:
                    continue
            seg_len = max(
                abs(t1[0] - t0[0]), abs(t1[1] - t0[1]),
                abs(b1[0] - b0[0]), abs(b1[1] - b0[1]), 1.0
            )
            n_sub = max(2, int(math.ceil(seg_len * 2.2)))
            for s in range(n_sub + 1):
                fs = s / n_sub
                px_t = t0[0] + (t1[0] - t0[0]) * fs
                py_t = t0[1] + (t1[1] - t0[1]) * fs
                px_b = b0[0] + (b1[0] - b0[0]) * fs
                py_b = b0[1] + (b1[1] - b0[1]) * fs
                span = math.hypot(px_b - px_t, py_b - py_t)
                n_v = max(2, int(math.ceil(span * 1.8)))
                for v_i in range(n_v + 1):
                    fv = v_i / n_v
                    if tattered and u > 0.65 and fv > 0.82:
                        if int(u * 19 + fv * 7) % 3 == 0:
                            continue
                    x = px_t + (px_b - px_t) * fv
                    y = py_t + (py_b - py_t) * fv
                    fold = math.sin(u * 7.5 + fv * 4.2 - wave_phase * 0.8)
                    if fv < 0.14 and u < 0.85:
                        col = CAPE_RIM if fold > -0.2 else CAPE_BRIGHT
                    elif fv < 0.38:
                        col = CAPE_BRIGHT if fold > 0.1 else CAPE_MID
                    elif fv < 0.72:
                        col = CAPE_MID if fold > 0.15 else CAPE_DARK
                    else:
                        col = CAPE_DARK if fold > 0.25 else CAPE_DEEP
                    self.px(x, y, col)

    def draw_sword(self, hand, angle_deg, length=23.0):
        """Draw antique bronze-hilted gothic longsword."""
        rad = deg2rad(angle_deg)
        dx, dy = math.cos(rad), math.sin(rad)
        nx, ny = -dy, dx
        if ny > 0:
            nx, ny = -nx, -ny

        # Grip & pommel behind hand
        for d in linspace(-4.5, 1.0, 12):
            gx = hand[0] + dx * d
            gy = hand[1] + dy * d
            if d < -3.2:
                self.px(gx, gy, GOLD_BRIGHT)
                self.px(gx - nx * 0.6, gy - ny * 0.6, GOLD_DARK)
            else:
                self.px(gx, gy, (42, 26, 22, 255))

        # Bronze crossguard
        cx = hand[0] + dx * 1.8
        cy = hand[1] + dy * 1.8
        for g in linspace(-3.4, 3.4, 15):
            gx = cx + nx * g
            gy = cy + ny * g
            col = GOLD_SPEC if g > 1.2 else (GOLD_BRIGHT if g > -1.0 else GOLD_DARK)
            self.px(gx, gy, col)
            self.px(gx + dx * 0.7, gy + dy * 0.7, GOLD_MID if g > -1.0 else GOLD_DARK)

        # Steel blade
        steps = int(length * 2.5)
        for i in range(steps + 1):
            t = i / max(steps, 1)
            d = 2.4 + t * (length - 2.4)
            bx = hand[0] + dx * d
            by = hand[1] + dy * d
            half_w = 1.35 * (1.0 - 0.78 * (t ** 1.6))
            if t > 0.88:
                self.px(bx, by, BLADE_EDGE)
                continue
            self.px(bx - nx * half_w, by - ny * half_w, BLADE_DARK)
            self.px(bx, by, BLADE_BRIGHT if t < 0.7 else BLADE_EDGE)
            self.px(bx + nx * half_w, by + ny * half_w, BLADE_EDGE)
            if half_w > 0.85:
                self.px(bx - nx * (half_w * 0.45), by - ny * (half_w * 0.45), BLADE_MID)

    def draw_helmet(self, head, tilt_deg=0.0, facing=1):
        """Closed gothic iron helmet with rounded crown, subtle crest, dark visor slit."""
        hx, hy = head
        light = (0.55 * facing, -0.83)
        self.shaded_ellipse(hx - 0.3 * facing, hy + 3.4, 3.2, 1.8, tilt_deg, ARMOR_FRONT, light)
        self.shaded_ellipse(hx, hy, 4.1, 4.4, tilt_deg, ARMOR_FRONT, light)
        vx = hx + 2.4 * facing
        vy = hy + 1.0
        self.shaded_ellipse(vx, vy, 2.3, 2.6, tilt_deg, ARMOR_FRONT, light)
        for k in range(-2, 3):
            self.px(hx + k * 0.8 * facing, hy - 3.6 + abs(k) * 0.25, ARMOR_FRONT[5] if k >= 0 else ARMOR_FRONT[4])
        self.px(hx + 2.5 * facing, hy - 0.3, VISOR_DARK)
        self.px(hx + 3.5 * facing, hy - 0.2, VISOR_DARK)
        self.px(hx + 4.1 * facing, hy - 0.1, VISOR_DARK)
        self.px(hx + 3.2 * facing, hy + 0.7, VISOR_DARK)
        self.px(hx + 3.2 * facing, hy + 1.6, VISOR_DARK)
        self.px(hx + 1.8 * facing, hy - 1.5, ARMOR_FRONT[5])
        self.px(hx + 2.5 * facing, hy - 1.3, ARMOR_FRONT[4])

    def draw_shadow_trail(self, pts, phase=0):
        """Crisp 100%-opaque violet shadow wisps for air_dash.png ONLY."""
        for idx, (ox, oy, length, thick) in enumerate(pts):
            for i in range(int(length)):
                u = i / max(length, 1)
                x = ox - i
                if u > 0.65 and ((i + phase + idx) % 2 == 0):
                    continue
                if u > 0.82 and ((i + phase) % 3 != 0):
                    continue
                y_off = math.sin(i * 0.45 + phase * 1.3 + idx) * (0.7 * u)
                col = SHADOW_BRIGHT if u < 0.25 else (SHADOW_MID if u < 0.6 else SHADOW_DEEP)
                self.px(x, oy + y_off, col)
                if thick > 1 and u < 0.55:
                    self.px(x, oy + y_off + 1, SHADOW_MID if u < 0.3 else SHADOW_DEEP)
                if thick > 2 and u < 0.35:
                    self.px(x, oy + y_off - 1, SHADOW_DEEP)

    def add_outline(self, col=OUTLINE):
        w, h, b = self.w, self.h, self.buf
        stride = w * 4
        border = []
        for y in range(1, h - 1):
            row_o = y * stride
            for x in range(1, w - 1):
                o = row_o + x * 4 + 3
                if b[o] == 0:
                    if (
                        b[o - 4] > 0
                        or b[o + 4] > 0
                        or b[o - stride] > 0
                        or b[o + stride] > 0
                    ):
                        border.append((x, y))
        for x, y in border:
            self._set(x, y, col)

    def align_ground(self, target_y=GROUND_Y):
        w, h, b = self.w, self.h, self.buf
        stride = w * 4
        cur_top, cur_bot = h, -1
        for y in range(h):
            row_a = b[y * stride + 3:(y + 1) * stride:4]
            if any(row_a):
                if y < cur_top:
                    cur_top = y
                cur_bot = y
        if cur_bot < 0:
            return
        dy = target_y - cur_bot
        if cur_top + dy < 1:
            dy = 1 - cur_top
        if cur_bot + dy > h - 2:
            dy = (h - 2) - cur_bot
        if dy == 0:
            return
        shifted = bytearray(w * h * 4)
        for y in range(h):
            ny = y + dy
            if 0 <= ny < h:
                shifted[ny * stride:(ny + 1) * stride] = b[y * stride:(y + 1) * stride]
        self.buf = shifted


def draw_knight_pose(pose):
    """Render one complete knight frame from a pose dictionary -> bytearray(FW*FH*4)."""
    c = PixelCanvas()
    facing = pose.get("facing", 1)
    light = (0.55 * facing, -0.83)

    hip = pose["hip"]
    torso_ang = pose.get("torso_ang", 0.0)
    torso_len = pose.get("torso_len", 10.5)
    sh = (
        hip[0] + math.sin(deg2rad(torso_ang)) * torso_len * facing,
        hip[1] - math.cos(deg2rad(torso_ang)) * torso_len,
    )
    head_off = pose.get("head_off", (1.2 * facing, -5.2))
    head = (
        sh[0] + head_off[0] + math.sin(deg2rad(torso_ang)) * 1.8 * facing,
        sh[1] + head_off[1],
    )

    # Optional crisp opaque shadow trail (ONLY for air_dash)
    if "shadow_trail" in pose:
        c.draw_shadow_trail(pose["shadow_trail"], pose.get("shadow_phase", 0))

    # 1. Back Red Cape
    cape_sh = (sh[0] - 2.2 * facing, sh[1] - 0.5)
    cape = pose["cape"]
    c.draw_cape(
        cape_sh,
        (cape_sh[0] + cape["tm"][0] * facing, cape_sh[1] + cape["tm"][1]),
        (cape_sh[0] + cape["te"][0] * facing, cape_sh[1] + cape["te"][1]),
        (cape_sh[0] + cape["be"][0] * facing, cape_sh[1] + cape["be"][1]),
        (cape_sh[0] + cape["bm"][0] * facing, cape_sh[1] + cape["bm"][1]),
        wave_phase=cape.get("phase", 0.0),
        tattered=True,
    )

    # 2. Sword behind body if specified
    sword_behind = pose.get("sword_behind", False)
    f_hand = pose["f_hand"]
    if sword_behind and not pose.get("hide_sword", False):
        c.draw_sword(f_hand, pose["sword_ang"], pose.get("sword_len", 23.0))

    # 3. Back Leg
    b_hip = (hip[0] - 1.4 * facing, hip[1] + 0.5)
    b_foot = pose["b_foot"]
    b_knee = pose.get("b_knee") or solve_ik_2bone(b_hip, b_foot, 8.2, 8.2, bend_sign=-1.0 * facing)
    c.shaded_capsule(b_hip, b_knee, 2.6, 2.1, ARMOR_BACK, light)
    c.shaded_capsule(b_knee, b_foot, 2.0, 1.5, ARMOR_BACK, light)
    b_toe = (b_foot[0] + 3.2 * facing, b_foot[1] + 0.3)
    c.shaded_capsule(b_foot, b_toe, 1.5, 1.2, ARMOR_BACK, light)

    # 4. Back Arm
    b_sh = (sh[0] + 1.5 * facing, sh[1] + 0.8)
    b_hand = pose["b_hand"]
    b_elbow = pose.get("b_elbow") or solve_ik_2bone(b_sh, b_hand, 6.2, 6.2, bend_sign=1.0 * facing)
    c.shaded_capsule(b_sh, b_elbow, 1.9, 1.6, ARMOR_BACK, light)
    c.shaded_capsule(b_elbow, b_hand, 1.6, 1.4, ARMOR_BACK, light)

    # 5. Torso Gothic Cuirass & Crimson Waist Tabard
    chest_mid = ((hip[0] + sh[0]) * 0.5, (hip[1] + sh[1]) * 0.5)
    c.shaded_capsule(hip, sh, 3.3, 4.3, ARMOR_FRONT, light)
    c.shaded_ellipse(chest_mid[0] + 0.8 * facing, chest_mid[1] - 1.2, 3.8, 3.4, torso_ang * facing, ARMOR_FRONT, light)
    for sx in range(-3, 4):
        c.px(hip[0] + sx, hip[1] - 0.5, CAPE_BRIGHT if sx * facing > 0 else CAPE_DARK)
        c.px(hip[0] + sx, hip[1] + 0.5, CAPE_MID if sx * facing > 0 else CAPE_DEEP)
    c.px(hip[0] + 1.2 * facing, hip[1] - 0.5, GOLD_BRIGHT)

    # 6. Front Leg
    f_hip = (hip[0] + 1.2 * facing, hip[1] + 0.5)
    f_foot = pose["f_foot"]
    f_knee = pose.get("f_knee") or solve_ik_2bone(f_hip, f_foot, 8.2, 8.2, bend_sign=-1.0 * facing)
    c.shaded_capsule(f_hip, f_knee, 2.7, 2.2, ARMOR_FRONT, light)
    c.shaded_capsule(f_knee, f_foot, 2.1, 1.6, ARMOR_FRONT, light)
    c.px(f_knee[0] + 1.2 * facing, f_knee[1] - 0.5, ARMOR_FRONT[5])
    f_toe = pose.get("f_toe", (f_foot[0] + 3.4 * facing, f_foot[1] + 0.3))
    c.shaded_capsule(f_foot, f_toe, 1.6, 1.3, ARMOR_FRONT, light)
    c.px(f_toe[0], f_toe[1] - 0.8, ARMOR_FRONT[4])

    # 7. Helmet
    c.draw_helmet(head, tilt_deg=pose.get("head_tilt", torso_ang * 0.5), facing=facing)

    # 8. Crimson Cape Mantle across shoulders + bronze clasp
    c.shaded_capsule(
        (sh[0] - 3.6 * facing, sh[1] - 0.2),
        (sh[0] + 2.4 * facing, sh[1] + 0.8),
        1.8, 1.5,
        [CAPE_DEEP, CAPE_DARK, CAPE_MID, CAPE_BRIGHT, CAPE_RIM, CAPE_RIM],
        light,
    )
    c.px(sh[0] + 1.5 * facing, sh[1] + 0.2, GOLD_BRIGHT)
    c.px(sh[0] + 2.1 * facing, sh[1] + 0.2, GOLD_SPEC)

    # 9. Front Pauldron & Front Arm
    f_sh = (sh[0] - 1.2 * facing, sh[1] + 0.8)
    f_elbow = pose.get("f_elbow") or solve_ik_2bone(f_sh, f_hand, 6.4, 6.4, bend_sign=1.0 * facing)
    c.shaded_capsule(f_sh, f_elbow, 2.2, 1.8, ARMOR_FRONT, light)
    c.shaded_capsule(f_elbow, f_hand, 1.8, 1.6, ARMOR_FRONT, light)
    c.shaded_ellipse(f_sh[0] - 0.5 * facing, f_sh[1] - 0.6, 3.0, 2.3, torso_ang * facing, ARMOR_FRONT, light)
    c.px(f_sh[0] + 0.4 * facing, f_sh[1] - 2.0, ARMOR_FRONT[5])

    # 10. Longsword in front
    if not sword_behind and not pose.get("hide_sword", False):
        c.draw_sword(f_hand, pose["sword_ang"], pose.get("sword_len", 23.0))
        c.shaded_ellipse(f_hand[0], f_hand[1], 1.6, 1.5, 0, ARMOR_FRONT, light)

    # 11. Crisp 1px gothic outline
    c.add_outline(OUTLINE)

    # 12. Ground alignment if requested
    if pose.get("ground", True):
        c.align_ground(pose.get("ground_y", GROUND_Y))

    return c.buf


def cape_cfg(tm, te, be, bm, phase=0.0):
    return {"tm": tm, "te": te, "be": be, "bm": bm, "phase": phase}


# =====================================================================
# 26 ANIMATION DEFINITIONS (133 FRAMES TOTAL)
# =====================================================================

def anim_idle():
    bobs = [0.0, 0.0, -0.8, -1.5, -2.0, -1.5, -0.8, 0.0]
    frames = []
    for i, dy in enumerate(bobs):
        ph = i * (2 * math.pi / 8)
        sw = math.sin(ph) * 1.4
        frames.append(draw_knight_pose({
            "hip": (52, 43.0 + dy),
            "torso_ang": 3.0,
            "b_foot": (46.5, 57.5),
            "f_foot": (56.5, 57.5),
            "b_hand": (56.5, 41.5 + dy),
            "f_hand": (55.0, 42.5 + dy),
            "sword_ang": 36.0 + math.sin(ph) * 2.5,
            "cape": cape_cfg((-7, 3), (-14 - sw, 14), (-8 - sw * 0.7, 22), (-4, 13), ph),
        }))
    return frames


def anim_walk():
    steps = [
        (44.5, 57.5, 58.5, 57.5,  0.5,  2.0),
        (47.0, 56.8, 55.5, 57.5, -0.5,  0.8),
        (51.5, 55.2, 52.0, 57.5, -1.2, -0.5),
        (56.5, 56.5, 48.0, 57.5, -0.3, -1.5),
        (58.5, 57.5, 45.0, 57.5,  0.5, -2.0),
        (54.5, 57.5, 49.0, 56.2, -0.8, -0.5),
        (49.5, 57.5, 54.5, 55.5, -1.0,  1.2),
    ]
    frames = []
    for i, (bx, by, fx, fy, dy, adx) in enumerate(steps):
        ph = i * (2 * math.pi / 7)
        frames.append(draw_knight_pose({
            "hip": (52, 43.2 + dy),
            "torso_ang": 8.0,
            "b_foot": (bx, by),
            "f_foot": (fx, fy),
            "b_hand": (57.0 - adx, 40.5 + dy),
            "f_hand": (52.5 + adx, 42.5 + dy),
            "sword_ang": 34.0 + adx * 3.0,
            "cape": cape_cfg((-9, 2), (-19, 10 + dy), (-13, 19 + dy), (-6, 12), ph),
        }))
    return frames


def anim_run():
    cycle = [
        ((41.0, 56.5), (61.5, 57.5),  1.2, 23.0, (48.0, 42.0), (60.0, 38.5), 156.0),
        ((45.0, 53.5), (56.0, 57.5),  2.0, 25.0, (46.5, 43.0), (59.5, 39.5), 160.0),
        ((52.0, 52.0), (49.0, 57.5),  0.0, 24.0, (48.0, 41.5), (58.0, 38.0), 154.0),
        ((59.5, 54.5), (42.5, 54.5), -1.8, 22.0, (50.0, 40.0), (56.0, 37.5), 148.0),
        ((61.5, 57.5), (41.0, 56.5),  1.2, 23.0, (51.0, 41.5), (55.0, 39.0), 152.0),
        ((56.0, 57.5), (45.0, 53.5),  2.0, 25.0, (50.0, 42.5), (56.5, 40.0), 158.0),
        ((49.0, 57.5), (52.0, 52.0),  0.0, 24.0, (48.5, 41.0), (58.5, 38.5), 155.0),
        ((42.5, 54.5), (59.5, 54.5), -1.8, 22.0, (47.5, 40.5), (60.5, 37.5), 150.0),
    ]
    frames = []
    for i, (bf, ff, dy, lean, fh, bh, sang) in enumerate(cycle):
        ph = i * (2 * math.pi / 8)
        w = math.sin(ph) * 2.2
        frames.append(draw_knight_pose({
            "hip": (52, 43.0 + dy),
            "torso_ang": lean,
            "b_foot": bf,
            "f_foot": ff,
            "b_hand": bh,
            "f_hand": fh,
            "sword_ang": sang,
            "cape": cape_cfg((-12, 0), (-26, 3 + w), (-22, 12 + w), (-10, 9), ph * 1.2),
        }))
    return frames


def anim_jump():
    poses = [
        {
            "hip": (51, 47.5), "torso_ang": 22.0,
            "b_foot": (45.0, 57.5), "f_foot": (57.5, 57.5),
            "b_hand": (59.0, 45.0), "f_hand": (47.5, 46.5),
            "sword_ang": 152.0, "ground": True,
            "cape": cape_cfg((-9, 2), (-19, 9), (-16, 16), (-7, 11), 0.2),
        },
        {
            "hip": (52, 40.5), "torso_ang": 10.0,
            "b_foot": (48.0, 57.5), "f_foot": (55.5, 55.0),
            "b_hand": (58.0, 34.0), "f_hand": (50.0, 39.0),
            "sword_ang": 135.0, "ground": True,
            "cape": cape_cfg((-8, 4), (-16, 15), (-11, 22), (-5, 14), 0.8),
        },
        {
            "hip": (52, 34.5), "torso_ang": 14.0,
            "b_foot": (47.0, 49.5), "f_foot": (57.0, 45.5),
            "b_hand": (59.5, 29.0), "f_hand": (49.0, 33.5),
            "sword_ang": 140.0, "ground": False,
            "cape": cape_cfg((-8, 6), (-15, 19), (-10, 26), (-4, 16), 1.4),
        },
        {
            "hip": (52, 33.0), "torso_ang": 16.0,
            "b_foot": (46.5, 46.5), "f_foot": (57.5, 44.5),
            "b_hand": (59.0, 30.0), "f_hand": (49.5, 33.0),
            "sword_ang": 148.0, "ground": False,
            "cape": cape_cfg((-10, 2), (-20, 8), (-16, 17), (-7, 11), 2.1),
        },
        {
            "hip": (51.5, 48.0), "torso_ang": 26.0,
            "b_foot": (44.0, 57.5), "f_foot": (59.0, 57.5),
            "b_hand": (60.0, 46.5), "f_hand": (54.0, 47.0),
            "sword_ang": 26.0, "ground": True,
            "cape": cape_cfg((-10, -2), (-22, 1), (-18, 10), (-8, 7), 2.8),
        },
    ]
    return [draw_knight_pose(p) for p in poses]


def anim_fall():
    frames = []
    for i in range(4):
        ph = i * (2 * math.pi / 4)
        w = math.sin(ph) * 2.5
        frames.append(draw_knight_pose({
            "hip": (52, 37.5 + math.sin(ph) * 0.8),
            "torso_ang": 10.0,
            "b_foot": (47.5, 51.5),
            "f_foot": (57.5, 49.5),
            "b_hand": (59.0, 32.0),
            "f_hand": (48.0, 35.5),
            "sword_ang": 132.0 + math.sin(ph) * 4.0,
            "ground": False,
            "cape": cape_cfg((-9, -6), (-20, -14 + w), (-14, -4 + w), (-6, 1), ph),
        }))
    return frames


def anim_dash():
    specs = [
        (46.0, 30.0, (44.0, 57.5), (59.0, 57.5), (46.0, 44.0), (59.0, 41.0), 160.0, (-12, 0), (-25, 2)),
        (47.5, 42.0, (37.0, 57.5), (63.5, 57.5), (44.0, 44.5), (62.5, 41.5), 170.0, (-15, -2), (-32, 0)),
        (47.8, 44.0, (36.0, 57.5), (64.5, 57.5), (43.5, 44.5), (63.5, 41.5), 172.0, (-16, -2), (-34, -1)),
        (47.5, 40.0, (38.0, 57.5), (63.0, 57.5), (44.5, 44.0), (62.0, 41.5), 168.0, (-15, -1), (-31, 1)),
        (46.0, 26.0, (42.5, 57.5), (60.5, 57.5), (48.0, 43.5), (59.0, 41.0), 155.0, (-12, 1), (-24, 6)),
        (44.2, 12.0, (45.5, 57.5), (57.5, 57.5), (52.5, 42.5), (57.5, 41.0), 36.0,  (-9, 2),  (-17, 11)),
    ]
    return [draw_knight_pose({
        "hip": (52, hy), "torso_ang": lean,
        "b_foot": bf, "f_foot": ff, "f_hand": fh, "b_hand": bh,
        "sword_ang": sang,
        "cape": cape_cfg(tm, te, (te[0] + 5, te[1] + 9), (tm[0] + 3, tm[1] + 7), i * 1.1),
    }) for i, (hy, lean, bf, ff, fh, bh, sang, tm, te) in enumerate(specs)]


def anim_combo1():
    specs = [
        (50, 43.8, -6.0,  (44.0, 57.5), (56.5, 57.5), (46.0, 39.0), (54.0, 39.0), -145.0, True,  (-7, 3), (-15, 13)),
        (49, 44.5, -12.0, (43.0, 57.5), (57.0, 57.5), (43.5, 35.5), (53.5, 38.0), -132.0, True,  (-6, 3), (-14, 14)),
        (50, 45.0, -8.0,  (43.0, 57.5), (59.5, 57.5), (44.0, 34.0), (56.0, 38.5), -118.0, True,  (-8, 2), (-17, 12)),
        (54, 44.5, 22.0,  (42.0, 57.5), (63.0, 57.5), (62.5, 37.0), (57.0, 39.0), -14.0,  False, (-13, 0), (-26, 4)),
        (55, 45.0, 26.0,  (41.5, 57.5), (64.5, 57.5), (65.5, 38.5), (57.5, 40.5),  4.0,   False, (-14, -1), (-29, 3)),
        (55, 45.2, 24.0,  (42.0, 57.5), (64.0, 57.5), (64.0, 42.0), (57.0, 41.5),  26.0,  False, (-13, 0), (-27, 6)),
        (54, 44.5, 16.0,  (43.5, 57.5), (62.0, 57.5), (60.5, 44.0), (56.5, 41.5),  34.0,  False, (-11, 2), (-22, 10)),
        (52, 43.5, 6.0,   (46.0, 57.5), (57.5, 57.5), (56.0, 42.5), (56.5, 41.0),  34.0,  False, (-8, 3), (-16, 13)),
    ]
    return [draw_knight_pose({
        "hip": (hx, hy), "torso_ang": lean,
        "b_foot": bf, "f_foot": ff, "f_hand": fh, "b_hand": bh,
        "sword_ang": sang, "sword_behind": sb,
        "cape": cape_cfg(tm, te, (te[0] + 5, te[1] + 9), (tm[0] + 2, tm[1] + 8), i * 0.9),
    }) for i, (hx, hy, lean, bf, ff, fh, bh, sang, sb, tm, te) in enumerate(specs)]


def anim_combo2():
    specs = [
        (50, 46.5, 18.0, (44.0, 57.5), (58.5, 57.5), (46.0, 47.0), (56.0, 43.0), 148.0, True,  (-10, 2), (-20, 10)),
        (51, 45.5, 14.0, (44.5, 57.5), (60.5, 57.5), (57.0, 45.0), (56.0, 41.5),  32.0, False, (-11, 1), (-23, 8)),
        (54, 42.0, -4.0, (44.5, 57.5), (62.5, 57.5), (63.5, 31.5), (58.0, 35.0), -36.0, False, (-12, 2), (-25, 11)),
        (54, 41.5, -10.0,(45.0, 57.5), (61.5, 57.5), (60.0, 28.0), (56.5, 33.0), -72.0, False, (-10, 4), (-21, 15)),
        (52, 43.5, 5.0,  (46.0, 57.5), (57.5, 57.5), (56.0, 41.5), (56.5, 40.5),  34.0, False, (-8, 3), (-16, 13)),
    ]
    return [draw_knight_pose({
        "hip": (hx, hy), "torso_ang": lean,
        "b_foot": bf, "f_foot": ff, "f_hand": fh, "b_hand": bh,
        "sword_ang": sang, "sword_behind": sb,
        "cape": cape_cfg(tm, te, (te[0] + 5, te[1] + 9), (tm[0] + 2, tm[1] + 8), i * 1.1),
    }) for i, (hx, hy, lean, bf, ff, fh, bh, sang, sb, tm, te) in enumerate(specs)]


def anim_combo3():
    specs = [
        (48, 45.5, 14.0, (42.5, 57.5), (56.5, 57.5), (47.5, 41.5), (56.5, 40.5),  2.0, (-10, 2), (-20, 10)),
        (55, 45.8, 30.0, (40.0, 57.5), (65.5, 57.5), (67.0, 38.5), (58.0, 41.0),  0.0, (-15, -1), (-31, 2)),
        (56, 46.0, 32.0, (39.5, 57.5), (66.5, 57.5), (68.0, 38.5), (58.5, 41.0),  0.0, (-15, -1), (-32, 3)),
        (53, 44.8, 18.0, (43.0, 57.5), (61.5, 57.5), (60.0, 40.5), (56.5, 41.0), 12.0, (-11, 1), (-23, 8)),
        (52, 43.5, 6.0,  (46.0, 57.5), (57.5, 57.5), (55.5, 42.5), (56.5, 41.0), 34.0, (-8, 3), (-16, 13)),
    ]
    return [draw_knight_pose({
        "hip": (hx, hy), "torso_ang": lean,
        "b_foot": bf, "f_foot": ff, "f_hand": fh, "b_hand": bh,
        "sword_ang": sang, "sword_len": 25.0,
        "cape": cape_cfg(tm, te, (te[0] + 5, te[1] + 9), (tm[0] + 2, tm[1] + 8), i * 1.1),
    }) for i, (hx, hy, lean, bf, ff, fh, bh, sang, tm, te) in enumerate(specs)]


def anim_combo4():
    specs = [
        (50, 46.8, 22.0, (44.0, 57.5), (58.5, 57.5), (44.5, 45.5), (55.0, 43.0), 158.0, True,  (-11, 2), (-22, 9)),
        (51, 47.5, 28.0, (43.5, 57.5), (60.0, 57.5), (49.0, 46.5), (57.0, 43.5), 145.0, False, (-13, 0), (-26, 6)),
        (54, 48.0, 32.0, (41.5, 57.5), (63.5, 57.5), (64.5, 46.5), (58.0, 44.5),  14.0, False, (-15, -2), (-30, 3)),
        (55, 47.5, 28.0, (42.0, 57.5), (64.0, 57.5), (65.0, 45.0), (57.5, 44.0),   4.0, False, (-14, -1), (-29, 5)),
        (53, 45.5, 16.0, (44.0, 57.5), (60.5, 57.5), (60.0, 43.5), (56.5, 42.0),  24.0, False, (-10, 1), (-21, 9)),
        (52, 43.5, 6.0,  (46.0, 57.5), (57.5, 57.5), (55.5, 42.5), (56.5, 41.0),  34.0, False, (-8, 3), (-16, 13)),
    ]
    return [draw_knight_pose({
        "hip": (hx, hy), "torso_ang": lean,
        "b_foot": bf, "f_foot": ff, "f_hand": fh, "b_hand": bh,
        "sword_ang": sang, "sword_behind": sb, "sword_len": 24.0,
        "cape": cape_cfg(tm, te, (te[0] + 5, te[1] + 9), (tm[0] + 2, tm[1] + 8), i * 1.2),
    }) for i, (hx, hy, lean, bf, ff, fh, bh, sang, sb, tm, te) in enumerate(specs)]


def anim_combo5():
    specs = [
        (50, 43.0, -8.0,  (44.5, 57.5), (57.5, 57.5), (52.0, 27.5), (53.5, 29.0), -110.0, (-8, 4), (-16, 15)),
        (49, 42.5, -14.0, (44.0, 57.5), (58.0, 56.0), (49.5, 25.5), (51.5, 27.5), -128.0, (-7, 5), (-15, 16)),
        (54, 44.0, 20.0,  (42.0, 57.5), (63.0, 57.5), (63.5, 35.5), (61.5, 36.5),  -18.0, (-13, -1), (-26, 4)),
        (55, 46.5, 30.0,  (41.5, 57.5), (64.5, 57.5), (64.0, 44.5), (62.0, 44.5),   26.0, (-14, -3), (-28, 2)),
        (55, 46.8, 28.0,  (42.0, 57.5), (64.0, 57.5), (63.0, 45.5), (61.0, 45.0),   30.0, (-12, -1), (-25, 6)),
        (52, 43.8, 8.0,   (45.5, 57.5), (58.0, 57.5), (56.5, 42.5), (56.5, 41.0),   34.0, (-8, 3), (-16, 13)),
    ]
    return [draw_knight_pose({
        "hip": (hx, hy), "torso_ang": lean,
        "b_foot": bf, "f_foot": ff, "f_hand": fh, "b_hand": bh,
        "sword_ang": sang, "sword_len": 24.0,
        "cape": cape_cfg(tm, te, (te[0] + 5, te[1] + 9), (tm[0] + 2, tm[1] + 8), i * 1.1),
    }) for i, (hx, hy, lean, bf, ff, fh, bh, sang, tm, te) in enumerate(specs)]


def anim_combo6():
    specs = [
        (50, 43.2, -6.0,  (44.5, 57.5), (57.5, 57.5), (53.5, 28.0), (54.5, 29.5), -98.0,  (-8, 4),  (-16, 15)),
        (49, 41.8, -16.0, (44.0, 57.5), (58.0, 57.5), (49.0, 24.5), (50.5, 26.0), -135.0, (-6, 5),  (-14, 17)),
        (51, 41.5, -4.0,  (43.5, 57.5), (60.5, 55.5), (55.5, 25.0), (56.5, 26.5), -95.0,  (-10, 3), (-21, 13)),
        (55, 45.0, 26.0,  (41.5, 57.5), (64.0, 57.5), (65.0, 38.0), (63.5, 39.0),  12.0,  (-14, -3),(-29, 0)),
        (55, 49.5, 36.0,  (41.0, 57.5), (65.0, 57.5), (65.5, 47.0), (63.5, 47.5),  24.0,  (-15, -6),(-31, -4)),
        (55, 49.8, 34.0,  (41.5, 57.5), (64.5, 57.5), (64.5, 48.0), (62.5, 48.0),  25.0,  (-13, -3),(-27, 2)),
        (53, 45.5, 14.0,  (44.5, 57.5), (60.0, 57.5), (58.0, 44.0), (57.5, 43.0),  32.0,  (-9, 2),  (-18, 11)),
    ]
    return [draw_knight_pose({
        "hip": (hx, hy), "torso_ang": lean,
        "b_foot": bf, "f_foot": ff, "f_hand": fh, "b_hand": bh,
        "sword_ang": sang, "sword_len": 25.0,
        "cape": cape_cfg(tm, te, (te[0] + 5, te[1] + 9), (tm[0] + 2, tm[1] + 8), i * 1.1),
    }) for i, (hx, hy, lean, bf, ff, fh, bh, sang, tm, te) in enumerate(specs)]


def anim_air_attack():
    specs = [
        (50, 35.0, -8.0,  (45.5, 47.5), (56.5, 46.5), (46.0, 26.0), (55.0, 29.0), -125.0, True,  (-9, 2),  (-19, 10)),
        (53, 35.5, 22.0,  (44.0, 48.5), (58.5, 46.0), (64.5, 31.5), (57.0, 33.5),  -12.0, False, (-13, -1),(-27, 4)),
        (54, 36.0, 26.0,  (44.5, 49.0), (58.5, 46.5), (62.5, 39.5), (56.5, 35.5),   42.0, False, (-12, -2),(-25, 5)),
        (52, 36.5, 12.0,  (46.5, 49.5), (57.5, 47.5), (55.0, 37.5), (57.0, 34.5),   68.0, False, (-10, 0), (-20, 8)),
    ]
    return [draw_knight_pose({
        "hip": (hx, hy), "torso_ang": lean,
        "b_foot": bf, "f_foot": ff, "f_hand": fh, "b_hand": bh,
        "sword_ang": sang, "sword_behind": sb, "ground": False,
        "cape": cape_cfg(tm, te, (te[0] + 5, te[1] + 9), (tm[0] + 2, tm[1] + 8), i * 1.2),
    }) for i, (hx, hy, lean, bf, ff, fh, bh, sang, sb, tm, te) in enumerate(specs)]


def anim_hurt():
    specs = [
        (49, 44.0, -18.0, (44.0, 57.5), (57.5, 55.5), (54.0, 41.0), (58.0, 38.0), 34.0, (-6, 2), (-14, 11)),
        (47, 45.0, -24.0, (42.5, 57.5), (56.5, 55.0), (52.5, 42.5), (57.5, 39.5), 40.0, (-4, 4), (-11, 13)),
        (50, 44.2, -10.0, (45.0, 57.5), (57.5, 57.5), (54.5, 42.5), (56.5, 40.5), 35.0, (-7, 3), (-15, 12)),
    ]
    return [draw_knight_pose({
        "hip": (hx, hy), "torso_ang": lean,
        "b_foot": bf, "f_foot": ff, "f_hand": fh, "b_hand": bh,
        "sword_ang": sang,
        "cape": cape_cfg(tm, te, (te[0] + 4, te[1] + 9), (tm[0] + 2, tm[1] + 7), i * 1.0),
    }) for i, (hx, hy, lean, bf, ff, fh, bh, sang, tm, te) in enumerate(specs)]


def anim_die():
    poses = [
        {
            "hip": (50, 49.0), "torso_ang": 18.0,
            "b_foot": (43.0, 57.5), "f_foot": (57.5, 57.5),
            "b_knee": (47.0, 57.0),
            "b_hand": (57.0, 49.5), "f_hand": (54.0, 50.0),
            "sword_ang": 18.0, "ground": True,
            "cape": cape_cfg((-8, 3), (-17, 11), (-14, 17), (-6, 11), 0.3),
        },
        {
            "hip": (48, 52.5), "torso_ang": 38.0,
            "b_foot": (40.0, 57.5), "f_foot": (45.0, 57.5),
            "b_knee": (47.5, 57.2), "f_knee": (51.5, 57.2),
            "b_hand": (59.5, 55.5), "f_hand": (57.0, 55.5),
            "sword_ang": 10.0, "ground": True,
            "cape": cape_cfg((-8, 2), (-17, 8), (-15, 13), (-7, 8), 0.7),
        },
        {
            "hip": (45, 54.5), "torso_ang": 68.0,
            "b_foot": (33.0, 57.5), "f_foot": (37.0, 57.5),
            "b_knee": (40.0, 57.0), "f_knee": (43.0, 57.0),
            "b_hand": (62.0, 57.0), "f_hand": (59.0, 57.0),
            "sword_ang": 4.0, "ground": True,
            "cape": cape_cfg((-6, -1), (-16, 3), (-14, 8), (-6, 5), 1.0),
        },
        {
            "hip": (44, 55.5), "torso_ang": 82.0,
            "b_foot": (30.0, 57.5), "f_foot": (34.0, 57.5),
            "b_knee": (37.5, 57.2), "f_knee": (40.5, 57.2),
            "b_hand": (63.0, 57.2), "f_hand": (60.5, 57.2),
            "head_off": (3.2, -1.2),
            "sword_ang": 2.0, "ground": True,
            "cape": cape_cfg((-5, -2), (-17, 1), (-16, 6), (-7, 4), 1.2),
        },
    ]
    return [draw_knight_pose(p) for p in poses]


def anim_interact():
    specs = [
        (43.5,  8.0, (51.0, 43.0), (58.5, 39.0), 146.0),
        (44.2, 14.0, (50.0, 43.5), (65.5, 36.5), 148.0),
        (44.5, 15.0, (49.5, 43.8), (66.5, 36.0), 150.0),
    ]
    return [draw_knight_pose({
        "hip": (51, hy), "torso_ang": lean,
        "b_foot": (46.0, 57.5), "f_foot": (56.5, 57.5),
        "f_hand": fh, "b_hand": bh,
        "sword_ang": sang, "sword_behind": True,
        "cape": cape_cfg((-8, 3), (-16, 13), (-10, 21), (-5, 13), i * 0.5),
    }) for i, (hy, lean, fh, bh, sang) in enumerate(specs)]


def anim_injured_recover():
    poses = [
        {
            "hip": (49, 51.0), "torso_ang": 30.0,
            "b_foot": (41.0, 57.5), "f_foot": (57.0, 57.5),
            "b_knee": (47.5, 57.2),
            "b_hand": (59.5, 56.0), "f_hand": (57.5, 41.5),
            "sword_ang": 86.0, "sword_len": 16.5,
            "cape": cape_cfg((-8, 2), (-17, 9), (-14, 15), (-6, 10), 0.2),
        },
        {
            "hip": (51, 47.0), "torso_ang": 18.0,
            "b_foot": (44.0, 57.5), "f_foot": (57.5, 57.5),
            "b_hand": (59.0, 48.0), "f_hand": (57.0, 40.5),
            "sword_ang": 82.0, "sword_len": 17.5,
            "cape": cape_cfg((-8, 3), (-16, 12), (-11, 19), (-5, 12), 0.6),
        },
        {
            "hip": (52, 44.0), "torso_ang": 8.0,
            "b_foot": (46.0, 57.5), "f_foot": (57.5, 57.5),
            "b_hand": (57.0, 42.0), "f_hand": (55.5, 43.0),
            "sword_ang": 36.0,
            "cape": cape_cfg((-8, 3), (-15, 13), (-10, 21), (-5, 13), 1.0),
        },
    ]
    return [draw_knight_pose(p) for p in poses]


def anim_slide():
    poses = [
        {
            "hip": (50, 49.5), "torso_ang": 18.0,
            "b_foot": (45.0, 57.5), "f_foot": (62.5, 57.5),
            "b_knee": (49.5, 55.0), "f_knee": (56.5, 54.5),
            "b_hand": (58.0, 47.0), "f_hand": (47.0, 49.0),
            "sword_ang": 168.0,
            "cape": cape_cfg((-10, 2), (-22, 6), (-19, 11), (-8, 8), 0.2),
        },
        {
            "hip": (48, 54.8), "torso_ang": -12.0, "torso_len": 8.8,
            "b_foot": (43.5, 57.5), "b_knee": (50.0, 57.2),
            "f_foot": (66.5, 57.2), "f_knee": (57.5, 56.5), "f_toe": (68.5, 55.8),
            "b_hand": (55.0, 50.5), "f_hand": (44.0, 53.0),
            "sword_ang": 175.0,
            "cape": cape_cfg((-11, 2), (-26, 4), (-24, 9), (-10, 8), 0.8),
        },
        {
            "hip": (48, 55.0), "torso_ang": -14.0, "torso_len": 8.8,
            "b_foot": (43.0, 57.5), "b_knee": (49.5, 57.2),
            "f_foot": (67.5, 57.2), "f_knee": (58.0, 56.5), "f_toe": (69.5, 55.8),
            "b_hand": (54.5, 50.8), "f_hand": (43.5, 53.2),
            "sword_ang": 176.0,
            "cape": cape_cfg((-12, 2), (-28, 3), (-26, 8), (-11, 8), 1.5),
        },
        {
            "hip": (48, 54.8), "torso_ang": -12.0, "torso_len": 8.8,
            "b_foot": (43.5, 57.5), "b_knee": (50.0, 57.2),
            "f_foot": (66.5, 57.2), "f_knee": (57.5, 56.5), "f_toe": (68.5, 55.8),
            "b_hand": (55.0, 50.5), "f_hand": (44.0, 53.0),
            "sword_ang": 174.0,
            "cape": cape_cfg((-11, 2), (-26, 4), (-24, 9), (-10, 8), 2.2),
        },
        {
            "hip": (51, 50.0), "torso_ang": 16.0,
            "b_foot": (45.0, 57.5), "f_foot": (61.5, 57.5),
            "b_hand": (58.5, 47.0), "f_hand": (48.0, 49.0),
            "sword_ang": 164.0,
            "cape": cape_cfg((-10, 2), (-21, 7), (-17, 13), (-8, 9), 2.8),
        },
        {
            "hip": (52, 44.5), "torso_ang": 10.0,
            "b_foot": (46.0, 57.5), "f_foot": (58.0, 57.5),
            "b_hand": (57.5, 41.5), "f_hand": (53.5, 43.0),
            "sword_ang": 36.0,
            "cape": cape_cfg((-9, 3), (-17, 11), (-12, 18), (-6, 12), 3.2),
        },
    ]
    return [draw_knight_pose(p) for p in poses]


def anim_plunge():
    frames = []
    for i in range(4):
        ph = i * (2 * math.pi / 4)
        w = math.sin(ph) * 2.2
        frames.append(draw_knight_pose({
            "hip": (52, 32.5 + math.sin(ph) * 0.6),
            "torso_ang": 14.0,
            "b_foot": (45.5, 43.5),
            "f_foot": (56.5, 42.5),
            "b_hand": (54.5, 33.0),
            "f_hand": (53.5, 33.5),
            "sword_ang": 90.0,
            "sword_len": 23.0,
            "ground": False,
            "cape": cape_cfg((-5, -8), (-11 + w, -18), (-3 + w, -16), (-2, -7), ph),
        }))
    return frames


def anim_parry():
    specs = [
        (51, 44.5,  6.0, (44.5, 57.5), (58.5, 57.5), (57.5, 39.5), (58.0, 38.0), -48.0),
        (51, 45.2, -4.0, (43.5, 57.5), (59.5, 57.5), (59.0, 38.5), (58.5, 36.5), -64.0),
        (50, 45.4, -6.0, (43.0, 57.5), (59.5, 57.5), (58.5, 38.8), (58.0, 36.8), -68.0),
        (51, 44.5,  0.0, (44.5, 57.5), (58.5, 57.5), (57.5, 39.5), (57.5, 38.0), -58.0),
    ]
    return [draw_knight_pose({
        "hip": (hx, hy), "torso_ang": lean,
        "b_foot": bf, "f_foot": ff, "f_hand": fh, "b_hand": bh,
        "sword_ang": sang,
        "cape": cape_cfg((-9, 2), (-18, 11), (-12, 19), (-6, 12), i * 0.8),
    }) for i, (hx, hy, lean, bf, ff, fh, bh, sang) in enumerate(specs)]


def anim_execution():
    specs = [
        (48, 46.0, 18.0, (42.0, 57.5), (57.5, 57.5), (46.5, 42.5), (56.5, 41.0),   4.0, (-11, 1), (-22, 9)),
        (55, 46.5, 34.0, (39.5, 57.5), (66.0, 57.5), (67.5, 39.5), (60.0, 41.5),   4.0, (-15, -2),(-31, 1)),
        (56, 47.0, 36.0, (39.0, 57.5), (67.0, 57.5), (69.0, 40.5), (61.5, 42.0),   8.0, (-16, -3),(-33, 0)),
        (54, 43.0,  6.0, (42.5, 57.5), (63.5, 57.5), (64.5, 33.5), (59.0, 36.0), -22.0, (-13, 0), (-26, 7)),
        (53, 42.0, -8.0, (44.5, 57.5), (61.0, 57.5), (60.5, 29.0), (57.0, 34.0), -58.0, (-10, 3), (-20, 13)),
        (52, 43.2,  3.0, (46.0, 57.5), (57.5, 57.5), (55.5, 42.0), (56.5, 41.0),  34.0, (-8, 3),  (-16, 13)),
    ]
    return [draw_knight_pose({
        "hip": (hx, hy), "torso_ang": lean,
        "b_foot": bf, "f_foot": ff, "f_hand": fh, "b_hand": bh,
        "sword_ang": sang, "sword_len": 25.0,
        "cape": cape_cfg(tm, te, (te[0] + 5, te[1] + 9), (tm[0] + 2, tm[1] + 8), i * 1.1),
    }) for i, (hx, hy, lean, bf, ff, fh, bh, sang, tm, te) in enumerate(specs)]


def anim_charge():
    frames = []
    for i in range(4):
        trem = 0.8 if (i % 2 == 0) else -0.8
        ph = i * (2 * math.pi / 4)
        frames.append(draw_knight_pose({
            "hip": (50 + trem * 0.5, 46.8 + (0.4 if i % 2 else -0.4)),
            "torso_ang": 18.0,
            "b_foot": (42.5, 57.5),
            "f_foot": (60.5, 57.5),
            "b_hand": (47.5 + trem, 42.5),
            "f_hand": (45.5 + trem, 43.5),
            "sword_ang": 158.0 + trem * 2.0,
            "sword_behind": True,
            "cape": cape_cfg((-10, -2), (-23, -4 + math.sin(ph) * 2.5), (-18, 6 + math.sin(ph) * 2.0), (-8, 6), ph),
        }))
    return frames


def anim_ledge_grab():
    poses = [
        {
            "hip": (53, 37.5), "torso_ang": 4.0,
            "b_foot": (50.0, 53.5), "f_foot": (55.5, 52.0),
            "b_hand": (62.5, 22.0), "f_hand": (60.5, 22.5),
            "sword_ang": 122.0, "sword_behind": True, "sword_len": 19.0,
            "ground": False,
            "cape": cape_cfg((-7, 4), (-14, 16), (-9, 23), (-4, 14), 0.2),
        },
        {
            "hip": (52.5, 38.2), "torso_ang": 2.0,
            "b_foot": (49.0, 54.0), "f_foot": (54.5, 52.8),
            "b_hand": (62.5, 22.0), "f_hand": (60.5, 22.5),
            "sword_ang": 125.0, "sword_behind": True, "sword_len": 19.0,
            "ground": False,
            "cape": cape_cfg((-7, 4), (-15, 16), (-10, 23), (-4, 14), 1.2),
        },
        {
            "hip": (54, 30.5), "torso_ang": 18.0,
            "b_foot": (50.0, 46.5), "f_foot": (59.5, 41.0),
            "b_hand": (63.5, 22.5), "f_hand": (61.5, 23.0),
            "sword_ang": 140.0, "sword_behind": True, "sword_len": 19.0,
            "ground": False,
            "cape": cape_cfg((-8, 4), (-17, 15), (-11, 22), (-5, 13), 2.0),
        },
        {
            "hip": (56, 23.5), "torso_ang": 24.0,
            "b_foot": (52.0, 38.5), "f_foot": (63.0, 33.5),
            "b_hand": (65.0, 22.5), "f_hand": (62.5, 23.5),
            "sword_ang": 148.0, "sword_behind": True, "sword_len": 19.0,
            "ground": False,
            "cape": cape_cfg((-9, 3), (-19, 13), (-13, 20), (-6, 12), 2.8),
        },
    ]
    return [draw_knight_pose(p) for p in poses]


def anim_wall_climb():
    climb_specs = [
        (39.0, (57.5, 53.5), (60.5, 47.0), (61.5, 31.0), (59.5, 32.0), 0.0),
        (37.8, (59.5, 50.5), (58.0, 52.5), (61.5, 30.0), (59.5, 31.0), 1.5),
        (36.8, (60.5, 47.0), (57.5, 53.5), (61.5, 29.0), (59.5, 30.0), 3.1),
        (38.0, (58.5, 51.0), (59.5, 49.5), (61.5, 30.2), (59.5, 31.2), 4.7),
    ]
    frames = []
    for hy, bf, ff, bh, fh, ph in climb_specs:
        w = math.sin(ph) * 1.8
        frames.append(draw_knight_pose({
            "hip": (53, hy), "torso_ang": 10.0,
            "b_foot": bf, "f_foot": ff,
            "b_hand": bh, "f_hand": fh,
            "sword_ang": 0.0, "sword_len": 20.0,
            "ground": False,
            "cape": cape_cfg((-8, 4), (-16 - w, 15), (-11 - w, 22), (-5, 13), ph),
        }))
    frames.append(draw_knight_pose({
        "facing": -1,
        "hip": (50, 36.0), "torso_ang": 22.0,
        "b_foot": (61.0, 46.5), "f_foot": (44.0, 47.5),
        "b_hand": (42.5, 32.0), "f_hand": (53.5, 36.0),
        "sword_ang": 24.0,
        "ground": False,
        "cape": cape_cfg((-10, 1), (-22, 6), (-18, 14), (-8, 10), 2.2),
    }))
    return frames


def anim_prayer_cast():
    specs = [
        (43.5, -2.0, (56.0, 37.5), (56.5, 36.0), -86.0, (-8, 2),  (-17, 11)),
        (43.0, -5.0, (56.5, 34.5), (57.0, 33.5), -90.0, (-10, -2),(-22, 2)),
        (42.8, -6.0, (56.5, 34.0), (57.0, 33.0), -90.0, (-11, -4),(-24, -1)),
        (43.2, -3.0, (56.0, 36.0), (56.5, 35.0), -88.0, (-9, 0),  (-19, 7)),
    ]
    return [draw_knight_pose({
        "hip": (52, hy), "torso_ang": lean,
        "b_foot": (46.5, 57.5), "f_foot": (56.5, 57.5),
        "f_hand": fh, "b_hand": bh,
        "sword_ang": sang, "sword_len": 22.0,
        "head_off": (0.8, -5.5),
        "cape": cape_cfg(tm, te, (te[0] + 5, te[1] + 10), (tm[0] + 2, tm[1] + 9), i * 1.0),
    }) for i, (hy, lean, fh, bh, sang, tm, te) in enumerate(specs)]


def anim_air_dash():
    frames = []
    for i in range(4):
        ph = i * (2 * math.pi / 4)
        bob = math.sin(ph) * 0.9
        y0 = 33.5 + bob
        frames.append(draw_knight_pose({
            "hip": (48.0, y0),
            "torso_ang": 74.0,
            "torso_len": 11.0,
            "head_off": (2.2, -2.4),
            "b_foot": (30.5, y0 + 4.0),
            "b_knee": (39.0, y0 + 2.5),
            "f_foot": (33.0, y0 + 1.5),
            "f_knee": (41.0, y0 + 0.5),
            "f_toe": (31.0, y0 + 2.8),
            "b_hand": (58.0, y0 - 0.5),
            "f_hand": (66.5, y0 - 2.2),
            "sword_ang": 0.0,
            "sword_len": 25.0,
            "ground": False,
            "cape": cape_cfg(
                (-14, -3), (-34, -4 + math.sin(ph) * 1.4),
                (-30, 4 + math.sin(ph) * 1.4), (-12, 3), ph * 1.3
            ),
            "shadow_trail": [
                (44, y0 - 4, 28 + (i % 2) * 4, 2),
                (40, y0 + 1, 24 + ((i + 1) % 2) * 5, 3),
                (36, y0 + 5, 22 + (i % 2) * 3, 2),
            ],
            "shadow_phase": i,
        }))
    return frames


BUILDERS = {
    "idle.png": anim_idle,
    "walk.png": anim_walk,
    "run.png": anim_run,
    "jump.png": anim_jump,
    "fall.png": anim_fall,
    "dash.png": anim_dash,
    "combo1.png": anim_combo1,
    "combo2.png": anim_combo2,
    "combo3.png": anim_combo3,
    "combo4.png": anim_combo4,
    "combo5.png": anim_combo5,
    "combo6.png": anim_combo6,
    "air_attack.png": anim_air_attack,
    "hurt.png": anim_hurt,
    "die.png": anim_die,
    "interact.png": anim_interact,
    "injured_recover.png": anim_injured_recover,
    "slide.png": anim_slide,
    "plunge.png": anim_plunge,
    "parry.png": anim_parry,
    "execution.png": anim_execution,
    "charge.png": anim_charge,
    "ledge_grab.png": anim_ledge_grab,
    "wall_climb.png": anim_wall_climb,
    "prayer_cast.png": anim_prayer_cast,
    "air_dash.png": anim_air_dash,
}


def concat_frames_horiz(frames):
    total_w = FW * len(frames)
    sheet = bytearray(total_w * FH * 4)
    row_bytes = FW * 4
    sheet_stride = total_w * 4
    for fi, fbuf in enumerate(frames):
        x_off = fi * row_bytes
        for y in range(FH):
            src = y * row_bytes
            dst = y * sheet_stride + x_off
            sheet[dst:dst + row_bytes] = fbuf[src:src + row_bytes]
    return total_w, FH, sheet


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    json_path = os.path.join(OUT_DIR, "knight_red_cape.json")
    with open(json_path, encoding="utf-8") as jf:
        cfg = json.load(jf)
    expected = {}
    for _anim_name, meta in cfg["animations"].items():
        img_name = meta["image"]
        expected[img_name] = max(expected.get(img_name, 0), meta["col_start"] + meta["frames"])

    total_frames = 0
    errors = []
    for fname, builder in BUILDERS.items():
        frames = builder()
        if fname in expected and len(frames) != expected[fname]:
            errors.append(f"{fname}: built {len(frames)} frames != JSON {expected[fname]}")
        w, h, sheet = concat_frames_horiz(frames)
        alphas = set(sheet[3::4])
        if alphas - {0, 255}:
            errors.append(f"{fname}: semi-transparent alpha {sorted(alphas - {0, 255})[:5]}")
        out_path = os.path.join(OUT_DIR, fname)
        write_png_rgba(out_path, w, h, sheet)
        total_frames += len(frames)
        print(f"  wrote {fname:22s} ({len(frames)}f, {w}x{h})")

    print(f"\nGenerated {len(BUILDERS)} sheets, {total_frames} frames -> {OUT_DIR}")
    if errors:
        for e in errors:
            print("ERROR:", e)
        sys.exit(1)
    print("SELF-CHECK PASS")


if __name__ == "__main__":
    main()
