import json, os, sys, importlib.util
B="/Users/admin/Library/Application Support/Claude/side-session-notes/local_596f62b3-e15c-4189-b807-22342177f597/btn-s2"
spec=importlib.util.spec_from_file_location('analyze', os.path.join(B,'analyze.py')); an=importlib.util.module_from_spec(spec); spec.loader.exec_module(an)
def interp(ss, t):
    if t <= ss[0][0]: return ss[0][1]
    for (t1, x1), (t2, x2) in zip(ss, ss[1:]):
        if t1 <= t <= t2: return x1 + (x2 - x1) * ((t - t1) / (t2 - t1) if t2 > t1 else 0)
    return ss[-1][1]
def gate50(ss):
    tn, xn = ss[-1]; return (xn - interp(ss, tn - 0.050)) / 0.050
C="/Users/admin/Documents/ZTronScrollView/.build/cal"
for run in sys.argv[1:]:
  d=run if run.startswith("/") else os.path.join(C,run)
  for n in sorted(os.listdir(d)):
    if not n.endswith('.json'): continue
    j=json.load(open(os.path.join(d,n)))
    f=j['fingers']; ss=[]; lift=None; phases=set()
    for t,y,p in f:
        phases.add(p)
        if p==0:
            if ss and t==ss[-1][0]: ss[-1]=(t,y)
            else: ss.append((t,y))
        else: lift=t
    if len(ss)<2: continue
    if lift is None: lift=ss[-1][0]
    old=an.ztron_velocity(ss, lift)
    p1=an.ztron_velocity(ss, min(lift, ss[-1][0]+1/60), rest_timeout=1e9, rest_distance=-1)
    g=gate50(ss); new = p1 if abs(g)>=250 else 0
    print(f"{run} {n:24} ph={sorted(phases)} n={len(ss):3} gap={1000*(lift-ss[-1][0]):7.1f}ms old={-old:7.1f} new={-new:7.1f} p1={-p1:7.1f} g50={-g:7.1f}")
