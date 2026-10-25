#!/usr/bin/env python3
"""Spike C rotation lab analyzer: per-frame probe geometry in WINDOW coordinates from a recording of the rotation lab
(`-ZTronScreen seamlab -ZTronSeamLab rot`, Demo/ZTronScrollViewDemo/RotLabScreen.swift).

usage: python3 -I scripts/seam/rotlab.py <rec.mov> [--meta meta.json] [--out DIR] [--set2 | --seam]
  (default)  -RotLabSet 1: one construct per slot, where the change is made per row (see RotLabScreen.swift)
  --set2     -RotLabSet 2: scrolled content (bars A / B in a clipped slot) and double writes, top edges per frame
  --seam     the seam lab with -ZTronSeamRefs: header (red) and first row (green) edges in window points per frame,
             seamwin.csv; cTop = green bottom - 80 when the yellow row follows; seam = cTop - header bottom

Per frame: the four white reference squares (6, 9, 12, 15 pt at fixed window points, told apart by area) give the
window's rotation theta and translation (similarity with the display scale fixed); every green probe is then sampled
along three lines through its slot (window coordinates) and its longest green run gives top / bottom (pt, window).
Rotation segments = runs of frames whose theta is off a multiple of 90 deg, widened by 3 frames. Per probe and segment:
the moving edge's value from the rest before to the rest after, the largest single-frame step as a fraction of the
change (1.0 = landed in one frame), the number of in-between frames (> 1 pt from both ends), and the frame of the
largest step relative to the segment's first rotating frame. Verdict: ONCE (step >= 0.9), INTERP (>= 3 in-between
frames), else MIXED; '-' = no change. Writes probes.csv and rotlab.json; prints the table.
"""
import argparse
import json
import math
import os
import subprocess

import numpy as np

REFS = [(158, 90, 6), (380, 88, 9), (156, 348, 12), (376, 346, 15)]
X0, PITCH, WIDTH = 172, 18, 12
Y0, ROWP, BASE, DELTA = 100, 62, 20, 36
ROWS = ["a:layout", "bK:unanim(kp)", "bR:unanim(tx)", "c:plain"]
COLS = ["frameH", "siblingPos", "padding", "offset", "geomEffect", "scaleEffect", "clipRect", "clipAnim", "mask",
        "overlayAlign"]
EXTRAS = {0: ["Layout-frameH", "sizeGeomEffect"], 1: ["frameH+txDisable", "frameH+geometryGroup"],
          2: ["frameH+id", "frameH+drawingGroup"], 3: ["d:nextTurn-frameH", "d:nextTurn-offset"]}


def name(row, col):
    return f"{ROWS[row]}/{COLS[col] if col < 10 else EXTRAS[row][col - 10]}"


def probe_video(path):
    info = json.loads(subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                                      "stream=width,height", "-of", "json", path],
                                     check=True, capture_output=True, text=True).stdout)["streams"][0]
    ts = []
    out = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                          "frame=best_effort_timestamp_time", "-of", "csv=p=0", path],
                         check=True, capture_output=True, text=True).stdout
    for line in out.splitlines():
        try:
            ts.append(float(line.strip().strip(",")))
        except ValueError:
            ts.append(float("nan"))
    return info["width"], info["height"], ts


def frames(path, w, h):
    p = subprocess.Popen(["ffmpeg", "-v", "fatal", "-i", path, "-map", "0:v:0", "-fps_mode", "passthrough",
                          "-enc_time_base", "demux", "-f", "rawvideo", "-pix_fmt", "rgb24", "pipe:1"],
                         stdout=subprocess.PIPE)
    n = w * h * 3
    while True:
        buf = p.stdout.read(n)
        if len(buf) < n:
            break
        yield np.frombuffer(buf, np.uint8).reshape(h, w, 3)
    p.wait()


