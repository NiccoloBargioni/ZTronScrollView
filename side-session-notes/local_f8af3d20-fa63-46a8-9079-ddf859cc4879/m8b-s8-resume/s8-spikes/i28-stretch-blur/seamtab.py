#!/usr/bin/env python3
"""i28: compact seam-lab table. usage: seamtab.py <run-dir>...
Per run: max |seam| (max of gap / overlap, ambiguous frames excluded by analyze.py), max lateral, hJ / cJ over all
segments, and the same without a hold-onset segment (a segment whose header change is the +60 pt hold onset), with the
recorder gap (ms) before each segment's worst header step (a gap > 40 ms before the step = the step spans dropped or
unrecorded frames)."""
import csv
import json
import os
import sys


def gap_before(rows, frame):
    prev = None
    for r in rows:
        f = int(r["frame"])
        if f == frame and prev is not None:
            return (float(r["t"]) - prev) * 1000
        prev = float(r["t"])
    return None


def main():
    print("| run | max seam | max lat | hJ / cJ (all) | onset hJ (gap ms) | other hJ / cJ | n meas |")
    print("|---|---|---|---|---|---|---|")
    for d in sys.argv[1:]:
        p = os.path.join(d, "summary.json")
        if not os.path.exists(p):
            continue
        s = json.load(open(p))
        rows = list(csv.DictReader(open(os.path.join(d, "frames.csv"))))
        seam = max(s.get("maxGap") or 0, s.get("maxOverlap") or 0)
        lat = s.get("maxLatMis")
        onset, other_h, other_c = None, 0.0, 0.0
        for seg in s.get("segments", []):
            hj = seg.get("hdrJump") or {}
            cj = seg.get("contentTopJump") or {}
            ch = hj.get("totalChange") or 0
            is_onset = abs(ch - 60) < 1.5 and hj.get("fraction") is not None and onset is None and \
                seg is s["segments"][0]
            if is_onset:
                onset = (hj.get("fraction"), gap_before(rows, hj.get("atFrame")))
            else:
                if hj.get("fraction") is not None:
                    other_h = max(other_h, hj["fraction"])
                if cj.get("fraction") is not None:
                    other_c = max(other_c, cj["fraction"])
        name = "/".join(d.rstrip("/").split("/")[-2:])
        on = "-" if onset is None else "%.2f (%s)" % (onset[0], "-" if onset[1] is None else "%.0f" % onset[1])
        print("| %s | %.2f | %s | %.2f / %.2f | %s | %.2f / %.2f | %d |" % (
            name, seam, "-" if lat is None else "%.2f" % lat, s.get("hdrJumpFraction") or 0,
            s.get("contentTopJumpFraction") or 0, on, other_h, other_c, s.get("measuredFrames") or 0))


if __name__ == "__main__":
    main()
