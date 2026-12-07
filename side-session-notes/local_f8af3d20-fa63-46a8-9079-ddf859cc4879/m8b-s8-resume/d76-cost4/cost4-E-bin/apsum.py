#!/usr/bin/env python3
"""apsum.py <dir> [ref]: appear frame = max busy of the rows in [S2APPEAR - 20 ms, S2APPEAR + 250 ms] (rows unique by stamp), and
the sum of busy in that window; per config range / median; paired sign vs ref (default off)."""
import sys, re, glob, os, statistics as st, math
d = sys.argv[1]; ref = sys.argv[2] if len(sys.argv) > 2 else 'off'; R = {}; S = {}
for b in glob.glob(d + '/AP-*.busy'):
    lbl = os.path.basename(b)[:-5]; _, c, r = lbl.split('-')
    t = open(d + '/' + lbl + '.log', errors='replace').read(); m = re.search(r"S2APPEAR t=([\d.]+)", t)
    rows = {}
    for x, z in re.findall(r"BUSY t=([\d.]+) dt=[\d.]+ busy=([\d.]+)", open(b).read()): rows.setdefault(float(x), float(z))
    if not m or not rows: continue
    a = float(m.group(1)); w = [z for x, z in sorted(rows.items()) if a - 0.02 <= x <= a + 0.25]
    if w: R.setdefault(c, {})[int(r)] = max(w); S.setdefault(c, {})[int(r)] = sum(w)
def binp(n, k): return sum(math.comb(n, i) for i in range(k, n + 1)) / 2 ** n
for c in sorted(R):
    v = [R[c][k] for k in sorted(R[c])]; s = [S[c][k] for k in sorted(S[c])]
    x = ''
    if c != ref and ref in R:
        ks = [k for k in R[c] if k in R[ref]]; k = sum(R[c][q] > R[ref][q] for q in ks)
        x = ' above %s %d/%d p=%.3f' % (ref, k, len(ks), binp(len(ks), k))
    print('%-4s n=%d max-frame med %.1f range %.1f-%.1f | window-sum med %.1f%s | %s' % (c, len(v), st.median(v), min(v), max(v), st.median(s), x, ' '.join('%.1f' % y for y in v)))
