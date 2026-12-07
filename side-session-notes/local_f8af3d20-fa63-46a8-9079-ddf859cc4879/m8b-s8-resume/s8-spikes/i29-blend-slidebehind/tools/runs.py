#!/usr/bin/env python3
"""Colour runs down a screen column of a simulator screenshot (points), with the mean RGB of each run.
usage: runs.py <png> [x_fraction=0.5] [scale=3] [y0_pt=0] [y1_pt=None]"""
import sys
from PIL import Image
import numpy as np

def name(r, g, b):
    hi = lambda v: v > 200
    lo = lambda v: v < 60
    t = (hi(r), hi(g), hi(b), lo(r), lo(g), lo(b))
    if hi(r) and hi(g) and hi(b): return "white"
    if lo(r) and lo(g) and lo(b): return "black"
    if hi(r) and hi(g) and lo(b): return "yellow"
    if hi(r) and lo(g) and hi(b): return "magenta"
    if lo(r) and hi(g) and hi(b): return "cyan"
    if hi(r) and lo(g) and lo(b): return "red"
    if lo(r) and hi(g) and lo(b): return "green"
    if lo(r) and lo(g) and hi(b): return "blue"
    return "other"

def runs(path, xf=0.5, scale=3.0, y0=0.0, y1=None):
    im = np.asarray(Image.open(path).convert("RGB")).astype(int)
    h, w, _ = im.shape
    x = min(w - 1, int(w * xf))
    a = int(y0 * scale); b = h if y1 is None else min(h, int(y1 * scale))
    out = []
    for row in range(a, b):
        r, g, bl = im[row, x]
        n = name(r, g, bl)
        if out and out[-1][0] == n:
            out[-1][2] += 1; out[-1][3].append((r, g, bl))
        else:
            out.append([n, row, 1, [(r, g, bl)]])
    res = []
    for n, row, cnt, px in out:
        m = np.mean(np.array(px), axis=0)
        res.append((n, row / scale, cnt / scale, tuple(int(round(v)) for v in m)))
    return res

if __name__ == "__main__":
    p = sys.argv[1]
    xf = float(sys.argv[2]) if len(sys.argv) > 2 else 0.5
    sc = float(sys.argv[3]) if len(sys.argv) > 3 else 3.0
    y0 = float(sys.argv[4]) if len(sys.argv) > 4 else 0.0
    y1 = float(sys.argv[5]) if len(sys.argv) > 5 else None
    for n, y, l, m in runs(p, xf, sc, y0, y1):
        if l >= 0.67:
            print(f"{n:8s} y {y:7.2f} +{l:7.2f}  rgb {m}")
