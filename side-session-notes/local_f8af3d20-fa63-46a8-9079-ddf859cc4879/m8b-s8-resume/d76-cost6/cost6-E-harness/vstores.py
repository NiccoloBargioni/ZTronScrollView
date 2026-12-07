#!/usr/bin/env python3
"""cost-V vstores.py <log>...: A9 (d): GAPC apply bytes vs s; rest estimate = bytes at the smallest s > 1 divided by s^2; max ratio bytes / (rest s^2)."""
import sys, re
for p in sys.argv[1:]:
    t = open(p, errors='replace').read()
    a = [(float(s), int(b)) for s, b in re.findall(r"GAPC apply \S+ t=[\d.]+ s=([\d.]+) .*? bytes=(\d+)", t) if float(s) > 1.0001 and int(b) > 0]
    if not a: print(p, 'no applies'); continue
    a.sort(); s0, b0 = a[0]; rest = b0 / s0 ** 2
    r = [b / (rest * s * s) for s, b in a]
    print('%s: applies %d s %.4f..%.4f rest~%d B, bytes at smax %d (%.2f MB), ratio to s2*rest min %.4f max %.4f' % (p.split('/')[-1], len(a), s0, a[-1][0], rest, a[-1][1], a[-1][1] / 1e6, min(r), max(r)))
