#!/usr/bin/env python3 -I
# table.py res/<lane>.txt...: one line per lane x scenario x cfg: mag frames, stale frames (>0.2 %, >2 %), armed effect evaluations off / on main.
import sys, re
rows = {}
for p in sys.argv[1:]:
    cur = None
    for l in open(p):
        m = re.match(r"--- (\S+) (\S+)-(\w+)-(\w+) ", l)
        if m: cur = (m.group(2), m.group(3), m.group(4)); rows[cur] = {}; continue
        if cur is None: continue
        m = re.match(r".*magFrames=(\d+) stale>0.2%=(\d+) stale>2%=(\d+)", l)
        if m: rows[cur].update(mag=m.group(1), s02=m.group(2), s2=m.group(3))
        m = re.match(r"ASYNC .*armedMain=(\d+) armedOff=(\d+)", l)
        if m: rows[cur].update(am=m.group(1), ao=m.group(2))
print("lane scenario cfg | magFrames stale>0.2% stale>2% | armed evals main/off")
for (lane, sc, cfg), d in rows.items():
    print(f"{lane:5s} {sc:5s} {cfg:4s} | {d.get('mag','-'):>4s} {d.get('s02','-'):>4s} {d.get('s2','-'):>4s} | {d.get('am','-')}/{d.get('ao','-')}")
