#!/usr/bin/env python3
"""cost5-E apv.py <dir> <cfg> <ref> [min]: appear frame (cost4-A's definition): max busy row in [mark - 20 ms, mark + 500 ms], rows unique by
stamp; sum over the same window. cold = S2APPEAR, sheet = S2APPEAR2. VOID: no mark, empty window, meter ends before mark + 500 ms, host stall
(busy - cpu > 100 ms in the window). Verdict paired by rep: one-sided 5 % sign test not significant AND pooled median AND p95 (nearest rank) <= ref."""
import sys, re, glob, os, statistics as st, math
d, cfg, ref = sys.argv[1:4]; MIN = int(sys.argv[4]) if len(sys.argv) > 4 else 8
RX = re.compile(r"BUSY t=([\d.]+) dt=([\d.]+) busy=([\d.]+)(?: commit=([\d.]+))?(?:.*?cpu=([\d.]+))?")
def q(v, k): v = sorted(v); return v[min(len(v) - 1, max(0, math.ceil(k * len(v)) - 1))] if v else float('nan')
loads = {}
for l in open(d + '/runs.txt'):
    p = l.split()
    try: loads[p[0]] = max(float(p[3]), float(p[5]))
    except: pass
def one(lbl, mk):
    lg, b = d + '/' + lbl + '.log', d + '/' + lbl + '.busy'
    if not os.path.exists(b): return dict(void='nobusy')
    m = re.search(mk + r" t=([\d.]+)", open(lg, errors='replace').read())
    if not m: return dict(void='nomark')
    a = float(m.group(1)); by = {}
    for x in RX.finditer(open(b).read()):
        s = float(x.group(1)); by.setdefault(s, (s, float(x.group(2)), float(x.group(3)), float(x.group(5)) if x.group(5) else float(x.group(3))))
    rows = sorted(by.values()); w = [r for r in rows if a - 0.02 <= r[0] <= a + 0.5]
    if loads.get(lbl, 99) >= 30: return dict(void='load')
    if not w: return dict(void='empty')
    if rows[-1][0] < a + 0.5: return dict(void='short')
    if any(r[2] - r[3] > 100 for r in w): return dict(void='stall%.0f' % max(r[2] for r in w))
    return dict(void=None, mx=max(r[2] for r in w), sm=sum(r[2] for r in w), mxc=max(r[3] for r in w))
def binp(n, k): return sum(math.comb(n, i) for i in range(k, n + 1)) / 2 ** n
for mk, nm in (('S2APPEAR', 'cold'), ('S2APPEAR2', 'sheet')):
    C, R = {}, {}
    for X, c in ((C, cfg), (R, ref)):
        for f in glob.glob('%s/AP-%s-*.busy' % (d, c)):
            lbl = os.path.basename(f)[:-5]; X[int(lbl.split('-')[-1])] = one(lbl, mk + (r'(?!2)' if mk == 'S2APPEAR' else ''))
    vo = ['%d:%s/%s' % (k, C.get(k, {}).get('void', 'miss'), R.get(k, {}).get('void', 'miss')) for k in sorted(set(C) | set(R)) if C.get(k, {}).get('void', 'miss') or R.get(k, {}).get('void', 'miss')]
    ks = [k for k in C if k in R and not C[k]['void'] and not R[k]['void']]
    if not ks: print('%s %s vs %s: no pairs; void %s' % (nm, cfg, ref, vo)); continue
    for m in ('mx', 'sm', 'mxc'):
        cv = [C[k][m] for k in ks]; rv = [R[k][m] for k in ks]; a = sum(C[k][m] > R[k][m] for k in ks); p = binp(len(ks), a)
        ok = p >= .05 and st.median(cv) <= st.median(rv) and q(cv, .95) <= q(rv, .95)
        tag = '' if len(ks) >= MIN else ' [measured to %d reps]' % len(ks)
        print('%-5s %-5s vs %-5s %-3s %2d/%-2d p=%.3f med %.1f vs %.1f p95 %.1f vs %.1f %s%s' % (nm, cfg, ref, m, a, len(ks), p, st.median(cv), st.median(rv), q(cv, .95), q(rv, .95), 'PASS' if ok else 'FAIL', tag))
    if vo: print('      void %s' % ' '.join(vo))
