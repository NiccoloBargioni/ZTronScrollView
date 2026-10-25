#!/usr/bin/env python3 -I
"""Seam probe analysis: python3 -I scripts/seam/analyze.py <seam-*.tsv> [--frames] [--q1]

Segments a SeamProbeUITests log at its marks (rotate to landscape, rotate to portrait, resize narrow, resize wide) and
prints, per segment: the measurement callbacks (w.vp / w.cs / w.fit) with the transaction their cell leaf saw and
whether the leaf's Animatable value was interpolated; the effect evaluations (threads); and per drawn frame (a cluster
of effect evaluations) the content top edge, the header bottom edge, their gap and both progress curves.
"""
import sys


def parse(path):
    ev = []
    for line in open(path):
        p = line.rstrip("\n").split("\t")
        if len(p) < 4:
            continue
        f = {}
        rest = p[4] if len(p) > 4 else ""
        if p[3].startswith("tx.") or p[3] == "mark":
            f["raw"] = rest
        else:
            for kv in rest.split(" "):
                if "=" in kv:
                    k, v = kv.split("=", 1)
                    try:
                        f[k] = float(v.split("x")[0]) if k != "size" else v
                    except ValueError:
                        f[k] = v
        ev.append(dict(seq=int(p[0]), t=float(p[1]), th=p[2], kind=p[3], f=f))
    return ev


PRIOR = {}


def segments(ev):
    """Each segment starts with the last fx.* evaluation of every kind before its mark (what is on screen)."""
    names = ["rot-landscape", "rot-portrait"]
    marks = [i for i, e in enumerate(ev) if e["kind"] == "mark"]
    segs = []
    for j, i in enumerate(marks):
        end = marks[j + 1] if j + 1 < len(marks) else len(ev)
        raw = ev[i]["f"].get("raw", "")
        name = names.pop(0) if raw == "tap" and names else raw
        prior = {}
        for e in ev[:i]:
            if e["kind"].startswith("fx."):
                prior[e["kind"]] = e
        seg = ev[i:end]
        PRIOR[id(seg)] = prior
        segs.append((name, seg))
    return segs


def clusters(seg, gap=0.002):
    """Drawn frames: the effect evaluations of one main run-loop turn (between two `rl` beforeWaiting events; only the
    last evaluation of a turn reaches the screen). Background evaluations, if any, by time proximity."""
    out, cur = [], []
    last_t = None
    for e in seg:
        if e["kind"] == "rl":
            if cur:
                out.append(cur)
                cur = []
            continue
        if not e["kind"].startswith("fx."):
            continue
        if e["th"] != "M" and cur and last_t is not None and e["t"] - last_t > gap:
            out.append(cur)
            cur = []
        cur.append(e)
        last_t = e["t"]
    if cur:
        out.append(cur)
    return out


def q1(seg, t0):
    lines = []
    for e in seg:
        k = e["kind"]
        if k in ("w.vp", "w.cs", "w.fit", "m.fit", "m.fitpref", "m.fitdeliver"):
            f = e["f"]
            desc = " ".join(f"{a}={b}" for a, b in f.items())
            lines.append(f"  {1000*(e['t']-t0):8.1f}ms {e['th']} {k:12s} {desc}")
    for tag in ("vp", "cs", "fit", "ctl"):
        tx = [e for e in seg if e["kind"] == f"tx.{tag}"]
        an = [e for e in seg if e["kind"] == f"a.{tag}"]
        bd = [e for e in seg if e["kind"] == f"b.{tag}"]
        if not (tx or an or bd):
            continue
        vals = [e["f"].get("v", 0) for e in an]
        frac = [v for v in vals if abs(v - round(v)) > 1e-3]
        span = (an[-1]["t"] - an[0]["t"]) * 1000 if an else 0
        txs = sorted(set(e["f"]["raw"] for e in tx))
        lines.append(f"  cell {tag}: bodies={len(bd)} animatable-evals={len(an)} interpolated={len(frac)} span={span:.0f}ms "
                     f"main={sum(1 for e in an if e['th']=='M')}")
        for s in txs:
            lines.append(f"     tx: {s}")
    return lines


