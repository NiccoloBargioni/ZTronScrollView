#!/usr/bin/env python3
"""BTN-s2: parse `BDS` lines (ButtonDragSweepUITests) and tabulate native vs ZTron per drag.

usage: analyze.py <file.bds> [--detail]
"""
import math
import re
import sys


def field(s, name):
    m = re.search(r'(?:^| )' + re.escape(name) + r'=(\S*)', s)
    return m.group(1) if m else None


def ztron_velocity(samples, lift, window=0.100, rest_timeout=0.064, rest_distance=1.0, tau=1.0):
    """Port of VelocityTracker.velocity(at:) (positions in pt, times in s)."""
    if not samples:
        return 0.0
    nt, nx = samples[-1]
    lift = max(lift, nt)
    if lift - nt > rest_timeout:
        return 0.0
    ws = lift - window
    first = next((i for i, s in enumerate(samples) if s[0] >= ws), None)
    if first is None or len(samples) - first < 2:
        return 0.0
    # rest check
    rs = lift - rest_timeout
    maxdev = 0.0
    ref = None
    for i in range(len(samples) - 1, -1, -1):
        t, x = samples[i]
        if t >= rs:
            maxdev = max(maxdev, abs(x - nx))
            continue
        t2, x2 = samples[i + 1]
        span = t2 - t
        f = (rs - t) / span if span > 0 else 0
        ref = x + (x2 - x) * f
        break
    if ref is None:
        ref = samples[0][1]
    maxdev = max(maxdev, abs(ref - nx))
    if maxdev < rest_distance:
        return 0.0
    sw = st = sx = 0.0
    for t, x in samples[first:]:
        w = math.exp(-(lift - t) / tau)
        sw += w; st += w * (t - lift); sx += w * x
    tm, xm = st / sw, sx / sw
    num = den = 0.0
    for t, x in samples[first:]:
        w = math.exp(-(lift - t) / tau)
        dt = (t - lift) - tm
        num += w * dt * (x - xm); den += w * dt * dt
    return num / den if den >= 1e-9 else 0.0


def parse_native(nat):
    out = {}
    m = re.search(r'rest=(\S+)', nat)
    out['rest'] = int(m.group(1)) if m and m.group(1) != '-' else None
    T = re.search(r'T=(\S*)', nat)
    P = re.search(r'P=(.*?) O=', nat)
    O = re.search(r'O=(\S*)', nat)
    touches = []
    for e in (T.group(1).split(',') if T and T.group(1) else []):
        mm = re.match(r'([bmec])@(-?[\d.]+):(-?[\d.]+)(\+\d+)?', e)
        if mm:
            touches.append((mm.group(1), float(mm.group(2)) / 1000, float(mm.group(3)), mm.group(4)))
    pans = []
    for e in (P.group(1).split(',') if P and P.group(1) else []):
        mm = re.match(r'([bcexf?])@(-?[\d.]+):(-?\d+)/(-?\d+)(.*)', e)
        if mm:
            pans.append((mm.group(1), float(mm.group(2)) / 1000, int(mm.group(3)), int(mm.group(4)), mm.group(5).strip()))
    offs = []
    for e in (O.group(1).split(',') if O and O.group(1) else []):
        mm = re.match(r'(-?[\d.]+):(-?[\d.]+)', e)
        if mm:
            offs.append((float(mm.group(1)) / 1000, float(mm.group(2))))
    out.update(touches=touches, pans=pans, offs=offs)
    return out


