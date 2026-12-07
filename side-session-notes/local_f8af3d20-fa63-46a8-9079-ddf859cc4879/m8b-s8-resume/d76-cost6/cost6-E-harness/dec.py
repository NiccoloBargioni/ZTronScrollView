#!/usr/bin/env python3
"""cost5-E dec.py <dir> <speed> [C=C3] [ref=NT]: which frames put C's pooled p95 above ref's. Frames by window/index (as where.py,
start rows included); pooled p95 of NT, off, C; C's frames above ref's p95 by index with count, C med, off med, ref med, so
(C - off) = engine, (off - ref) = the engine-off path."""
import sys, re, glob, os, collections, statistics as st, math
d, sp = sys.argv[1], sys.argv[2]; C = sys.argv[3] if len(sys.argv) > 3 else 'C3'; REF = sys.argv[4] if len(sys.argv) > 4 else 'NT'
D = 1.0 if sp in 'nL' else 0.3
def q(v, k): v = sorted(v); return v[min(len(v) - 1, max(0, math.ceil(k * len(v)) - 1))]
def frames(c):
    out = collections.defaultdict(list)
    for f in glob.glob('%s/*-%s-%s-*.busy' % (d, sp, c)):
        if os.path.basename(f).split('-')[2] != c: continue
        t = open(f[:-5] + '.log', errors='replace').read()
        ps = re.findall(r"pull start t=([\d.]+)", t); rs = re.findall(r"release start t=([\d.]+)", t)
        if not ps or not rs: continue
        by = {}
        for x in re.finditer(r"BUSY t=([\d.]+) dt=[\d.]+ busy=([\d.]+)", open(f).read()): by.setdefault(float(x.group(1)), float(x.group(2)))
        rows = sorted(by.items())
        for w, m in (('P', float(ps[0])), ('R', float(rs[0]))):
            idx = [i for i, (s, b) in enumerate(rows) if s >= m]
            if not idx: continue
            for j in range(-1 if w == 'P' else 0, 40):
                if idx[0] + j >= len(rows): break
                s, b = rows[idx[0] + j]
                if s > m + D + .02 and j >= 0: break
                out[(w, j)].append(b)
    return out
OFF = os.environ.get('OFF', 'off'); F = {c: frames(c) for c in (REF, OFF, C)}; F['off'] = F[OFF]
P = {c: q([b for v in F[c].values() for b in v], 0.95) for c in F}
print('%s %s: pooled p95 %s' % (os.path.basename(d), sp, ' '.join('%s %.2f' % (c, P[c]) for c in F)))
thr = P[REF]; rows = []
for k, v in F[C].items():
    n = sum(1 for b in v if b > thr)
    if n: rows.append((n, k, st.median(v), st.median(F['off'].get(k, [0])), st.median(F[REF].get(k, [0])), sum(1 for b in F[REF].get(k, []) if b > thr)))
tot = sum(r[0] for r in rows); allc = sum(len(v) for v in F[C].values())
print('  %s frames above %s p95: %d of %d (5%% = %d)' % (C, REF, tot, allc, allc // 20))
for n, k, cm, om, rm, rn in sorted(rows, reverse=True)[:12]:
    print('  %s%-3d n=%-3d C %.1f off %.1f %s %.1f (%s above: %d)  engine %+.1f path %+.1f' % (k[0], k[1], n, cm, om, REF, rm, REF, rn, cm - om, om - rm))
