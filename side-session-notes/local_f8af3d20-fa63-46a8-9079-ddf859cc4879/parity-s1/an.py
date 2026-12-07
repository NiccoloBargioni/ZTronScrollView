import sys,re
# usage: an.py <lane> <section-regex> <keys comma> [tol]
lane, sec, keys = sys.argv[1], sys.argv[2], sys.argv[3].split(',')
tol = float(sys.argv[4]) if len(sys.argv) > 4 else 1.0
S='/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-elastic-kirch-23bf73/bf4d2b6d-d578-4ead-b884-246ab44b9290/scratchpad'
for line in open(f'{S}/out/{lane}/log.txt'):
    if 'PARITY' not in line or 'Test Case' in line: continue
    head, _, raw = line.partition(' | ')
    label = head.split('PARITY ')[1]
    if not re.search(sec, label): continue
    d = dict(t.split('=',1) for t in raw.split() if '=' in t)
    cells=[]; flag=''
    for k in keys:
        vals = {p: d.get(f'{p}.{k}', '-') for p in 'nbz'}
        cells.append(f"{k}:{vals['n']}/{vals['b']}/{vals['z']}")
        try:
            n=float(vals['n']); z=float(vals['z'])
            if abs(n-z) > tol: flag+=f' !{k}'
        except: 
            if vals['n'] not in ('-',) and vals['z'] not in ('-',) and vals['n']!=vals['z'] and k in ('id','pt','edge','user','x','y'): flag+=f' !{k}'
    print(f"{label[:70]:70s} {'  '.join(cells)}{flag}")
