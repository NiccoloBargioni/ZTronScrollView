import re, sys, collections
f = sys.argv[1]
pat = re.compile(r"performing invalidation for \[(\w+)\] of: <([A-Za-z_.]+): (0x[0-9a-f]+);(.*?)layer = <[A-Za-z]+: (0x[0-9a-f]+)>")
probe = re.compile(r"ZZPROBE sv=(0x[0-9a-f]+) cls=(\S+) layer=(0x[0-9a-f]+) win=(\S+) wcls=(\S+) wlayer=(\S+) test=(\S+)")
norm = lambda a: hex(int(a, 16)) if a not in ('nil', '-') else a
owner = {}   # (addr, layer) -> test
inst = collections.OrderedDict()  # (addr, layer) -> [cls, n, firstline]
for i, line in enumerate(open(f, errors='replace')):
    for m in probe.finditer(line):
        sv, cls, layer, win, wcls, wlayer, test = m.groups()
        test = re.sub(r"^ZTronScrollViewTests\.", "", test); test = re.sub(r"/[A-Za-z]+\.swift:\d+:\d+$", "", test)
        owner.setdefault((norm(sv), norm(layer)), test)
        if win != 'nil': owner.setdefault((norm(win), norm(wlayer)), test)
    for m in pat.finditer(line):
        kind, cls, a, rest, layer = m.groups()
        k = (norm(a), norm(layer))
        e = inst.setdefault(k, [cls, 0, i+1]); e[1] += 1
byaddr = collections.defaultdict(list)
for (a, l), (cls, n, first) in inst.items(): byaddr[a].append((first, cls, l, n, owner.get((a, l), '?')))
# freed = instance followed by another instance at same address
freed = collections.Counter(); kept = collections.Counter(); suites = collections.defaultdict(collections.Counter)
for a, lst in byaddr.items():
    lst.sort()
    for j, (first, cls, l, n, t) in enumerate(lst):
        suite = t.split('/')[0]
        if j < len(lst) - 1: freed[(suite, cls)] += n
        else: kept[(suite, cls)] += n
print("== counted (logged) invalidations of instances whose address was taken again later (freed), by suite/class")
for (s, c), n in freed.most_common(): print(f"  {n:4d} {s:40s} {c}")
print("== last instance at an address (may be kept or freed without reuse)")
for (s, c), n in kept.most_common(25): print(f"  {n:4d} {s:40s} {c}")
if len(sys.argv) > 2:
    for a, lst in sorted(byaddr.items(), key=lambda kv: -sum(x[3] for x in kv[1])):
        if sum(x[3] for x in lst) < int(sys.argv[2]) or len(lst) < 2: continue
        print(a, sum(x[3] for x in lst))
        for first, cls, l, n, t in lst: print(f"    {n:3d} {cls:35s} {t}")
