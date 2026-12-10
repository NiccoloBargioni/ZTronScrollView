#!/usr/bin/env python3
"""cost4-E tl.py <log> <busy> [from] [to]: one timeline around the pull: busy rows (stamp - pull) and E4T / GAPC events."""
import sys, re
lg, bz = sys.argv[1], sys.argv[2]; a = float(sys.argv[3]) if len(sys.argv) > 3 else -0.03; b = float(sys.argv[4]) if len(sys.argv) > 4 else 0.09
t = open(lg, errors='replace').read(); ps = float(re.search(r"pull start t=([\d.]+)", t).group(1))
ev = []
for m in re.finditer(r"BUSY t=([\d.]+) dt=([\d.]+) busy=([\d.]+) commit=([\d.]+) iters=(\d+) cpu=([\d.]+)", open(bz).read()):
    ev.append((float(m.group(1)) - ps, 'ROW busy=%s cpu=%s iters=%s' % (m.group(3), m.group(6), m.group(5))))
for m in re.finditer(r"E4T (\S+) t=([\d.]+) s=([\d.]+) dur=([\d.]+)", t): ev.append((float(m.group(2)) - ps, '  %s s=%s dur=%s' % (m.group(1), m.group(3), m.group(4))))
for m in re.finditer(r"GAPC apply (\S+) t=([\d.]+) s=([\d.]+) visit=([\d.]+).*?changed=(\d+) drawn=(\d+)", t): ev.append((float(m.group(2)) - ps, '    apply %s s=%s visit=%s ch=%s dr=%s' % m.group(1, 3, 4, 5, 6)))
for m in re.finditer(r"GAPC apply\+ (\S+) t=([\d.]+) .*?dispc=([\d.]+) px=(\d+)", t): ev.append((float(m.group(2)) - ps, '    disp %s dispc=%s px=%s' % m.group(1, 3, 4)))
rs = re.search(r"release start t=([\d.]+)", t)
if rs: ev.append((float(rs.group(1)) - ps, '== RELEASE'))
seen = set()
for x, s in sorted(ev):
    if a <= x <= b and (x, s) not in seen: seen.add((x, s)); print('%+.4f %s' % (x, s))
