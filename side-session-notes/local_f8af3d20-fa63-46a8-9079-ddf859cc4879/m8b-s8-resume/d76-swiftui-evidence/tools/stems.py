#!/usr/bin/env python3
"""d76:swiftui stem table: per variant, the seam-lab text's stem widths held at 60 / 120 pt (s 1.25 / 1.5) against the
native references rendered at the magnified point size (ref30 = 24 x 1.25, ref36 = 24 x 1.5, same lane), the text box
(magnification), and the rest identity against the base rest shot (pixels that differ, whole screen and below the
status bar).
usage: stems.py <shot-dir> [--prefix nf-] [--base base] [--ref30 ref30] [--ref36 ref36] v1 v2 ...
"""
import sys, os
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import edges  # noqa: E402


def opt(args, k, d):
    if k in args:
        i = args.index(k); v = args[i + 1]; del args[i:i + 2]; return v
    return d


def diff(a, b):
    if not (os.path.exists(a) and os.path.exists(b)):
        return None
    x = np.asarray(Image.open(a).convert("RGB")).astype(int)
    y = np.asarray(Image.open(b).convert("RGB")).astype(int)
    if x.shape != y.shape:
        return ("shape", x.shape, y.shape)
    d = np.any(x != y, axis=2)
    return int(d.sum()), int(d[186:].sum()), int(np.abs(x - y).max())


def stem(m):
    return m["h"]["smean"], m["v"]["smean"]


def main():
    args = sys.argv[1:]
    root = args.pop(0)
    prefix = opt(args, "--prefix", "")
    base = opt(args, "--base", "base")
    r30 = edges.measure(os.path.join(root, opt(args, "--ref30", "ref30") + ".png"))
    r36 = edges.measure(os.path.join(root, opt(args, "--ref36", "ref36") + ".png"))
    rest0 = os.path.join(root, prefix + base + "-rest.png")
    m0 = edges.measure(rest0)
    print("refs: rest %s box %dx%d stem %.3f/%.3f | ref30 box %dx%d stem %.3f/%.3f | ref36 box %dx%d stem %.3f/%.3f" % (
        os.path.basename(rest0), *m0["box"][2:], *stem(m0), *r30["box"][2:], *stem(r30), *r36["box"][2:], *stem(r36)))
    print("%-10s %-22s %-38s %-38s %s" % ("variant", "rest box / diff px", "held 60 (s 1.25): box, stem h/v, x ref30",
                                         "held 120 (s 1.5): box, stem h/v, x ref36", ""))
    for v in args:
        cells = []
        rp = os.path.join(root, prefix + v + "-rest.png")
        if os.path.exists(rp):
            mr = edges.measure(rp)
            d = diff(rp, rest0)
            ds = "-" if d is None else "%d/%d/%d" % d if len(d) == 3 else str(d)
            cells.append(("%dx%d " % (mr["box"][2], mr["box"][3]) if "box" in mr else "no-text ") + ds)
        else:
            cells.append("-")
        for h, ref in (("h60", r30), ("h120", r36)):
            p = os.path.join(root, prefix + v + "-" + h + ".png")
            if not os.path.exists(p):
                cells.append("-"); continue
            m = edges.measure(p)
            if "error" in m:
                cells.append(m["error"][:36]); continue
            sh, sv = stem(m)
            rh, rv = stem(ref)
            cells.append("%dx%d %.2f/%.2f x%.2f/x%.2f" % (m["box"][2], m["box"][3], sh or 0, sv or 0,
                                                          (sh or 0) / rh, (sv or 0) / rv))
        print("%-10s %-22s %-38s %-38s" % (v, *cells))


if __name__ == "__main__":
    main()
