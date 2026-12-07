import json, os, importlib.util
B="/Users/admin/Library/Application Support/Claude/side-session-notes/local_596f62b3-e15c-4189-b807-22342177f597/btn-s2"
spec=importlib.util.spec_from_file_location('analyze', os.path.join(B,'analyze.py')); an=importlib.util.module_from_spec(spec); spec.loader.exec_module(an)
fast=[(0.0172, 510), (0.0359, 435), (0.0522, 359), (0.0695, 285), (0.0855, 217), (0.1017, 165), (0.1199, 158)]; fl=0.1337
med=[(0.0000, 588), (0.0168, 563), (0.0334, 537), (0.0499, 509), (0.0666, 481), (0.0834, 452), (0.0999, 424), (0.1173, 396), (0.1346, 370), (0.1505, 345), (0.1672, 323), (0.1838, 308)]; ml=0.2008
for name,ss,l in [('fast',fast,fl),('medium',med,ml)]:
    print(name, repr(-an.ztron_velocity(ss,l)), repr(-an.ztron_velocity(ss,min(l,ss[-1][0]+1/60),rest_timeout=1e9,rest_distance=-1)))
j=json.load(open('/Users/admin/Documents/ZTronScrollView/.build/cal/run4/ztron-edge.json'))
ss=[];lift=None
for t,y,p in j['fingers']:
    if p==0:
        if ss and t==ss[-1][0]: ss[-1]=(t,y)
        else: ss.append((t,y))
    else: lift=t
t0=ss[0][0]
print('edge fingers', [(round(t-t0,4), round(y,2)) for t,y in ss], 'lift', round(lift-t0,4))
r=[(round(t-t0,4), round(y,2)) for t,y in ss]; rl=round(lift-t0,4)
print('edge', repr(-an.ztron_velocity(r,rl)), repr(-an.ztron_velocity(r,min(rl,r[-1][0]+1/60),rest_timeout=1e9,rest_distance=-1)))
print(j['os'], j['variant'], j['gesture'])
