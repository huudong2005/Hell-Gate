#!/usr/bin/env python3
"""
Build godot/art/knight/air_dash.png (624x64, 6 frames x 104x64)
Pure Python standard library (struct, zlib, math, os) - NO numpy/PIL.

Kitbashes directly from the restored authentic knight sprites:
  - godot/art/knight/dash.png   (read-only: knight body, helmet, dark steel armor, tattered red cape)
  - godot/art/knight/combo3.png (read-only: frame 4 horizontal gothic steel longsword)

Writes ONLY:
  - godot/art/knight/air_dash.png
"""

import math
import os
import struct
import zlib
from collections import deque

FRAME_W = 104
FRAME_H = 64
NUM_FRAMES = 6
SHEET_W = FRAME_W * NUM_FRAMES
SHEET_H = FRAME_H

# Gothic purple shadow-plume palette (strictly alpha=255, ONLY used in Frame 2)
PURPLE_DEEP = (40, 27, 58, 255)     # #281B3A
PURPLE_MID = (62, 40, 89, 255)      # #3E2859
PURPLE_BRIGHT = (93, 60, 130, 255)  # #5D3C82
PURPLE_GLOW = (139, 102, 184, 255)  # #8B66B8
PURPLE_CORE = (196, 174, 224, 255)  # crisp thin speed-streak core

# 4x4 Bayer matrix for crisp pixel-art dithering (0..15)
BAYER_4X4 = (
    (0, 8, 2, 10),
    (12, 4, 14, 6),
    (3, 11, 1, 9),
    (15, 7, 13, 5),
)


# ---------------------------------------------------------------------------
# Pure-stdlib PNG Reader & Writer (supports RGBA, RGB, Indexed + tRNS, filters 0-4)
# ---------------------------------------------------------------------------

def _paeth(a, b, c):
    p = a + b - c
    pa = abs(p - a)
    pb = abs(p - b)
    pc = abs(p - c)
    if pa <= pb and pa <= pc:
        return a
    if pb <= pc:
        return b
    return c


def read_png_rgba(path):
    """Read an 8-bit PNG into (width, height, pixels) where pixels[y][x] = (r, g, b, a)."""
    with open(path, "rb") as f:
        data = f.read()

    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"Not a valid PNG: {path}")

    pos = 8
    width = height = bit_depth = color_type = 0
    idat_chunks = []
    palette = []
    trns = b""

    while pos < len(data):
        length = struct.unpack(">I", data[pos:pos + 4])[0]
        ctype = data[pos + 4:pos + 8]
        cdata = data[pos + 8:pos + 8 + length]
        pos += 12 + length

        if ctype == b"IHDR":
            width, height, bit_depth, color_type, comp, filt, interlace = struct.unpack(
                ">IIBBBBB", cdata
            )
            if bit_depth != 8 or interlace != 0:
                raise ValueError(
                    f"Unsupported PNG format in {path}: bit_depth={bit_depth}, interlace={interlace}"
                )
        elif ctype == b"PLTE":
            palette = [
                (cdata[i], cdata[i + 1], cdata[i + 2])
                for i in range(0, len(cdata), 3)
            ]
        elif ctype == b"tRNS":
            trns = cdata
        elif ctype == b"IDAT":
            idat_chunks.append(cdata)
        elif ctype == b"IEND":
            break

    raw = zlib.decompress(b"".join(idat_chunks))

    if color_type == 6:
        bpp = 4
    elif color_type == 2:
        bpp = 3
    elif color_type == 3:
        bpp = 1
    elif color_type == 4:
        bpp = 2
    else:
        raise ValueError(f"Unsupported color_type={color_type} in {path}")

    stride = width * bpp
    prev_row = bytearray(stride)
    pixels = []
    idx = 0

    for _y in range(height):
        filt_type = raw[idx]
        idx += 1
        row = bytearray(raw[idx:idx + stride])
        idx += stride

        if filt_type == 1:  # Sub
            for i in range(bpp, stride):
                row[i] = (row[i] + row[i - bpp]) & 0xFF
        elif filt_type == 2:  # Up
            for i in range(stride):
                row[i] = (row[i] + prev_row[i]) & 0xFF
        elif filt_type == 3:  # Average
            for i in range(stride):
                left = row[i - bpp] if i >= bpp else 0
                row[i] = (row[i] + ((left + prev_row[i]) >> 1)) & 0xFF
        elif filt_type == 4:  # Paeth
            for i in range(stride):
                left = row[i - bpp] if i >= bpp else 0
                up = prev_row[i]
                up_left = prev_row[i - bpp] if i >= bpp else 0
                row[i] = (row[i] + _paeth(left, up, up_left)) & 0xFF
        elif filt_type != 0:
            raise ValueError(f"Unknown PNG filter {filt_type} in {path}")

        prev_row = row
        out_row = []
        if color_type == 6:
            for x in range(width):
                o = x * 4
                r, g, b, a = row[o], row[o + 1], row[o + 2], row[o + 3]
                if a >= 128:
                    out_row.append((r, g, b, 255))
                else:
                    out_row.append((0, 0, 0, 0))
        elif color_type == 2:
            for x in range(width):
                o = x * 3
                out_row.append((row[o], row[o + 1], row[o + 2], 255))
        elif color_type == 3:
            for x in range(width):
                pi = row[x]
                r, g, b = palette[pi]
                a = trns[pi] if pi < len(trns) else 255
                if a >= 128:
                    out_row.append((r, g, b, 255))
                else:
                    out_row.append((0, 0, 0, 0))
        elif color_type == 4:
            for x in range(width):
                o = x * 2
                v, a = row[o], row[o + 1]
                if a >= 128:
                    out_row.append((v, v, v, 255))
                else:
                    out_row.append((0, 0, 0, 0))
        pixels.append(out_row)

    return width, height, pixels


