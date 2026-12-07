#!/usr/bin/env python3
"""d76:swiftui real-header meter (lossless simctl PNGs of the seam lab with -ZTronSeamRealHeader <k>).

Elements = row bands of dark pixels (black on the lab's pure red, r < 128 on the red/black axis) inside the red header;
the last band (the shapes row) is split into columns. Per element: the bbox in pt (px / 3) and the 10-90 % red-channel
edge widths of every red<->black transition along rows (h) and columns (v): "all" and "stem" (straight: the crossing moves
< 0.35 px between neighbouring scanlines), as in s8/i28-stretch-blur/edges.py.

usage: realmeter.py measure a.png [b.png ...]
       realmeter.py compare --d69 base-held.png --ref native-at-s.png --rest variant-rest.png variant-held.png [...]
         geometry: each element's bbox against D69's held bbox (max |d edge| in pt); magnification: element height
         against the variant's own rest; crispness: all / stem edge widths against the native reference at s.
"""
import sys, json
import numpy as np
from PIL import Image

HI, LO, PX = 230.0, 25.0, 3.0
NAMES = ["symbol", "fixed22", "title3", "georgia", "nofont", "rect", "circle", "triangle"]


def load(p):
    return np.asarray(Image.open(p).convert("RGB")).astype(np.float64)


def runs_of(idx, gap):
    if len(idx) == 0:
        return []
    out, start, prev = [], idx[0], idx[0]
    for x in idx[1:]:
        if x - prev > gap:
            out.append((start, prev)); start = x
        prev = x
    out.append((start, prev))
    return out


def header(a):
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    red = (g < 70) & (b < 70) & (r > 200)
    rows = np.where(red.mean(axis=1) > 0.25)[0]
    top, bot = max(runs_of(rows, 1), key=lambda t: t[1] - t[0])
    return top, bot


def crossings(v):
    out, n, i = [], len(v), 0
    last_ext, last_kind = None, None
    while i < n:
        kind = "h" if v[i] >= HI else ("l" if v[i] <= LO else None)
        if kind:
            if last_kind and kind != last_kind and i - last_ext <= 12:
                seg = v[last_ext:i + 1]
                mono = np.all(np.diff(seg) <= 0) if last_kind == "h" else np.all(np.diff(seg) >= 0)
                if mono:
                    def cross(level):
                        for k in range(len(seg) - 1):
                            a, b = seg[k], seg[k + 1]
                            if (a - level) * (b - level) <= 0 and a != b:
                                return last_ext + k + (a - level) / (a - b)
                        return None
                    c1, c2 = cross(HI), cross(LO)
                    if c1 is not None and c2 is not None:
                        out.append(((c1 + c2) / 2, abs(c2 - c1), last_kind + kind))
            last_ext, last_kind = i, kind
        i += 1
    return out


def edge_stats(rch):
    res = {}
    for name, img in (("h", rch), ("v", rch.T)):
        per = [crossings(img[k]) for k in range(img.shape[0])]
        allw = [c[1] for line in per for c in line]
        st = []
        for k in range(1, img.shape[0] - 1):
            for pos, w, kind in per[k]:
                if any(abs(pos - q) < 0.35 and kk == kind for q, _, kk in per[k - 1]) and \
                   any(abs(pos - q) < 0.35 and kk == kind for q, _, kk in per[k + 1]):
                    st.append(w)
        res[name] = {"n": len(allw), "all": float(np.mean(allw)) if allw else None,
                     "ns": len(st), "stem": float(np.mean(st)) if st else None}
    return res


