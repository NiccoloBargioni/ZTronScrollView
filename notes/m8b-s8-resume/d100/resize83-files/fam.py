import re,sys
rows={}
for l in open(sys.argv[1],errors='ignore'):
    m=re.match(r'RZ83[FT] (\w+) (\S+): content (\w+) ([-\d.]+)->([-\d.]+) frac ([\d.]+) \| header (\w+) ([-\d.]+)->([-\d.]+) frac ([\d.]+) \|\s*(?:seam )?(\w+) \[?([-\d.]+)\.\.([-\d.]+)\]? ?\| traj c (\S*) h (\S*)',l)
    if not m: 
        m2=re.match(r'RZ83[FT] ',l)
        if m2: print("UNPARSED",l[:200])
        continue
    p,name,cs,c0,c1,cf,hs,h0,h1,hf,sk,s0,s1,tc,th=m.groups()
    rows.setdefault(name,{})[p]=(cs,float(c0),float(c1),float(cf),hs,float(h0),float(h1),float(hf),sk,float(s0),float(s1),tc,th)
bad=0
for n,d in rows.items():
    out=[]
    for p in ('preferred','forcedFallback'):
        if p not in d: out.append(p[:4]+':-'); continue
        r=d[p]
        flags=[]
        if r[0]=='STEP': flags.append('cSTEP%.2f'%r[3])
        if r[4]=='STEP': flags.append('hSTEP%.2f'%r[7])
        if r[8]=='SEAM': flags.append('SEAM[%.0f..%.0f]'%(r[9],r[10]))
        out.append(p[:4]+':'+(','.join(flags) if flags else 'ok')+' c%.0f>%.0f h%.0f>%.0f'%(r[1],r[2],r[5],r[6]))
    print('%-62s %s'%(n,' | '.join(out)))
