#!/usr/bin/env python3
"""d76:swiftui phase-robust edge metric per real-header element: the mean number of pixels strictly between pure red
(r >= 230) and black (r <= 25) in each monotone transition along rows and columns. A crisp edge has at most one partial
pixel at any sub-pixel phase (<= ~1); a bilinear-magnified bitmap edge spreads over ~s pixels and more for AA'd glyphs.
usage: ramp.py a.png [b.png ...]"""
import sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import realmeter as rm  # noqa: E402
def ramp_counts(rch):
    out = []
    for img in (rch, rch.T):
        for line in img:
            n = len(line); i = 0; last = None; lastk = None
            while i < n:
                k = "h" if line[i] >= 230 else ("l" if line[i] <= 25 else None)
                if k:
                    if lastk and k != lastk and i - last <= 12:
                        seg = line[last:i + 1]
                        if np.all(np.diff(seg) <= 0) or np.all(np.diff(seg) >= 0):
                            out.append(i - last - 1)
                    last, lastk = i, k
                i += 1
    return np.array(out)
for f in sys.argv[1:]:
    m = rm.measure(f); a = rm.load(f); row = []
    for e in m["elements"]:
        x0, y0, x1, y1 = [int(round(v * 3)) for v in e["bbox_pt"]]
        c = ramp_counts(a[y0 - 3:y1 + 3, x0 - 3:x1 + 3, 0])
        row.append("%s %.2f" % (e["name"][:6], c.mean() if len(c) else -1))
    print("%-22s " % os.path.basename(f) + " | ".join(row))
