import re, sys, collections
f = sys.argv[1]
warn = re.compile(r"Object receiving repeated \[(\w+)\] invalidations: <([A-Za-z_.]+): (0x[0-9a-f]+);(.*?)layer = <[A-Za-z]+: (0x[0-9a-f]+)>")
probe_sv = re.compile(r"ZZPROBE sv=(0x[0-9a-f]+) cls=(\S+) layer=(0x[0-9a-f]+) win=(\S+) wcls=(\S+) wlayer=(\S+) test=(\S+)")
probe_gr = re.compile(r"ZZGR win=(0x[0-9a-f]+) wcls=(\S+) wlayer=(0x[0-9a-f]+) frame=.*? gr=(\S+) test=(\S+)")
mark = re.compile(r"ZZMARK test=(\S+)")
frame = re.compile(r"frame = \(([^)]*)\)")
norm = lambda a: hex(int(a, 16)) if a.startswith('0x') else a
short = lambda t: re.sub(r"/[A-Za-z]+\.swift:\d+:\d+$", "", re.sub(r"^ZTronScrollViewTests\.", "", t))
owner = {}; grs = collections.defaultdict(set); cur = '-'; rows = []
for i, line in enumerate(open(f, errors='replace')):
    m = mark.search(line)
    if m: cur = short(m.group(1))
    for m in probe_sv.finditer(line):
        sv, cls, layer, win, wcls, wlayer, test = m.groups()
        owner[(norm(sv), norm(layer))] = short(test)
        if win != 'nil': owner[(norm(win), norm(wlayer))] = short(test)
    for m in probe_gr.finditer(line):
        win, wcls, wlayer, gr, test = m.groups()
        k = (norm(win), norm(wlayer))
        if owner.get(k) != short(test): grs[k] = set()
        owner[k] = short(test); grs[k].add(gr)
    for m in warn.finditer(line):
        kind, cls, a, rest, layer = m.groups()
        fr = frame.search(rest); fr = fr.group(1) if fr else '?'
        k = (norm(a), norm(layer))
        rows.append((i+1, cls, norm(a), fr, owner.get(k, '?'), cur, ','.join(sorted(g for g in grs.get(k, ()) if not g.startswith('_UISystem')))))
c = collections.Counter()
for (ln, cls, a, fr, o, cur, g) in rows:
    print(f"{ln:6d} {cls:36s} {a} ({fr}) owner={o} running={cur} gr={g}")
    c[(o.split('/')[0], cls, g)] += 1
print()
for k, n in c.most_common(): print(n, k)