def frames(seg, t0, show):
    cl = clusters(seg)
    last = dict(PRIOR.get(id(seg), {}))
    rows = []
    for c in cl:
        for e in c:
            last[e["kind"]] = e
        if "fx.c" not in last:
            continue
        fc = last["fx.c"]["f"]
        top = fc.get("top")
        hb = last.get("fx.hdrB", {}).get("f", {}).get("h")
        hh = last.get("fx.hdrH", {}).get("f", {}).get("h")
        th = "".join(sorted(set(e["th"] for e in c)))
        kinds = ",".join(sorted(set(e["kind"][3:] for e in c)))
        rows.append(dict(t=c[0]["t"] - t0, th=th, w=fc.get("w"), h=fc.get("h"), top=top, hb=hb, hh=hh, kinds=kinds,
                         open=fc.get("open"), fast=fc.get("fast"), prog=fc.get("t")))
    if not rows:
        return ["  (no effect evaluations)"]
    w0, w1 = rows[0]["w"], rows[-1]["w"]
    h0, h1 = rows[0]["h"], rows[-1]["h"]
    b0, b1 = rows[0]["hb"], rows[-1]["hb"]
    tp0, tp1 = rows[0]["top"], rows[-1]["top"]
    out = []
    moving = [r for r in rows if abs(r["w"] - w1) > 0.01 or abs(r["h"] - h1) > 0.01]
    gaps = [r["top"] - r["hb"] for r in rows if r["hb"] is not None]
    worst = max(gaps, key=abs) if gaps else None
    out.append(f"  frames={len(rows)} sizeMoving={len(moving)} size {w0:.1f}x{h0:.1f}->{w1:.1f}x{h1:.1f} "
               f"contentTop {tp0:.2f}->{tp1:.2f} hdrBottom {b0}->{b1} worstGap={worst if worst is None else round(worst,2)} "
               f"threads={''.join(sorted(set(r['th'] for r in rows)))}")
    nz = [r for r in rows if r["hb"] is not None and abs(r["top"] - r["hb"]) > 0.5]
    out.append(f"  frames with |gap|>0.5: {len(nz)}")
    if show or nz:
        out.append("     t(ms)  thr   size           pc     contentTop  hdrBottom  hdrH     ph     gap   evals")
        dw = (w1 - w0) if abs(w1 - w0) > 1e-6 else ((h1 - h0) if abs(h1 - h0) > 1e-6 else None)
        db = (b1 - b0) if (b0 is not None and b1 is not None and abs(b1 - b0) > 1e-6) else None
        for r in rows:
            if dw is None:
                pc = 1.0
            elif abs(w1 - w0) > 1e-6:
                pc = (r["w"] - w0) / (w1 - w0)
            else:
                pc = (r["h"] - h0) / (h1 - h0)
            ph = (r["hb"] - b0) / db if (db and r["hb"] is not None) else float("nan")
            gap = r["top"] - r["hb"] if r["hb"] is not None else float("nan")
            if not show and abs(gap) <= 0.5 and not (0.001 < pc < 0.999):
                continue
            hb = f"{r['hb']:9.2f}" if r["hb"] is not None else "      nan"
            hh = f"{r['hh']:8.2f}" if r["hh"] is not None else "     nan"
            out.append(f"  {1000*r['t']:8.1f}  {r['th']:3s} {r['w']:6.1f}x{r['h']:6.1f}  {pc:6.3f}  {r['top']:9.2f}  {hb}  {hh}  "
                       f"{ph:6.3f} {gap:7.2f}   {r['kinds']} open={int(r['open'] or 0)}")
    return out


