#!/usr/bin/env python3
# usage: predict.py <os major> <summary file>...  D120's owner at ZTron's decision sample (first sample with |d| >= 10) vs native's mover
import sys, re, math
osm = int(sys.argv[1]); cone = 60 if osm >= 27 else 90
tot = ok = 0
for f in sys.argv[2:]:
    for line in open(f):
        m = re.match(r'\s+(P|N0|N1)\s+(\d+)° v(\d+)\s+([OIB-])\s+race=\S+\s+ask=\S+\s+.*ts=(\S+)', line)
        if not m: continue
        topo, deg, v, mover, ts = m.groups()
        samples = [tuple(map(float, it.split(':')[1].split(','))) for it in ts.split(';') if ':' in it]
        dec = next(((dx, dy) for dx, dy in samples if math.hypot(dx, dy) >= 10), None)
        if dec is None: pred = '?'
        else:
            dx, dy = abs(dec[0]), abs(dec[1])
            moves_across = topo != 'N0'
            if not moves_across: tol = 90
            elif dy >= 10: tol = min(45, max(0, 90 - cone))
            else: tol = 45 - 1e-6
            ang = math.degrees(math.atan2(dy, dx))
            pred = 'I' if ang > tol + 1e-9 else 'O'
        tot += 1; ok += pred == mover
        flag = '' if pred == mover else '   <-- MISMATCH'
        print(f"{topo:3} {int(deg):3d}° v{int(v):<5d} native={mover} D120={pred} dec={dec}{flag}")
print(f"{ok}/{tot} equal")
