#!/usr/bin/env python3
"""Tach rieng cac vong cung chem trang/tim co san tu godot/art/knight_red_cape.png
thanh sheet hieu ung moi:
  - godot/art/fx/purple_impact.png
  - godot/art/fx/purple_impact.json

QUY TAC AN TOAN:
  - CHI DOC  : godot/art/knight_red_cape.png
  - CHI GHI  : godot/art/fx/purple_impact.png va godot/art/fx/purple_impact.json
  - TUYET DOI KHONG dung vao bat ky file nao trong godot/art/knight/
  - Thuan Python standard library (struct, zlib, math, bytearray, json, collections).
  - Alpha sach tuyet doi 0 hoac 255, 0 pixel ao choang do, 0 pixel nhan vat, 0 cham mep.

Chay:
  python tools/knight_sheet/extract_purple_impact.py
"""
from collections import deque
import json
import math
import os
import struct
import sys
import zlib

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC_PNG = os.path.join(ROOT, "godot", "art", "knight_red_cape.png")
OUT_DIR = os.path.join(ROOT, "godot", "art", "fx")
OUT_PNG = os.path.join(OUT_DIR, "purple_impact.png")
OUT_JSON = os.path.join(OUT_DIR, "purple_impact.json")

FW, FH = 128, 96
PIVOT_X, PIVOT_Y = 48, 52
FPS = 24
SCALE = 0.50
COVER_T = 0.45
SAFE_MARGIN = 2


# ---------------------------------------------------------------------------
# Pure-Python PNG reader & writer (8-bit RGBA / RGB)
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
    """Doc file PNG 8-bit (RGBA hoac RGB) -> (width, height, bytearray RGBA)."""
    with open(path, "rb") as f:
        data = f.read()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"Khong phai file PNG hop le: {path}")

    pos = 8
    width = height = bit_depth = color_type = interlace = None
    idat_parts = []
    n = len(data)
    while pos < n:
        length, ctype = struct.unpack(">I4s", data[pos:pos + 8])
        pos += 8
        chunk = data[pos:pos + length]
        pos += length + 4  # skip CRC
        if ctype == b"IHDR":
            width, height, bit_depth, color_type, comp, filt, interlace = struct.unpack(">IIBBBBB", chunk)
            if comp != 0 or filt != 0 or interlace != 0:
                raise ValueError(f"PNG khong ho tro (comp={comp}, filt={filt}, interlace={interlace})")
            if bit_depth != 8 or color_type not in (2, 6):
                raise ValueError(f"PNG khong ho tro (bit_depth={bit_depth}, color_type={color_type})")
        elif ctype == b"IDAT":
            idat_parts.append(chunk)
        elif ctype == b"IEND":
            break

    raw = zlib.decompress(b"".join(idat_parts))
    bpp = 4 if color_type == 6 else 3
    stride = width * bpp
    expected = height * (1 + stride)
    if len(raw) != expected:
        raise ValueError(f"Kich thuoc IDAT khong khop: {len(raw)} != {expected}")

    out = bytearray(width * height * 4)
    prev = bytearray(stride)
    idx = 0

    for y in range(height):
        ftype = raw[idx]
        idx += 1
        row = bytearray(raw[idx:idx + stride])
        idx += stride

        if ftype == 0:
            pass
        elif ftype == 1:
            for i in range(bpp, stride):
                row[i] = (row[i] + row[i - bpp]) & 0xFF
        elif ftype == 2:
            for i in range(stride):
                row[i] = (row[i] + prev[i]) & 0xFF
        elif ftype == 3:
            for i in range(bpp):
                row[i] = (row[i] + (prev[i] >> 1)) & 0xFF
            for i in range(bpp, stride):
                row[i] = (row[i] + ((row[i - bpp] + prev[i]) >> 1)) & 0xFF
        elif ftype == 4:
            for i in range(bpp):
                row[i] = (row[i] + prev[i]) & 0xFF
            for i in range(bpp, stride):
                row[i] = (row[i] + _paeth(row[i - bpp], prev[i], prev[i - bpp])) & 0xFF
        else:
            raise ValueError(f"PNG filter type khong hop le: {ftype}")

        prev = row
        dst_off = y * width * 4
        if bpp == 4:
            out[dst_off:dst_off + stride] = row
        else:
            j = dst_off
            for i in range(0, stride, 3):
                out[j] = row[i]
                out[j + 1] = row[i + 1]
                out[j + 2] = row[i + 2]
                out[j + 3] = 255
                j += 4

    return width, height, out


