import sys, json, re
want = sys.argv[2]
cur = None
for line in open(sys.argv[1]):
    if line.startswith('=== '):
        cur = line[4:].strip(); continue
    if cur != want or not line.startswith('segment '):
        continue
    parts = re.split(r" (?=hdrJump |hdrBotJump |contentTopJump )", line.strip()[len("segment "):])
    seg = json.loads(parts[0])
    out = [str(seg["frames"]), "gap %s lat %s" % (seg["maxGap"], seg["maxLatMis"])]
    for p in parts[1:]:
        k, v = p.split(" ", 1)
        d = json.loads(v)
        if d is None:
            out.append(k + ": null")
        else:
            out.append("%s: %s->%s max %s@%s frac %s unm %s" % (k, d["from"], d["to"], d["maxStep"], d["atFrame"], d["fraction"], d["unmeasured"]))
    print(" | ".join(out))
