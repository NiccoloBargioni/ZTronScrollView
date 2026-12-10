#!/usr/bin/env python3
"""i28: one row per scenario x variant, cells per lane = max|seam| / max lat / max hJ (cJ), from summary.json; a re-run
lane (s175r / s27r) replaces its base lane's cell, marked r. usage: seamall.py <seam-root>"""
import json
import os
import sys

root = sys.argv[1]
lanes = [("27.0", ["s27r", "s27"]), ("17.5", ["s175r", "s175"]), ("forced", ["s27f"])]
D69 = {  # M8b-s7 wave 1 (code 9a3ebf5): seam / lat / jump, 27.0 | 17.5 | forced
    "aspect-rest-stretch-rotate-uncapped-hold": ("0.50/0.11/0.24", "0.50/0.13/0.25", "0.50/0.12/0.24"),
    "aspect-rest-stretch-width-hold": ("0.50/0.34/0.07", "0.50/0.28/0.09", "0.50/0.34/0.10"),
    "fit-rest-stretch-rotate-hold": ("0.50/0.13/0.24", "0.50/0.11/0.26", "0.50/0.14/0.23"),
    "fixed-rest-stretch-pull": ("0.33/-/0.12", "0.17/-/0.12", "0.17/-/0.06"),
    "aspect-rest-stretch-pull-refit": ("0.50/-/0.03", "0.50/-/0.10", "0.50/-/0.08"),
}


def cell(d):
    p = os.path.join(d, "summary.json")
    if not os.path.exists(p):
        return None
    s = json.load(open(p))
    seam = max(s.get("maxGap") or 0, s.get("maxOverlap") or 0)
    lat = s.get("maxLatMis")
    return "%.2f/%s/%.2f (%.2f)" % (seam, "-" if lat is None else "%.2f" % lat, s.get("hdrJumpFraction") or 0,
                                    s.get("contentTopJumpFraction") or 0)


names = set()
for _, ls in lanes:
    for l in ls:
        if os.path.isdir(os.path.join(root, l)):
            for n in os.listdir(os.path.join(root, l)):
                if os.path.isdir(os.path.join(root, l, n)):
                    names.add(n.replace("-forced", ""))
print("| scenario | variant | 27.0 | 17.5 | forced | D69 wave 1 (27.0 · 17.5 · forced) |")
print("|---|---|---|---|---|---|")
for n in sorted(names):
    base, _, var = n.rpartition("-sp")
    row = []
    for lane, ls in lanes:
        got = "—"
        for l in ls:
            d = os.path.join(root, l, n + ("-forced" if lane == "forced" else ""))
            c = cell(d)
            if c:
                got = c + (" r" if l.endswith("r") else "")
                break
        row.append(got)
    key = next((k for k in D69 if base.startswith(k)), None)
    ref = " · ".join(D69[key]) if key else ""
    print("| `%s` | %s | %s | %s | %s | %s |" % (base, var, row[0], row[1], row[2], ref))
