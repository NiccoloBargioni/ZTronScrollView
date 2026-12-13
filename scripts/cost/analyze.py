#!/usr/bin/env python3
"""Item 107 cost kit (from d100-ui2 T16's d100vv.py; the statistics are unchanged):
analyze.py [--extract FILE] [--dump FILE] <lane dir> <lane label> "ref:cfg ref:cfg ..." [speeds=n,f] [minpairs=16].
--extract FILE reads the per-run values of lane <lane label> from a runs.tsv(.gz) (reference/runs.tsv.gz) instead of the logs
(<lane dir> is then ignored: pass any name); --dump FILE appends this lane's per-run values (void reason, window frames, start
rows, drops, load, AX) to FILE (tab separated, one line per kept run) so the tables can be recomputed without the raw frames.
Reads <dir>/<lane>-b*.busy.log (RUN blocks of D100BusyMeter) and <dir>/<lane>-b*.full.log (COSTRUN loads). Per
(cfg, speed, rep) the last try counts. Windows: pull = [slop, slop + D + 20 ms], release = [up, up + D + 20 ms] (D 1 s n,
0.3 s f); slop = the first touch move >= 10 pt from the down point, up = the lift (app clock). Start frame stL = the last
row within 20 ms before the slop + the 3 rows after it (max busy). med / p95 over every window frame (start rows
included). VOID: load >= 30 (app or runner reading, start or end); no slop / up; meter lead < 0.3 s; no row within 0.1 s
after the slop; meter ends before the release window; host stall (a row with busy - cpu > 20 ms and busy > 3 cpu).
Verdict per speed, pairs by rep: PASS = one-sided 5 % sign test not failing AND pooled median (p95) <= ref (stL: median
and p95 of the per-run values <= ref's). A speed with fewer than minpairs valid pairs is 'short of 16'."""
import sys, os, re, glob, math, gzip, statistics as st

EXTRACT = DUMP = None
for _opt in ('--extract', '--dump'):
    if _opt in sys.argv:
        _i = sys.argv.index(_opt)
        _v = sys.argv[_i + 1]
        del sys.argv[_i:_i + 2]
        if _opt == '--extract': EXTRACT = _v
        else: DUMP = _v

d, lane, pairs = sys.argv[1], sys.argv[2], sys.argv[3].split()
SPS = (sys.argv[4] if len(sys.argv) > 4 else 'n,f').split(',')
MINP = int(sys.argv[5]) if len(sys.argv) > 5 else 16


def q(v, k):
    v = sorted(v)
    return v[min(len(v) - 1, max(0, math.ceil(k * len(v)) - 1))] if v else float('nan')


loads = {}
runs = {}
if EXTRACT:
    op = gzip.open if EXTRACT.endswith('.gz') else open
    for line in op(EXTRACT, 'rt'):
        p = line.rstrip('\n').split('\t')
        if len(p) != 13 or p[0] != lane: continue
        key = (p[2], p[3], int(p[4]))
        r = dict(analysed=True, label='%s-%s-%s-t%s' % (p[2], p[3], p[4], p[5]))
        r['try'] = int(p[5])
        r['void'] = None if p[6] == '-' else p[6]
        r['stL'], r['slop'], r['drops'], r['load'] = float(p[7]), float(p[8]), int(p[9]), float(p[10])
        r['ax'] = None if p[11] == '-' else p[11].split('|')
        r['frames'] = [float(x) for x in p[12].split(',')] if p[12] else []
        runs[key] = r
else:
    for f in glob.glob('%s/%s-b*.full.log' % (d, lane)):
        for m in re.finditer(r'COSTRUN (\S+) try (\d+) load0 ([\d.]+) load1 ([\d.]+)', open(f, errors='replace').read()):
            loads['%s-t%s' % (m.group(1), m.group(2))] = (float(m.group(3)), float(m.group(4)))

    for f in sorted(glob.glob('%s/%s-b*.busy.log' % (d, lane))):
        cur = None
        for line in open(f, errors='replace'):
            if line.startswith('RUN '):
                cur = dict(label=line.split()[1], rows=[], touch={}, ax=None, load=None)
            elif cur is None:
                continue
            elif line.startswith('BUSY'):
                kv = dict(x.split('=') for x in line.split()[1:])
                cur['rows'].append((float(kv['t']), float(kv['dt']), float(kv['busy']), float(kv['cpu'])))
            elif line.startswith('TOUCH'):
                p = line.split()
                cur['touch'].setdefault(p[1], float(p[2].split('=')[1]))
            elif line.startswith('AX'):
                cur['ax'] = line.split()[1:]
            elif line.startswith('LOAD'):
                cur['load'] = tuple(float(x.split('=')[1]) for x in line.split()[1:3])
            elif line.startswith('END'):
                lab = cur['label']
                m = re.match(r'(.+)-([nf])-(\d+)-t(\d+)$', lab)
                if m:
                    key = (m.group(1), m.group(2), int(m.group(3)))
                    tr = int(m.group(4))
                    if key not in runs or runs[key]['try'] <= tr:
                        cur['try'] = tr
                        runs[key] = cur
                cur = None


