#!/usr/bin/env python3
"""i28: compare the white fade over the red header (opacity = green channel) between screenshots.
usage: fadecmp.py ref.png other.png [...]   column x = 40 px; rows of the header = R > 200 and B == G (red + white mix)."""
import sys
import numpy as np
from PIL import Image


def profile(p, x=40):
    a = np.asarray(Image.open(p).convert("RGB")).astype(np.float64)
    col = a[:, x, :]
    hdr = (col[:, 0] > 200) & (np.abs(col[:, 1] - col[:, 2]) < 3)
    ys = np.where(hdr)[0]
    # largest run
    runs, s = [], ys[0]
    for u, v in zip(ys, ys[1:]):
        if v != u + 1:
            runs.append((s, u)); s = v
    runs.append((s, ys[-1]))
    top, bot = max(runs, key=lambda t: t[1] - t[0])
    return top, bot, col[top:bot + 1, 1]


ref = profile(sys.argv[1])
print("%-34s rows %4d-%4d  G@25%% %5.1f @50%% %5.1f @75%% %5.1f @95%% %5.1f" % (
    sys.argv[1].split("/")[-1][:34], ref[0], ref[1], *[ref[2][int(f * (len(ref[2]) - 1))] for f in (.25, .5, .75, .95)]))
for p in sys.argv[2:]:
    t, b, g = profile(p)
    n = min(len(g), len(ref[2]))
    d = np.abs(g[:n] - ref[2][:n])
    print("%-34s rows %4d-%4d  G@25%% %5.1f @50%% %5.1f @75%% %5.1f @95%% %5.1f | vs ref max |dG| %5.1f mean %5.2f" % (
        p.split("/")[-1][:34], t, b, *[g[int(f * (len(g) - 1))] for f in (.25, .5, .75, .95)], d.max(), d.mean()))