def _png_chunk(ctype, payload):
    crc = zlib.crc32(ctype)
    crc = zlib.crc32(payload, crc) & 0xFFFFFFFF
    return struct.pack(">I", len(payload)) + ctype + payload + struct.pack(">I", crc)


def write_png_rgba(path, width, height, rgba_bytes):
    """Ghi PNG 8-bit RGBA tu bytearray (width * height * 4)."""
    stride = width * 4
    raw = bytearray(height * (1 + stride))
    for y in range(height):
        dst = y * (1 + stride)
        raw[dst] = 0  # filter None
        src = y * stride
        raw[dst + 1:dst + 1 + stride] = rgba_bytes[src:src + stride]

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw), level=9)
    png_data = (
        b"\x89PNG\r\n\x1a\n"
        + _png_chunk(b"IHDR", ihdr)
        + _png_chunk(b"IDAT", idat)
        + _png_chunk(b"IEND", b"")
    )
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(png_data)


# ---------------------------------------------------------------------------
# Color helpers & morphological / connected-component utilities
# ---------------------------------------------------------------------------

def lum(r, g, b):
    return 0.299 * r + 0.587 * g + 0.114 * b


def is_red_cape(r, g, b):
    """Phat hien pixel ao choang do tham (nghiem ngat hon crimson_mask de 0 pixel do lot vao)."""
    return (r > b + 15) and (r > g + 20)


def dilate_mask(mask, w, h, iters=1):
    cur = bytearray(mask)
    for _ in range(iters):
        nxt = bytearray(cur)
        for y in range(h):
            y0 = 0 if y == 0 else y - 1
            y1 = h - 1 if y == h - 1 else y + 1
            for x in range(w):
                if cur[y * w + x]:
                    continue
                x0 = 0 if x == 0 else x - 1
                x1 = w - 1 if x == w - 1 else x + 1
                found = False
                for ny in range(y0, y1 + 1):
                    row_off = ny * w
                    for nx in range(x0, x1 + 1):
                        if cur[row_off + nx]:
                            found = True
                            break
                    if found:
                        break
                if found:
                    nxt[y * w + x] = 1
        cur = nxt
    return cur


def filter_components(mask, w, h, bridge_iters=1, min_area=20, keep_ratio=0.0):
    """Giu cac thanh phan lien thong du lon (noi khe nho bang bridge_iters)."""
    bridged = dilate_mask(mask, w, h, bridge_iters) if bridge_iters > 0 else mask
    labels = [0] * (w * h)
    comp_areas = []
    cid = 0

    for y in range(h):
        row_off = y * w
        for x in range(w):
            idx = row_off + x
            if bridged[idx] and labels[idx] == 0:
                cid += 1
                q = deque([(x, y)])
                labels[idx] = cid
                real_area = 0
                while q:
                    cx, cy = q.popleft()
                    cidx = cy * w + cx
                    if mask[cidx]:
                        real_area += 1
                    x0 = 0 if cx == 0 else cx - 1
                    x1 = w - 1 if cx == w - 1 else cx + 1
                    y0 = 0 if cy == 0 else cy - 1
                    y1 = h - 1 if cy == h - 1 else cy + 1
                    for ny in range(y0, y1 + 1):
                        noff = ny * w
                        for nx in range(x0, x1 + 1):
                            nidx = noff + nx
                            if bridged[nidx] and labels[nidx] == 0:
                                labels[nidx] = cid
                                q.append((nx, ny))
                comp_areas.append(real_area)

    if not comp_areas:
        return bytearray(w * h)

    max_area = max(comp_areas)
    thresh = max(min_area, int(max_area * keep_ratio))
    keep = {i + 1 for i, a in enumerate(comp_areas) if a >= thresh}

    out = bytearray(w * h)
    for i in range(w * h):
        if mask[i] and labels[i] in keep:
            out[i] = 1
    return out


# ---------------------------------------------------------------------------
# Frame definitions: 5 real white/purple slash frames from knight_red_cape.png
# ---------------------------------------------------------------------------

