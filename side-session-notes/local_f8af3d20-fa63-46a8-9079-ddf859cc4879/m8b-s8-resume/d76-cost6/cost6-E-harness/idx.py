#!/usr/bin/env python3
"""cost4-E idx.py <dir> <speed> <cfg> <field>: per window index, the median of a BUSY field (busy, commit, iters, cpu)."""
import sys, re, glob, os, collections, statistics as st
d, sp, c, fld = sys.argv[1:5]; D = 1.0 if sp in 'nL' else 0.3
med = collections.defaultdict(list)
for f in glob.glob('%s/*-%s-%s-*.busy' % (d, sp, c)):
    if os.path.basename(f).split('-')[2] != c: continue
    t = open(f[:-5] + '.log', errors='replace').read()
    ps = re.findall(r"pull start t=([\d.]+)", t); rs = re.findall(r"release start t=([\d.]+)", t)
    if not ps or not rs: continue
    by = {}
    for x in re.finditer(r"BUSY t=([\d.]+) dt=[\d.]+ busy=([\d.]+) commit=([\d.]+) iters=(\d+) cpu=([\d.]+)", open(f).read()):
        by.setdefault(float(x.group(1)), dict(busy=float(x.group(2)), commit=float(x.group(3)), iters=float(x.group(4)), cpu=float(x.group(5))))
    rows = sorted(by.items())
    for w, m in (('P', float(ps[0])), ('R', float(rs[0]))):
        idx = [i for i, (s, b) in enumerate(rows) if s >= m]
        if not idx: continue
        for j in range(-1 if w == 'P' else 0, 22):
            if idx[0] + j >= len(rows): break
            med[(w, j)].append(rows[idx[0] + j][1][fld])
print(c, fld, ' '.join('%s%d:%.2f' % (k[0], k[1], st.median(v)) for k, v in sorted(med.items())))
