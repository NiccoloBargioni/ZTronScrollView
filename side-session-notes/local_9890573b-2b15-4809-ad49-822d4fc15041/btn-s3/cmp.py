import sys, re, collections, statistics as st
B="/Users/admin/Library/Application Support/Claude/side-session-notes/local_596f62b3-e15c-4189-b807-22342177f597/btn-s2/"
def parse(paths):
    d=collections.defaultdict(list)
    for p in paths:
        for line in open(p):
            if not line.startswith('BDS lane='): continue
            m=dict(kv.split('=',1) for kv in line.split(' || ')[0].split()[1:] if '=' in kv)
            d[(m['lane'],m['start'],m['speed'],m['hold'])].append(int(m['x']))
    return d
os_=sys.argv[1]; new=sys.argv[2]
old=parse([B+f"{os_}.bds",B+f"{os_}-t.bds",B+f"{os_}-c.bds"])
nw=parse([new])
REST={'centre':110,'edge':64,'long':290}
rows=[]; dec_old=dec_new=n=0; err_old=[]; err_new=[]
for k in sorted(nw, key=lambda k:(k[1],k[2],float(k[3]))):
    lane,start,speed,hold=k
    nat=old.get(('native',start,speed,hold))
    if not nat: continue
    nm=st.mean(nat); zo=st.mean(old.get(('ztron',start,speed,hold),[float('nan')])); zn=st.mean(nw[k])
    r=REST[start]; f=lambda x: x>r+5
    n+=1; dec_old+= f(zo)!=f(nm); dec_new+= f(zn)!=f(nm)
    if f(nm) and f(zo): err_old.append(abs(zo-nm))
    if f(nm) and f(zn): err_new.append(abs(zn-nm))
    rows.append(f"{start:6} {speed:7} h={hold:4}  native {nm:6.0f}  ztron old {zo:6.0f}  new {zn:6.0f}{'  *' if f(zn)!=f(nm) else ''}")
print('\n'.join(rows))
print(f"drags {n}: wrong fling/rest old {dec_old} new {dec_new}; mean |dx| where both fling old {st.mean(err_old):.0f} (n={len(err_old)}) new {st.mean(err_new):.0f} (n={len(err_new)})")
