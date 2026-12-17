import re, sys, collections
f = sys.argv[1]
minsum = int(sys.argv[2]) if len(sys.argv) > 2 else 20
pat = re.compile(r"\[ObservationTracking\] Observable object key path '\\\\?([A-Za-z_]+)\.[^']*' changed; performing invalidation for \[(\w+)\] of: <([A-Za-z_.]+): (0x[0-9a-f]+);(.*?)layer = <[A-Za-z]+: (0x[0-9a-f]+)>")
frame = re.compile(r"frame = \(([^)]*)\)")
addr = collections.OrderedDict()
n = 0
for i, line in enumerate(open(f, errors='replace')):
    for m in pat.finditer(line):
        n += 1
        model, kind, cls, a, rest, layer = m.groups()
        fr = frame.search(rest); fr = fr.group(1) if fr else '?'
        d = addr.setdefault(a, collections.OrderedDict())
        key = (cls, layer, fr)
        e = d.setdefault(key, {'n': 0, 'first': i+1, 'models': collections.Counter()})
        e['n'] += 1; e['models'][model + '/' + kind] += 1
print("parsed", n)
rows = sorted(addr.items(), key=lambda kv: -sum(e['n'] for e in kv[1].values()))
for a, d in rows:
    tot = sum(e['n'] for e in d.values())
    if tot < minsum: continue
    print(f"{a} total={tot} instances={len(d)}")
    for (cls, layer, fr), e in d.items():
        print(f"   {e['n']:3d} {cls} frame=({fr}) layer={layer} line={e['first']} {dict(e['models'])}")