def blobs(mask):
    """Connected components (8-neighbour) of a sparse mask: [(area, (cx, cy), (x0, y0, x1, y1))]."""
    ys, xs = np.nonzero(mask)
    if len(xs) > 200000:
        return []
    pts = set(zip(xs.tolist(), ys.tolist()))
    out = []
    while pts:
        seed = pts.pop()
        stack, comp = [seed], [seed]
        while stack:
            x, y = stack.pop()
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    q = (x + dx, y + dy)
                    if q in pts:
                        pts.remove(q)
                        stack.append(q)
                        comp.append(q)
        a = np.array(comp)
        out.append((len(comp), (a[:, 0].mean(), a[:, 1].mean()),
                    (a[:, 0].min(), a[:, 1].min(), a[:, 0].max() + 1, a[:, 1].max() + 1)))
    return out


def solve(refs_px, scale):
    """refs_px: list of (ref index, display centroid). Returns theta (rad), T (2,), rms residual px."""
    q = np.array([[REFS[i][0] + REFS[i][2] / 2, REFS[i][1] + REFS[i][2] / 2] for i, _ in refs_px]) * scale
    d = np.array([c for _, c in refs_px])
    qm, dm = q.mean(0), d.mean(0)
    qc, dc = q - qm, d - dm
    # rotation maximizing sum d . R q
    a = (qc[:, 0] * dc[:, 0] + qc[:, 1] * dc[:, 1]).sum()
    b = (qc[:, 0] * dc[:, 1] - qc[:, 1] * dc[:, 0]).sum()
    th = math.atan2(b, a)
    R = np.array([[math.cos(th), -math.sin(th)], [math.sin(th), math.cos(th)]])
    T = dm - R @ qm
    res = d - (q @ R.T + T)
    return th, T, float(np.sqrt((res ** 2).sum(1).mean()))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("video")
    ap.add_argument("--meta")
    ap.add_argument("--out")
    ap.add_argument("--seam", action="store_true", help="seam lab with -ZTronSeamRefs: header / content edges")
    ap.add_argument("--set2", action="store_true", help="rotation lab -RotLabSet 2: bars A / B per slot")
    a = ap.parse_args()
    if a.seam:
        return seam_main(a)
    if a.set2:
        return set2_main(a)
    out = a.out or os.path.dirname(os.path.abspath(a.video))
    meta = json.load(open(a.meta or os.path.join(os.path.dirname(os.path.abspath(a.video)), "meta.json")))
    sc = float(meta.get("scale", 3))
    w, h, ts = probe_video(a.video)
    probes = [(r, c) for r in range(4) for c in range(12)]
    ys = np.arange(-6, BASE + DELTA + 6.01, 1.0 / sc)
    rows = []
    for fi, img in enumerate(frames(a.video, w, h)):
        r, g, b = img[..., 0].astype(int), img[..., 1].astype(int), img[..., 2].astype(int)
        white = (r > 200) & (g > 200) & (b > 200)
        green = (g > 150) & (r < 110) & (b < 110)
        found = {}
        for area, cen, (bx0, by0, bx1, by1) in blobs(white):
            if area < 40:
                continue
            if by0 == 0 or bx0 == 0 or by1 >= h or bx1 >= w:
                continue
            ratios = [area / (s * sc) ** 2 for _, _, s in REFS]
            j = int(np.argmin([abs(math.log(x)) for x in ratios]))
            if abs(math.log(ratios[j])) > math.log(1.35):
                continue
            if max(by1 - by0, bx1 - bx0) > REFS[j][2] * sc * 1.6:   # not a square
                continue
            found[j] = None if j in found else cen               # None = ambiguous
        refs = [(j, np.array(c)) for j, c in found.items() if c is not None]
        row = {"f": fi, "t": ts[fi] if fi < len(ts) else float("nan"), "nref": len(refs)}
        if len(refs) >= 2:
            th, T, rms = solve(refs, sc)
            row.update(theta=math.degrees(th), rms=rms)
            R = np.array([[math.cos(th), -math.sin(th)], [math.sin(th), math.cos(th)]])
            for (pr, pc) in probes:
                x0 = X0 + pc * PITCH
                y0 = Y0 + pr * ROWP
                tops, bots = [], []
                for dx in (3, 6, 9):
                    qx = np.full_like(ys, x0 + dx)
                    qy = y0 + ys
                    P = (np.stack([qx, qy], 1) * sc) @ R.T + T
                    px, py = np.round(P[:, 0]).astype(int), np.round(P[:, 1]).astype(int)
                    if px.min() < 0 or py.min() < 0 or px.max() >= w or py.max() >= h:
                        continue
                    v = green[py, px]
                    if not v.any():
                        tops.append(None)
                        continue
                    # longest run
                    best, cur, start, bs = 0, 0, 0, 0
                    for i, x in enumerate(v):
                        if x:
                            if cur == 0:
                                start = i
                            cur += 1
                            if cur > best:
                                best, bs = cur, start
                        else:
                            cur = 0
                    tops.append(ys[bs])
                    bots.append(ys[bs + best - 1] + 1.0 / sc)
                key = f"{pr}.{pc}"
                good = [x for x in tops if x is not None]
                if good and len(good) == len(tops):
                    row[key + ".top"] = float(np.median(good))
                    row[key + ".bot"] = float(np.median(bots))
        rows.append(row)

    # CSV
    keys = ["f", "t", "nref", "theta", "rms"] + [f"{r}.{c}.{e}" for r, c in probes for e in ("top", "bot")]
    with open(os.path.join(out, "probes.csv"), "w") as fh:
        fh.write(",".join(keys) + "\n")
        for row in rows:
            fh.write(",".join("" if row.get(k) is None else (f"{row[k]:.3f}" if isinstance(row[k], float) else str(row[k]))
                              for k in keys) + "\n")

    # Segments: theta off a multiple of 90.
    def off90(x):
        if x is None:
            return None
        m = x % 90.0
        return min(m, 90 - m)
    rot = [i for i, row in enumerate(rows) if off90(row.get("theta")) is not None and off90(row["theta"]) > 0.3]
    segs = []
    for i in rot:
        if segs and i - segs[-1][1] <= 3:
            segs[-1][1] = i
        else:
            segs.append([i, i])
    result = {"segments": [], "frames": len(rows)}
    lines = []
    for s0, s1 in segs:
        if s1 - s0 < 4:
            continue
        a0, a1 = max(0, s0 - 6), min(len(rows) - 1, s1 + 6)
        seg = {"rotFirst": s0, "rotLast": s1, "thetaFrom": rows[max(0, s0 - 1)].get("theta"),
               "thetaTo": rows[min(len(rows) - 1, s1 + 1)].get("theta"), "probes": {}}
        lines.append(f"segment rot frames {s0}-{s1} ({s1 - s0 + 1}), theta {seg['thetaFrom']} -> {seg['thetaTo']}")
        for (pr, pc) in probes:
            best = None
            for e in ("top", "bot"):
                k = f"{pr}.{pc}.{e}"
                vals = [(i, rows[i].get(k)) for i in range(a0, a1 + 1)]
                known = [(i, v) for i, v in vals if v is not None]
                if len(known) < 4:
                    continue
                pre = known[0][1]
                post = known[-1][1]
                d = post - pre
                if best is None or abs(d) > abs(best["delta"]):
                    steps = [(known[j][0], known[j][1] - known[j - 1][1]) for j in range(1, len(known))]
                    big = max(steps, key=lambda x: abs(x[1]))
                    lo, hi = min(pre, post), max(pre, post)
                    inbetween = sum(1 for _, v in known if lo + 1 < v < hi - 1)
                    missing = sum(1 for _, v in vals if v is None)
                    best = {"edge": e, "pre": pre, "post": post, "delta": d,
                            "stepFrac": (big[1] / d) if abs(d) > 1 else None, "stepFrame": big[0] - s0,
                            "inbetween": inbetween, "missing": missing,
                            "series": [None if v is None else round(v, 1) for _, v in vals]}
            if best is None:
                continue
            if abs(best["delta"]) <= 1:
                verdict = "-"
            elif best["stepFrac"] is not None and best["stepFrac"] >= 0.9:
                verdict = "ONCE"
            elif best["inbetween"] >= 3:
                verdict = "INTERP"
            else:
                verdict = "MIXED"
            best["verdict"] = verdict
            seg["probes"][name(pr, pc)] = best
            sf = "-" if best["stepFrac"] is None else f"{best['stepFrac']:.2f}"
            lines.append(f"  {name(pr, pc):34s} {verdict:6s} {best['edge']} {best['pre']:6.1f}->{best['post']:6.1f} "
                         f"step {sf:>5s} @{best['stepFrame']:+d} inb {best['inbetween']:2d} miss {best['missing']}")
        result["segments"].append(seg)
    json.dump(result, open(os.path.join(out, "rotlab.json"), "w"), indent=1)
    print("\n".join(lines))