def _png_chunk(ctype, data):
    crc = zlib.crc32(ctype + data) & 0xFFFFFFFF
    return struct.pack(">I", len(data)) + ctype + data + struct.pack(">I", crc)


def write_png_rgba(path, width, height, pixels):
    """Write an 8-bit RGBA PNG with strict alpha in {0, 255}."""
    raw = bytearray()
    for y in range(height):
        raw.append(0)  # filter type 0 (None)
        row = pixels[y]
        for x in range(width):
            r, g, b, a = row[x]
            if a >= 128:
                raw.extend((r, g, b, 255))
            else:
                raw.extend((0, 0, 0, 0))

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw), 9)

    out = bytearray(b"\x89PNG\r\n\x1a\n")
    out.extend(_png_chunk(b"IHDR", ihdr))
    out.extend(_png_chunk(b"IDAT", idat))
    out.extend(_png_chunk(b"IEND", b""))

    with open(path, "wb") as f:
        f.write(out)


# ---------------------------------------------------------------------------
# Sprite Helpers
# ---------------------------------------------------------------------------

def empty_frame(w=FRAME_W, h=FRAME_H):
    return [[(0, 0, 0, 0) for _ in range(w)] for _ in range(h)]


def slice_frame(sheet_pixels, frame_idx, fw=FRAME_W, fh=FRAME_H):
    x0 = frame_idx * fw
    return [row[x0:x0 + fw] for row in sheet_pixels[:fh]]


def is_red_cape(rgba):
    r, g, b, a = rgba
    if a == 0:
        return False
    return (r - g >= 16) and (r - b >= 12) and (r >= 52)


def get_opaque_coords(frame):
    coords = []
    for y, row in enumerate(frame):
        for x, px in enumerate(row):
            if px[3] > 0:
                coords.append((x, y))
    return coords


def get_bbox(frame):
    coords = get_opaque_coords(frame)
    if not coords:
        return None
    xs = [c[0] for c in coords]
    ys = [c[1] for c in coords]
    return min(xs), min(ys), max(xs), max(ys)


