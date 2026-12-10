#!/usr/bin/env python3
"""QA 26 sheet godot/art/knight/*.png theo knight_red_cape.json (khong can Godot,
thuan Python standard library: struct + zlib, khong can numpy/PIL).
Kiem tra: kich thuoc, alpha chi 0/255, du frame, khong frame rong, lat cat col_start
dung, chan cham duong dat y=59, khong cham mep khung. Exit 1 neu co loi."""
import glob
import json
import os
import struct
import sys
import zlib

D = os.path.join(os.path.dirname(__file__), "..", "..", "godot", "art", "knight")
FW, FH, GROUND = 104, 64, 59
# animation co chu y khong dung duong dat (treo mep, leo tuong, bo nhao, nam dat, luot khong...)
NO_GROUND = {"ledge_grab", "wall_climb", "plunge", "die", "air_dash", "fall", "air_attack"}


def _paeth(a, b, c):
    p = a + b - c
    pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
    if pa <= pb and pa <= pc:
        return a
    return b if pb <= pc else c


def read_png_rgba(path):
    """Decode 8-bit RGBA (color_type=6) or RGB (color_type=2) PNG into (w, h, alpha_bytes)."""
    with open(path, "rb") as f:
        data = f.read()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"{path}: invalid PNG signature")
    pos = 8
    w = h = bit_depth = color_type = 0
    idat_parts = []
    while pos < len(data):
        length = struct.unpack(">I", data[pos:pos + 4])[0]
        tag = data[pos + 4:pos + 8]
        chunk = data[pos + 8:pos + 8 + length]
        pos += 12 + length
        if tag == b"IHDR":
            w, h, bit_depth, color_type, _comp, _filt, interlace = struct.unpack(">IIBBBBB", chunk)
            if bit_depth != 8 or color_type not in (2, 6) or interlace != 0:
                raise ValueError(f"{path}: unsupported PNG format depth={bit_depth} ct={color_type} il={interlace}")
        elif tag == b"IDAT":
            idat_parts.append(chunk)
        elif tag == b"IEND":
            break

    raw = zlib.decompress(b"".join(idat_parts))
    bpp = 4 if color_type == 6 else 3
    stride = w * bpp
    recon = bytearray(h * stride)
    src = 0
    for y in range(h):
        ftype = raw[src]
        src += 1
        row_start = y * stride
        prev_start = (y - 1) * stride
        for x in range(stride):
            val = raw[src + x]
            left = recon[row_start + x - bpp] if x >= bpp else 0
            up = recon[prev_start + x] if y > 0 else 0
            up_left = recon[prev_start + x - bpp] if (y > 0 and x >= bpp) else 0
            if ftype == 0:
                out = val
            elif ftype == 1:
                out = (val + left) & 0xFF
            elif ftype == 2:
                out = (val + up) & 0xFF
            elif ftype == 3:
                out = (val + ((left + up) >> 1)) & 0xFF
            elif ftype == 4:
                out = (val + _paeth(left, up, up_left)) & 0xFF
            else:
                raise ValueError(f"{path}: unsupported PNG filter {ftype}")
            recon[row_start + x] = out
        src += stride

    if color_type == 6:
        alpha = recon[3::4]
    else:
        alpha = bytearray(b"\xff") * (w * h)
    return w, h, alpha


def main():
    with open(os.path.join(D, "knight_red_cape.json"), encoding="utf-8") as jf:
        j = json.load(jf)
    errs, warns = [], []
    need = {}
    for k, v in j["animations"].items():
        need[v["image"]] = max(need.get(v["image"], 0), v["col_start"] + v["frames"])
        if v["row"] != 0:
            errs.append(f"{k}: row != 0")

    files = sorted(os.path.basename(p) for p in glob.glob(os.path.join(D, "*.png")))
    if len(files) != 26:
        errs.append(f"so PNG = {len(files)} (can 26)")

    total = 0
    for f in files:
        w, h, alpha = read_png_rgba(os.path.join(D, f))
        if h != FH or w % FW:
            errs.append(f"{f}: kich thuoc {w}x{h}")
            continue
        cols = w // FW
        if cols != need.get(f):
            errs.append(f"{f}: {cols} frame != JSON {need.get(f)}")
        total += cols
        bad_alpha = sorted(set(alpha) - {0, 255})
        if bad_alpha:
            errs.append(f"{f}: co pixel ban trong suot {bad_alpha[:5]}")
        for i in range(cols):
            x0 = i * FW
            max_y = -1
            touch_top = touch_bot = touch_left = touch_right = False
            for y in range(FH):
                row_slice = alpha[y * w + x0:y * w + x0 + FW]
                if any(row_slice):
                    max_y = y
                    if y == 0:
                        touch_top = True
                    if y == FH - 1:
                        touch_bot = True
                    if row_slice[0] > 0:
                        touch_left = True
                    if row_slice[-1] > 0:
                        touch_right = True
            if max_y < 0:
                errs.append(f"{f}: frame {i} rong")
                continue
            edge = [
                n for n, flag in (
                    ("tren", touch_top),
                    ("duoi", touch_bot),
                    ("trai", touch_left),
                    ("phai", touch_right),
                ) if flag
            ]
            if edge:
                warns.append(f"{f}[{i}] cham mep {','.join(edge)}")
            name = f[:-4]
            if name not in NO_GROUND and max_y not in (GROUND - 1, GROUND, GROUND + 1, GROUND + 3):
                warns.append(f"{f}[{i}] chan o y={max_y} (dat={GROUND})")

    print(f"{len(files)} file, {total} frame")
    for w_ in warns:
        print("  warn:", w_)
    for e in errs:
        print("  LOI:", e)
    print("PASS" if not errs else "FAIL")
    sys.exit(1 if errs else 0)


if __name__ == "__main__":
    main()
