import re, sys, collections
f = sys.argv[1]
pat = re.compile(r"performing invalidation for \[(\w+)\] of: <([A-Za-z_.]+): (0x[0-9a-f]+);(.*?)layer = <[A-Za-z]+: (0x[0-9a-f]+)>")
frame = re.compile(r"frame = \(([^)]*)\)")
inst = collections.OrderedDict()
for i, line in enumerate(open(f, errors='replace')):
    for m in pat.finditer(line):
        kind, cls, a, rest, layer = m.groups()
        fr = frame.search(rest); fr = fr.group(1) if fr else '?'
        e = inst.setdefault((cls, a, layer), {'n':0, 'fr':fr, 'first':i+1})
        e['n'] += 1
byc = collections.defaultdict(lambda: [0, 0, set(), collections.Counter()])
for (cls, a, layer), e in inst.items():
    b = byc[(cls, e['fr'])]; b[0] += 1; b[1] += e['n']; b[2].add(a); b[3][e['n']] += 1
for (cls, fr), (ni, nt, addrs, hist) in sorted(byc.items(), key=lambda kv: -kv[1][1]):
    print(f"{cls:45s} frame=({fr:28s}) instances={ni:4d} invalidations={nt:5d} addresses={len(addrs):4d} perInstance={dict(hist)}")