def analyse(r, D):
    if r.get('analysed'): return r
    ld = [x for x in (r['load'] or ())] + list(loads.get(r['label'], ()))
    rows = sorted(set(r['rows']))
    t = r['touch']
    if 'slop' not in t or 'up' not in t:
        return dict(void='nomark')
    ps, rs = t['slop'], t['up']
    if not rows:
        return dict(void='norows')
    pre = [x for x in rows if ps - 0.02 <= x[0] < ps][-1:]
    f3 = [x for x in rows if x[0] >= ps][:3]
    fl = pre + f3
    # WIN=pull: the pull window only (the drag's own frames; a release that rests is left out).
    if os.environ.get('WIN') == 'pull':
        inw = sorted(set([x for x in rows if ps <= x[0] <= ps + D + .02] + pre))
    else:
        inw = sorted(set([x for x in rows if ps <= x[0] <= ps + D + .02 or rs <= x[0] <= rs + D + .02] + pre))
    v = None
    if ld and max(ld) >= 30: v = 'load%.0f' % max(ld)
    elif rows[0][0] > ps - 0.3: v = 'lead%.2f' % (ps - rows[0][0])
    elif not f3 or f3[0][0] > ps + 0.1: v = 'nostart'
    elif rows[-1][0] < rs + D: v = 'short'
    else:
        bad = [(x[2], x[3]) for x in inw + fl if x[2] - x[3] > 20 and x[2] > 3 * x[3]]
        if bad: v = 'stall%.1f/%.1f' % max(bad)
    return dict(void=v, frames=[x[2] for x in inw], stL=max(x[2] for x in fl) if fl else 0, slop=f3[0][2] if f3 else 0, rows4=[x[2] for x in fl],
                drops=sum(1 for x in inw if x[1] > 25), load=max(ld) if ld else -1, ax=r['ax'], hold=rs - ps)


def reps(c, s):
    D = 1.0 if s == 'n' else 0.3
    return {k[2]: analyse(r, D) for k, r in runs.items() if k[0] == c and k[1] == s and (k[2] > 0 or os.environ.get('WARM'))}


def binp(n, k):
    return sum(math.comb(n, i) for i in range(k, n + 1)) / 2 ** n


def stat(x, m):
    return q(x['frames'], .5) if m == 'med' else q(x['frames'], .95) if m == 'p95' else x[m]


def verdict(C, R, keys, m):
    n = len(keys)
    if not n: return 'no pairs', None
    k = sum(1 for x in keys if stat(C[x], m) > stat(R[x], m)); p = binp(n, k)
    if m in ('stL', 'slop'):
        cv = [C[x][m] for x in keys]; rv = [R[x][m] for x in keys]
        ok = p >= .05 and st.median(cv) <= st.median(rv) and q(cv, .95) <= q(rv, .95)
        return '%2d/%-2d p=%.3f med %.2f vs %.2f p95 %.2f vs %.2f %s' % (k, n, p, st.median(cv), st.median(rv), q(cv, .95),
                                                                         q(rv, .95), 'PASS' if ok else 'FAIL'), ok
    cv = [v for x in keys for v in C[x]['frames']]; rv = [v for x in keys for v in R[x]['frames']]
    a, b = (st.median(cv), st.median(rv)) if m == 'med' else (q(cv, .95), q(rv, .95))
    ok = p >= .05 and a <= b
    return '%2d/%-2d p=%.3f %.2f vs %.2f (%+.0f %%) %s' % (k, n, p, a, b, 100 * (a / b - 1) if b else 0, 'PASS' if ok else 'FAIL'), ok


print('lane %s: %d runs kept' % (lane, len(runs)))
axs = sorted(set(tuple(r['ax'] or ['?']) for r in runs.values()))
print('AX states seen: %s' % axs)
for s in SPS:
    for p in pairs:
        ref, cfg = p.split(':')
        C, R = reps(cfg, s), reps(ref, s)
        keys = sorted(x for x in C if x in R and not C[x]['void'] and not R[x]['void'])
        vo = sorted('%d:%s/%s' % (x, C[x]['void'] if x in C else '-', R[x]['void'] if x in R else '-')
                    for x in set(C) | set(R) if x not in C or x not in R or C[x]['void'] or R[x]['void'])
        tag = 'FULL' if len(keys) >= MINP else 'SHORT of %d' % MINP
        ld = max([max(C[x]['load'], R[x]['load']) for x in keys] or [0])
        print('%s vs %s %s: %d pairs [%s] maxload %.1f void %s drops %d vs %d' % (cfg, ref, s, len(keys), tag, ld, vo or '-',
              sum(C[x]['drops'] for x in keys), sum(R[x]['drops'] for x in keys)))
        for m in ('med', 'p95', 'stL', 'slop'):
            print('   %-4s %s' % (m, verdict(C, R, keys, m)[0]))

if DUMP:
    with open(DUMP, 'a') as out:
        for key in sorted(runs):
            r = runs[key]
            a = analyse(r, 1.0 if key[1] == 'n' else 0.3)
            if 'frames' not in a: a = dict(a, frames=[], stL=0, slop=0, drops=0, load=-1, ax=None)
            out.write('\t'.join([lane, str(key[2] // 100), key[0], key[1], str(key[2]), str(r['try']), a['void'] or '-', repr(a['stL']),
                                 repr(a['slop']), str(a['drops']), repr(a['load']), '|'.join(a['ax']) if a['ax'] else '-',
                                 ','.join(repr(x) for x in a['frames'])]) + '\n')
