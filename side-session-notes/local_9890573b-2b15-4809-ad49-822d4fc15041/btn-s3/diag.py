"""BTN-s3 two-axis gate: native's per-axis deceleration vs its pan velocity at .ended, and ZTron's.
usage: python3 -I diag.py <file.bds> [h]   (h: a horizontal-only scroller, score the x axis only)"""
import re, sys, math, collections, statistics as st
G = 250
def field(s, n):
    m = re.search(r'(?:^| )' + re.escape(n) + r'=(\S*)', s)
    return m.group(1) if m else None
def num(v):
    try: return float(v)
    except (TypeError, ValueError): return None
rows = collections.defaultdict(dict)
for line in open(sys.argv[1]):
    if not line.startswith('BDS lane='): continue
    info, _, nat = line.rstrip('\n').partition(' || ')
    lane, start, speed, run = field(info, 'lane'), field(info, 'start'), field(info, 'speed'), field(info, 'run')
    key = (int(start[1:]), int(speed), int(run))
    r = {'x': num(field(info, 'x')), 'y': num(field(info, 'y'))}
    if lane == 'native':
        P = re.search(r' P=(.*?) O=', nat).group(1).split(',')
        PY = re.search(r' PY=(.*)$', nat).group(1).split(',')
        e = [p for p in P if p.startswith('e@')]
        ey = [p for p in PY if p.startswith('e:')]
        if not e or not ey: r['bad'] = True; rows[key][lane] = r; continue
        m = re.match(r'e@[-\d.]+:(-?\d+)/(-?\d+).* dec=(\d) off=(-?\d+)', e[-1])
        my = re.match(r'e:(-?\d+)/(-?\d+) offy=(-?\d+)', ey[-1])
        r.update(vx=-float(m.group(1)), vy=-float(my.group(1)), dec=int(m.group(3)), offx=float(m.group(4)),
                 offy=float(my.group(3)), restx=num(field(nat, 'rest')), resty=num(field(nat, 'ry')), lock=field(nat, 'lock'))
        r['tx'] = r['restx'] - r['offx']; r['ty'] = r['resty'] - r['offy']
    else:
        r.update(vx=num(field(info, 'vel')), vy=num(field(info, 'vely')), liftx=num(field(info, 'liftx')), lifty=num(field(info, 'lifty')),
                 dec=int('didEndDragging(1)' in info))
        r['tx'] = r['x'] - r['liftx'] if r['liftx'] is not None else None
        r['ty'] = r['y'] - r['lifty'] if r['lifty'] is not None else None
    rows[key][lane] = r
moved = lambda t: t is not None and abs(t) > 3
rules = {
    'per-axis': lambda vx, vy: (abs(vx) >= G, abs(vy) >= G),
    'vector':   lambda vx, vy: (math.hypot(vx, vy) >= G,) * 2,
    'max-axis': lambda vx, vy: (max(abs(vx), abs(vy)) >= G,) * 2,
}
score = collections.Counter(); n = 0; zd = collections.Counter(); zn = 0; errs = []
print(f"{'ang':>3} {'spd':>4} | native vx  vy  |v| dec  tx   ty  lock | ztron vx  vy  dec  tx   ty")
for k in sorted(rows):
    a = rows[k].get('native'); z = rows[k].get('ztron')
    ns = zs = ''
    if a and not a.get('bad'):
        obs = (moved(a['tx']), moved(a['ty']))
        n += 1
        for name, f in rules.items():
            pred = f(a['vx'], a['vy'])
            # an axis whose pan velocity is ~0 never moves: only score axes with a velocity component > 20
            axes = (True, False) if 'h' in sys.argv[2:] else (True, True)
            ok = all(p == o for p, o, v, on in zip(pred, obs, (a['vx'], a['vy']), axes) if on and abs(v) > 20)
            score[name] += ok
        ns = f"{a['vx']:5.0f} {a['vy']:4.0f} {math.hypot(a['vx'], a['vy']):4.0f}  {a['dec']}  {a['tx']:4.0f} {a['ty']:4.0f}  {a['lock']}"
    if z:
        zs = f"{z['vx'] or 0:5.0f} {z['vy'] or 0:4.0f}  {z['dec']}  {z['tx'] if z['tx'] is not None else float('nan'):4.0f} {z['ty'] if z['ty'] is not None else float('nan'):4.0f}"
        if a and not a.get('bad') and z['tx'] is not None:
            zn += 1
            dx_ = moved(z['tx']) != moved(a['tx']); dy_ = moved(z['ty']) != moved(a['ty'])
            zd['x'] += dx_; zd['y'] += dy_
            if dx_ or dy_: zs += '  *'
            if moved(z['tx']) and moved(a['tx']): errs.append(abs(z['tx'] - a['tx']))
            if moved(z['ty']) and moved(a['ty']): errs.append(abs(z['ty'] - a['ty']))
    print(f"{k[0]:3} {k[1]:4} | {ns:38} | {zs}")
print(f"native drags {n}: rule agrees with native's per-axis motion: " + ', '.join(f"{k} {v}/{n}" for k, v in score.items()))
if zn: print(f"ztron vs native (paired by angle/speed, {zn}): axis decisions differ x {zd['x']}, y {zd['y']}; mean |Δtravel| where both move {st.mean(errs) if errs else 0:.0f} pt")
