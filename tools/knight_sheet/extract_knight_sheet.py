#!/usr/bin/env python3
"""Tach frame hiep si ao choang do tu sheet goc -> sheet game (104x64, alpha 0/255).

Nguon : godot/art/knight_red_cape.png
        (alpha mem khap anh: nhan vat ~ alpha>=128, suong/hao quang alpha 1..15).
Dich  : godot/art/knight/<anim>.png -- CHI cac sheet co khung trong sheet goc.
        combo4-6, slide, plunge, parry, execution, charge, ledge_grab,
        wall_climb, prayer_cast KHONG co trong sheet goc -> tool nay khong dung toi.

Quy trinh moi frame:
  1. nguong alpha >= 128 (bo suong), loai chu nhan (label) cua sheet
  2. gan thanh phan lien thong cho frame (frame nao chiem nhieu pixel nhat)
  3. loai hieu ung: vang chem lavender (opening hinh thai hoc) + vung khoi tim (dash)
  4. thu nho bang trung binh dien tich (khong halo), ep alpha 0/255
  5. can theo duong dat chung: got chan (giap toi thap nhat) -> y=59, than -> x=52

Chay:
  python3 tools/knight_sheet/extract_knight_sheet.py --debug DIR      # chi xem thu
  python3 tools/knight_sheet/extract_knight_sheet.py --write          # ghi PNG vao godot/art/knight/
"""
import argparse
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "godot", "art", "knight_red_cape.png")
OUT_DIR = os.path.join(ROOT, "godot", "art", "knight")

FW, FH = 104, 64
PIVOT_X, GROUND_Y = 52, 59        # knight_red_cape.json: pivot [52,59]
ALPHA_T = 128                     # nguong tach nhan vat khoi suong
SRC_W, SRC_H = 242, 149           # vung nguon moi frame -> 104x64 (ti le ~0.43, giu kich thuoc nhan vat hien tai)
COVER_T = 0.5                     # do phu toi thieu de pixel dich thanh dac

# Nhan chu: thanh phan cao <= 24px va day (bbox bottom) <= gia tri nay thi bo
LABEL_BOTTOM = {1: 44, 2: 198, 3: 350, 4: 512, 5: 670, 6: 855}
BAND = {1: (46, 150), 2: (186, 312), 3: (352, 478), 4: (528, 640), 5: (684, 812), 6: (852, 1012)}

# name, row, frame x-ranges (inclusive, "vung so huu"), sequence (chi so frame nguon -> frame game)
ANIMS = [
    ("idle", 1, [(34, 95), (129, 202), (233, 288), (315, 355), (384, 446)], [0, 1, 2, 3, 4, 3, 2, 1]),
    ("walk", 1, [(483, 554), (578, 632), (653, 700), (724, 779), (802, 851), (871, 915), (930, 981)], list(range(7))),
    ("run", 1, [(1023, 1096), (1118, 1188), (1204, 1276), (1300, 1374), (1395, 1484)], list(range(5))),
    ("jump", 2, [(24, 94), (129, 170), (203, 257), (276, 319), (351, 413)], list(range(5))),
    ("fall", 2, [(434, 506), (531, 577), (607, 665), (691, 747)], list(range(4))),
    ("dash", 2, [(793, 880), (910, 993), (1013, 1166), (1167, 1241), (1258, 1380), (1405, 1489)], list(range(6))),
    ("combo1", 3, [(30, 100), (120, 195), (205, 262), (310, 372), (412, 472), (512, 592), (598, 705), (735, 805)], list(range(8))),
    ("combo2", 3, [(912, 1065), (1075, 1165), (1180, 1262), (1281, 1405), (1415, 1496)], list(range(5))),
    ("combo3", 4, [(29, 113), (146, 233), (265, 362), (385, 450), (467, 597)], list(range(5))),
    ("air_attack", 4, [(642, 707), (723, 803), (806, 880), (901, 982)], list(range(4))),
    ("hurt", 5, [(965, 1027), (1057, 1111), (1127, 1175)], list(range(3))),
    ("die", 5, [(1211, 1271), (1289, 1331), (1352, 1422), (1439, 1519)], list(range(4))),
    ("interact", 6, [(402, 471), (499, 559), (579, 638)], list(range(3))),
    ("injured_recover", 6, [(666, 744), (751, 816), (830, 883)], list(range(3))),
]

