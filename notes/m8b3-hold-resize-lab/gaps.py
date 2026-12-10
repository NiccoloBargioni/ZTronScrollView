import csv, sys, os, json
# fix-i21b: recording gaps > 0.1 s (frame:dt) and the summary's segment frames (the stimuli)
for d in sys.argv[1:]:
    d = d.rstrip("/")
    if not os.path.exists(d + "/frames.csv"):
        continue
    r = list(csv.DictReader(open(d + "/frames.csv")))
    gaps = []
    for a, b in zip(r, r[1:]):
        dt = float(b["t"]) - float(a["t"])
        if dt > 0.1:
            gaps.append("%s:%.2f" % (a["frame"], dt))
    print("%s frames %d gaps %s" % (d.split("/")[-1], len(r), " ".join(gaps)))
