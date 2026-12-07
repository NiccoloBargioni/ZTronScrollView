#!/usr/bin/env python3
"""cost5-E fr1.py <dir> [cfg...]: first-raise engine calls per run (E4T + GAPC apply+): durations of the first pulled tick (t1), layout (l1),
second tick (t2, its set), second layout (l2), sum of the first 6 engine calls after the pull; warm lines; load."""
import sys, re, glob, os, statistics as st, collections
import os as _o; CPU = _o.environ.get("CPU") == "1"
d = sys.argv[1]; want = sys.argv[2:]
loads = {l.split()[0]: max(float(l.split()[3]), float(l.split()[5])) for l in open(d + '/runs.txt') if len(l.split()) > 5}
R = collections.defaultdict(list)
for f in sorted(glob.glob(d + '/*.log')):
    lb = os.path.basename(f)[:-4]; cfg = lb.split('-')[2]
    if want and cfg not in want: continue
    t = open(f, errors='replace').read()
    m = re.search(r"pull start t=([\d.]+)", t)
    if not m: continue
    ps = float(m.group(1))
    ev = [(float(a), k, float(s), float(c) if CPU and c else float(du)) for k, a, s, du, c in re.findall(r"E4T (\S+) t=([\d.]+) s=([\d.]+) dur=([\d.]+)(?: cpu=([-\d.]+))?", t)]
    ev = sorted(e for e in ev if e[0] >= ps and e[1] in ('tick', 'layout', 'kvo'))
    pulled = [e for e in ev if e[1] != 'kvo' and e[2] > 1.000001 or e[1] == 'kvo']
    first = [e for e in pulled if e[1] != 'kvo'][:6]
    sets = [float(x) for x in re.findall(r"GAPC apply\+ tickc t=[\d.]+ wr=[\d.]+ set=([\d.]+)", t)]
    lay1 = re.search(r"GAPC apply layout t=[\d.]+ s=[\d.]+ visit=([\d.]+) .*?kvo=([\d.]+) find=([\d.]+) gate=([\d.]+)", t)
    warm = ' '.join(re.findall(r"(E4 privwarmb?|E5 fwarm|E5 drywarm|E4 bridgewarm) ([\d.]+) ms", t) and ['%s %s' % x for x in re.findall(r"(E4 privwarmb?|E5 fwarm|E5 drywarm|E4 bridgewarm) ([\d.]+) ms", t)])
    if len(first) < 4: continue
    R[cfg].append(dict(t1=first[0][3], l1=first[1][3], t2=first[2][3], l2=first[3][3], sum6=sum(e[3] for e in first), set2=sets[0] if sets else -1,
                       kvo1=float(lay1.group(2)) if lay1 else -1, load=loads.get(lb, -1), warm=warm, lb=lb))
for c in (want or sorted(R)):
    v = R.get(c, [])
    if not v: print(c, 'no runs'); continue
    med = lambda k: st.median(x[k] for x in v)
    print('%-5s n=%d  t1 %.3f  l1 %.3f (kvo %.3f)  t2 %.3f (set %.3f)  l2 %.3f  sum6 %.3f  loads %s' % (c, len(v), med('t1'), med('l1'), med('kvo1'), med('t2'), med('set2'), med('l2'), med('sum6'), ','.join('%.0f' % x['load'] for x in v)))
    print('       per run sum6: %s | warm: %s' % (' '.join('%.2f' % x['sum6'] for x in v), v[0]['warm']))