def _extract_crop_mask(src_w, src_h, rgba, box, pixel_pred, bridge_iters=1, min_area=25, keep_ratio=0.12):
    x0, y0, x1, y1 = box
    x0 = max(0, x0)
    y0 = max(0, y0)
    x1 = min(src_w, x1)
    y1 = min(src_h, y1)
    cw, ch = x1 - x0, y1 - y0
    mask = bytearray(cw * ch)

    for ly in range(ch):
        sy = y0 + ly
        src_row = sy * src_w * 4
        dst_row = ly * cw
        for lx in range(cw):
            sx = x0 + lx
            off = src_row + sx * 4
            r = rgba[off]
            g = rgba[off + 1]
            b = rgba[off + 2]
            a = rgba[off + 3]
            if a == 0:
                continue
            if is_red_cape(r, g, b):
                continue
            if pixel_pred(sx, sy, r, g, b, a):
                mask[dst_row + lx] = 1

    mask = filter_components(mask, cw, ch, bridge_iters=bridge_iters, min_area=min_area, keep_ratio=keep_ratio)
    return x0, y0, cw, ch, mask


def build_frame_specs():
    """Tra ve 5 frame noi tiep huong PHAI, tach 100% pixel that tu knight_red_cape.png."""

    # Frame 0: Khoi cung trang-tim (Row 3, Combo 2 f2: vet chem mo dau phia tren-phai)
    def pred_f0(sx, sy, r, g, b, a):
        if a < 110:
            return False
        if sy >= 398:
            return False
        if sx >= 1202 and sy >= 382:
            # Loai mu/vai hiep si, chi giu phan vet chem rat sang neu cham nhe
            return lum(r, g, b) >= 155 and b >= r - 6
        if sx >= 1175 and sy >= 390:
            return False
        l = lum(r, g, b)
        return l >= 98 and b >= r - 8

    # Frame 1: Vong cung chem lon sac net (Row 3, Combo 1 f7)
    def pred_f1(sx, sy, r, g, b, a):
        if a < 115:
            return False
        # Loai sach hop than hiep si (mu, ao choang do, giap, chan) nam ben trong long cung
        if 720 <= sx <= 804 and 377 <= sy <= 462:
            return False
        # Loai luoi kiem toi nam trong vung giao
        if 790 <= sx <= 822 and 430 <= sy <= 460 and lum(r, g, b) < 140:
            return False
        l = lum(r, g, b)
        return (l >= 86 and b >= r - 10) or (b >= g + 12 and b >= r - 8 and l >= 56)

    # Frame 2: Cung chem nang trang-tim day (Row 3, Combo 2 f3)
    def pred_f2(sx, sy, r, g, b, a):
        if a < 115:
            return False
        # Loai sach hop than hiep si cui ben trai
        if 1278 <= sx <= 1356 and 392 <= sy <= 474:
            return False
        if sx < 1340 and sy > 448:
            return False
        l = lum(r, g, b)
        return (l >= 86 and b >= r - 10) or (b >= g + 12 and b >= r - 8 and l >= 58)

    # Frame 3: Cung tim dam ruc ro (Row 5, Skill - Dark Leap f0)
    def pred_f3(sx, sy, r, g, b, a):
        if a < 95:
            return False
        # Loai sach hiep si dang nhay + vet gio phia tren-trai (tach roi hoan toan khoi cung tim)
        if sx < 648 and sy < 770:
            return False
        l = lum(r, g, b)
        return (b >= g + 10 and b >= r - 12) or (l >= 115 and b >= r - 10)

    # Frame 4: Tan nang luong tim (Row 6, Effects / Extra #1 — khong co nhan vat)
    def pred_f4(sx, sy, r, g, b, a):
        if a < 95:
            return False
        l = lum(r, g, b)
        return (b >= g + 6 and b >= r - 12) or (l >= 105 and b >= r - 10)

    return [
        {
            "name": "f0_combo2_init",
            "box": (1145, 352, 1255, 405),
            "pred": pred_f0,
            "anchor_src": (1168.0, 412.0),   # dat vet khoi cung o goc tren-phai pivot
            "scale": SCALE,
            "bridge": 2,
            "min_area": 12,
            "keep_ratio": 0.10,
        },
        {
            "name": "f1_combo1_crescent",
            "box": (692, 352, 898, 478),
            "pred": pred_f1,
            "anchor_src": (765.0, 418.0),    # tam than hiep si combo1 f7 -> PIVOT
            "scale": SCALE,
            "bridge": 2,
            "min_area": 40,
            "keep_ratio": 0.15,
        },
        {
            "name": "f2_combo2_heavy",
            "box": (1280, 352, 1422, 476),
            "pred": pred_f2,
            "anchor_src": (1320.0, 418.0),   # tam than hiep si combo2 f3 -> PIVOT
            "scale": SCALE,
            "bridge": 2,
            "min_area": 40,
            "keep_ratio": 0.15,
        },
        {
            "name": "f3_dark_leap_purple",
            "box": (548, 684, 712, 816),
            "pred": pred_f3,
            "anchor_src": (612.0, 748.0),    # tam hiep si dark leap -> PIVOT
            "scale": SCALE,
            "bridge": 2,
            "min_area": 40,
            "keep_ratio": 0.15,
        },
        {
            "name": "f4_fx_purple_dissipate",
            "box": (932, 860, 1054, 995),
            "pred": pred_f4,
            "anchor_src": (954.0, 926.0),    # tan nang luong nam ngay vung impact phia truoc pivot
            "scale": SCALE,
            "bridge": 2,
            "min_area": 20,
            "keep_ratio": 0.08,
        },
    ]


