#!/usr/bin/env python3
"""d76:swiftui rest identity: pixels that differ between two lossless PNGs, whole screen and in the app region
(below the status bar, above the home indicator: y 186..2559 px on the 402 x 874 pt / 3x screens)."""
import sys
import numpy as np
from PIL import Image
def d(a, b):
    x = np.asarray(Image.open(a).convert("RGB")).astype(int); y = np.asarray(Image.open(b).convert("RGB")).astype(int)
    if x.shape != y.shape:
        return "shape %s vs %s" % (x.shape, y.shape)
    m = np.any(x != y, axis=2)
    h = x.shape[0]
    app = m[186:h - 63]
    return "%7d px (app region %7d), max |d| %3d" % (m.sum(), app.sum(), np.abs(x - y).max())
ref = sys.argv[1]
for f in sys.argv[2:]:
    print("%-36s vs %-26s %s" % (f, ref, d(f, ref)))
