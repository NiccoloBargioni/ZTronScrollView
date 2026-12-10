#!/usr/bin/env python3 -I
# bodies.py res/<lane>.txt...: for every scenario, the last S2COUNT line of each cfg; flags a cfg whose body counters differ from off / E.
import sys, re, collections
KEYS = ("content.body", "header.builder", "chromeLeaf.body", "header.frame", "contentOverlay.host.body", "transformHost.body", "indicators.host.body", "refresh.host.body")
for p in sys.argv[1:]:
    cur = None; rows = collections.OrderedDict()
    for l in open(p):
        m = re.match(r"--- (\S+) (\S+)-(\w+)-(\w+) ", l)
        if m: cur = (m.group(3), m.group(4)); rows[cur] = {}; continue
        if cur and l.startswith("at=") and "at=7.00" in l:
            rows[cur] = dict(re.findall(r"([\w.]+)=(\d+)", l))
    sc = collections.OrderedDict()
    for (s, c), d in rows.items(): sc.setdefault(s, {})[c] = d
    for s, cs in sc.items():
        ref = cs.get("off") or cs.get("E")
        for c, d in cs.items():
            diff = {k: (ref.get(k), d.get(k)) for k in ("content.body", "header.builder", "chromeLeaf.body", "header.frame") if ref and ref.get(k) != d.get(k)}
            print(f"{p.split('/')[-1]} {s:5s} {c:4s} content={d.get('content.body')} builder={d.get('header.builder')} chrome={d.get('chromeLeaf.body')} frame={d.get('header.frame')} {'DIFF vs ref ' + str(diff) if diff else 'equal'}")