# ---------------------------------------------------------------------------
# Area-average (BOX) downscaling with premultiplied alpha -> crisp 0/255
# ---------------------------------------------------------------------------

def render_frame_box(src_w, rgba, x0, y0, cw, ch, mask, anchor_sx, anchor_sy, scale):
    """Thu nho bang trung binh dien tich (khong halo), ep alpha 0 hoac 255."""
    out = bytearray(FW * FH * 4)
    inv_s = 1.0 / scale

    for dy in range(FH):
        sy0 = anchor_sy + (dy - PIVOT_Y) * inv_s
        sy1 = anchor_sy + (dy + 1 - PIVOT_Y) * inv_s
        iy0 = max(y0, int(math.floor(sy0)))
        iy1 = min(y0 + ch, int(math.ceil(sy1)))
        if iy0 >= iy1:
            continue

        dst_row = dy * FW * 4
        for dx in range(FW):
            sx0 = anchor_sx + (dx - PIVOT_X) * inv_s
            sx1 = anchor_sx + (dx + 1 - PIVOT_X) * inv_s
            ix0 = max(x0, int(math.floor(sx0)))
            ix1 = min(x0 + cw, int(math.ceil(sx1)))
            if ix0 >= ix1:
                continue

            area_total = (sx1 - sx0) * (sy1 - sy0)
            cov = 0.0
            r_sum = 0.0
            g_sum = 0.0
            b_sum = 0.0

            for iy in range(iy0, iy1):
                wy = min(iy + 1.0, sy1) - max(float(iy), sy0)
                if wy <= 0.0:
                    continue
                m_row = (iy - y0) * cw
                src_row = iy * src_w * 4
                for ix in range(ix0, ix1):
                    if not mask[m_row + (ix - x0)]:
                        continue
                    wx = min(ix + 1.0, sx1) - max(float(ix), sx0)
                    if wx <= 0.0:
                        continue
                    w = wx * wy
                    off = src_row + ix * 4
                    cov += w
                    r_sum += w * rgba[off]
                    g_sum += w * rgba[off + 1]
                    b_sum += w * rgba[off + 2]

            if cov >= COVER_T * area_total and cov > 1e-6:
                r = max(0, min(255, int(round(r_sum / cov))))
                g = max(0, min(255, int(round(g_sum / cov))))
                b = max(0, min(255, int(round(b_sum / cov))))
                if is_red_cape(r, g, b):
                    continue
                doff = dst_row + dx * 4
                out[doff] = r
                out[doff + 1] = g
                out[doff + 2] = b
                out[doff + 3] = 255

    return out


def frame_stats(buf):
    min_x, min_y = FW, FH
    max_x, max_y = -1, -1
    solid = 0
    semi = 0
    red_cnt = 0
    edge_cnt = 0
    for y in range(FH):
        row_off = y * FW * 4
        for x in range(FW):
            off = row_off + x * 4
            a = buf[off + 3]
            if a == 0:
                continue
            if a != 255:
                semi += 1
            solid += 1
            if x < min_x:
                min_x = x
            if x > max_x:
                max_x = x
            if y < min_y:
                min_y = y
            if y > max_y:
                max_y = y
            if x == 0 or x == FW - 1 or y == 0 or y == FH - 1:
                edge_cnt += 1
            if is_red_cape(buf[off], buf[off + 1], buf[off + 2]):
                red_cnt += 1
    return {
        "solid": solid,
        "semi": semi,
        "red": red_cnt,
        "edge": edge_cnt,
        "bbox": (min_x, min_y, max_x, max_y) if solid > 0 else None,
    }


