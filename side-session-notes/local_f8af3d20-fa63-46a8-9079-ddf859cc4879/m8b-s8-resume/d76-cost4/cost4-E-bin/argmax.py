#!/usr/bin/env python3
"""cost4-E argmax.py <dir> <cfg...>: which start row (14.12 window: the last row <= 20 ms before the pull + 3 after; P-1 / P0 / P1 / P2)
holds the start frame (the window's max), per config over all speeds and reps; and the per-row medians."""
import sys, re, glob, os, collections, statistics as st
d = sys.argv[1]
for c in sys.argv[2:]:
    cnt = collections.Counter(); val = collections.defaultdict(list); n = 0
    for f in glob.glob('%s/*-%s-*.busy' % (d, c)):
        if os.path.basename(f).split('-')[2] != c: continue
        t = open(f[:-5] + '.log', errors='replace').read(); m = re.search(r"pull start t=([\d.]+)", t)
        if not m: continue
        p = float(m.group(1)); rows = {}
        for x, b in re.findall(r"BUSY t=([\d.]+) dt=[\d.]+ busy=([\d.]+)", open(f).read()): rows.setdefault(float(x), float(b))
        rs = sorted(rows.items()); pre = [i for i, (x, b) in enumerate(rs) if x <= p - 0.02]
        if not pre: continue
        w = rs[pre[-1]:pre[-1] + 4]
        if len(w) < 4: continue
        n += 1; k = max(range(4), key=lambda i: w[i][1]); cnt[k] += 1
        for i in range(4): val[i].append(w[i][1])
    print('%-5s runs %d argmax %s | med %s' % (c, n, ' '.join('r%d:%d' % (i - 1, cnt[i]) for i in range(4)), ' '.join('r%d %.2f' % (i - 1, st.median(val[i])) for i in range(4))))
