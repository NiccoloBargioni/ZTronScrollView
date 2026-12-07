#!/usr/bin/env python3
"""Catch check (item 33 / 32): reads `spinner.py --csv` rows (frame,t,ctop,band,stop,sbot,n) on stdin.
The catch = the first frame after the hold's retraction began (band falling from its rest) where the band rises by > 3 pt
(the finger pulls the content down). Reports the content's dip before that rise (the lowest band in the 4 frames before
the rise, against the band 5 frames before it: a catch that drops the residual draws the content back up = a dip), the
one-frame band steps around the catch, and the spinner's step against the content (centre minus content-top change)."""
import sys
rows = []
for line in sys.stdin:
    p = line.strip().split(",")
    if len(p) < 7: continue
    f, t, ctop, band, st, sb, n = p
    rows.append(dict(f=int(f), t=float(t), ctop=float(ctop), band=float(band),
                     st=float(st) if st else None, sb=float(sb) if sb else None, n=float(n)))
peak = max(range(len(rows)), key=lambda k: rows[k]["band"] if rows[k]["t"] < rows[-1]["t"] else -1e9)
# the retraction: band falls from its first plateau (> 20 pt); the catch: first rise > 3 pt after the band fell below 0.9 * rest
from collections import Counter
held = [round(r["band"]) for r in rows if r["band"] > 20]
rest = Counter(held).most_common(1)[0][0] if held else None
catch = None
fell = False
atRest = 0
for k in range(1, len(rows)):
    b = rows[k]["band"]
    if rest is not None and abs(b - rest) <= 1: atRest += 1
    if rest is not None and atRest >= 10 and b < rest - 3: fell = True
    if fell and rows[k]["band"] - rows[k-1]["band"] > 3:
        catch = k; break
if catch is None:
    print({"rest": rest, "catch": None}); sys.exit(0)
pre = rows[max(0, catch - 6)]["band"]
win = rows[max(0, catch - 4):catch + 1]
dip = pre - min(r["band"] for r in win)
steps = [(rows[k]["f"], round(rows[k]["band"] - rows[k-1]["band"], 2)) for k in range(max(1, catch - 4), min(len(rows), catch + 4))]
spin = []
for k in range(max(1, catch - 4), min(len(rows), catch + 6)):
    a, b = rows[k-1], rows[k]
    if a["n"] >= 4 and b["n"] >= 4:
        dc = (b["st"] + b["sb"]) / 2 - (a["st"] + a["sb"]) / 2
        spin.append((b["f"], round(dc - (b["ctop"] - a["ctop"]), 2), round(a["n"], 1), round(b["n"], 1)))
print({"rest": rest, "catchFrame": rows[catch]["f"], "bandBefore": round(pre, 2), "dip": round(dip, 2), "steps": steps,
       "spinnerVsContent": spin})