def shift_frame(buf, dx, dy):
    if dx == 0 and dy == 0:
        return buf
    out = bytearray(FW * FH * 4)
    for y in range(FH):
        ny = y + dy
        if ny < 0 or ny >= FH:
            continue
        src_row = y * FW * 4
        dst_row = ny * FW * 4
        for x in range(FW):
            nx = x + dx
            if nx < 0 or nx >= FW:
                continue
            so = src_row + x * 4
            if buf[so + 3] == 0:
                continue
            do = dst_row + nx * 4
            out[do:do + 4] = buf[so:so + 4]
    return out


def clamp_safe_margin(buf):
    st = frame_stats(buf)
    if not st["bbox"]:
        return buf
    min_x, min_y, max_x, max_y = st["bbox"]
    dx = 0
    dy = 0
    if min_x < SAFE_MARGIN:
        dx = SAFE_MARGIN - min_x
    elif max_x > FW - 1 - SAFE_MARGIN:
        dx = (FW - 1 - SAFE_MARGIN) - max_x
    if min_y < SAFE_MARGIN:
        dy = SAFE_MARGIN - min_y
    elif max_y > FH - 1 - SAFE_MARGIN:
        dy = (FH - 1 - SAFE_MARGIN) - max_y
    return shift_frame(buf, dx, dy)


def compose_horizontal_sheet(frames):
    n = len(frames)
    sheet_w = FW * n
    sheet = bytearray(sheet_w * FH * 4)
    for i, f in enumerate(frames):
        x_off = i * FW * 4
        for y in range(FH):
            src = y * FW * 4
            dst = y * sheet_w * 4 + x_off
            sheet[dst:dst + FW * 4] = f[src:src + FW * 4]
    return sheet_w, FH, sheet


def main():
    if not os.path.isfile(SRC_PNG):
        print(f"LOI: Khong tim thay sheet goc: {SRC_PNG}", file=sys.stderr)
        return 1

    print(f"Doc sheet goc: {SRC_PNG}")
    src_w, src_h, rgba = read_png_rgba(SRC_PNG)
    print(f"  Kich thuoc goc: {src_w}x{src_h} (RGBA)")

    specs = build_frame_specs()
    frames = []
    ok = True

    for idx, sp in enumerate(specs):
        x0, y0, cw, ch, mask = _extract_crop_mask(
            src_w, src_h, rgba, sp["box"], sp["pred"],
            bridge_iters=sp["bridge"], min_area=sp["min_area"], keep_ratio=sp["keep_ratio"],
        )
        src_pixels = sum(mask)
        ax, ay = sp["anchor_src"]
        buf = render_frame_box(src_w, rgba, x0, y0, cw, ch, mask, ax, ay, sp["scale"])
        buf = clamp_safe_margin(buf)
        st = frame_stats(buf)
        print(
            f"  Frame {idx} [{sp['name']}]: src_px={src_pixels}, out_px={st['solid']}, "
            f"bbox={st['bbox']}, edge={st['edge']}, red={st['red']}, semi_alpha={st['semi']}"
        )
        if st["solid"] == 0 or st["edge"] > 0 or st["red"] > 0 or st["semi"] > 0:
            ok = False
        frames.append(buf)

    sheet_w, sheet_h, sheet = compose_horizontal_sheet(frames)
    write_png_rgba(OUT_PNG, sheet_w, sheet_h, sheet)

    meta = {
        "image": "purple_impact.png",
        "frame_size": [FW, FH],
        "pivot": [PIVOT_X, PIVOT_Y],
        "frames": len(frames),
        "fps": FPS,
        "loop": False,
        "animations": {
            "purple_impact": {
                "image": "purple_impact.png",
                "row": 0,
                "col_start": 0,
                "frames": len(frames),
                "fps": FPS,
                "loop": False,
            }
        },
    }
    os.makedirs(OUT_DIR, exist_ok=True)
    with open(OUT_JSON, "w", encoding="utf-8") as f:
        json.dump(meta, f, indent=2)
        f.write("\n")

    print(f"Da ghi PNG : {OUT_PNG} ({sheet_w}x{sheet_h}, {len(frames)} frames x {FW}x{FH})")
    print(f"Da ghi JSON: {OUT_JSON}")
    if not ok:
        print("CANH BAO: Co frame chua dat kiem tra (rong / cham mep / do / alpha ban trong suot)!", file=sys.stderr)
        return 2
    print("OK: Tat ca 5 frame sach 100% (alpha 0/255, 0 pixel do, 0 cham mep).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
