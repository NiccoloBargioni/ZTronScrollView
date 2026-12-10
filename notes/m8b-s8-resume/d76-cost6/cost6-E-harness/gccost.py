#!/usr/bin/env python3
"""gap-C: gccost.py <log>...: per pulled frame (applies within 8 ms grouped) visit+writes, forced display, total; redraws;
plus the busy meter (<label>.busy) when present. One line per log."""
import sys, re, os, statistics as st
def q(v, k): return v[min(len(v) - 1, int(k * len(v)))] if v else float('nan')
for p in sys.argv[1:]:
    t = open(p, errors="replace").read()
    ap = [(float(tt), o, float(s), float(v), float(d), int(c), int(pl), int(kp)) for o, tt, s, v, d, c, pl, kp in
          re.findall(r"GAPC apply (\S+) t=([\d.]+) s=([\d.]+) visit=([\d.]+) disp=([\d.]+) changed=(\d+) drawn=\d+ plat=(\d+) bytes=\d+ kept=(\d+)", t)]
    line = os.path.basename(p).replace('.log', '')
    if ap:
        ap.sort()
        frames = []; cur = [ap[0]]
        for a in ap[1:]:
            if a[0] - cur[0][0] < 0.008: cur.append(a)
            else: frames.append(cur); cur = [a]
        frames.append(cur)
        vis = sorted(sum(x[3] for x in f) for f in frames); dis = sorted(sum(x[4] for x in f) for f in frames)
        tot = sorted(sum(x[3] + x[4] for x in f) for f in frames)
        red = sum(x[5] + x[6] for x in ap); dur = ap[-1][0] - ap[0][0]
        rf = sum(1 for f in frames if any(x[5] + x[6] for x in f))
        first = sum(x[3] + x[4] for x in frames[0])
        smax = max(x[2] for x in ap)
        line += " | frames %d redrawFrames %d redraws %d (%.0f/s) smax %.3f | visit med %.3f p95 %.3f max %.3f | disp med %.3f p95 %.3f max %.3f | total med %.3f p95 %.3f max %.3f first %.3f" % (
            len(frames), rf, red, red / dur if dur > 0 else 0, smax, st.median(vis), q(vis, .95), vis[-1], st.median(dis), q(dis, .95), dis[-1],
            st.median(tot), q(tot, .95), tot[-1], first)
    m = re.search(r"BUSY SUMMARY n=(\d+) dtMedian=([\d.]+) dtMax=([\d.]+) hitches=(\d+) sumHitch=([\d.]+) busyMedian=([\d.]+) busyP95=([\d.]+) busyMax=([\d.]+)", t)
    if m:
        line += " | busy n %s dtmax %s hitches %s med %s p95 %s max %s" % (m.group(1), m.group(3), m.group(4), m.group(6), m.group(7), m.group(8))
    m2 = re.findall(r"VERIFY mem t=([\d.]+) footprint=([\d.]+) MB", t)
    if m2: line += " | mem " + " ".join("%s:%s" % x for x in m2)
    print(line)
