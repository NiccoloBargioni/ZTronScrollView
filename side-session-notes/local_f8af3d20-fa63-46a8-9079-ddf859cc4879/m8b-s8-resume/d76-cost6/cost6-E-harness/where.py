#!/usr/bin/env python3
"""cost5-E where.py <dir> <speed> <thr> <cfg...>: frames above thr ms by window (P = pull, R = release) and row index (0 = first
row >= the mark; -1 = pre-pull row), rows de-duplicated by stamp; counts and median busy per index for every cfg."""
import sys, re, glob, os, collections, statistics as st
d, sp, thr = sys.argv[1], sys.argv[2], float(sys.argv[3]); D = 1.0 if sp in 'nL' else 0.3
for c in sys.argv[4:]:
    cnt = collections.Counter(); med = collections.defaultdict(list); tot = 0; nrun = 0
    for f in glob.glob('%s/*-%s-%s-*.busy' % (d, sp, c)):
        lab = os.path.basename(f)[:-5]
        if lab.split('-')[2] != c: continue
        t = open(f[:-5] + '.log', errors='replace').read()
        ps = re.findall(r"pull start t=([\d.]+)", t); rs = re.findall(r"release start t=([\d.]+)", t)
        if not ps or not rs: continue
        ps, rs = float(ps[0]), float(rs[0]); nrun += 1
        by = {}
        for x in re.finditer(r"BUSY t=([\d.]+) dt=[\d.]+ busy=([\d.]+)", open(f).read()): by.setdefault(float(x.group(1)), float(x.group(2)))
        rows = sorted(by.items())
        for w, m in (('P', ps), ('R', rs)):
            idx = [i for i, (s, b) in enumerate(rows) if s >= m]
            if not idx: continue
            i0 = idx[0]
            for j in range(-1 if w == 'P' else 0, 40):
                if i0 + j >= len(rows): break
                s, b = rows[i0 + j]
                if s > m + D + .02 and j >= 0: break
                med[(w, j)].append(b); tot += 1
                if b > thr: cnt[(w, j)] += 1
    print('%s: runs %d frames %d above %.2f: %d' % (c, nrun, tot, thr, sum(cnt.values())))
    print('   ' + ' '.join('%s%d:%d' % (k[0], k[1], v) for k, v in sorted(cnt.items())))
    print('   med ' + ' '.join('%s%d:%.1f' % (k[0], k[1], st.median(v)) for k, v in sorted(med.items()) if k[1] < 22))
