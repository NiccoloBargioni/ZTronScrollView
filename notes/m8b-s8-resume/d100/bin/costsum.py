import re, sys, statistics as st
# d100-ui T16: costsum.py <full.log> <busy.log>: per config the per-run median / P90 main-thread busy ms per frame (and CPU
# ms) over the drag window [press, release + 1 s], then the median over the runs.
log, busy = sys.argv[1], sys.argv[2]
marks = {}
for m in re.finditer(r"COSTMARK (\S+) (\d+) ([\d.]+) ([\d.]+)", open(log, errors="replace").read()):
    marks.setdefault(m.group(1), []).append((float(m.group(3)), float(m.group(4))))
runs = []
cur = None
for line in open(busy):
    if line.startswith("RUN "):
        m = re.search(r"-ZTronCostLabel (\S+)", line); cur = {"label": m.group(1) if m else "?", "f": []}; runs.append(cur)
    elif line.startswith("BUSY") and cur is not None:
        d = dict(kv.split("=") for kv in line.split()[1:]); cur["f"].append({k: float(v) for k, v in d.items()})
def q(v, k): v = sorted(v); return v[min(len(v) - 1, int(k * len(v)))] if v else float("nan")
seen = {}
res = {}
for r in runs:
    i = seen.get(r["label"], 0); seen[r["label"]] = i + 1
    ms = marks.get(r["label"], [])
    if i >= len(ms): continue
    a, b = ms[i]
    fs = [f for f in r["f"] if a <= f["wall"] <= b + 1.0]
    if not fs: continue
    res.setdefault(r["label"], []).append((st.median([f["busy"] for f in fs]), q([f["busy"] for f in fs], 0.9),
                                           st.median([f["cpu"] for f in fs]), q([f["cpu"] for f in fs], 0.9),
                                           sum(f["busy"] for f in fs) / (b + 1.0 - a), len(fs), st.median([f["dt"] for f in fs])))
for k, v in res.items():
    print(f"{k:12s} runs {len(v)} busyMed {st.median([x[0] for x in v]):.3f} busyP90 {st.median([x[1] for x in v]):.3f} "
          f"cpuMed {st.median([x[2] for x in v]):.3f} cpuP90 {st.median([x[3] for x in v]):.3f} busyMsPerS {st.median([x[4] for x in v]):.1f} "
          f"frames {st.median([x[5] for x in v]):.0f} dt {st.median([x[6] for x in v]):.2f}  per-run med {[round(x[0],2) for x in v]}")
