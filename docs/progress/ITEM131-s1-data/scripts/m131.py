#!/usr/bin/env python3
# usage: m131.py <lane log>...  per row: topo/page deg v mover (O outer, I inner, B both, - none), y/ox, ask, samples, race prediction
import sys, re, os
def full(f):
    m = None
    for line in open(f, errors='replace'):
        mm = re.search(r'full log: (\S+)', line)
        if mm: m = mm.group(1)
    return m
def rng(s):
    if not s or s in ('-', '?'): return None
    a, b = s.split('..'); return float(a), float(b)
def moved(r, thr=2.5):
    if r is None: return False
    return max(abs(r[0]), abs(r[1])) > thr and (r[1] - r[0]) > thr
def race(ts, h=10.0, inner_axis='y'):
    # first sample where |dx|>=h (outer) or |dy|>=h (inner); tie -> 'T'
    if not ts or ts in ('-', '?'): return '?'
    for it in ts.split(';'):
        if ':' not in it: continue
        t, d = it.split(':'); dx, dy = map(float, d.split(','))
        o = abs(dx) >= h; i = abs(dy) >= h
        if o and i: return 'T'
        if o: return 'O'
        if i: return 'I'
    return '>'
def kv(s):
    out = {}
    for tok in s.split(' '):
        if '=' in tok:
            k, v = tok.split('=', 1)
            if k == 'page' and 'page' in out: out['rpage'] = v; continue
            out[k] = v
    return out
for f in sys.argv[1:]:
    fl = full(f)
    print(f"== {os.path.basename(f)}  {open(f).read().strip().splitlines()[-1][:60] if os.path.getsize(f) else ''}")
    if not fl or not os.path.exists(fl): print('  no full log'); continue
    rows = []
    for line in open(fl, errors='replace'):
        if 'm131vel' in line and 'UICTL' in line: print('  ' + line[line.find('m131vel'):].strip())
        if 'UICTL m131 ' in line:
            d = kv(line[line.find('UICTL m131 ') + 11:].strip())
            xr, yr = rng(d.get('xr')), rng(d.get('yr'))
            mv = ('B' if moved(xr) and moved(yr) else 'O' if moved(xr) else 'I' if moved(yr) else '-')
            rows.append(('P', int(d['deg']), int(d['v']), mv, f"y={d.get('y')} ox={d.get('ox')} xr={d.get('xr')} yr={d.get('yr')}", d.get('ask'), d.get('ts'), race(d.get('ts'))))
        if 'NESTED m131 ' in line:
            d = kv(line[line.find('NESTED m131 ') + 12:].strip())
            pg = int(d['page']); xr = rng(d.get('xr'))
            other = rng(d.get('yr')) if pg == 1 else rng(d.get('zr'))
            mv = ('B' if moved(xr) and moved(other) else 'O' if moved(xr) else 'I' if moved(other) else '-')
            rows.append((f"N{pg}", int(d['deg']), int(d['v']), mv, f"rpage={d.get('rpage')} ox={d.get('ox')} xr={d.get('xr')} yr={d.get('yr')} zr={d.get('zr')}", d.get('ask'), d.get('ts'), race(d.get('ts'))))
    rows.sort(key=lambda r: (r[0], r[2], r[1]))
    for r in rows:
        ts = r[6] or ''
        print(f"  {r[0]:3} {r[1]:3d}° v{r[2]:<5d} {r[3]}  race={r[7]}  ask={r[5]}  {r[4]}  ts={ts}")