SET2_ROWS = ["a:layout", "bK:unanim(kp)", "c:plain", "x:double"]
SET2_COLS = ["plain", "compositingGroup", "geometryGroup", "drawingGroup", "noClip", "offset", "drawnGaps",
             "nilHeightLayout", "host15", "clipOutside"]
SET2_X = ["t5:interm-in-block,final-next-turn", "t6:final-in-block,x-nudge-next-turn"]


def ref_solve(img, sc, w, h):
    r, g, b = img[..., 0].astype(int), img[..., 1].astype(int), img[..., 2].astype(int)
    white = (r > 200) & (g > 200) & (b > 200)
    found = {}
    for area, cen, (bx0, by0, bx1, by1) in blobs(white):
        if area < 40 or by0 == 0 or bx0 == 0 or by1 >= h or bx1 >= w:
            continue
        ratios = [area / (s * sc) ** 2 for _, _, s in REFS]
        j = int(np.argmin([abs(math.log(x)) for x in ratios]))
        if abs(math.log(ratios[j])) > math.log(1.35) or max(by1 - by0, bx1 - bx0) > REFS[j][2] * sc * 1.6:
            continue
        found[j] = None if j in found else cen
    refs = [(j, np.array(c)) for j, c in found.items() if c is not None]
    if len(refs) < 2:
        return None
    return solve(refs, sc)


