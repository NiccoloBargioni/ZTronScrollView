#!/usr/bin/env python3
"""Blend tracker (i29): per decoded frame of a seam-lab recording with the white `.difference` probe at the content's top,
counts cyan pixels (the probe blended with the red header: 17+ look) and white pixels within 6 px of red (the
probe composited alone over the header: the 15-16 isolation defect). A frame fails when that white count exceeds the
anti-aliasing allowance (`--allow`, default 2 px per frame row: 2 * frame height).
usage: blendtrack.py <rec.mov|png...> [--allow N] [--json out.json]"""
import json, subprocess, sys
import numpy as np

def frames_of(path):
    if path.endswith(".png"):
        from PIL import Image
        yield 0.0, np.asarray(Image.open(path).convert("RGB"))
        return
    info = json.loads(subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                                      "stream=width,height", "-of", "json", path], check=True, capture_output=True,
                                     text=True).stdout)
    w, h = info["streams"][0]["width"], info["streams"][0]["height"]
    ts = []
    out = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                          "frame=best_effort_timestamp_time", "-of", "csv=p=0", path], check=True, capture_output=True,
                         text=True).stdout
    for line in out.splitlines():
        try: ts.append(float(line.strip().strip(",")))
        except ValueError: ts.append(float("nan"))
    p = subprocess.Popen(["ffmpeg", "-v", "fatal", "-i", path, "-map", "0:v:0", "-fps_mode", "passthrough",
                          "-enc_time_base", "demux", "-f", "rawvideo", "-pix_fmt", "rgb24", "pipe:1"], stdout=subprocess.PIPE)
    n = w * h * 3; i = 0
    while True:
        buf = p.stdout.read(n)
        if len(buf) < n: break
        yield (ts[i] if i < len(ts) else float("nan")), np.frombuffer(buf, np.uint8).reshape(h, w, 3)
        i += 1
    p.wait()

def dilate(m, r):
    out = m.copy()
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if dx == 0 and dy == 0: continue
            out |= np.roll(np.roll(m, dy, 0), dx, 1)
    return out

def classify(a):
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    white = (r > 200) & (g > 200) & (b > 200)
    cyan = (r < 60) & (g > 200) & (b > 200)
    red = (r > 200) & (g < 60) & (b < 60)
    near = dilate(red, 6)
    blue = (r < 60) & (g < 60) & (b > 200)
    return int(cyan.sum()), int((white & near).sum()), int(red.sum()), float(blue.mean())

def main():
    args = sys.argv[1:]
    allow = None; js = None
    if "--allow" in args:
        i = args.index("--allow"); allow = int(args[i + 1]); del args[i:i + 2]
    if "--json" in args:
        i = args.index("--json"); js = args[i + 1]; del args[i:i + 2]
    rows = []
    for path in args:
        for k, (t, a) in enumerate(frames_of(path)):
            c, wn, rd, bf = classify(a)
            if bf < 0.02:   # not the seam lab (home screen, launch): its pure blue background is missing
                continue
            lim = allow if allow is not None else 2 * a.shape[0]
            rows.append({"src": path, "frame": k, "t": t, "cyan": c, "whiteNear": wn, "red": rd, "fail": wn > lim})
    fails = [r for r in rows if r["fail"]]
    withc = [r for r in rows if r["cyan"] > 0]
    worst = max(rows, key=lambda r: r["whiteNear"]) if rows else None
    print(json.dumps({"labFrames": len(rows), "failFrames": len(fails), "framesWithCyan": len(withc),
                      "maxWhiteNear": worst["whiteNear"] if worst else None, "worstFrame": worst["frame"] if worst else None,
                      "minCyanWhereRed": min((r["cyan"] for r in rows if r["red"] > 0), default=None)}))
    if js: json.dump(rows, open(js, "w"))

main()