def analyze(line, detail):
    head, _, nat = line.partition(' || ')
    lane, start, speed, hold = field(head, 'lane'), field(head, 'start'), field(head, 'speed'), field(head, 'hold')
    x = field(head, 'x'); vel = field(head, 'vel'); order = field(head, 'order') or ''
    row = dict(lane=lane, start=start, speed=speed, hold=float(hold), x=int(x) if x else None,
               vel=None if vel in (None, '-') else int(vel), decel='didEndDragging(1)' in order)
    if lane == 'native' and nat.strip():
        n = parse_native(nat)
        t = n['touches']
        moves = [(tt, xx) for p, tt, xx, _ in t if p == 'm']
        ends = [(tt, xx) for p, tt, xx, _ in t if p in 'ec']
        row['rest'] = n['rest']
        row['nmoves'] = len(moves)
        row['coalesced'] = any(c for *_, c in t)
        if moves and ends:
            tm, xm = moves[-1]
            te, xe = ends[0]
            row['gap'] = (te - tm) * 1000
            row['lift_dx'] = xe - xm
            # finger velocity of the last move pair
            if len(moves) >= 2:
                (t1, x1), (t2, x2) = moves[-2], moves[-1]
                row['v_lastpair'] = (x2 - x1) / (t2 - t1) if t2 > t1 else None
            samples = [(tt, xx) for tt, xx in moves]
            row['z_lift'] = ztron_velocity(samples, te)
            row['z_lastmotion'] = ztron_velocity(samples, tm)
        pe = [p for p in n['pans'] if p[0] in 'ex']
        pc = [p for p in n['pans'] if p[0] in 'bc']
        row['pan_end_v'] = pe[0][2] if pe else None
        cv = [p[2] for p in pc]
        row['pan_avg2'] = sum(cv[-2:]) / 2 if len(cv) >= 2 else None
        row['pan_avg3'] = sum(cv[-3:]) / 3 if len(cv) >= 3 else None
        row['pan_last_changed_v'] = pc[-1][2] if pc else None
        row['pan_end_extra'] = pe[0][4] if pe else ''
        row['pan_states'] = ''.join(p[0] for p in n['pans'])
        # deceleration start velocity from the first post-lift offsets
        if ends and n['offs']:
            te = ends[0][0]
            post = [(tt, xx) for tt, xx in n['offs'] if tt > te]
            pre = [(tt, xx) for tt, xx in n['offs'] if tt <= te]
            if len(post) >= 2:
                (a, xa), (b, xb) = post[0], post[1]
                vmid = (xb - xa) / (b - a)
                row['decel_v0'] = vmid * 0.998 ** (-1000 * ((a + b) / 2 - te))
            if len(post) >= 3:
                # least squares x = a + v0 * (1 - exp(-k (t - te))) / k, k from r = 0.998 / ms
                k = -1000 * math.log(0.998)
                bs = [(1 - math.exp(-k * (tt - te))) / k for tt, _ in post]
                xs_ = [xx for _, xx in post]
                nb = len(bs); mb = sum(bs) / nb; mx = sum(xs_) / nb
                den = sum((b_ - mb) ** 2 for b_ in bs)
                row['decel_fit'] = sum((b_ - mb) * (x_ - mx) for b_, x_ in zip(bs, xs_)) / den if den > 0 else None
            if pre and n['rest'] is not None:
                D = n['rest'] - pre[-1][1]
                row['decel_v0_from_rest'] = (D + 5) / 0.4995 if abs(D) > 1 else 0
        if detail:
            row['_n'] = n
    return row


def main():
    path = sys.argv[1]
    detail = '--detail' in sys.argv
    rows = []
    for line in open(path):
        line = line.strip()
        if '\\(' in line:
            continue
        if not line.startswith('BDS lane='):
            if line.startswith('BDS '):
                print(line)
            continue
        rows.append(analyze(line, detail))
    for r in rows:
        if r['lane'] == 'native':
            print(f"N {r['start']:6} {r['speed']:7} hold={r['hold']:<4} rest={r.get('rest')} moves={r.get('nmoves')} "
                  f"gap={r.get('gap', 0):.0f}ms liftdx={r.get('lift_dx', 0):.1f} vpair={r.get('v_lastpair') or 0:.0f} "
                  f"panEnd={r.get('pan_end_v')} panLastChg={r.get('pan_last_changed_v')} {r.get('pan_end_extra')} "
                  f"fit={r.get('decel_fit') or 0:.0f} avg2={-(r.get('pan_avg2') or 0):.0f} avg3={-(r.get('pan_avg3') or 0):.0f} v0rest={r.get('decel_v0_from_rest') or 0:.0f} "
                  f"zLift={-(r.get('z_lift') or 0):.0f} zLast={-(r.get('z_lastmotion') or 0):.0f} states={r.get('pan_states')}")
        else:
            print(f"Z {r['start']:6} {r['speed']:7} hold={r['hold']:<4} x={r['x']} vel={r['vel']} decel={int(r['decel'])}")
        if detail and '_n' in r:
            n = r['_n']
            print('   T', ' '.join(f"{p}{tt*1000:.1f}:{xx:.1f}" for p, tt, xx, _ in n['touches']))
            print('   P', ' '.join(f"{p[0]}{p[1]*1000:.1f}:{p[2]}/{p[3]}" for p in n['pans']))
            print('   O', ' '.join(f"{tt*1000:.1f}:{xx:.1f}" for tt, xx in n['offs']))


if __name__ == '__main__':
    main()