def set2_main(a):
    """Set 2: per slot the green runs (bars A, B) in slot coordinates; prints, per rotation segment and probe, the
    series of A's and B's top edges (None = not visible) with theta."""
    meta = json.load(open(a.meta or os.path.join(os.path.dirname(os.path.abspath(a.video)), "meta.json")))
    sc = float(meta.get("scale", 3))
    w, h, ts = probe_video(a.video)
    ys = np.arange(-6, 62.01, 1.0 / sc)
    probes = [(r, c) for r in range(3) for c in range(10)] + [(3, 0), (3, 1)]
    rows = []
    for fi, img in enumerate(frames(a.video, w, h)):
        sol = ref_solve(img, sc, w, h)
        row = {"f": fi}
        if sol:
            th, T, rms = sol
            row["theta"] = math.degrees(th)
            R = np.array([[math.cos(th), -math.sin(th)], [math.sin(th), math.cos(th)]])
            g = img[..., 1].astype(int)
            green = (g > 150) & (img[..., 0].astype(int) < 110) & (img[..., 2].astype(int) < 110)
            for (pr, pc) in probes:
                x0, y0 = X0 + pc * PITCH, Y0 + pr * ROWP
                res = []
                for dx in (4, 6, 8):
                    P = (np.stack([np.full_like(ys, x0 + dx), y0 + ys], 1) * sc) @ R.T + T
                    px, py = np.round(P[:, 0]).astype(int), np.round(P[:, 1]).astype(int)
                    if px.min() < 0 or py.min() < 0 or px.max() >= w or py.max() >= h:
                        res = None
                        break
                    v = np.where(green[py, px], "G", ".")
                    res.append([(ys[i], ys[j - 1] + 1 / sc) for i, j in runs(v, "G") if j - i >= 4])
                if res is None:
                    continue
                # median per run index over the three lines
                n = min(len(x) for x in res)
                row[(pr, pc)] = [(float(np.median([x[k][0] for x in res])), float(np.median([x[k][1] for x in res])))
                                 for k in range(n)]
        rows.append(row)

    def off90(x):
        m = x % 90.0
        return min(m, 90 - m)
    rot = [i for i, row in enumerate(rows) if row.get("theta") is not None and off90(row["theta"]) > 0.3]
    segs = []
    for i in rot:
        if segs and i - segs[-1][1] <= 3:
            segs[-1][1] = i
        else:
            segs.append([i, i])
    out = []
    for s0, s1 in segs:
        if s1 - s0 < 3:
            continue
        fr = list(range(max(0, s0 - 4), min(len(rows), s1 + 4)))
        out.append(f"segment {s0}-{s1} theta: " + " ".join("-" if rows[i].get("theta") is None else f"{rows[i]['theta']:.0f}" for i in fr))
        for (pr, pc) in probes:
            nm = f"{SET2_ROWS[pr]}/{SET2_COLS[pc] if pr < 3 else SET2_X[pc]}"
            def cell(i):
                v = rows[i].get((pr, pc))
                if v is None:
                    return "?"
                return "/".join(f"{t:.0f}" for t, _ in v) or "none"
            out.append(f"  {nm:40s} " + " ".join(cell(i) for i in fr))
    print("\n".join(out))