def measure(p):
    a = load(p)
    top, bot = header(a)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    axis = (g < 70) & (b < 70)
    dark = axis & (r < 128)
    dark[:top + 1] = False
    dark[bot:] = False
    rows = np.where(dark.any(axis=1))[0]
    bands = runs_of(rows, 3)
    els = []
    for bi, (y0, y1) in enumerate(bands):
        cols = np.where(dark[y0:y1 + 1].any(axis=0))[0]
        parts = runs_of(cols, 4) if bi == len(bands) - 1 and len(bands) >= 6 else [(cols.min(), cols.max())]
        for (x0, x1) in parts:
            sub = dark[y0:y1 + 1, x0:x1 + 1]
            ys, xs = np.where(sub)
            bx0, bx1, by0, by1 = x0 + xs.min(), x0 + xs.max(), y0 + ys.min(), y0 + ys.max()
            m = 3
            crop = a[max(top, by0 - m):min(bot, by1 + m) + 1, max(0, bx0 - m):bx1 + m + 1, 0]
            els.append({"bbox_pt": [bx0 / PX, by0 / PX, (bx1 + 1) / PX, (by1 + 1) / PX], **edge_stats(crop)})
    for i, e in enumerate(els):
        e["name"] = NAMES[i] if len(els) == len(NAMES) else "e%d" % i
    return {"file": p, "header_pt": [top / PX, (bot + 1) / PX], "elements": els}


def fmt_el(e):
    x0, y0, x1, y1 = e["bbox_pt"]
    return "%-9s x %6.1f-%6.1f y %6.1f-%6.1f (%5.1f x %5.1f) | h all %.2f stem %s | v all %.2f stem %s" % (
        e["name"], x0, x1, y0, y1, x1 - x0, y1 - y0, e["h"]["all"] or 0,
        "%.2f" % e["h"]["stem"] if e["h"]["stem"] else "  - ", e["v"]["all"] or 0,
        "%.2f" % e["v"]["stem"] if e["v"]["stem"] else "  - ")


def blur(e):
    """One number per element: the mean of the available stem widths (h, v), else the mean 'all' width."""
    st = [e[k]["stem"] for k in ("h", "v") if e[k]["stem"] and e[k]["ns"] >= 6]
    if st:
        return float(np.mean(st)), "stem"
    al = [e[k]["all"] for k in ("h", "v") if e[k]["all"]]
    return float(np.mean(al)), "all"


def main():
    args = sys.argv[1:]
    if args[0] == "measure":
        for p in args[1:]:
            m = measure(p)
            print("%s header %.1f-%.1f pt, %d elements" % (p.split("/")[-1], *m["header_pt"], len(m["elements"])))
            for e in m["elements"]:
                print("  " + fmt_el(e))
        return
    if args[0] == "compare":
        def opt(k):
            i = args.index(k); v = args[i + 1]; del args[i:i + 2]; return v
        d69, ref, rest = measure(opt("--d69")), measure(opt("--ref")), measure(opt("--rest"))
        for p in args[1:]:
            v = measure(p)
            print("== %s  (vs D69 %s, ref %s, rest %s)" % (p.split("/")[-1], d69["file"].split("/")[-1],
                                                            ref["file"].split("/")[-1], rest["file"].split("/")[-1]))
            if len(v["elements"]) != len(d69["elements"]):
                print("  element count %d vs D69 %d: geometry per element skipped" % (len(v["elements"]), len(d69["elements"])))
            by = {e["name"]: e for e in v["elements"]}
            for e69 in d69["elements"]:
                e = by.get(e69["name"])
                if e is None:
                    print("  %-9s missing" % e69["name"]); continue
                dgeo = max(abs(a - b) for a, b in zip(e["bbox_pt"], e69["bbox_pt"]))
                er = {x["name"]: x for x in rest["elements"]}.get(e["name"])
                eref = {x["name"]: x for x in ref["elements"]}.get(e["name"])
                mag = (e["bbox_pt"][3] - e["bbox_pt"][1]) / (er["bbox_pt"][3] - er["bbox_pt"][1]) if er else float("nan")
                bv, kind = blur(e)
                br, kindr = blur(eref) if eref else (float("nan"), "")
                print("  %-9s max|d edge| vs D69 %6.2f pt | height x%.3f vs rest | edge %.2f px vs ref %.2f (%s) -> x%.2f" % (
                    e["name"], dgeo, mag, bv, br, kind, bv / br if br else float("nan")))


if __name__ == "__main__":
    main()
