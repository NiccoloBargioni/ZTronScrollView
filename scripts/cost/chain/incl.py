#!/usr/bin/env python3
"""incl.py <folded dir> <cell> <program> <gesture> <phase> [<ref cell>] [--top N] [--self] [--ms X [Y]]
Inclusive (or --self: leaf) share of each function in a cell's collapsed stacks, in percent of the phase's samples, or in
the unit given by --ms (the phase's ms or M instructions per frame: share x value; with a reference cell: its value second,
and the list is the difference candidate - reference). Recursion counts a function once per stack."""
import sys, os
args = sys.argv[1:]
opt = {'--top': '40'}
pos = []
while args:
    a = args.pop(0)
    if a == '--top': opt[a] = args.pop(0)
    elif a == '--self': opt[a] = True
    elif a == '--ms':
        opt[a] = [float(args.pop(0))]
        if args and args[0].replace('.', '', 1).isdigit(): opt[a].append(float(args.pop(0)))
    else: pos.append(a)
d, cell, prog, g, phase = pos[:5]
ref = pos[5] if len(pos) > 5 else None

def load(c):
    f = os.path.join(d, '%s.%s.%s.%s.folded' % (c, prog, g, phase))
    tot, acc = 0, {}
    if not os.path.exists(f): return 0, {}
    for line in open(f, errors='replace'):
        line = line.rstrip('\n')
        if not line: continue
        st, n = line.rsplit(' ', 1)
        n = int(n); tot += n
        fr = st.split(';')
        keys = [fr[-1]] if '--self' in opt else set(fr)
        for k in keys: acc[k] = acc.get(k, 0) + n
    return tot, acc

ta, a = load(cell)
ms = opt.get('--ms')
va = ms[0] if ms else 100.0
if ref:
    tb, b = load(ref)
    vb = ms[1] if ms and len(ms) > 1 else va
    keys = set(a) | set(b)
    rows = sorted(((a.get(k, 0) / max(ta, 1) * va - b.get(k, 0) / max(tb, 1) * vb, a.get(k, 0) / max(ta, 1) * va, b.get(k, 0) / max(tb, 1) * vb, k) for k in keys),
                  key=lambda r: -abs(r[0]))
    print('%s (%d samples) minus %s (%d samples), %s %s %s' % (cell, ta, ref, tb, prog, g, phase))
    for dlt, x, y, k in rows[:int(opt['--top'])]: print('  %+7.2f  %6.2f - %6.2f  %s' % (dlt, x, y, k[:150]))
else:
    rows = sorted(((n / max(ta, 1) * va, k) for k, n in a.items()), reverse=True)
    print('%s (%d samples), %s %s %s' % (cell, ta, prog, g, phase))
    for x, k in rows[:int(opt['--top'])]: print('  %6.2f  %s' % (x, k[:150]))
