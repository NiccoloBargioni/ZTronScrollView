import re,sys
def rows(p):
    seen=set(); out=[]
    for line in open(p,errors='replace'):
        m=re.search(r'SHEET os=(\S+) path=(\S+) case=(.*?) \| (.*?) \| xcui',line)
        if not m: continue
        key=line.strip()
        if key in seen: continue
        seen.add(key)
        kv=dict(re.findall(r'(\S+?)=(\S+)',m.group(4)))
        out.append((m.group(3),kv))
    return out
for p in sys.argv[1:]:
    print('#####',p.split('/')[-1])
    for c,k in rows(p):
        if 'variant=native' in c and not re.match(r'(Y4|C2|M2|D2)',c): continue
        drag=k.get('c.pan.ev.drag','?')
        path='sw' if drag not in('0','?') else ('-' if k.get('dragBegan')=='0' else 'PROXY')
        print(f"{c[:78]:78} det={k.get('det'):7} top={k.get('topMin')}..{k.get('topMax')} off={k.get('offMin')}..{k.get('offMax')}>{k.get('off')} both={k.get('both')} trk={k.get('trk')} swDrag={drag} {path}")