# Loai hieu ung chem lavender (vang trang lon). (anim, frame_nguon)
CRESCENT = {("combo1", 7), ("combo2", 2), ("combo2", 3)}
# Vet chem mong phia truoc tay (loai pixel sang trong hop, toa do sheet goc)
TRAIL_CUT = {("combo2", 2): (1155, 345, 1203, 400)}
# Vung xoa moi pixel khong phai giap toi (lum<75) / khong do tham: phan vang chem con sot
FX_BOX = {("combo2", 3): (1343, 340, 1420, 470), ("combo1", 7): (790, 340, 900, 480)}
# Cac vung khoi/vet mo can xoa (toa do sheet goc): (anim, frame) -> list[(x0,y0,x1,y1)] (khong xoa pixel do tham)
SMOKE_RECTS = {
    ("dash", 0): [(790, 225, 826, 305), (826, 225, 862, 250)],
    ("dash", 2): [(1010, 225, 1064, 305), (1064, 225, 1112, 262)],
}
# Vet tim phia tren duong chan o dash f3: xoa pixel khong do tham nam tren duong thang nay
SMOKE_ABOVE_LINE = {("dash", 2): ((1066, 299), (1125, 256), 8, 1112)}


def lum(rgb):
    return 0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]


def crimson_mask(rgb):
    return (rgb[..., 0] > rgb[..., 2] + 25) & (rgb[..., 0] > rgb[..., 1] + 30)


def load_source(path=SRC):
    im = np.array(Image.open(path).convert("RGBA"))
    return im[..., :3].astype(np.float32), im[..., 3]


def row_components(mask, rgb, row):
    y0, y1 = BAND[row]
    sub = mask[y0:y1]
    lab, n = ndi.label(sub, structure=np.ones((3, 3)))
    objs = ndi.find_objects(lab)
    keep = np.zeros(n + 1, bool)
    for i, sl in enumerate(objs, start=1):
        h = sl[0].stop - sl[0].start
        bottom = y0 + sl[0].stop - 1
        area = int((lab[sl] == i).sum())
        if h <= 24 and bottom <= LABEL_BOTTOM[row]:
            continue                      # chu nhan
        if area < 4:
            continue
        keep[i] = True
    return lab, keep, y0


def assign_frames(lab, keep, y0, ranges, report, name):
    """Moi thanh phan -> frame co nhieu pixel nhat trong vung so huu (hoac gan nhat)."""
    n = len(ranges)
    out = [np.zeros(lab.shape, bool) for _ in range(n)]
    ids = np.nonzero(keep)[0]
    xs_all = np.arange(lab.shape[1])
    for i in ids:
        comp = lab == i
        cols = comp.sum(0)
        cnt = [int(cols[a:b + 1].sum()) for (a, b) in ranges]
        if max(cnt) == 0:
            # manh roi (vet chem, kiem roi): chi nhan neu nam sat vung cua animation nay
            nzc = np.nonzero(cols)[0]
            lo, hi = int(nzc.min()), int(nzc.max())
            if hi < ranges[0][0] - 6 or lo > ranges[-1][1] + 6:
                continue
            cx = float((cols * xs_all).sum() / cols.sum())
            j = int(np.argmin([abs(cx - (a + b) / 2) for (a, b) in ranges]))
        else:
            j = int(np.argmax(cnt))
            nz = [c for c in cnt if c > 0.25 * max(cnt) and c > 40]
            if len(nz) > 1:
                report.append(f"  [merge] {name}: thanh phan dinh {len(nz)} frame {cnt}")
        out[j] |= comp
    return out


