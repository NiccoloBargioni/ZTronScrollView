import sys, re
# resolve.py <file> <choice,...>: choice per conflict hunk: o (ours) t (theirs) b (ours then theirs) bb:<glue> (ours, glue, theirs)
path=sys.argv[1]; choices=sys.argv[2].split(';')
src=open(path).read().split('\n')
out=[]; i=0; k=0
while i < len(src):
    l=src[i]
    if l.startswith('<<<<<<< '):
        o=[];t=[];i+=1
        while not src[i].startswith('======='): o.append(src[i]); i+=1
        i+=1
        while not src[i].startswith('>>>>>>> '): t.append(src[i]); i+=1
        c=choices[k]; k+=1
        if c=='o': out+=o
        elif c=='t': out+=t
        elif c=='b': out+=o+t
        elif c.startswith('bb:'): out+=o+c[3:].split('\\n')+t
        else: raise SystemExit('bad choice '+c)
    else: out.append(l)
    i+=1
assert k==len(choices), (k, len(choices))
open(path,'w').write('\n'.join(out))
print(path, k, 'hunks')
