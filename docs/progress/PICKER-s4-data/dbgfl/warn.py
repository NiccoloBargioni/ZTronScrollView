import re, sys, collections
f = sys.argv[1]
warn = re.compile(r"Object receiving repeated \[(\w+)\] invalidations: <([A-Za-z_.]+): (0x[0-9a-f]+);(.*?)layer = <[A-Za-z]+: (0x[0-9a-f]+)>")
probe = re.compile(r"ZZ(?:PROBE|GR) (?:sv|win)=(0x[0-9a-f]+) .*?(?:layer|wlayer)=(0x[0-9a-f]+)")
probe_sv = re.compile(r"ZZPROBE sv=(0x[0-9a-f]+) cls=(\S+) layer=(0x[0-9a-f]+) win=(\S+) wcls=(\S+) wlayer=(\S+) test=(\S+)")
probe_gr = re.compile(r"ZZGR win=(0x[0-9a-f]+) wcls=(\S+) wlayer=(0x[0-9a-f]+) frame=.*? gr=(\S+) test=(\S+)")
mark = re.compile(r"ZZMARK test=(\S+)")
frame = re.compile(r"frame = \(([^)]*)\)")
norm = lambda a: hex(int(a, 16)) if a.startswith('0x') else a
short = lambda t: re.sub(r"/[A-Za-z]+\.swift:\d+:\d+$", "", re.sub(r"^ZTronScrollViewTests\.", "", t))
owner = {}; cur = '-'; rows = []
for i, line in enumerate(open(f, errors='replace')):
    m = mark.search(line)
    if m: cur = short(m.group(1))
    for m in probe_sv.finditer(line):
        sv, cls, layer, win, wcls, wlayer, test = m.groups()
        owner.setdefault((norm(sv), norm(layer)), short(test))
        if win != 'nil': owner.setdefault((norm(win), norm(wlayer)), short(test))
    for m in probe_gr.finditer(line):
        win, wcls, wlayer, gr, test = m.groups()
        owner.setdefault((norm(win), norm(wlayer)), short(test) + '[gr ' + gr + ']')
    for m in warn.finditer(line):
        kind, cls, a, rest, layer = m.groups()
        fr = frame.search(rest); fr = fr.group(1) if fr else '?'
        rows.append((i+1, kind, cls, norm(a), norm(layer), fr, cur))
c = collections.Counter()
for (ln, kind, cls, a, layer, fr, cur) in rows:
    o = owner.get((a, layer), '?')
    print(f"{ln:6d} {kind:16s} {cls:36s} {a} ({fr}) owner={o} running={cur}")
    c[(o.split('/')[0] if o != '?' else '?:' + cur.split('/')[0], cls)] += 1
print()
for k, n in c.most_common(): print(n, k)