def remove_crescent(m, rgb, cut=None, ox=0, oy=0):
    """Vang chem lavender: pixel sang vua, it bao hoa, day >4px -> bo (luoi kiem mong con lai)."""
    l = lum(rgb)
    sat = rgb.max(-1) - rgb.min(-1)
    light = m & (l >= 88) & (sat < 95) & (rgb[..., 2] >= rgb[..., 0] - 6)
    seeds = ndi.binary_opening(light, structure=np.ones((5, 5), bool))
    eff = ndi.binary_dilation(seeds, structure=np.ones((3, 3), bool), iterations=7) & light
    m = m & ~eff
    if cut:
        x0, y0, x1, y1 = cut
        sl = (slice(max(y0 - oy, 0), max(y1 - oy, 0)), slice(max(x0 - ox, 0), max(x1 - ox, 0)))
        m[sl] &= ~light[sl]
    return m


def apply_smoke(m, rgb, key, ox, oy):
    crim = crimson_mask(rgb)
    lit = lum(rgb) >= 105
    prot = crim | lit
    for (x0, y0, x1, y1) in SMOKE_RECTS.get(key, []):
        sl = (slice(max(y0 - oy, 0), max(y1 - oy, 0)), slice(max(x0 - ox, 0), max(x1 - ox, 0)))
        m[sl] &= prot[sl]
    if key in SMOKE_ABOVE_LINE:
        (xa, ya), (xb, yb), margin, xmax = SMOKE_ABOVE_LINE[key]
        h, w = m.shape
        yy, xx = np.mgrid[0:h, 0:w]
        X, Y = xx + ox, yy + oy
        line_y = ya + (yb - ya) * (X - xa) / (xb - xa)
        cut = (Y < line_y - margin) & (X < xmax)
        m &= ~(cut & ~prot)
    return m


def drop_specks(m, min_area=10, reach=2):
    lab, n = ndi.label(ndi.binary_dilation(m, structure=np.ones((3, 3), bool), iterations=reach),
                       structure=np.ones((3, 3), bool))
    if n <= 1:
        return m
    sizes = ndi.sum(m, lab, index=np.arange(1, n + 1))
    big = 1 + int(np.argmax(sizes))
    out = np.zeros_like(m)
    for i in range(1, n + 1):
        if i == big or sizes[i - 1] >= max(min_area, 0.25 * sizes[big - 1]):
            out |= m & (lab == i)
    return out


def body_refs(m, rgb):
    """(anchor_x, bottom_y) trong toa do cuc bo cua crop: than = x trung binh giap toi 55% duoi, chan = giap toi thap nhat."""
    l = lum(rgb)
    arm = m & (l < 112) & ~crimson_mask(rgb)
    ys, xs = np.nonzero(arm)
    if len(ys) < 20:
        ys, xs = np.nonzero(m)
    bottom = int(ys.max())
    top = int(np.nonzero(m)[0].min())
    sel = ys >= top + 0.45 * (bottom - top)
    ax = float(np.mean(xs[sel])) if sel.any() else float(np.mean(xs))
    return ax, bottom


def scale_to_canvas(m, rgb, ax, bottom):
    """Thu nho SCALE bang trung binh dien tich, dat (ax,bottom) -> (PIVOT_X, GROUND_Y)."""
    sw, sh = SRC_W, SRC_H                     # vung nguon 242x149 -> 104x64 (ti le ~0.43 dong nhat)
    ox = int(round(ax - PIVOT_X * sw / FW))
    oy = int(round(bottom - GROUND_Y * sh / FH))
    big = np.zeros((sh, sw), np.float32)
    col = np.zeros((sh, sw, 3), np.float32)
    h, w = m.shape
    ys0, xs0 = max(oy, 0), max(ox, 0)
    ys1, xs1 = min(oy + sh, h), min(ox + sw, w)
    if ys1 > ys0 and xs1 > xs0:
        sub_m = m[ys0:ys1, xs0:xs1]
        big[ys0 - oy:ys1 - oy, xs0 - ox:xs1 - ox] = sub_m
        col[ys0 - oy:ys1 - oy, xs0 - ox:xs1 - ox] = rgb[ys0:ys1, xs0:xs1] * sub_m[..., None]
    size = (FW, FH)
    cov = np.array(Image.fromarray(big).resize(size, Image.BOX))
    out = np.zeros((FH, FW, 4), np.uint8)
    prem = [np.array(Image.fromarray(np.ascontiguousarray(col[..., c])).resize(size, Image.BOX)) for c in range(3)]
    solid = cov >= COVER_T
    for c in range(3):
        v = np.where(cov > 1e-6, prem[c] / np.maximum(cov, 1e-6), 0)
        out[..., c] = np.clip(np.round(v), 0, 255).astype(np.uint8)
    out[..., 3] = np.where(solid, 255, 0).astype(np.uint8)
    out[~solid, :3] = 0
    edges = [n for n, v in (("tren", solid[0]), ("duoi", solid[-1]), ("trai", solid[:, 0]), ("phai", solid[:, -1])) if v.any()]
    return out, ",".join(edges)


