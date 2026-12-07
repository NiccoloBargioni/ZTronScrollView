#!/usr/bin/env python3
"""d76:design: bands.py a.png b.png [band_px] : differing pixels per horizontal band (rows), to tell the header's region
from the content's. Prints only bands with differences, plus totals."""
import sys
import numpy as np
from PIL import Image
a = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(int)
b = np.asarray(Image.open(sys.argv[2]).convert("RGB")).astype(int)
band = int(sys.argv[3]) if len(sys.argv) > 3 else 60
if a.shape != b.shape:
    print("shape differs", a.shape, b.shape); sys.exit(1)
d = np.abs(a - b).max(axis=2)
d[:186] = 0   # status bar
tot = int((d > 0).sum())
print("%s vs %s: %d px differ, max %d" % (sys.argv[1].split('/')[-1], sys.argv[2].split('/')[-1], tot, d.max()))
for y0 in range(0, d.shape[0], band):
    n = int((d[y0:y0 + band] > 0).sum())
    if n:
        ys, xs = np.where(d[y0:y0 + band] > 0)
        print("  rows %4d-%4d: %6d px, max %3d, x %d-%d" % (y0, y0 + band - 1, n, d[y0:y0 + band].max(), xs.min(), xs.max()))
