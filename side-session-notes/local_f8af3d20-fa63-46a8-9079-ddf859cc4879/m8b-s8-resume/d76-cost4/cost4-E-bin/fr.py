#!/usr/bin/env python3
"""cost4-E fr.py <dir> <glob>: per run, the engine's first raised events after the pull (E4T kind:dur ms, s > 1 only), the sum of
the first 6, and the start-window rows (busy, ms)."""
import sys, re, glob, os
for f in sorted(glob.glob(os.path.join(sys.argv[1], sys.argv[2] + '.log'))):
    t = open(f, errors='replace').read(); m = re.search(r"pull start t=([\d.]+)", t)
    if not m: print(os.path.basename(f), 'nomark'); continue
    ps = float(m.group(1))
    ev = [(float(a), k, float(s), float(d)) for k, a, s, d in re.findall(r"E4T (\S+) t=([\d.]+) s=([\d.]+) dur=([\d.]+)", t)]
    ev = sorted(set(e for e in ev if e[0] >= ps and (e[2] > 1.00001 or e[1].startswith('probe'))))
    ev = [e for e in ev if e[1] in ('tick', 'layout', 'kvo')][:8]
    bz = open(f[:-4] + '.busy').read() if os.path.exists(f[:-4] + '.busy') else ''
    rows = {}
    for x, b in re.findall(r"BUSY t=([\d.]+) dt=[\d.]+ busy=([\d.]+)", bz): rows.setdefault(float(x), float(b))
    rr = [b for x, b in sorted(rows.items()) if ps - 0.02 <= x <= ps + 0.09]
    print('%-55s sum6 %.2f | %s | rows %s' % (os.path.basename(f)[:-4], sum(e[3] for e in ev[:6]),
          ' '.join('%s:%.2f' % (e[1][0], e[3]) for e in ev), ' '.join('%.1f' % b for b in rr)))