def extract_all(src_path=SRC):
    rgb, a = load_source(src_path)
    mask = a >= ALPHA_T
    results, report = {}, []
    row_cache = {}
    for name, row, ranges, seq in ANIMS:
        if row not in row_cache:
            row_cache[row] = row_components(mask, rgb, row)
        lab, keep, y0 = row_cache[row]
        frames = assign_frames(lab, keep, y0, ranges, report, name)
        procd = []
        for k, fm in enumerate(frames):
            ys, xs = np.nonzero(fm)
            if len(ys) == 0:
                report.append(f"  [empty] {name} frame {k}")
                procd.append(None)
                continue
            pad = 6
            ox, oy = max(int(xs.min()) - pad, 0), int(ys.min()) - pad + y0
            oy = max(oy, 0)
            x1 = int(xs.max()) + pad + 1
            y1 = int(ys.max()) + pad + 1 + y0
            m = np.zeros((y1 - oy, x1 - ox), bool)
            m[(ys + y0 - oy), (xs - ox)] = True
            crgb = rgb[oy:y1, ox:x1]
            if (name, k) in CRESCENT:
                m = remove_crescent(m, crgb, TRAIL_CUT.get((name, k)), ox, oy)
            if (name, k) in FX_BOX:
                bx0, by0, bx1, by1 = FX_BOX[(name, k)]
                sl = (slice(max(by0 - oy, 0), max(by1 - oy, 0)), slice(max(bx0 - ox, 0), max(bx1 - ox, 0)))
                keep = (lum(crgb) < 75) | crimson_mask(crgb)
                m[sl] &= keep[sl]
            m = apply_smoke(m, crgb, (name, k), ox, oy)
            m = drop_specks(m)
            ax, bottom = body_refs(m, crgb)
            img, clipped = scale_to_canvas(m, crgb, ax, bottom)
            if clipped:
                report.append(f"  [clip] {name} frame {k} cham mep {clipped}")
            procd.append(img)
        results[name] = [procd[i] for i in seq]
    return results, report


def compose_sheet(frames):
    sheet = np.zeros((FH, FW * len(frames), 4), np.uint8)
    for i, f in enumerate(frames):
        sheet[:, i * FW:(i + 1) * FW] = f
    return Image.fromarray(sheet, "RGBA")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--debug", default=None, help="thu muc xuat anh xem thu (khong ghi vao game)")
    ap.add_argument("--write", action="store_true", help="ghi PNG vao godot/art/knight/")
    ap.add_argument("--src", default=SRC)
    args = ap.parse_args()
    res, report = extract_all(args.src)
    print("\n".join(report) if report else "khong co canh bao")
    for name, frames in res.items():
        if any(f is None for f in frames):
            print("THIEU frame:", name)
            return 1
        sheet = compose_sheet(frames)
        if args.debug:
            os.makedirs(args.debug, exist_ok=True)
            sheet.save(os.path.join(args.debug, name + ".png"))
        if args.write:
            sheet.save(os.path.join(OUT_DIR, name + ".png"))
        print(f"{name}: {len(frames)} frame -> {sheet.size}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