def main():
    path = sys.argv[1]
    show = "--frames" in sys.argv
    ev = parse(path)
    print(f"== {path.split('/')[-1]}  events={len(ev)}")
    for name, seg in segments(ev):
        t0 = seg[0]["t"]
        fx = [e for e in seg if e["kind"].startswith("fx.")]
        main_fx = sum(1 for e in fx if e["th"] == "M")
        dl = sum(1 for e in seg if e["kind"] == "dl")
        rl = sum(1 for e in seg if e["kind"] == "rl")
        hb = sum(1 for e in seg if e["kind"] == "b.hdr")
        tb = sum(1 for e in seg if e["kind"] == "b.tx")
        print(f"-- {name}: fx evals={len(fx)} (main {main_fx}, bg {len(fx)-main_fx}) dl={dl} runloop-turns={rl} "
              f"hdr bodies={hb} transformHost bodies={tb}")
        for l in q1(seg, t0):
            print(l)
        txh = sorted(set(e["f"]["raw"] for e in seg if e["kind"] == "tx.hdr"))
        txt = sorted(set(e["f"]["raw"] for e in seg if e["kind"] == "tx.tx"))
        for s in txh:
            print(f"  tx.hdr: {s}")
        for s in txt:
            print(f"  tx.tx:  {s}")
        for l in frames(seg, t0, show):
            print(l)




def summary_line(name, seg):
    t0 = seg[0]["t"]
    cl = clusters(seg)
    last = dict(PRIOR.get(id(seg), {}))
    rows = []
    for c in cl:
        for e in c:
            last[e["kind"]] = e
        if "fx.c" not in last:
            continue
        fc = last["fx.c"]["f"]
        hb = last.get("fx.hdrB", {}).get("f", {}).get("h")
        rows.append((c[0]["t"] - t0, fc.get("w"), fc.get("h"), fc.get("top"), hb))
    fx = [e for e in seg if e["kind"].startswith("fx.")]
    bg = sum(1 for e in fx if e["th"] != "M")
    def txs(kind):
        s = set()
        for e in seg:
            if e["kind"] == kind:
                r = e["f"]["raw"]
                s.add(("B" if not r.startswith("anim=nil") else "-") + ("d" if "dis=1" in r else ""))
        return ",".join(sorted(s)) or "."
    def cell(tag):
        an = [e for e in seg if e["kind"] == f"a.{tag}"]
        vals = [e["f"].get("v", 0) for e in an]
        frac = sum(1 for v in vals if abs(v - round(v)) > 1e-3)
        n = sum(1 for e in seg if e["kind"] == f"w.{tag}")
        return f"{n}w/{frac}i/{txs('tx.' + tag)}"
    gaps = [r[3] - r[4] for r in rows if r[4] is not None]
    worst = max(gaps, key=abs) if gaps else float("nan")
    nz = sum(1 for g in gaps if abs(g) > 0.5)
    moving = 0
    if rows:
        w1, h1 = rows[-1][1], rows[-1][2]
        moving = sum(1 for r in rows if abs(r[1] - w1) > 0.01 or abs(r[2] - h1) > 0.01)
    # lockstep: max |pc - ph| over frames
    lk = float("nan")
    if len(rows) > 2 and rows[0][4] is not None and rows[-1][4] is not None:
        w0, w1 = rows[0][1], rows[-1][1]
        h0, h1 = rows[0][2], rows[-1][2]
        b0, b1 = rows[0][4], rows[-1][4]
        if abs(b1 - b0) > 1e-6 and (abs(w1 - w0) > 1e-6 or abs(h1 - h0) > 1e-6):
            d = []
            for r in rows:
                pc = (r[1] - w0) / (w1 - w0) if abs(w1 - w0) > 1e-6 else (r[2] - h0) / (h1 - h0)
                ph = (r[4] - b0) / (b1 - b0) if r[4] is not None else pc
                d.append(abs(pc - ph))
            lk = max(d)
    rep = sum(1 for e in seg if e["kind"].startswith("replay"))
    return (f"  {name:14s} frames={len(rows):3d} moving={moving:3d} bg={bg:3d} |gap|>.5:{nz:3d} worst={worst:7.2f} "
            f"maxDp={lk:5.3f} vp={cell('vp')} cs={cell('cs')} fit={cell('fit')} ctl={cell('ctl')} "
            f"hdrTx={txs('tx.hdr')} tfTx={txs('tx.tx')} hdrBodies={sum(1 for e in seg if e['kind']=='b.hdr')} replays={rep}")


if __name__ == "__main__":
    if "--summary" in sys.argv:
        for path in [a for a in sys.argv[1:] if not a.startswith("--")]:
            print(path.split("/")[-1].replace("seam-", "").replace(".tsv", ""))
            for name, seg in segments(parse(path)):
                print(summary_line(name, seg))
    else:
        main()
