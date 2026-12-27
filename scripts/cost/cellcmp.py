#!/usr/bin/env python3
"""cellcmp.py <unit> <phases file A> <phases file B> <cell,cell,...> [phase,phase,...]: the per-cell medians of two lanes side by side."""
import sys, re
unit, fa, fb, cells = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4].split(',')
want = sys.argv[5].split(',') if len(sys.argv) > 5 else ['down', 'start', 'early', 'late', 'hold', 'lift', 'after']
def read(f):
    d, cur = {}, None
    for line in open(f, errors='replace'):
        m = re.match(r'cell (\S+) \[', line)
        if m: cur = m.group(1); continue
        if line.startswith(('pair ', '== ', 'profile ')) or (line.strip() and not line.startswith(' ')): cur = None if not m else cur
        m = re.match(r'\s+g(\d) \S+\s+(\S+)\s+(.*)', line)
        if cur and m:
            for part in m.group(3).split('|'):
                w = part.split()
                if len(w) >= 2 and w[0] == unit:
                    try: d[(cur, int(m.group(1)), m.group(2))] = float(w[1])
                    except ValueError: pass
    return d
A, B = read(fa), read(fb)
for c in cells:
    print(c)
    for g in (1, 2, 3):
        row = []
        for p in want:
            a, b = A.get((c, g, p)), B.get((c, g, p))
            row.append('%s %s/%s' % (p, '-' if a is None else '%.2f' % a, '-' if b is None else '%.2f' % b))
        print('  g%d  ' % g + '  '.join(row))
