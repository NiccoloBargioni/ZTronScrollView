#!/usr/bin/env python3
"""Spike B: lateral alignment of the header and the content in an axis-aligned (width) recording.
Per frame: the red header's and the green row's horizontal extents (points) in the rows just above / below the seam.
usage: python3 -I scripts/seam/lateral.py <scenario-dir> [first last]  (restrict to the transition frames: the recording
ends on the home screen)"""
import json
import subprocess
import sys

import numpy as np

d = sys.argv[1]
first = int(sys.argv[2]) if len(sys.argv) > 2 else 0
last = int(sys.argv[3]) if len(sys.argv) > 3 else 10 ** 9
scale = json.load(open(d + "/meta.json")).get("scale", 3)
info = json.loads(subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                                  "stream=width,height", "-of", "json", d + "/rec.mov"],
                                 check=True, capture_output=True, text=True).stdout)["streams"][0]
w, h = info["width"], info["height"]
p = subprocess.Popen(["ffmpeg", "-v", "fatal", "-i", d + "/rec.mov", "-map", "0:v:0", "-fps_mode", "passthrough",
                      "-enc_time_base", "demux", "-f", "rawvideo", "-pix_fmt", "rgb24", "pipe:1"], stdout=subprocess.PIPE)
n = w * h * 3
i = 0
worst = (0.0, None)
prev = None
while i <= last:
    buf = p.stdout.read(n)
    if len(buf) < n:
        break
    if i >= first:
        a = np.frombuffer(buf, np.uint8).reshape(h, w, 3).astype(int)
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        red = (r > 150) & (g < 100) & (b < 100)
        green = (g > 150) & (r < 100) & (b < 100)
        rows_r = np.nonzero(red.sum(1) > 30)[0]
        rows_g = np.nonzero(green.sum(1) > 30)[0]
        if len(rows_r) and len(rows_g):
            yr = rows_r.max() - 6          # 2 pt above the header's bottom
            yg = rows_g.min() + 6          # 2 pt below the green's top
            xr = np.nonzero(red[yr])[0]
            xg = np.nonzero(green[yg])[0]
            if len(xr) and len(xg):
                dl = (xr.min() - xg.min()) / scale
                dr = (xr.max() - xg.max()) / scale
                cur = (round(xr.min() / scale, 1), round(xr.max() / scale, 1), round(xg.min() / scale, 1), round(xg.max() / scale, 1))
                if cur != prev:
                    m = max(abs(dl), abs(dr))
                    if m > worst[0]:
                        worst = (m, i)
                    if m > 1.0:
                        print(f"frame {i}: header x {cur[0]}..{cur[1]}  green x {cur[2]}..{cur[3]}  (dl {dl:.1f}, dr {dr:.1f})")
                prev = cur
    i += 1
p.kill()
print(f"worst lateral misalignment {worst[0]:.2f} pt at frame {worst[1]}")
