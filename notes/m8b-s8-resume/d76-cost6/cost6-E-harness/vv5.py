#!/usr/bin/env python3
"""cost5-V vv5 (from cost4-T vv4.py; 16.11 void rule busy-cpu>20 & busy>3cpu, FULL only at >=16) <dir> <ref> <cfg> [speeds=n,f,L,M] [minreps=16]: A9 (b') per 13.12 + 14.11 + 14.12 + 15.7 (proposed), paired by (speed, rep).
Rows de-duplicated by STAMP (first kept). Windows: pull / release start .. + D + 20 ms (D 1 s n/L, 0.3 s f/M). Start frame stL = the last row
stamped within 20 ms before the pull + the 3 rows after (max busy); stLc = the same rows' cpu. med / p95 over every window frame incl. the
start rows; p95x without them (reported only). VOID (each reported with its reason): load >= 30 at start/end; meter lead < 0.3 s; the start
window holds no row after the pull; the meter stops before the release window ends; a host stall (a row with busy - cpu > 100 ms, or
dt > 100 ms with cpu < dt / 2). Verdict PER SPEED (no cross-speed pooling); pooled 1 s / 4 s lines are informational. A speed with fewer than
minreps valid pairs is reported as 'measured to N reps', never as a full row. PASS = one-sided 5 % sign test not failing AND pooled median
<= ref AND pooled p95 <= ref (start rows: over the per-run stL values)."""
import sys, os, re, glob, statistics as st, math
d, ref, cfg = sys.argv[1:4]; SPS = (sys.argv[4] if len(sys.argv) > 4 else 'n,f,L,M').split(','); MINR = int(sys.argv[5]) if len(sys.argv) > 5 else 16
def q(v, k): v = sorted(v); return v[min(len(v) - 1, max(0, math.ceil(k * len(v)) - 1))] if v else float('nan')
loads = {}
for l in open(d + '/runs.txt'):
    p = l.split()
    try: loads[p[0]] = (float(p[3]), float(p[5]))
    except: pass
RX = re.compile(r"BUSY t=([\d.]+) dt=([\d.]+) busy=([\d.]+)(?: commit=([\d.]+))?(?:.*?cpu=([\d.]+))?")
def run(lbl, D):
    p, b = d + '/' + lbl + '.log', d + '/' + lbl + '.busy'
    if not (os.path.exists(p) and os.path.exists(b)): return None
    t = open(p, errors='replace').read()
    ps = re.findall(r"SPIKE28 pull start t=([\d.]+)", t); rs = re.findall(r"SPIKE28 release start t=([\d.]+)", t)
    if not ps or not rs: return dict(void='nomark')
    ps, rs = float(ps[0]), float(rs[0])
    by = {}
    for m in RX.finditer(open(b).read()):
        s = float(m.group(1)); by.setdefault(s, (s, float(m.group(2)), float(m.group(3)), float(m.group(5)) if m.group(5) else float(m.group(3)), float(m.group(4) or 0)))
    rows = sorted(by.values())
    if not rows: return dict(void='norows')
    pre = [r for r in rows if ps - 0.02 <= r[0] < ps][-1:]
    f3 = [r for r in rows if r[0] >= ps][:3]; fL = pre + f3
    inw = sorted(set([r for r in rows if ps <= r[0] <= ps + D + .02 or rs <= r[0] <= rs + D + .02] + pre))
    ld = loads.get(lbl, (99, 99)); v = None
    if max(ld) >= 30: v = 'load%.0f' % max(ld)
    elif rows[0][0] > ps - 0.3: v = 'lead%.2f' % (ps - rows[0][0])
    elif not f3 or f3[0][0] > ps + 0.1: v = 'nostart'
    elif rows[-1][0] < rs + D: v = 'short'
    elif any(r[2] - r[3] > 20 and r[2] > 3 * r[3] for r in inw + fL): v = 'stall%.1f/%.1f' % max(((r[2], r[3]) for r in inw + fL if r[2] - r[3] > 20 and r[2] > 3 * r[3]))
    ex = set(fL)
    return dict(void=v, nopre=not pre, frames=[r[2] for r in inw], framesx=[r[2] for r in inw if r not in ex], stL=max(r[2] for r in fL) if fL else 0,
                stLc=max(r[3] for r in fL) if fL else 0, rows4=[r[2] for r in fL], com4=[r[4] for r in fL], drops=sum(1 for r in inw if r[1] > 25), load=max(ld))
