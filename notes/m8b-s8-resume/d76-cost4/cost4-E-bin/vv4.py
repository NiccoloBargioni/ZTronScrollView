#!/usr/bin/env python3
"""cost4-E vv4.py <dir> <ref> <cfg> [speeds=n,f,L,M] [floor=16]: A9 (b') per 13.12 + 14.11/14.12 + round 3's proposed 15.7.
Pairs by (speed, rep). Rows de-duplicated by STAMP (first kept). Windows: pull / release start + D + 20 ms (D 1 s n/L, 0.3 s f/M).
Start frame stL = max busy over [the last row stamped within 20 ms before the pull] + [the 3 rows after]; stLc = the same over cpu.
med / p95 over every window frame incl. the start rows; p95x without them (reported only).
VOID (each reported with its reason): nomark / norows; nostart (no meter row in the start window); short (meter ends before the
release window ends); load (>= 30 at start or end); lead (meter started < 0.3 s before the pull); stall (a row in the windows with
busy - cpu > 100 ms, or dt > 100 ms with cpu < dt / 2).
Decisions PER SPEED (fix of cost3-E verdict2's cross-speed pooling); pooled per pull time printed as an extra line only.
A speed with fewer valid pairs than the floor is printed as 'measured to N reps' (never as a full verdict).
PASS = one-sided 5 % sign test not significant AND pooled median <= ref AND (p95 rows, start rows) pooled p95 <= ref."""
import sys, os, re, glob, statistics as st, math
d, ref, cfg = sys.argv[1:4]; SPS = (sys.argv[4] if len(sys.argv) > 4 else 'n,f,L,M').split(',')
FLOOR = int(sys.argv[5]) if len(sys.argv) > 5 else 16
def q(v, k): v = sorted(v); return v[min(len(v) - 1, max(0, math.ceil(k * len(v)) - 1))] if v else float('nan')
loads = {}
for l in open(d + '/runs.txt'):
    p = l.split()
    try: loads[p[0]] = (float(p[3]), float(p[5]))
    except: pass
RX = re.compile(r"BUSY t=([\d.]+) dt=([\d.]+) busy=([\d.]+)(?:.*?cpu=([\d.]+))?")
def run(lbl, D):
    p, b = d + '/' + lbl + '.log', d + '/' + lbl + '.busy'
    if not (os.path.exists(p) and os.path.exists(b)): return None
    t = open(p, errors='replace').read()
    ps = re.findall(r"SPIKE28 pull start t=([\d.]+)", t); rs = re.findall(r"SPIKE28 release start t=([\d.]+)", t)
    if not ps or not rs: return dict(void='nomark')
    ps, rs = float(ps[0]), float(rs[0])
    by = {}
    for m in RX.finditer(open(b).read()):
        s = float(m.group(1)); by.setdefault(s, (s, float(m.group(2)), float(m.group(3)), float(m.group(4)) if m.group(4) else float(m.group(3))))
    rows = sorted(by.values())
    if not rows: return dict(void='norows')
    pre = [r for r in rows if ps - 0.02 <= r[0] < ps][-1:]
    f3 = [r for r in rows if r[0] >= ps][:3]; fL = pre + f3
    inw = sorted(set([r for r in rows if ps <= r[0] <= ps + D + .02 or rs <= r[0] <= rs + D + .02] + pre))
    ld = loads.get(lbl, (99, 99)); v = None
    if not f3: return dict(void='nostart')
    if rows[-1][0] < rs + D: v = 'short%.2f' % (rows[-1][0] - rs - D)
    elif max(ld) >= 30: v = 'load%.0f' % max(ld)
    elif rows[0][0] > ps - 0.3: v = 'lead%.2f' % (ps - rows[0][0])
    elif any(r[2] - r[3] > 100 or (r[1] > 100 and r[3] < r[1] / 2) for r in inw + fL): v = 'stall%.0f' % max(max(r[1], r[2]) for r in inw + fL)
    ex = set(fL)
    return dict(void=v, frames=[r[2] for r in inw], framesx=[r[2] for r in inw if r not in ex], stL=max(r[2] for r in fL),
                stLc=max(r[3] for r in fL), drops=sum(1 for r in inw if r[1] > 25), load=max(ld), rows=[r[2] for r in fL])
