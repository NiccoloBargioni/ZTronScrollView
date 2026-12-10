import csv, json, os, sys, statistics as st
# d100-ui: per scenario dir: seam max |.| over measured frames, rest seam, and velocity spikes (one-frame jumps) of the
# content top / header bottom / header thickness: a frame whose speed is > 2.5x the median speed of its +-3 neighbours
# and moves > 3 pt is a spike (recorder duplicates: zero-steps are merged into the next step by time).
def num(x):
    try: return float(x)
    except: return None
root = sys.argv[1]
for name in sorted(os.listdir(root)):
    d = os.path.join(root, name)
    if not os.path.isfile(os.path.join(d, "frames.csv")): continue
    s = json.load(open(os.path.join(d, "summary.json")))
    rows = list(csv.DictReader(open(os.path.join(d, "frames.csv"))))
    seams = [abs(num(r["seam"])) for r in rows if num(r.get("seam")) is not None]
    out = {"meas": s.get("measuredFrames"), "seamMax": round(max(seams), 3) if seams else None,
           "gap": s.get("maxGap"), "ovl": s.get("maxOverlap"), "rej": s.get("rejectedFrames"), "amb": s.get("ambiguousFrames")}
    for key in ("ctop_c", "hdr_bot_c", "hdr"):
        pts = [(num(r["t"]), num(r[key])) for r in rows if num(r.get(key)) is not None and num(r.get("t")) is not None]
        # merge duplicates: keep frames whose value changed, with their time
        steps = []
        for (t0, a), (t1, b) in zip(pts, pts[1:]):
            if t1 - t0 <= 0 or t1 - t0 > 0.1: continue
            steps.append((t1, b - a, t1 - t0))
        sp = [abs(dv) / dt for (_, dv, dt) in steps]
        worst = 0.0; at = None
        for i in range(len(steps)):
            if abs(steps[i][1]) <= 3: continue
            nb = [sp[j] for j in range(max(0, i - 3), min(len(sp), i + 4)) if j != i]
            m = st.median(nb) if nb else 0
            r = sp[i] / m if m > 1 else (99 if sp[i] > 200 else 0)
            if r > worst: worst, at = r, round(steps[i][0], 3)
        out[key + "Spike"] = (round(worst, 2), at)
    print(name, json.dumps(out))
