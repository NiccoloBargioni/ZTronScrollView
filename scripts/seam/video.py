#!/usr/bin/env python3 -I
"""Seam ground truth from a simulator screen recording of the seam screen (magenta header #FF00FF, row 0 #00FF00).

usage: python3 -I scripts/seam/video.py <frames-dir> [--x 0.1] [--scale 3]
<frames-dir> holds PNGs extracted with
  ffmpeg -i rec.mp4 -vf "showinfo" -fps_mode passthrough <dir>/f%05d.png 2> <dir>/showinfo.txt
For every frame, scans the pixel column at x (fraction of the width) top-down for the magenta run (the header) and the
green run (row 0, 50 pt tall) and prints, in points: magenta [top, bottom), green [top, bottom), gap = green top − magenta
bottom (> 0: background between header and content) and overlap = 50 − visible green height (> 0: header over content).
Portrait frames only (the rotation frames are summarized by --rot: magenta/green adjacency per frame).
"""
import os
import re
import sys

from PIL import Image


def runs(col, pred):
    out, start = [], None
    for y, p in enumerate(col):
        if pred(p):
            if start is None:
                start = y
        elif start is not None:
            out.append((start, y))
            start = None
    if start is not None:
        out.append((start, len(col)))
    return out


def is_magenta(p):
    r, g, b = p[:3]
    return r > 200 and b > 200 and g < 80


def is_green(p):
    r, g, b = p[:3]
    return g > 200 and r < 80 and b < 80


def pts_times(d):
    path = os.path.join(d, "showinfo.txt")
    if not os.path.exists(path):
        return {}
    t = {}
    for line in open(path):
        m = re.search(r" n:\s*(\d+) .*pts_time:([0-9.]+)", line)
        if m:
            t[int(m.group(1)) + 1] = float(m.group(2))
    return t


def main():
    d = sys.argv[1]
    xf = float(sys.argv[sys.argv.index("--x") + 1]) if "--x" in sys.argv else 0.1
    scale = float(sys.argv[sys.argv.index("--scale") + 1]) if "--scale" in sys.argv else 3.0
    times = pts_times(d)
    files = sorted(f for f in os.listdir(d) if f.endswith(".png"))
    prev = None
    for i, f in enumerate(files, 1):
        im = Image.open(os.path.join(d, f)).convert("RGB")
        w, h = im.size
        x = int(w * xf)
        px = im.load()
        col = [px[x, y] for y in range(h)]
        mg = [r for r in runs(col, is_magenta) if r[1] - r[0] > 6]
        gr = [r for r in runs(col, is_green) if r[1] - r[0] > 2]
        if not mg or not gr:
            line = f"{f} t={times.get(i, -1):.3f} magenta={mg[:1]} green={gr[:1]}"
        else:
            m0, m1 = mg[0]
            g0, g1 = gr[0]
            gap = (g0 - m1) / scale
            over = 50 - (g1 - g0) / scale
            line = (f"{f} t={times.get(i, -1):8.3f} magenta=[{m0/scale:7.2f},{m1/scale:7.2f}) green=[{g0/scale:7.2f},{g1/scale:7.2f}) "
                    f"gap={gap:6.2f} overlap={over:6.2f}")
        key = line.split(" ", 2)[2]
        if key != prev:
            print(line)
        prev = key


if __name__ == "__main__":
    main()