def reps(c, s):
    o = {}
    for f in glob.glob('%s/*-%s-%s-*.busy' % (d, s, c)):
        lab = os.path.basename(f)[:-5]
        if lab.split('-')[2] != c: continue
        r = run(lab, 1.0 if s in 'nL' else 0.3)
        if r: o[int(re.search(r'-(\d+)\.busy$', f).group(1))] = r
    return o
def binp(n, k): return sum(math.comb(n, i) for i in range(k, n + 1)) / 2 ** n
def val(x, m):
    return q(x['frames'], .5) if m == 'med' else q(x['frames'], .95) if m == 'p95' else q(x['framesx'], .95) if m == 'p95x' else x[m]
def verdict(C, R, keys, m):
    n = len(keys)
    if not n: return 'no pairs'
    k = sum(1 for x in keys if val(C[x], m) > val(R[x], m)); p = binp(n, k)
    tag = '' if n >= FLOOR else ' (measured to %d reps)' % n
    if m in ('stL', 'stLc'):
        cv = [C[x][m] for x in keys]; rv = [R[x][m] for x in keys]
        ok = p >= .05 and st.median(cv) <= st.median(rv) and q(cv, .95) <= q(rv, .95)
        return '%2d/%-2d p=%.3f med %.2f vs %.2f p95 %.2f vs %.2f %s%s' % (k, n, p, st.median(cv), st.median(rv), q(cv, .95), q(rv, .95), 'PASS' if ok else 'FAIL', tag)
    key = 'framesx' if m == 'p95x' else 'frames'
    cv = [v for x in keys for v in C[x][key]]; rv = [v for x in keys for v in R[x][key]]
    if m == 'med': ok = p >= .05 and st.median(cv) <= st.median(rv); return '%2d/%-2d p=%.3f %.2f vs %.2f %s%s' % (k, n, p, st.median(cv), st.median(rv), 'PASS' if ok else 'FAIL', tag)
    ok = p >= .05 and q(cv, .95) <= q(rv, .95); return '%2d/%-2d p=%.3f %.2f vs %.2f %s%s' % (k, n, p, q(cv, .95), q(rv, .95), 'PASS' if ok else 'FAIL', tag)
allC, allR = {}, {}
MS = os.environ.get('MS', 'med,p95,p95x,stL,stLc').split(',')
for s in SPS:
    C, R = reps(cfg, s), reps(ref, s)
    keys = sorted(x for x in C if x in R and not C[x]['void'] and not R[x]['void'])
    vo = sorted('%d:%s%s' % (x, 'C ' if C[x]['void'] else 'R ', C[x]['void'] or R[x]['void']) for x in C if x in R and (C[x]['void'] or R[x]['void']))
    for x in keys: allC[(s, x)] = C[x]; allR[(s, x)] = R[x]
    ld = max([max(C[x]['load'], R[x]['load']) for x in keys] or [0])
    print('%s vs %s %s: %d pairs, void %s, maxload %.0f, drops %d vs %d' % (cfg, ref, s, len(keys), vo or '-', ld, sum(C[x]['drops'] for x in keys), sum(R[x]['drops'] for x in keys)))
    for m in MS: print('   %-4s %s' % (m, verdict(C, R, keys, m)))
for grp, name in ((('n', 'f'), '1s'), (('L', 'M'), '4s')):
    ks = [k for k in allC if k[0] in grp]
    if ks and len(set(k[0] for k in ks)) == 2: print('%s vs %s pooled %s (extra, decides nothing): stL %s | stLc %s' % (cfg, ref, name, verdict(allC, allR, ks, 'stL'), verdict(allC, allR, ks, 'stLc')))
