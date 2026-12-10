#!/usr/bin/env python3 -I
# stale.py <vf file>...: per frame q = contentsScale / (native * on-screen scale) of the drawn layers; STALE = |q-1| > tol.
import sys, re
for p in sys.argv[1:]:
    try: lines = open(p).read().splitlines()
    except Exception as e: print(p, "no file"); continue
    mag = s2 = s02 = 0; bad = []
    for l in lines:
        if not l.startswith("VF t="): continue
        d = dict(re.findall(r"(\w+)=([-\d.]+)", l))
        if float(d.get("nMag", 0)) <= 0: continue
        mag += 1
        lo, hi, sx = float(d["qminMag"]), float(d["qmaxMag"]), float(d["maxSx"])
        dev = max(abs(lo - 1), abs(hi - 1))
        if dev > 0.02: s2 += 1
        if dev > 0.002: s02 += 1; bad.append((round(sx, 4), round(lo, 4), round(hi, 4)))
    print(f"{p.split('/')[-1]}: magFrames={mag} stale>0.2%={s02} stale>2%={s2} first={bad[:4]}")
