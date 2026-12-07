#!/usr/bin/env python3
"""cost4-E eng.py <dir> <cfgA> <cfgB> [speeds]: the engine's OWN main-thread time (E4T tick + layout + kvo durations, ms) per run,
in windows: first = pull mark .. +100 ms (the first raise), pull = the pull window (D + 20 ms), rel = the release window; also the max
single engine call per window. Paired by (speed, rep); one-sided sign test B < A and medians."""
import sys, re, glob, os, math, statistics as st
d, A, B = sys.argv[1], sys.argv[2], sys.argv[3]; sps = sys.argv[4] if len(sys.argv) > 4 else 'nfLM'
def one(f, D):
    t = open(f, errors='replace').read()
    p = re.findall(r"pull start t=([\d.]+)", t); r = re.findall(r"release start t=([\d.]+)", t)
    if not p or not r: return None
    p, r = float(p[0]), float(r[0])
    ev = sorted(set((float(a), k, float(x)) for k, a, s, x in re.findall(r"E4T (tick|layout|kvo) t=([\d.]+) s=([\d.]+) dur=([\d.]+)", t)))
    def w(a, b): v = [x for tt, k, x in ev if a <= tt < b]; return (sum(v), max(v) if v else 0)
    return dict(first=w(p, p + 0.1), pull=w(p, p + D + 0.02), rel=w(r, r + D + 0.02))
def binp(n, k): return sum(math.comb(n, i) for i in range(k, n + 1)) / 2 ** n
for sp in sps:
    D = 1.0 if sp in 'nL' else 0.3; R = {}
    for c in (A, B):
        for f in glob.glob('%s/*-%s-%s-*.log' % (d, sp, c)):
            lab = os.path.basename(f)[:-4]; rep = lab.rsplit('-', 1)[1]
            if lab[:-len(rep) - 1].split('-', 2)[2] != c: continue
            x = one(f, D)
            if x: R.setdefault(c, {})[rep] = x
    if A not in R or B not in R: continue
    ks = sorted(set(R[A]) & set(R[B]))
    for win in ('first', 'pull', 'rel'):
        for j, nm in ((0, 'sum'), (1, 'max')):
            a = [R[A][k][win][j] for k in ks]; b = [R[B][k][win][j] for k in ks]
            k = sum(1 for x, y in zip(a, b) if y < x)
            print('%s %-5s %s n=%d  %s med %.3f | %s med %.3f | B lower %d/%d p=%.3f' % (sp, win, nm, len(ks), A, st.median(a), B, st.median(b), k, len(ks), binp(len(ks), k)))