def runs(cls, k):
    """[(start, end)] index runs of class k."""
    out, i, n = [], 0, len(cls)
    while i < n:
        if cls[i] == k:
            j = i
            while j < n and cls[j] == k:
                j += 1
            out.append((i, j))
            i = j
        else:
            i += 1
    return out


def seam_main(a):
    """Seam lab (-ZTronSeamRefs): per frame along x = 300 / 320 / 340 pt (window), the header's red run and the content's
    first green row, in window points: hdrTop, hdrBot, grTop, grBot, yTop (first yellow after the green)."""
    out = a.out or os.path.dirname(os.path.abspath(a.video))
    meta = json.load(open(a.meta or os.path.join(os.path.dirname(os.path.abspath(a.video)), "meta.json")))
    sc = float(meta.get("scale", 3))
    w, h, ts = probe_video(a.video)
    ys = np.arange(0, 874, 1.0 / sc)
    rows = []
    for fi, img in enumerate(frames(a.video, w, h)):
        r, g, b = img[..., 0].astype(int), img[..., 1].astype(int), img[..., 2].astype(int)
        white = (r > 200) & (g > 200) & (b > 200)
        found = {}
        for area, cen, (bx0, by0, bx1, by1) in blobs(white):
            if area < 40 or by0 == 0 or bx0 == 0 or by1 >= h or bx1 >= w:
                continue
            ratios = [area / (s * sc) ** 2 for _, _, s in REFS]
            j = int(np.argmin([abs(math.log(x)) for x in ratios]))
            if abs(math.log(ratios[j])) > math.log(1.35) or max(by1 - by0, bx1 - bx0) > REFS[j][2] * sc * 1.6:
                continue
            found[j] = None if j in found else cen
        refs = [(j, np.array(c)) for j, c in found.items() if c is not None]
        row = {"f": fi, "t": ts[fi] if fi < len(ts) else float("nan"), "nref": len(refs)}
        if len(refs) >= 2:
            th, T, rms = solve(refs, sc)
            row.update(theta=math.degrees(th), rms=rms)
            R = np.array([[math.cos(th), -math.sin(th)], [math.sin(th), math.cos(th)]])
            acc = {k: [] for k in ("hdrTop", "hdrBot", "grTop", "grBot", "yTop")}
            for x in (300, 320, 340):
                P = (np.stack([np.full_like(ys, x), ys], 1) * sc) @ R.T + T
                px, py = np.round(P[:, 0]).astype(int), np.round(P[:, 1]).astype(int)
                inside = (px >= 0) & (py >= 0) & (px < w) & (py < h)
                cls = np.full(len(ys), "X")
                pxi, pyi = np.clip(px, 0, w - 1), np.clip(py, 0, h - 1)
                rr, gg, bb = r[pyi, pxi], g[pyi, pxi], b[pyi, pxi]
                hi, lo = 150, 100
                cls[(rr > hi) & (gg < lo) & (bb < lo)] = "R"
                cls[(gg > hi) & (rr < lo) & (bb < lo)] = "G"
                cls[(rr > hi) & (gg > hi) & (bb < lo)] = "Y"
                cls[(rr > hi) & (bb > hi) & (gg < lo)] = "M"
                cls[(bb > hi) & (rr < lo) & (gg < lo)] = "B"
                cls[~inside] = "X"
                red = [x for x in runs(cls, "R") if x[1] - x[0] > 3]
                gr = [x for x in runs(cls, "G") if x[1] - x[0] > 3]
                if red:
                    if red[0][0] > 0 and cls[red[0][0] - 1] != "X":
                        acc["hdrTop"].append(ys[red[0][0]])
                    if red[0][1] < len(ys) and cls[red[0][1]] != "X":
                        acc["hdrBot"].append(ys[red[0][1] - 1] + 1 / sc)
                if gr:
                    if gr[0][0] > 0 and cls[gr[0][0] - 1] != "X":
                        acc["grTop"].append(ys[gr[0][0]])
                    if gr[0][1] < len(ys) and cls[gr[0][1]] != "X":
                        acc["grBot"].append(ys[gr[0][1] - 1] + 1 / sc)
                        yel = [x for x in runs(cls, "Y") if x[0] >= gr[0][1] - 1]
                        if yel:
                            acc["yTop"].append(ys[yel[0][0]])
            for k, v in acc.items():
                if len(v) >= 2:
                    row[k] = float(np.median(v))
        rows.append(row)
    keys = ["f", "t", "nref", "theta", "rms", "hdrTop", "hdrBot", "grTop", "grBot", "yTop"]
    with open(os.path.join(out, "seamwin.csv"), "w") as fh:
        fh.write(",".join(keys) + "\n")
        for row in rows:
            fh.write(",".join("" if row.get(k) is None else (f"{row[k]:.2f}" if isinstance(row[k], float) else str(row[k]))
                              for k in keys) + "\n")

    def off90(x):
        m = x % 90.0
        return min(m, 90 - m)
    rot = [i for i, row in enumerate(rows) if row.get("theta") is not None and off90(row["theta"]) > 0.3]
    segs = []
    for i in rot:
        if segs and i - segs[-1][1] <= 3:
            segs[-1][1] = i
        else:
            segs.append([i, i])
    def fmt(v):
        return "     -" if v is None else f"{v:6.1f}"
    for s0, s1 in segs:
        print(f"segment {s0}-{s1}")
        print("    f  theta hdrTop hdrBot  grTop  grBot   yTop   cTop   seam  (cTop = grBot - 80 when yellow follows; seam = cTop - hdrBot, < 0 = header covers)")
        for i in range(max(0, s0 - 5), min(len(rows), s1 + 6)):
            row = rows[i]
            ctop = None
            if row.get("grBot") is not None and row.get("yTop") is not None and abs(row["yTop"] - row["grBot"]) < 1.5:
                ctop = row["grBot"] - 80
            seam = None if ctop is None or row.get("hdrBot") is None else ctop - row["hdrBot"]
            print(f"{i:5d} {fmt(row.get('theta'))} {fmt(row.get('hdrTop'))} {fmt(row.get('hdrBot'))} {fmt(row.get('grTop'))} "
                  f"{fmt(row.get('grBot'))} {fmt(row.get('yTop'))} {fmt(ctop)} {fmt(seam)}")


if __name__ == "__main__":
    main()
