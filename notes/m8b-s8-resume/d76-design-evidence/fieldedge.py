#!/usr/bin/env python3
"""d76:design: platform-view text meter. Black text on the white TextField background inside the seam lab's red header.
10-90 % white->black edge widths along rows (h) and columns (v); stems = crossings stable over neighbouring scanlines.
usage: fieldedge.py a.png [b.png ...]   (ratios against the first)"""
import sys
import numpy as np
from PIL import Image
HI, LO = 230.0, 40.0
def crossings(v):
    out, last_ext, last_kind = [], None, None
    for i in range(len(v)):
        kind = "h" if v[i] >= HI else ("l" if v[i] <= LO else None)
        if not kind: continue
        if last_kind and kind != last_kind and i - last_ext <= 10:
            seg = v[last_ext:i + 1]
            mono = np.all(np.diff(seg) <= 0) if last_kind == "h" else np.all(np.diff(seg) >= 0)
            if mono:
                def cross(level):
                    for k in range(len(seg) - 1):
                        a, b = seg[k], seg[k + 1]
                        if (a - level) * (b - level) <= 0 and a != b:
                            return last_ext + k + (a - level) / (a - b)
                c1, c2 = cross(HI), cross(LO)
                if c1 is not None and c2 is not None:
                    out.append(((c1 + c2) / 2, abs(c2 - c1), last_kind + kind))
        last_ext, last_kind = i, kind
    return out
def measure(p):
    a = np.asarray(Image.open(p).convert("RGB")).astype(np.float64)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    red = (r > 200) & (g < 70) & (b < 70)
    rows = np.where(red.mean(axis=1) > 0.25)[0]
    top, bot = int(rows.min()), int(rows.max())
    white = (r >= 235) & (g >= 235) & (b >= 235)
    white[:top] = False; white[bot + 1:] = False
    ys, xs = np.where(white)
    # the field: the white pixels' densest box (columns/rows with many white pixels)
    cols = np.where(white.sum(axis=0) > 20)[0]; rws = np.where(white.sum(axis=1) > 20)[0]
    x0, x1, y0, y1 = int(cols.min()) + 2, int(cols.max()) - 2, int(rws.min()) + 2, int(rws.max()) - 2
    lum = a[y0:y1 + 1, x0:x1 + 1].mean(axis=2)
    res = {}
    for name, img in (("h", lum), ("v", lum.T)):
        per = [crossings(img[k]) for k in range(img.shape[0])]
        allw = [c[1] for line in per for c in line]
        st = [w for k in range(1, img.shape[0] - 1) for pos, w, kd in per[k]
              if any(abs(pos - q) < 0.35 and kk == kd for q, _, kk in per[k - 1]) and any(abs(pos - q) < 0.35 and kk == kd for q, _, kk in per[k + 1])]
        res[name] = (float(np.mean(allw)) if allw else float("nan"), len(allw), float(np.mean(st)) if st else float("nan"), len(st))
    dark = (lum <= LO).sum()
    return p.split("/")[-1], (x0, y0, x1 - x0 + 1, y1 - y0 + 1), dark, res
rows = [measure(p) for p in sys.argv[1:]]
base = rows[0]
for name, box, dark, res in rows:
    print("%-22s field %4dx%-4d dark %5d | h all %.3f (n %4d, x%.2f) stem %.3f (n %3d, x%.2f) | v all %.3f (x%.2f) stem %.3f (n %3d, x%.2f)" % (
        name, box[2], box[3], dark, res["h"][0], res["h"][1], res["h"][0] / base[3]["h"][0], res["h"][2], res["h"][3], res["h"][2] / base[3]["h"][2],
        res["v"][0], res["v"][0] / base[3]["v"][0], res["v"][2], res["v"][3], res["v"][2] / base[3]["v"][2]))
