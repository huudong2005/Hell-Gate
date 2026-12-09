#!/usr/bin/env python3
"""QA 25 sheet godot/art/knight/*.png theo knight_red_cape.json (khong can Godot).
Kiem tra: kich thuoc, alpha chi 0/255, du frame, khong frame rong, lat cat col_start
dung, chan cham duong dat y=59, khong cham mep khung. Exit 1 neu co loi."""
import glob, json, os, sys
import numpy as np
from PIL import Image

D = os.path.join(os.path.dirname(__file__), "..", "..", "godot", "art", "knight")
FW, FH, GROUND = 104, 64, 59
# animation co chu y khong dung duong dat (treo mep, leo tuong, bo nhao, nam dat...)
NO_GROUND = {"ledge_grab", "wall_climb", "plunge", "die"}
j = json.load(open(os.path.join(D, "knight_red_cape.json")))
errs, warns = [], []
need = {}
for k, v in j["animations"].items():
    need[v["image"]] = max(need.get(v["image"], 0), v["col_start"] + v["frames"])
    if v["row"] != 0:
        errs.append(f"{k}: row != 0")
files = sorted(os.path.basename(p) for p in glob.glob(os.path.join(D, "*.png")))
if len(files) != 25:
    errs.append(f"so PNG = {len(files)} (can 25)")
total = 0
for f in files:
    im = np.array(Image.open(os.path.join(D, f)).convert("RGBA"))
    h, w = im.shape[:2]
    a = im[..., 3]
    if h != FH or w % FW:
        errs.append(f"{f}: kich thuoc {w}x{h}")
        continue
    cols = w // FW
    if cols != need.get(f):
        errs.append(f"{f}: {cols} frame != JSON {need.get(f)}")
    total += cols
    if set(np.unique(a)) - {0, 255}:
        errs.append(f"{f}: co pixel ban trong suot {sorted(set(np.unique(a)) - {0, 255})[:5]}")
    for i in range(cols):
        fa = a[:, i * FW:(i + 1) * FW]
        if not fa.any():
            errs.append(f"{f}: frame {i} rong")
            continue
        ys = np.nonzero(fa.any(1))[0]
        edge = [n for n, v in (("tren", fa[0]), ("duoi", fa[-1]), ("trai", fa[:, 0]), ("phai", fa[:, -1])) if v.any()]
        if edge:
            warns.append(f"{f}[{i}] cham mep {','.join(edge)}")
        name = f[:-4]
        if name not in NO_GROUND and int(ys.max()) not in (GROUND - 1, GROUND, GROUND + 1, GROUND + 3):
            warns.append(f"{f}[{i}] chan o y={int(ys.max())} (dat={GROUND})")
print(f"{len(files)} file, {total} frame")
for w_ in warns:
    print("  warn:", w_)
for e in errs:
    print("  LOI:", e)
print("PASS" if not errs else "FAIL")
sys.exit(1 if errs else 0)
