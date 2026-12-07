import sys,re
# usage: ga.py <lane> <label-regex> <keys comma> [panes=n,b,z,zt] [tol]
import os; S=os.path.dirname(os.path.abspath(__file__))
lane, sec, keys = sys.argv[1], sys.argv[2], sys.argv[3].split(',')
panes = sys.argv[4].split(',') if len(sys.argv) > 4 else ['n','b','z','zt']
tol = float(sys.argv[5]) if len(sys.argv) > 5 else 0.6
for line in open(f'{S}/{lane}.txt', errors='replace'):
    mm = re.search(r'PARITY (\d+\.\d+) (preferred|forced) (.*?) \| (.*)', line)
    if not mm: continue
    label, raw = mm.group(3), mm.group(4)
    if not re.search(sec, label): continue
    d = dict(t.split('=',1) for t in raw.split() if '=' in t)
    cells=[]; flag=''
    for k in keys:
        vals = [d.get(f'{p}.{k}', '-') for p in panes]
        cells.append(f"{k}:" + '/'.join(vals))
        ref = vals[0]
        for p, v in zip(panes[1:], vals[1:]):
            if v == '-' or ref == '-': continue
            try:
                if abs(float(v) - float(ref)) > tol: flag += f' !{p}.{k}'
            except ValueError:
                if v != ref: flag += f' !{p}.{k}'
    print(f"{label[:44]:44s} {' '.join(cells)}{flag}")
