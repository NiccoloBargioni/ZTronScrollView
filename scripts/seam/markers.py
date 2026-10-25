#!/usr/bin/env python3
"""Spike B diagnostics: per frame, the positions (along the band normal n, relative to the display centre, points) of thin
marker lines next to the analyzer's header bottom (hdrBot_c), inferred content top (ctop_c = green far edge - 80), the
green's facing edge, the window's top edge and the header's top edge. With `-ZTronSeamMarkers 1` the seam lab draws a
cyan mark at the green row's top edge and an orange one at its bottom edge (leading 55 pt): a visible cyan mark at the
header edge means the header does not cover the green row; a hidden orange mark means the next row covers it from below
(content-internal tearing, not a header seam). White = any white line (debug lines of earlier probes, the status bar).
usage: python3 -I scripts/seam/markers.py <scenario-dir> first last"""
import csv
import json
import subprocess
import sys

import numpy as np

d, first, last = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
meta = json.load(open(d + "/meta.json"))
scale = meta.get("scale", 3)
rows = {int(r["frame"]): r for r in csv.DictReader(open(d + "/frames.csv"))}
info = json.loads(subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                                  "stream=width,height", "-of", "json", d + "/rec.mov"],
                                 check=True, capture_output=True, text=True).stdout)["streams"][0]
w, h = info["width"], info["height"]
p = subprocess.Popen(["ffmpeg", "-v", "fatal", "-i", d + "/rec.mov", "-map", "0:v:0", "-fps_mode", "passthrough",
                      "-enc_time_base", "demux", "-f", "rawvideo", "-pix_fmt", "rgb24", "pipe:1"], stdout=subprocess.PIPE)
n_bytes = w * h * 3
i = 0
cx, cy = w / 2, h / 2


def f(v):
    return "   -   " if v is None else f"{v:7.1f}"


print("frame angle  white_c  cyan_c   orange_c hdrBot_c ctop_c   greenTop_c winTop_c hdrTop_c")
while i <= last:
    buf = p.stdout.read(n_bytes)
    if len(buf) < n_bytes:
        break
    if i >= first:
        a = np.frombuffer(buf, np.uint8).reshape(h, w, 3).astype(int)
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        white = (r > 230) & (g > 230) & (b > 230)
        cyan = (r < 90) & (g > 200) & (b > 200)
        orange = (r > 200) & (g > 100) & (g < 160) & (b < 60)
        row = rows.get(i, {})
        try:
            nx, ny = float(row.get("nx")), float(row.get("ny"))
        except (TypeError, ValueError):
            nx, ny = 0.0, 1.0

        def pos(mask):
            ys, xs = np.nonzero(mask)
            if len(xs) < 30:
                return None
            s = ((xs - cx) * nx + (ys - cy) * ny) / scale
            hist, edges = np.histogram(s, bins=np.arange(s.min() - 1, s.max() + 1.5, 0.5))
            k = int(np.argmax(hist))
            sel = s[(s >= edges[k] - 1.5) & (s <= edges[k + 1] + 1.5)]
            return float(np.mean(sel))

        def val(k):
            try:
                v = float(row.get(k, ""))
                return v if v == v else None
            except ValueError:
                return None
        # the window's top edge along n: the first lit (non-black) pixels near the centre line
        lit = (r + g + b) > 60
        ys, xs = np.nonzero(lit)
        su = ((xs - cx) * (-ny) + (ys - cy) * nx) / scale
        sn = ((xs - cx) * nx + (ys - cy) * ny) / scale
        near = np.abs(su) < 40
        wt = float(np.percentile(sn[near], 0.05)) if near.any() else None
        print(f"{i:5d} {f(val('angle'))} {f(pos(white))} {f(pos(cyan))} {f(pos(orange))} {f(val('hdr_bot_c'))} {f(val('content_top_c'))} {f(val('green_top_c'))} {f(wt)} {f(val('hdr_top_c'))}")
    i += 1
p.kill()
