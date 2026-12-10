import json, os, sys
# d100-ui: per scenario: seam |max| (all measured frames), rest seams, and per motion segment the analyzer's largest
# single-vsync step as a fraction of the segment's change (header bottom, content top; app-driven motions only).
root = sys.argv[1]
for name in sorted(os.listdir(root)):
    p = os.path.join(root, name, "summary.json")
    if not os.path.isfile(p): continue
    s = json.load(open(p))
    fr = []
    for g in s.get("segments", []):
        for k in ("hdrBotJump", "contentTopJump"):
            j = g.get(k) or {}
            if j.get("fractionPerVsync") is not None and abs(j.get("totalChange") or 0) > 20:
                fr.append(j["fractionPerVsync"])
    rs = s.get("restSeam") or {}
    print(f"{name:32s} meas {s.get('measuredFrames'):4} gap {s.get('maxGap')} ovl {s.get('maxOverlap')} rest [{rs.get('min')},{rs.get('max')}] "
          f"maxVsyncFrac {max(fr) if fr else '-'} rej {s.get('rejectedFrames')} amb {s.get('ambiguousFrames')}")
