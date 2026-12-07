#!/usr/bin/env python3
"""cost2-V verdict.py <dir> <scen> <sp> <ref> <cfg...>: 13.12 A9 (b') per metric for each cfg vs ref, paired by rep.
Windows: D = 1 s (n, L) / 0.3 s (f, M) after the pull start and the release start (+20 ms). Metrics:
 med, p95 = over every window frame (start frames INCLUDED; p95x = the same without the pull's first frames, for reference);
 st3 = round-1 start (max busy of the first 3 rows stamped >= pull); stL = lag-aware start (the row stamped last before the pull, within 20 ms,
 + the 3 rows after; cost2-S's 'first 4 rows >= pull - 20 ms' drops a post-pull frame when two rows fall in the 20 ms). Sign test: k = pairs with cfg > ref; p = P(Bin(n,.5) >= k); FAIL if p < .05 (>= 7 of 8).
 PASS = sign test not failing AND pooled median <= ref AND pooled p95 <= ref (start: of the per-run values).
 drops = window intervals > 25 ms. Runs with start or end 1-min load >= 30 are excluded (none should exist)."""
import sys, os, re, glob, statistics as st, math
a = sys.argv[1:]; d, sc, sp, ref = a[:4]; cfgs = a[4:]
D = 1.0 if sp in 'nL' else 0.3
def q(v, k): v = sorted(v); return v[min(len(v) - 1, max(0, math.ceil(k * len(v)) - 1))] if v else float('nan')
loads = {}
for l in open(d + '/runs.txt'):
    p = l.split()
    try: loads[p[0]] = (float(p[3]), float(p[5]))
    except: pass
def run(lbl):
    p = d + '/' + lbl + '.log'; b = d + '/' + lbl + '.busy'
    if not (os.path.exists(p) and os.path.exists(b)): return None
    t = open(p, errors='replace').read()
    ps = [float(x) for x in re.findall(r"SPIKE28 pull start t=([\d.]+)", t)]; rs = [float(x) for x in re.findall(r"SPIKE28 release start t=([\d.]+)", t)]
    rows = sorted(set((float(x), float(y), float(z)) for x, y, z in re.findall(r"BUSY t=([\d.]+) dt=([\d.]+) busy=([\d.]+)", open(b).read())))
    if not ps or not rs or not rows: return None
    win = [(ps[0], ps[0] + D + 0.02), (rs[0], rs[0] + D + 0.02)]
    inw = [r for r in rows if any(x <= r[0] <= y for x, y in win)]
    f3 = [r for r in rows if r[0] >= ps[0]][:3]
    pre = [r for r in rows if ps[0] - 0.02 <= r[0] < ps[0]][-1:]   # the row whose frame holds the pull instant (cost2-V fix of cost2-S's 20 ms window)
    fL = pre + f3
    ex = set(f3)
    ld = loads.get(lbl, (99, 99))
    return dict(frames=[r[2] for r in inw], framesx=[r[2] for r in inw if r not in ex], med=st.median(r[2] for r in inw),
                p95=q([r[2] for r in inw], .95), p95x=q([r[2] for r in inw if r not in ex], .95),
                st3=max(r[2] for r in f3), stL=max(r[2] for r in fL), drops=sum(1 for r in inw if r[1] > 25),
                load=max(ld), ok=max(ld) < 30)
def reps(c):
    out = {}
    for f in glob.glob('%s/%s-%s-%s-*.busy' % (d, sc, sp, c)):
        m = re.search(r'-(\d+)\.busy$', f); r = run(os.path.basename(f)[:-5])
        if m and r: out[int(m.group(1))] = r
    return out
R = reps(ref)
def binp(n, k): return sum(math.comb(n, i) for i in range(k, n + 1)) / 2 ** n
res = {}
for c in cfgs:
    C = reps(c); keys = sorted(r for r in C if r in R and C[r]['ok'] and R[r]['ok'])
    print('== %s %s %s vs %s: %d pairs, loads %s, drops %s vs %s' % (sc, sp, c, ref, len(keys), ' '.join('%.0f' % max(C[r]['load'], R[r]['load']) for r in keys),
          sum(C[r]['drops'] for r in keys), sum(R[r]['drops'] for r in keys)))
    for m in ('med', 'p95', 'p95x', 'st3', 'stL'):
        k = sum(1 for r in keys if C[r][m] > R[r][m]); n = len(keys); p = binp(n, k) if n else 1
        if m in ('st3', 'stL'): cv = [C[r][m] for r in keys]; rv = [R[r][m] for r in keys]
        elif m == 'p95x': cv = [x for r in keys for x in C[r]['framesx']]; rv = [x for r in keys for x in R[r]['framesx']]
        else: cv = [x for r in keys for x in C[r]['frames']]; rv = [x for r in keys for x in R[r]['frames']]
        pm, rm, pp, rp = st.median(cv), st.median(rv), q(cv, .95), q(rv, .95)
        if m in ('p95', 'p95x'): ok = p >= 0.05 and pp <= rp; pool = 'pooled p95 %.2f vs %.2f' % (pp, rp)
        elif m == 'med': ok = p >= 0.05 and pm <= rm; pool = 'pooled med %.2f vs %.2f' % (pm, rm)
        else: ok = p >= 0.05 and pm <= rm and pp <= rp; pool = 'pooled med %.2f vs %.2f, p95 %.2f vs %.2f' % (pm, rm, pp, rp)
        print('  %-5s above %d/%d p=%.3f | %s -> %s | %s' % (m, k, n, p, pool, 'PASS' if ok else 'FAIL',
              ' '.join('%.1f/%.1f' % (C[r][m], R[r][m]) for r in keys)))
