import re, sys, collections
f = sys.argv[1]
pat = re.compile(r"performing invalidation for \[(\w+)\] of: <([A-Za-z_.]+): (0x[0-9a-f]+);(.*?)layer = <[A-Za-z]+: (0x[0-9a-f]+)>")
probe = re.compile(r"ZZPROBE sv=(0x[0-9a-f]+) cls=(\S+) layer=(0x[0-9a-f]+) win=(\S+) wcls=(\S+) wlayer=(\S+) test=(\S+)")
norm = lambda a: hex(int(a, 16)) if a not in ('nil', '-') else a
owner = {}; inst = collections.OrderedDict()
for line in open(f, errors='replace'):
    for m in probe.finditer(line):
        sv, cls, layer, win, wcls, wlayer, test = m.groups()
        test = re.sub(r"^ZTronScrollViewTests\.", "", test).split('/')[0]
        owner.setdefault((norm(sv), norm(layer)), test)
        if win != 'nil': owner.setdefault((norm(win), norm(wlayer)), test)
    for m in pat.finditer(line):
        kind, cls, a, rest, layer = m.groups()
        k = (norm(a), norm(layer)); e = inst.setdefault(k, [cls, 0]); e[1] += 1
c = collections.Counter()
for k, (cls, n) in inst.items(): c[(owner.get(k, '?'), cls)] += n
for (o, cls), n in sorted(c.items()): print(f"{n:5d} {o:40s} {cls}")
