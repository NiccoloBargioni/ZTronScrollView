#!/usr/bin/env python3
"""Pull-past-the-top report: rubber band vs finger travel and the refresh trigger (DBG-s11).

usage: scripts/compare-pull.py <dir-with-json> [--curve]

Reads the `<variant>-pull*.json` files written by the demo's calibrate screen (CalibrateUITests.testPulls*; variants
native / native-refresh / ztron / ztron-refresh, suffix -vp<viewport> when not 600). Per run:

  travel   finger travel (pt) from the touch-down to the last move before the lift
  shown    displayed overscroll at the lift, from the drawn position of row 0 (`probes` − `probe0`), whatever the insets
  model    UIKit's f(x) = x·c·d / (x·c + d) with x = travel − 10 (hysteresis), c = 0.55, d = viewport
  c        coefficient implied by (travel − 10, shown, d)
  sg       native 18+: −(contentOffset.y + contentInsets.top) at the lift (what DBG-s10's NativePullLog read), inset top
  trigger  refresh action start: under the finger or after the lift, finger travel and shown overscroll at that moment

--curve also prints shown vs travel along the slow 520 pt pull. No third-party modules.
"""
import glob
import json
import os
import sys

C, H = 0.55, 10.0


def model(travel, d):
    x = max(0.0, travel - H)
    return x * C * d / (x * C + d)


def implied_c(travel, shown, d):
    x = travel - H
    if x <= 1 or shown <= 0 or shown >= d:
        return None
    return shown * d / (x * (d - shown))


def last_at(series, t, col=1):
    """Value of the last sample at or before t (step function)."""
    v = None
    for s in series:
        if s[0] > t:
            break
        v = s[col]
    return v


COMMANDED = {"pullslow": 520, "pull60": 60, "pull100": 100, "pull150": 150, "pull200": 200, "pull300": 300, "pullheld": 300}


def analyse(d):
    fingers = d["fingers"]
    p0 = d.get("probe0", -1)
    probes = d.get("probes", [])
    if p0 == -1 and probes:
        p0 = probes[0][1]
    if fingers:
        f0 = fingers[0][1]
        ups = [f for f in fingers if f[2] == 1]
        up = ups[0][0] if ups else fingers[-1][0]
        moves = [f for f in fingers if f[2] == 0 and f[0] <= up]
        travel = moves[-1][1] - f0
    elif probes and d["gesture"] in COMMANDED:
        # -ZTronCalibrateNoFinger (native before 18): the commanded travel, the lift taken at the deepest drawn pull
        travel, f0 = COMMANDED[d["gesture"]], 0.0
        up = max(probes, key=lambda p: p[1])[0]
        fingers = [[up, travel, 0]]
    else:
        return None
    shown_at = lambda t: (last_at(probes, t) - p0) if last_at(probes, t) is not None else 0.0
    shown = shown_at(up)
    during = [p[1] - p0 for p in probes if p[0] <= up]
    out = {"travel": travel, "shown": shown, "max": max(during) if during else 0.0, "up": up}
    # finger travel when the content first moved (recognition)
    for p in probes:
        if p[1] - p0 > 0.5:
            out["recog"] = (last_at(fingers, p[0]) or f0) - f0
            break
    insets = d.get("insets", [])
    if insets:
        i = last_at(insets, up, col=1), last_at(insets, up, col=2)
        if i[0] is not None:
            out["sg"], out["inset"] = -(i[0] + i[1]), i[0]
        out["inset_max"] = max(s[1] for s in insets)
    starts = [e[0] for e in d.get("events", []) if e[1] == 1]
    if starts:
        t = starts[0]
        out["trig_t"] = t - up
        out["trig_travel"] = (last_at(fingers, t) or f0) - f0
        out["trig_shown"] = shown_at(t)
        if insets:
            a, b = last_at(insets, t, 1), last_at(insets, t, 2)
            if a is not None:
                out["trig_sg"] = -(a + b)
    # the curve: each probe paired with the finger travel of the last finger event before it
    out["curve"] = [((last_at(fingers, p[0]) or f0) - f0, p[1] - p0) for p in probes if p[0] <= up]
    return out


def fmt(v, w=6, p=1):
    return f"{v:{w}.{p}f}" if isinstance(v, (int, float)) else f"{'–':>{w}}"


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(2)
    curve = "--curve" in sys.argv
    runs = []
    for path in sorted(glob.glob(os.path.join(sys.argv[1], "*-pull*.json"))):
        with open(path) as f:
            d = json.load(f)
        a = analyse(d)
        if a:
            runs.append((d, a))
    runs.sort(key=lambda r: (r[0]["os"], r[0]["viewport"], r[0]["gesture"], r[0]["variant"]))
    print(f"{'os':>5} {'vp':>4} {'gesture':>9} {'variant':>22} | {'travel':>6} {'recog':>5} {'shown':>6} {'model':>6} "
          f"{'c':>5} {'max':>6} | {'sg':>6} {'inset':>5} | trigger (t−lift s, travel, shown, sg)")
    for d, a in runs:
        vp = d["viewport"]
        c = implied_c(a["travel"], a["shown"], vp)
        trig = ""
        if "trig_t" in a:
            where = "finger" if a["trig_t"] < 0 else "lift"
            trig = f"{where} {a['trig_t']:+.2f} {fmt(a['trig_travel'])} {fmt(a['trig_shown'])} {fmt(a.get('trig_sg'))}"
        print(f"{d['os']:>5} {int(vp):>4} {d['gesture']:>9} {d['variant']:>22} | {fmt(a['travel'])} {fmt(a.get('recog'), 5)} "
              f"{fmt(a['shown'])} {fmt(model(a['travel'], vp))} {fmt(c, 5, 3)} {fmt(a['max'])} | {fmt(a.get('sg'))} "
              f"{fmt(a.get('inset'), 5)} | {trig}")
    if curve:
        for d, a in runs:
            if d["gesture"] != "pullslow":
                continue
            vp = d["viewport"]
            row = []
            for target in (25, 50, 75, 100, 125, 150, 200, 250, 300, 400, 500):
                hit = next(((t, s) for t, s in a["curve"] if t >= target), None)
                if hit:
                    row.append(f"{int(hit[0])}→{hit[1]:.0f}({model(hit[0], vp):.0f})")
            print(f"curve {d['os']} vp{int(vp)} {d['variant']}: " + "  ".join(row))


if __name__ == "__main__":
    main()
