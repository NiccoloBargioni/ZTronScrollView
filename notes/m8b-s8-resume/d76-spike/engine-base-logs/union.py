import re, sys
sets = []
for p in sys.argv[1:]:
    s = set()
    for line in open(p, errors="replace"):
        m = re.match(r"\s+uncovered (\S+):(\d+):", line)
        if m: s.add((m.group(1), int(m.group(2))))
    sets.append(s)
inter = set.intersection(*sets) if sets else set()
print("runs:", len(sets), [len(s) for s in sets], "uncovered in every run:", len(inter))
for f, n in sorted(inter): print(f"  {f}:{n}")