def filter_stray_streaks(frame):
    """
    Remove detached horizontal motion-line artifacts (e.g. far-left thin streak in dash.png[0/2])
    while keeping the main knight body and nearby tattered cape shreds (within 3px).
    """
    h = len(frame)
    w = len(frame[0])
    visited = [[False] * w for _ in range(h)]
    components = []

    for y in range(h):
        for x in range(w):
            if frame[y][x][3] > 0 and not visited[y][x]:
                comp = []
                q = deque([(x, y)])
                visited[y][x] = True
                while q:
                    cx, cy = q.popleft()
                    comp.append((cx, cy))
                    for dx, dy in (
                        (-1, 0), (1, 0), (0, -1), (0, 1),
                        (-1, -1), (1, -1), (-1, 1), (1, 1),
                    ):
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                            if frame[ny][nx][3] > 0:
                                visited[ny][nx] = True
                                q.append((nx, ny))
                components.append(comp)

    if not components:
        return frame

    # Main knight component is the largest one
    components.sort(key=len, reverse=True)
    main_set = set(components[0])

    # Keep main component + small cape shreds close to main body (not flat horizontal grey streaks)
    kept = set(main_set)
    for comp in components[1:]:
        xs = [p[0] for p in comp]
        ys = [p[1] for p in comp]
        cw = max(xs) - min(xs) + 1
        ch = max(ys) - min(ys) + 1
        # Reject flat detached horizontal speed lines (wide & very thin)
        if cw >= 5 and ch <= 2:
            continue
        # Keep if within 4px of main body (tattered red cape fragments)
        close = False
        for px, py in comp:
            for dy in range(-4, 5):
                for dx in range(-4, 5):
                    if (px + dx, py + dy) in main_set:
                        close = True
                        break
                if close:
                    break
            if close:
                break
        if close:
            kept.update(comp)

    out = empty_frame(w, h)
    for x, y in kept:
        out[y][x] = frame[y][x]
    return out


