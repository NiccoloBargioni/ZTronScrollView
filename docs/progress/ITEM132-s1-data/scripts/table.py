#!/usr/bin/env python3
# usage: table.py <lane log>...  one row per tag, one column per lane: the readout the tag measures (y, x, oy or ox).
import re, sys, subprocess
lanes = []
for f in sys.argv[1:]:
    txt = open(f).read()
    m = re.findall(r'full log: (\S+)', txt)
    if not m: continue
    rows = {}
    for line in open(m[-1], errors='replace'):
        k = line.find('UICTL m132 ')
        if k < 0: continue
        kv = dict(p.split('=', 1) for p in line[k + 11:].split() if '=' in p)
        rows[kv['tag']] = kv
    lanes.append((f.split('ui-')[-1].replace('.log', ''), rows))
tags = sorted({t for _, r in lanes for t in r})
print('tag        ' + ' '.join(f'{n:>12}' for n, _ in lanes))
for t in tags:
    cells = []
    for _, r in lanes:
        kv = r.get(t)
        if not kv: cells.append(f'{"-":>12}'); continue
        topo = kv['topo']
        if topo == 'both': c = f"{kv['x']}/{kv['y']}"
        elif topo == 'hplain': c = kv['x']
        elif topo == 'hnested': c = f"x{kv['x']} oy{kv['oy']}"
        elif topo == 'vnested': c = f"y{kv['y']} oy{kv['oy']}"
        elif topo == 'nested': c = f"oy{kv['oy']}"
        elif topo == 'pager': c = f"y{kv['y']} ox{kv['ox']}"
        else: c = kv['y']
        cells.append(f'{c:>12}')
    print(f'{t:<10} ' + ' '.join(cells))