def reps(c, s):
    o = {}
    for f in glob.glob('%s/*-%s-%s-*.busy' % (d, s, c)):
        r = run(os.path.basename(f)[:-5], 1.0 if s in 'nL' else 0.3)
        if r: o[int(re.search(r'-(\d+)\.busy$', f).group(1))] = r
    return o
def binp(n, k): return sum(math.comb(n, i) for i in range(k, n + 1)) / 2 ** n
def stat(x, m):
    return q(x['frames'], .5) if m == 'med' else q(x['frames'], .95) if m == 'p95' else q(x['framesx'], .95) if m == 'p95x' else x[m]
def verdict(C, R, keys, m):
    n = len(keys)
    if not n: return 'no pairs'
    k = sum(1 for x in keys if stat(C[x], m) > stat(R[x], m)); p = binp(n, k)
    if m in ('stL', 'stLc'):
        cv = [C[x][m] for x in keys]; rv = [R[x][m] for x in keys]
        ok = p >= .05 and st.median(cv) <= st.median(rv) and q(cv, .95) <= q(rv, .95)
        return '%2d/%-2d p=%.3f med %.2f vs %.2f p95 %.2f vs %.2f %s' % (k, n, p, st.median(cv), st.median(rv), q(cv, .95), q(rv, .95), 'PASS' if ok else 'FAIL')
    key = 'framesx' if m == 'p95x' else 'frames'
    cv = [v for x in keys for v in C[x][key]]; rv = [v for x in keys for v in R[x][key]]
    if m == 'med': ok = p >= .05 and st.median(cv) <= st.median(rv); return '%2d/%-2d p=%.3f %.2f vs %.2f %s' % (k, n, p, st.median(cv), st.median(rv), 'PASS' if ok else 'FAIL')
    ok = p >= .05 and q(cv, .95) <= q(rv, .95); return '%2d/%-2d p=%.3f %.2f vs %.2f %s' % (k, n, p, q(cv, .95), q(rv, .95), 'PASS' if ok else 'FAIL')
allC, allR = {}, {}
for s in SPS:
    C, R = reps(cfg, s), reps(ref, s)
    keys = sorted(x for x in C if x in R and not C[x]['void'] and not R[x]['void'])
    vo = sorted('%d:%s/%s' % (x, C[x]['void'] if x in C else 'missing', R[x]['void'] if x in R else 'missing') for x in set(C) | set(R) if (x not in C or x not in R or C[x]['void'] or R[x]['void']))
    for x in keys: allC[(s, x)] = C[x]; allR[(s, x)] = R[x]
    ld = max([max(C[x]['load'], R[x]['load']) for x in keys] or [0])
    tag = 'FULL 16+' if len(keys) >= max(16, MINR) else 'measured to %d reps (short of 16: never a full lane)' % len(keys)
    print('%s vs %s %s: %d pairs [%s], void %s, nopre %d/%d, maxload %.0f, drops %d vs %d' % (cfg, ref, s, len(keys), tag, vo or '-', sum(C[x]['nopre'] for x in keys), sum(R[x]['nopre'] for x in keys), ld, sum(C[x]['drops'] for x in keys), sum(R[x]['drops'] for x in keys)))
    for m in ('med', 'p95', 'p95x', 'stL', 'stLc'): print('   %-4s %s' % (m, verdict(C, R, keys, m)))
    if keys:
        for nm, X in ((cfg, C), (ref, R)):
            cols = list(zip(*[X[x]['rows4'] + [float('nan')] * (4 - len(X[x]['rows4'])) for x in keys if len(X[x]['rows4']) == 4]))
            if cols: print('   rows %-4s r-1..r2 med %s' % (nm, ' / '.join('%.2f' % st.median(c) for c in cols)))
            cc = list(zip(*[X[x]['com4'] for x in keys if len(X[x]['com4']) == 4]))
            if cc: print('   commit %-4s r-1..r2 med %s' % (nm, ' / '.join('%.2f' % st.median(c) for c in cc)))
for grp, name in ((('n', 'f'), '1s'), (('L', 'M'), '4s')):
    ks = [k for k in allC if k[0] in grp]
    if ks and len(set(k[0] for k in ks)) == 2: print('(info) %s vs %s pooled %s: stL %s | stLc %s' % (cfg, ref, name, verdict(allC, allR, ks, 'stL'), verdict(allC, allR, ks, 'stLc')))
