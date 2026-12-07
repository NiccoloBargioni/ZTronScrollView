#!/usr/bin/env python3
"""cost5-E rows.py <dir> [cfg...]: per config, medians of the busy meter's rows around the pull (pre, P0..P4) for busy and cpu, over all
runs and speeds in <dir> (diagnostic; any load); plus the release's first rows R0..R6."""
import sys, re, glob, os, statistics as st, collections
d = sys.argv[1]; want = sys.argv[2:]
RX = re.compile(r"BUSY t=([\d.]+) dt=([\d.]+) busy=([\d.]+)(?: commit=([\d.]+))?(?:.*?cpu=([\d.]+))?")
A = collections.defaultdict(lambda: collections.defaultdict(list))
for b in glob.glob(d + '/*.busy'):
    lb = os.path.basename(b)[:-5]; p = lb.split('-'); cfg = p[2]; sp = p[1]
    if want and cfg not in want: continue
    lg = open(d + '/' + lb + '.log', errors='replace').read()
    m = re.search(r"pull start t=([\d.]+)", lg); r = re.search(r"release start t=([\d.]+)", lg)
    if not m: continue
    ps = float(m.group(1)); rs = float(r.group(1)) if r else 1e18
    by = {}
    for x in RX.finditer(open(b).read()):
        t = float(x.group(1)); by.setdefault(t, (t, float(x.group(3)), float(x.group(5) or x.group(3))))
    rows = sorted(by.values())
    pre = [x for x in rows if ps - 0.02 <= x[0] < ps][-1:]
    aft = [x for x in rows if x[0] >= ps][:5]; rel = [x for x in rows if x[0] >= rs][:7]
    if len(pre) < 1 or len(aft) < 5: continue
    for i, x in enumerate(pre + aft): A[(cfg, sp)]['b%d' % i].append(x[1]); A[(cfg, sp)]['c%d' % i].append(x[2])
    A[(cfg, sp)]['stL'].append(max(x[1] for x in pre + aft[:3])); A[(cfg, sp)]['stLc'].append(max(x[2] for x in pre + aft[:3]))
    for i, x in enumerate(rel): A[(cfg, sp)]['rb%d' % i].append(x[1]); A[(cfg, sp)]['rc%d' % i].append(x[2])
names = ['pre'] + ['P%d' % i for i in range(5)]
for k in sorted(A, key=lambda k: (k[1], want.index(k[0]) if k[0] in want else 0)):
    v = A[k]; n = len(v['b0'])
    f = lambda key: '%.2f' % st.median(v[key]) if v[key] else '-'
    print('%-5s %s n=%2d cpu %s | stLc %s stL %s | rel cpu %s' % (k[0], k[1], n, ' '.join('%s %s' % (nm, f('c%d' % i)) for i, nm in enumerate(names)), f('stLc'), f('stL'),
          ' '.join(f('rc%d' % i) for i in range(7))))
