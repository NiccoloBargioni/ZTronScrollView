#!/usr/bin/env python3
"""costtab.py <d100vv output file>: one markdown table per speed: row | pairs | med | p95 | stL (value vs ref, sign count, verdict)."""
import sys, re
rows = {}; order = []; cur = None
for line in open(sys.argv[1]):
    m = re.match(r'(\S+) vs (\S+) ([nf]): (\d+) pairs \[(.*?)\] maxload ([\d.]+) void (.*) drops (\d+) vs (\d+)', line)
    if m:
        cur = (m.group(1), m.group(2), m.group(3)); rows[cur] = dict(pairs=m.group(4), full=m.group(5), maxload=m.group(6),
                                                                   drops='%s/%s' % (m.group(8), m.group(9)))
        order.append(cur); continue
    m = re.match(r'\s+(med|p95)\s+(\d+)/(\d+)\s+p=([\d.]+) ([\d.]+) vs ([\d.]+) \(([+-]?\d+) %\) (PASS|FAIL)', line)
    if m and cur:
        rows[cur][m.group(1)] = '%s vs %s (%s %%) %s/%s p=%s %s' % (m.group(5), m.group(6), m.group(7) if m.group(7).startswith('-') else '+' + m.group(7).lstrip('+'),
                                                             m.group(2), m.group(3), m.group(4), m.group(8)); continue
    m = re.match(r'\s+stL\s+(\d+)/(\d+)\s+p=([\d.]+) med ([\d.]+) vs ([\d.]+) p95 ([\d.]+) vs ([\d.]+) (PASS|FAIL)', line)
    if m and cur:
        rows[cur]['stL'] = 'med %s vs %s, p95 %s vs %s, %s/%s p=%s %s' % (m.group(4), m.group(5), m.group(6), m.group(7), m.group(1), m.group(2), m.group(3), m.group(8))
for s in ('n', 'f'):
    print('\n| %s: row | pairs | med (ms) | p95 (ms) | start frame stL (ms) |' % s)
    print('|---|---|---|---|---|')
    for k in order:
        if k[2] != s: continue
        r = rows[k]
        print('| %s vs %s | %s | %s | %s | %s |' % (k[0], k[1], r['pairs'], r.get('med', '-'), r.get('p95', '-'), r.get('stL', '-')))