def extract_sword_from_combo3(combo3_pixels, combo3_w):
    """
    Extract the crisp horizontal steel longsword (hilt/guard + full blade)
    from the last frame (frame 4) of combo3.png.
    Returns list of (dx, dy, rgba) relative to (guard_x, blade_y).
    """
    num_frames = combo3_w // FRAME_W
    frame = slice_frame(combo3_pixels, num_frames - 1, FRAME_W, FRAME_H)

    # Find rightmost opaque pixel (sword tip)
    coords = get_opaque_coords(frame)
    sword_max_x = max(x for x, _ in coords)

    # Compute blade centerline y from the rightmost 16 columns
    tip_ys = [y for x, y in coords if x >= sword_max_x - 16]
    tip_ys.sort()
    blade_y = tip_ys[len(tip_ys) // 2]

    # Scan leftward from tip to locate crossguard and stop before torso/legs
    # A body column has pixels extending far below blade_y (y > blade_y + 7)
    guard_x = sword_max_x - 30
    crossguard_peak_x = None

    for x in range(sword_max_x - 6, max(0, sword_max_x - 42), -1):
        col_ys = [y for y in range(FRAME_H) if frame[y][x][3] > 0]
        if not col_ys:
            continue
        # Count how far below blade_y this column goes
        has_body_below = any(y > blade_y + 7 for y in col_ys)
        band_ys = [y for y in col_ys if abs(y - blade_y) <= 5]
        band_h = (max(band_ys) - min(band_ys) + 1) if band_ys else 0

        if band_h >= 5 and crossguard_peak_x is None and x <= sword_max_x - 18:
            crossguard_peak_x = x

        if has_body_below and x <= sword_max_x - 22:
            guard_x = x + 1
            break

    if crossguard_peak_x is not None:
        # Include crossguard + 2px hilt grip
        guard_x = max(guard_x, crossguard_peak_x - 2)

    # Clamp sword length to sane range [24, 34]
    length = sword_max_x - guard_x + 1
    if length < 24:
        guard_x = max(0, sword_max_x - 28)
    elif length > 34:
        guard_x = sword_max_x - 32

    sword_pixels = []
    for y in range(max(0, blade_y - 5), min(FRAME_H, blade_y + 6)):
        for x in range(guard_x, sword_max_x + 1):
            px = frame[y][x]
            if px[3] > 0:
                sword_pixels.append((x - guard_x, y - blade_y, px))

    return sword_pixels


def analyze_knight(frame):
    """Find armor torso center (cx, cy), armor bbox, and cape palette samples."""
    armor_pts = []
    cape_colors = []
    all_pts = []

    for y, row in enumerate(frame):
        for x, px in enumerate(row):
            if px[3] > 0:
                all_pts.append((x, y))
                if is_red_cape(px):
                    cape_colors.append(px)
                else:
                    armor_pts.append((x, y))

    pts = armor_pts if len(armor_pts) >= 20 else all_pts
    cx = sum(p[0] for p in pts) / len(pts)
    cy = sum(p[1] for p in pts) / len(pts)
    ax0 = min(p[0] for p in pts)
    ax1 = max(p[0] for p in pts)
    ay0 = min(p[1] for p in pts)
    ay1 = max(p[1] for p in pts)

    return {
        "cx": cx,
        "cy": cy,
        "armor_bbox": (ax0, ay0, ax1, ay1),
        "cape_colors": cape_colors,
    }


def transform_knight(
    src_frame,
    angle_deg,
    target_cx,
    target_cy,
    leg_tuck=0.0,
    cape_wave_amp=0.0,
    cape_wave_phase=0.0,
    cape_stretch_x=1.0,
):
    """
    Backward-mapped nearest-neighbor rotation + aerial leg tuck + cape wave/stretch.
    Positive angle_deg rotates clockwise in screen coords (head leans forward-right,
    legs & cape swing backward-left and upward into horizontal flight).
    """
    info = analyze_knight(src_frame)
    src_cx = info["cx"]
    src_cy = info["cy"]
    ax0, ay0, ax1, ay1 = info["armor_bbox"]

    rad = math.radians(angle_deg)
    ca = math.cos(rad)
    sa = math.sin(rad)

    dst = empty_frame(FRAME_W, FRAME_H)

    for dy in range(FRAME_H):
        for dx in range(FRAME_W):
            rx = dx - target_cx
            ry = dy - target_cy

            # Inverse of cape horizontal stretch (only on trailing left side)
            rx_adj = rx
            ry_adj = ry
            if rx < -4 and cape_stretch_x != 1.0:
                rx_adj = -4.0 + (rx + 4.0) / cape_stretch_x
            if rx < -8 and cape_wave_amp != 0.0:
                # Subtle sinusoidal flutter along trailing cape tail
                t = (-rx - 8.0) / 14.0
                ry_adj -= cape_wave_amp * min(1.3, t) * math.sin(t * 2.6 + cape_wave_phase)

            # Inverse rotation (dst -> src)
            sx = src_cx + rx_adj * ca + ry_adj * sa
            sy = src_cy - rx_adj * sa + ry_adj * ca

            # Aerial leg tuck: pull lower pixels slightly up-and-back in source space
            if leg_tuck > 0.0 and sy > src_cy + 4.0:
                t_leg = min(1.0, (sy - (src_cy + 4.0)) / max(1.0, (ay1 - (src_cy + 4.0))))
                sy += leg_tuck * 2.2 * t_leg
                sx += leg_tuck * 1.4 * t_leg

            ix = int(round(sx))
            iy = int(round(sy))
            if 0 <= ix < FRAME_W and 0 <= iy < FRAME_H:
                px = src_frame[iy][ix]
                if px[3] > 0:
                    dst[dy][dx] = px

    return clean_orphans(dst)


def clean_orphans(frame):
    """Remove completely isolated 1px speckles (0 cardinal neighbors) created by rotation."""
    h = len(frame)
    w = len(frame[0])
    out = [row[:] for row in frame]
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            if frame[y][x][3] > 0:
                n4 = (
                    (frame[y - 1][x][3] > 0)
                    + (frame[y + 1][x][3] > 0)
                    + (frame[y][x - 1][3] > 0)
                    + (frame[y][x + 1][3] > 0)
                )
                if n4 == 0:
                    out[y][x] = (0, 0, 0, 0)
    return out


def find_hand_anchor(frame):
    """
    Find the leading hand/gauntlet anchor on the transformed knight frame
    where the sword crossguard should attach.
    """
    armor_pts = []
    for y, row in enumerate(frame):
        for x, px in enumerate(row):
            if px[3] > 0 and not is_red_cape(px):
                armor_pts.append((x, y))

    if not armor_pts:
        return 56, 30

    ay0 = min(p[1] for p in armor_pts)
    ay1 = max(p[1] for p in armor_pts)
    h = max(1, ay1 - ay0)

    # Leading hand is the rightmost armor region in the chest/shoulder vertical band
    band_y_min = ay0 + int(h * 0.36)
    band_y_max = ay0 + int(h * 0.68)
    band_pts = [p for p in armor_pts if band_y_min <= p[1] <= band_y_max]
    if not band_pts:
        band_pts = armor_pts

    max_x = max(p[0] for p in band_pts)
    right_pts = [p for p in band_pts if p[0] >= max_x - 3]
    hand_y = int(round(sum(p[1] for p in right_pts) / len(right_pts)))
    return max_x, hand_y


def composite_sword(frame, sword_pixels, anchor_x, anchor_y, angle_deg=0.0, add_glint=False):
    """
    Composite the extracted longsword onto frame at (anchor_x, anchor_y).
    angle_deg=0 keeps the blade razor-sharp horizontal with zero rotation distortion.
    """
    if abs(angle_deg) < 0.01:
        for dx, dy, px in sword_pixels:
            x = anchor_x + dx
            y = anchor_y + dy
            if 2 <= x < FRAME_W - 2 and 2 <= y < FRAME_H - 2:
                frame[y][x] = px
        if add_glint:
            # Crisp 1px steel highlight glint along upper blade edge on peak lunge
            max_dx = max(dx for dx, _, _ in sword_pixels)
            for gx in range(max_dx - 10, max_dx - 2):
                x = anchor_x + gx
                y = anchor_y - 1
                if 2 <= x < FRAME_W - 2 and 2 <= y < FRAME_H - 2 and frame[y][x][3] > 0:
                    frame[y][x] = (224, 230, 242, 255)
    else:
        # Backward nearest-neighbor rotation for launch/recovery sword angles
        xs = [dx for dx, _, _ in sword_pixels]
        ys = [dy for _, dy, _ in sword_pixels]
        s_map = {(dx, dy): px for dx, dy, px in sword_pixels}
        rad = math.radians(angle_deg)
        ca = math.cos(rad)
        sa = math.sin(rad)

        pad = 12
        for ry in range(min(ys) - pad, max(ys) + pad + 1):
            for rx in range(min(xs) - 4, max(xs) + pad + 1):
                sx = int(round(rx * ca + ry * sa))
                sy = int(round(-rx * sa + ry * ca))
                if (sx, sy) in s_map:
                    x = anchor_x + rx
                    y = anchor_y + ry
                    if 2 <= x < FRAME_W - 2 and 2 <= y < FRAME_H - 2:
                        frame[y][x] = s_map[(sx, sy)]

    # Reinforce gauntlet grip over hilt so knight holds sword solidly
    gauntlet_dark = (34, 30, 44, 255)
    gauntlet_hi = (108, 106, 128, 255)
    for dy in (-1, 0, 1):
        for dx in (-1, 0):
            x = anchor_x + dx
            y = anchor_y + dy
            if 2 <= x < FRAME_W - 2 and 2 <= y < FRAME_H - 2:
                frame[y][x] = gauntlet_hi if (dx == 0 and dy == -1) else gauntlet_dark


def extend_tattered_cape(frame, cape_samples, extra_len=10, wave_seed=0.0):
    """
    Optionally extend the trailing red cape horizontally to the left with matching
    sampled crimson/burgundy tones from dash.png so aerial frames look sleek & windswept.
    """
    red_pts = []
    for y, row in enumerate(frame):
        for x, px in enumerate(row):
            if is_red_cape(px):
                red_pts.append((x, y))
    if not red_pts:
        return

    # Sort sampled cape palette by luminance for authentic shading
    if cape_samples:
        uniq = sorted(set(cape_samples), key=lambda c: c[0] * 3 + c[1] * 2 + c[2])
        c_dark = uniq[len(uniq) // 6]
        c_mid = uniq[len(uniq) // 2]
        c_hi = uniq[(len(uniq) * 5) // 6]
    else:
        c_dark = (68, 20, 34, 255)
        c_mid = (122, 34, 48, 255)
        c_hi = (164, 48, 62, 255)

    min_rx = min(p[0] for p in red_pts)
    tail_ys = [p[1] for p in red_pts if p[0] <= min_rx + 5]
    if not tail_ys:
        return
    base_y = sum(tail_ys) / len(tail_ys)

    # Draw 2 windswept tattered streamers tapering to the left
    streamers = [
        (base_y - 2.2, extra_len, 2.2, 0.0),
        (base_y + 1.8, max(5, extra_len - 3), 1.8, 1.4),
    ]
    for sy0, slen, half_h, ph in streamers:
        for i in range(1, slen + 1):
            t = i / float(slen)
            x = min_rx - i + 1
            if x < 6:
                break
            cy = sy0 + 1.4 * math.sin(t * 3.1 + wave_seed + ph) + 0.8 * t
            thickness = max(0.45, half_h * (1.0 - t * 0.85))
            y_lo = int(math.floor(cy - thickness))
            y_hi = int(math.ceil(cy + thickness))
            for y in range(y_lo, y_hi + 1):
                if not (4 <= y < FRAME_H - 6):
                    continue
                if frame[y][x][3] > 0:
                    continue
                # Tattered notch gaps near tip
                if t > 0.65 and ((x * 3 + y * 5) % 4 == 0):
                    continue
                if y == y_lo:
                    frame[y][x] = c_hi if t < 0.55 else c_mid
                elif y == y_hi:
                    frame[y][x] = c_dark
                else:
                    frame[y][x] = c_mid


def draw_frame2_purple_plume(knight_frame):
    """
    Create the iconic gothic purple shadow plume BEHIND the knight for Frame 2 ONLY
    (matching preview (10).webp frame 3):
      - Billowing swept-back gothic shadow wave rising behind the red cape & legs
      - Crisp Bayer-dithered pixel-art edges (100% alpha=255, ZERO semi-transparency)
      - Sharp horizontal bright-lavender speed streak cutting straight back through the plume
      - Drawn strictly BEHIND the knight so the knight's body/helmet/cape stay 100% crisp!
    """
    bbox = get_bbox(knight_frame)
    if bbox is None:
        return knight_frame
    min_x, min_y, max_x, max_y = bbox

    # Anchor plume behind knight's torso & cape
    plume_right_x = min_x + 28
    plume_left_x = max(5, min_x - 17)
    plume_mid_y = (min_y + max_y) * 0.50
    plume_top_y = max(5, min_y - 6)
    plume_bot_y = min(FRAME_H - 8, max_y + 2)

    bg = empty_frame(FRAME_W, FRAME_H)

    for y in range(4, FRAME_H - 4):
        for x in range(plume_left_x, plume_right_x + 1):
            # Normalized horizontal progress: 0.0 at right (near knight), 1.0 at far left tail
            u = (plume_right_x - x) / float(max(1, plume_right_x - plume_left_x))
            if u < 0.0 or u > 1.0:
                continue

            # Swept gothic wave upper boundary (rises into a dramatic crest behind cape, then wisps out)
            crest = -8.5 * math.sin(u * math.pi * 0.92) - 2.2 * math.sin(u * 9.5)
            top_edge = plume_mid_y - 5.5 + crest + 3.0 * (u ** 1.6)
            top_edge = max(plume_top_y, top_edge)

            # Lower boundary curves behind trailing legs and tapers upward toward the left tip
            bot_wave = 1.8 * math.sin(u * 7.2 + 0.8)
            bot_edge = plume_mid_y + 11.5 * (1.0 - 0.58 * (u ** 1.25)) + bot_wave
            bot_edge = min(plume_bot_y, bot_edge)

            if y < top_edge or y > bot_edge:
                continue

            # Compute normalized interior depth (0 at edge, 1 deep inside)
            span = max(1.0, bot_edge - top_edge)
            v = (y - top_edge) / span  # 0 at top crest, 1 at bottom
            edge_dist = min(y - top_edge, bot_edge - y) / (span * 0.45)
            tail_fade = 1.0 - max(0.0, (u - 0.55) / 0.45)
            density = min(1.0, edge_dist) * min(1.0, tail_fade + 0.25)

            # Crisp 4x4 Bayer dither at perimeter & wispy tail (strictly alpha=255 or 0)
            bayer_thresh = (BAYER_4X4[y & 3][x & 3] + 0.5) / 16.0
            if density < 0.62 and density < bayer_thresh:
                continue

            # Shade gothic purple: brighter violet near upper-mid/streak, deeper purple toward outer edge
            if density > 0.78 and 0.28 <= v <= 0.62 and u < 0.68:
                color = PURPLE_BRIGHT
            elif density > 0.52 and 0.15 <= v <= 0.78:
                color = PURPLE_MID
            else:
                color = PURPLE_DEEP

            # Subtle bright violet rim along the upper crest
            if 0.0 <= (y - top_edge) <= 1.8 and 0.18 <= u <= 0.72 and ((x + y) & 1 == 0):
                color = PURPLE_BRIGHT

            bg[y][x] = color

    # Iconic crisp horizontal speed-streak cutting straight back through the purple plume
    streak_y = int(round(plume_mid_y + 1.5))
    streak_x0 = max(4, plume_left_x - 1)
    streak_x1 = plume_right_x - 4
    for x in range(streak_x0, streak_x1 + 1):
        u = (streak_x1 - x) / float(max(1, streak_x1 - streak_x0))
        if u < 0.72:
            bg[streak_y][x] = PURPLE_CORE if (u < 0.48 or (x & 1 == 0)) else PURPLE_GLOW
        else:
            if (x & 1 == 0) or u < 0.85:
                bg[streak_y][x] = PURPLE_GLOW
        # 1px violet glow halo right above/below core
        if u < 0.62:
            if bg[streak_y - 1][x][3] > 0:
                bg[streak_y - 1][x] = PURPLE_GLOW if u < 0.35 else PURPLE_BRIGHT
            if bg[streak_y + 1][x][3] > 0:
                bg[streak_y + 1][x] = PURPLE_BRIGHT

    # Secondary shorter speed streak slightly higher inside the plume
    streak2_y = streak_y - 5
    for x in range(plume_left_x + 4, plume_right_x - 8):
        if (x & 1 == 0) or x > plume_right_x - 16:
            if bg[streak2_y][x][3] > 0:
                bg[streak2_y][x] = PURPLE_GLOW

    # Composite knight strictly ON TOP of the purple plume
    out = empty_frame(FRAME_W, FRAME_H)
    for y in range(FRAME_H):
        for x in range(FRAME_W):
            if knight_frame[y][x][3] > 0:
                out[y][x] = knight_frame[y][x]
            elif bg[y][x][3] > 0:
                out[y][x] = bg[y][x]
    return out


# ---------------------------------------------------------------------------
# Main Build Pipeline
# ---------------------------------------------------------------------------

def build_air_dash():
    repo_root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    dash_path = os.path.join(repo_root, "godot", "art", "knight", "dash.png")
    combo3_path = os.path.join(repo_root, "godot", "art", "knight", "combo3.png")
    out_path = os.path.join(repo_root, "godot", "art", "knight", "air_dash.png")

    dash_w, dash_h, dash_px = read_png_rgba(dash_path)
    combo3_w, combo3_h, combo3_px = read_png_rgba(combo3_path)

    if dash_w != SHEET_W or dash_h != SHEET_H:
        raise RuntimeError(f"Expected dash.png to be {SHEET_W}x{SHEET_H}, got {dash_w}x{dash_h}")

    # Extract authentic steel longsword from combo3.png frame 4
    sword_pixels = extract_sword_from_combo3(combo3_px, combo3_w)
    if not sword_pixels:
        raise RuntimeError("Failed to extract sword pixels from combo3.png")

    # Clean source dash frames
    dash_frames = [
        filter_stray_streaks(slice_frame(dash_px, i, FRAME_W, FRAME_H))
        for i in range(NUM_FRAMES)
    ]

    # Collect authentic red cape colors across dash.png for seamless cape extensions
    all_cape_samples = []
    for fr in dash_frames:
        all_cape_samples.extend(analyze_knight(fr)["cape_colors"])

    # 6 distinct aerial dash frames:
    # (src_idx, angle_deg, target_cx, target_cy, leg_tuck, cape_wave_amp, cape_wave_phase,
    #  cape_stretch_x, extra_cape_len, sword_dx_off, sword_dy_off, sword_angle, add_glint, add_purple)
    frame_specs = [
        # Frame 0 (Bật ra / Launch): lifted off ground, 12 deg lean, sword starting forward
        (0, 12.0, 46.0, 36.0, 0.35, 0.4, 0.0, 1.05, 5, -4, 1, 11.0, False, False),
        # Frame 1 (Duỗi người / Stretch): mid-air, 24 deg horizontal lunge, sword thrust straight
        (1, 24.0, 48.0, 31.0, 0.75, 0.7, 0.6, 1.12, 8, -1, 0, 0.0, False, False),
        # Frame 2 (Đỉnh lướt / Peak + PURPLE PLUME): high aerial horizontal lunge, max sword reach
        (2, 26.0, 50.0, 30.0, 0.90, 0.5, 1.4, 1.18, 12, 1, 0, 0.0, True, True),
        # Frame 3 (Giữa đường bay / Mid-glide): sleek 22 deg flight, crisp horizontal sword, NO purple
        (3, 22.0, 49.0, 31.0, 0.80, 0.8, 2.2, 1.15, 9, 0, 0, 0.0, False, False),
        # Frame 4 (Duy trì bay / Sustained glide): distinct height (-2px), long rippling cape, tucked leg
        (4, 20.0, 50.0, 29.0, 0.60, 1.3, 3.6, 1.08, 6, 0, -1, 0.0, False, False),
        # Frame 5 (Thu người / Recovery): rotating upright (6 deg), dropping legs, sword retracting
        (5, 6.0, 48.0, 38.0, 0.10, 0.3, 4.5, 1.00, 3, -5, 2, 16.0, False, False),
    ]

    sheet = empty_frame(SHEET_W, SHEET_H)
    report_lines = []

    for fi, spec in enumerate(frame_specs):
        (
            src_idx, angle_deg, tcx, tcy, leg_tuck,
            cw_amp, cw_ph, c_stretch, extra_cape,
            sw_dx, sw_dy, sw_ang, add_glint, add_purple,
        ) = spec

        fr = transform_knight(
            dash_frames[src_idx],
            angle_deg=angle_deg,
            target_cx=tcx,
            target_cy=tcy,
            leg_tuck=leg_tuck,
            cape_wave_amp=cw_amp,
            cape_wave_phase=cw_ph,
            cape_stretch_x=c_stretch,
        )

        if extra_cape > 0:
            extend_tattered_cape(fr, all_cape_samples, extra_len=extra_cape, wave_seed=cw_ph)

        hand_x, hand_y = find_hand_anchor(fr)
        composite_sword(
            fr,
            sword_pixels,
            anchor_x=hand_x + sw_dx,
            anchor_y=hand_y + sw_dy,
            angle_deg=sw_ang,
            add_glint=add_glint,
        )

        if add_purple:
            fr = draw_frame2_purple_plume(fr)

        # Validation per frame
        bbox = get_bbox(fr)
        if bbox is None:
            raise RuntimeError(f"Frame {fi} is empty!")
        min_x, min_y, max_x, max_y = bbox

        # Ensure safe margin from frame borders (x=0/103, y=0/63)
        if min_x <= 0 or max_x >= FRAME_W - 1 or min_y <= 0 or max_y >= FRAME_H - 1:
            raise RuntimeError(
                f"Frame {fi} touches border! bbox=({min_x}, {min_y}, {max_x}, {max_y})"
            )

        # Verify zero semi-transparent pixels
        semi = sum(
            1 for row in fr for px in row if px[3] not in (0, 255)
        )
        if semi != 0:
            raise RuntimeError(f"Frame {fi} has {semi} semi-transparent pixels!")

        # Blit into output sheet
        ox = fi * FRAME_W
        for y in range(FRAME_H):
            for x in range(FRAME_W):
                sheet[y][ox + x] = fr[y][x]

        report_lines.append(
            f"  Frame {fi}: bbox=({min_x:2d},{min_y:2d})-({max_x:2d},{max_y:2d}), "
            f"hand=({hand_x},{hand_y}), angle={angle_deg:.0f}deg, purple={add_purple}"
        )

    write_png_rgba(out_path, SHEET_W, SHEET_H, sheet)
    print(f"Wrote {out_path} ({SHEET_W}x{SHEET_H}, {NUM_FRAMES} frames, 0 semi-transparent px)")
    for line in report_lines:
        print(line)


if __name__ == "__main__":
    build_air_dash()
