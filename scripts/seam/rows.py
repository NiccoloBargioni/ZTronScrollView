#!/usr/bin/env python3
"""Spike B: per frame, along the band normal n (relative to the display centre, points), within a strip of +-20 pt along u
around a chosen u: the first red->non-red edge, the green run, the first yellow run and the first magenta run.
usage: python3 -I scripts/seam/rows.py <scenario-dir> first last [u_offset_pt]
The red end and the green start coincide when the header meets the green row; a green run shorter than 80 pt with the
yellow starting at its end means the next row covers the green from below (content-internal tearing in a rotation)."""
import csv
import json
import subprocess
import sys

import numpy as np

d, first, last = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
u_off = float(sys.argv[4]) if len(sys.argv) > 4 else 0.0
scale = json.load(open(d + "/meta.json")).get("scale", 3)
rows = {int(r["frame"]): r for r in csv.DictReader(open(d + "/frames.csv"))}
info = json.loads(subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                                  "stream=width,height", "-of", "json", d + "/rec.mov"],
                                 check=True, capture_output=True, text=True).stdout)["streams"][0]
w, h = info["width"], info["height"]
p = subprocess.Popen(["ffmpeg", "-v", "fatal", "-i", d + "/rec.mov", "-map", "0:v:0", "-fps_mode", "passthrough",
                      "-enc_time_base", "demux", "-f", "rawvideo", "-pix_fmt", "rgb24", "pipe:1"], stdout=subprocess.PIPE)
n_bytes = w * h * 3
cx, cy = w / 2, h / 2
i = 0
print("frame angle  redEnd  greenA  greenB  yelA    yelB    magA   (n, pt from centre; strip at u=%+.0f)" % u_off)
while i <= last:
    buf = p.stdout.read(n_bytes)
    if len(buf) < n_bytes:
        break
    if i >= first:
        a = np.frombuffer(buf, np.uint8).reshape(h, w, 3).astype(int)
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        hi, lo = 150, 100
        cls = {"red": (r > hi) & (g < lo) & (b < lo), "green": (g > hi) & (r < lo) & (b < lo),
               "yellow": (r > hi) & (g > hi) & (b < lo), "magenta": (r > hi) & (b > hi) & (g < lo)}
        row = rows.get(i, {})
        try:
            nx, ny = float(row["nx"]), float(row["ny"])
        except (KeyError, ValueError):
            nx, ny = 0.0, 1.0
        ys, xs = np.mgrid[0:h:2, 0:w:2]
        su = ((xs - cx) * (-ny) + (ys - cy) * nx) / scale
        sn = ((xs - cx) * nx + (ys - cy) * ny) / scale
        strip = np.abs(su - u_off) < 20

        def run(name):
            m = cls[name][0:h:2, 0:w:2] & strip
            v = sn[m]
            if len(v) < 20:
                return None, None
            v = np.sort(v)
            # the first contiguous run along n
            gaps = np.nonzero(np.diff(v) > 2.0)[0]
            end = v[gaps[0]] if len(gaps) else v[-1]
            return float(v[0]), float(end)

        def fmt(x):
            return "   -   " if x is None else f"{x:7.1f}"
        _, red_end = run("red")
        ga, gb = run("green")
        ya, yb = run("yellow")
        ma, _ = run("magenta")
        print(f"{i:5d} {fmt(float(row.get('angle', 'nan')) if row.get('angle') else None)} {fmt(red_end)} {fmt(ga)} {fmt(gb)} {fmt(ya)} {fmt(yb)} {fmt(ma)}")
    i += 1
p.kill()
