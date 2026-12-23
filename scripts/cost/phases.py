#!/usr/bin/env python3
"""Stage 0 of docs/design/COST-native-parity.md (its sections 4 and 5.0): the cost kit's runs read per phase of each gesture.

phases.py [--rows FILE] [--from FILE] [--profile CFG,CFG..] [--cadence] [--cells] [--loadmax N] <lane dir> <lane label> "ref:cfg ref:cfg ..." [minpairs=10]

Reads <dir>/<lane>-b*.busy.log (RUN blocks of D100BusyMeter) and <dir>/<lane>-b*.full.log (COSTRUN loads), as analyze.py does, or
with --from FILE the rows file an earlier --rows wrote (<lane dir> is then ignored). A run's label is
<cfg>-<program>-<rep>-t<try>; the last try of a (cfg, program, rep) counts. A program is the gesture script of one launch
(ShortCostUITests): n / f = one pull (item 108's run), n3 = pull, pull back, pull (the first and the second drag of a launch),
n2 = pull, pull, fl = a fling (no hold before the lift), t = a tap (the floor pages' clock motions start at its lift).

Phases of a gesture with a slop (the first move of 10 pt), each one value per run, busy ms per frame and, where the meter logged
them, millions of instructions per frame (the whole process):
  start  the last row within 20 ms before the slop and the 3 rows after it: the dearest (analyze.py's stL)
  early  the 2nd to 5th row after the slop: median
  late   the rows in [slop + 0.4 M, slop + 0.95 M], M = the last touch move - the slop: median; late95 = their 95th percentile
  hold   finger down and still: the rows in [last move + 80 ms, lift - 30 ms], at least 4: median
  lift   the last row before the lift and the 3 rows after it: the dearest
  after  the rows in [lift + 80 ms, lift + 500 ms]: median (a band's spring-back, a deceleration or a rest)
  decel  a fling only: the rows in [lift + 50 ms, lift + 1 s]: median; decel95 = their 95th percentile
  clock  a tap only: the rows in [lift + 30 ms, lift + 1 s]: median; clock95
  idle   the last 350 ms before the next touch-down or before the meter's end: median
A run is VOID as in analyze.py: load >= 30 (app or runner reading; --loadmax N or COST_LOADMAX replace the 30), missing touch marks, meter lead < 0.3 s, the meter ends
before the last lift + 0.5 s, a host stall (a row inside a gesture with busy - cpu > 20 ms and busy > 3 cpu).
Verdict per (pair, program, gesture, phase), pairs by rep: PASS = the one-sided 5 % sign test does not fail AND the median and
the 95th percentile of the per-run values are at or below the reference's. Fewer than minpairs valid pairs: SHORT (no verdict).
--profile prints the median of every frame index of the first gesture (busy, instructions, cycles, touch events) per config;
--cadence prints how many touch events each pull frame received and the pages' NOTE values; --cells prints every cell by itself
(the median and the 95th percentile of the per-run values: the cells without a pair, and readings across programs, such as a floor
page's clock against a fling's decel); --rows FILE (.gz allowed) appends every kept run's rows."""
import sys, os, re, glob, math, gzip, statistics as st

OPT = {}
for _o, _n in (('--rows', 1), ('--from', 1), ('--profile', 1), ('--cadence', 0), ('--cells', 0), ('--loadmax', 1)):
    if _o in sys.argv:
        _i = sys.argv.index(_o)
        OPT[_o] = sys.argv[_i + 1] if _n else True
        del sys.argv[_i:_i + 1 + _n]
d, lane, pairs = sys.argv[1], sys.argv[2], sys.argv[3].split()
MINP = int(sys.argv[4]) if len(sys.argv) > 4 else 10
LOADMAX = float(OPT.get('--loadmax') or os.environ.get('COST_LOADMAX') or 30)

PROGRAMS = {'n': ['pull'], 'f': ['pull'], 'n3': ['pull', 'back', 'pull'], 'n2': ['pull', 'pull'], 'fl': ['fling'], 't': ['tap']}
NOMINAL = {'n': 1.0, 'f': 0.3, 'n3': 1.0, 'n2': 1.0, 'fl': 0.3}   # the move's length when the log has no event counts
LABEL = re.compile(r'(.+)-([a-z][a-z0-9]*)-(\d+)-t(\d+)$')


def q(v, k):
    v = sorted(v)
    return v[min(len(v) - 1, max(0, math.ceil(k * len(v)) - 1))] if v else float('nan')


def op(path, mode):
    return gzip.open(path, mode + 't') if path.endswith('.gz') else open(path, mode)


def num(s):
    return None if s in ('', '-') else float(s)


runs = {}   # (cfg, program, rep) -> run
if '--from' in OPT:
    for line in op(OPT['--from'], 'r'):
        p = line.rstrip('\n').split('\t')
        if len(p) != 12 or p[0] != lane: continue
        r = dict(label='%s-%s-%s-t%s' % (p[2], p[3], p[4], p[5]), **{'try': int(p[5])})
        r['runner'] = [float(x) for x in p[7].split(',') if x]
        r['load'] = None
        r['ax'] = None if p[8] == '-' else p[8].split('|')
        r['notes'] = dict(x.split('=', 1) for x in p[9].split(' ') if '=' in x)
        r['touch'] = [tuple((k, float(v)) for k, v in (x.split(':') for x in g.split(';') if x)) for g in p[10].split('|') if g]
        r['touch'] = [dict(g) for g in r['touch']]
        r['rows'] = [tuple(num(x) for x in row.split(':')) for row in p[11].split(',') if row]
        runs[(p[2], p[3], int(p[4]))] = r
else:
    loads = {}
    for f in glob.glob('%s/%s-b*.full.log' % (d, lane)):
        for m in re.finditer(r'COSTRUN (\S+) try (\d+) load0 ([\d.]+) load1 ([\d.]+)', open(f, errors='replace').read()):
            loads['%s-t%s' % (m.group(1), m.group(2))] = [float(m.group(3)), float(m.group(4))]
    for f in sorted(glob.glob('%s/%s-b*.busy.log' % (d, lane))):
        cur = None
        for line in open(f, errors='replace'):
            w = line.split()
            if line.startswith('RUN '):
                cur = dict(label=w[1], rows=[], touch=[], ax=None, load=None, notes={})
            elif cur is None or not w:
                continue
            elif w[0] == 'BUSY':
                kv = dict(x.split('=') for x in w[1:])
                cur['rows'].append((float(kv['t']), float(kv['dt']), float(kv['busy']), float(kv['cpu']),
                                    num(kv.get('ev', '')), num(kv.get('ins', '')), num(kv.get('cyc', ''))))
            elif w[0] == 'TOUCH':
                t = float(w[2].split('=')[1])
                if w[1] == 'down': cur['touch'].append(dict(down=t))
                elif cur['touch']: cur['touch'][-1].setdefault(w[1], t)
            elif w[0] == 'AX':
                cur['ax'] = w[1:]
            elif w[0] == 'LOAD':
                cur['load'] = [float(x.split('=')[1]) for x in w[1:3]]
            elif w[0] == 'NOTE':
                cur['notes'].update(x.split('=', 1) for x in w[1:] if '=' in x)
            elif w[0] == 'END':
                m = LABEL.match(cur['label'])
                if m:
                    key = (m.group(1), m.group(2), int(m.group(3)))
                    tr = int(m.group(4))
                    if key not in runs or runs[key]['try'] <= tr:
                        cur['try'] = tr
                        cur['runner'] = (cur['load'] or []) + loads.get(cur['label'], [])
                        runs[key] = cur
                cur = None


def med(v, i):
    x = [r[i] for r in v if r[i] is not None]
    return st.median(x) if x else None


def top(v, i, k=None):
    x = [r[i] for r in v if r[i] is not None]
    if not x: return None
    return max(x) if k is None else q(x, k)


def analyse(r, prog):
    """-> dict(void=reason or None, load=, drops=, ph={(gesture index, phase): (busy, instructions or None)})."""
    if 'an' in r: return r['an']
    kinds = PROGRAMS.get(prog, ['pull'])
    rows = sorted(set(r['rows']))
    g = r['touch']
    ld = max(r['runner']) if r['runner'] else -1
    out = dict(void=None, load=ld, drops=0, ph={}, geo={})
    r['an'] = out
    if len(g) != len(kinds) or any('up' not in x for x in g) or any('slop' not in x for x, k in zip(g, kinds) if k != 'tap'):
        out['void'] = 'nomark'; return out
    if not rows:
        out['void'] = 'norows'; return out
    first = g[0].get('slop', g[0]['down'])
    if ld >= LOADMAX: out['void'] = 'load%.0f' % ld
    elif rows[0][0] > first - 0.3: out['void'] = 'lead%.2f' % (first - rows[0][0])
    elif rows[-1][0] < g[-1]['up'] + 0.5: out['void'] = 'short'
    ph = out['ph']
    for gi, (x, kind) in enumerate(zip(g, kinds)):
        up = x['up']
        nxt = g[gi + 1]['down'] if gi + 1 < len(g) else rows[-1][0]
        span = [y for y in rows if x['down'] - 0.05 <= y[0] <= up + 1.0]
        bad = [(y[2], y[3]) for y in span if y[2] - y[3] > 20 and y[2] > 3 * y[3]]
        if bad and not out['void']: out['void'] = 'stall%.1f/%.1f' % max(bad)
        out['drops'] += sum(1 for y in span if y[1] > 25)
        put = lambda name, v, f=med, *a: v and ph.__setitem__((gi, name), (f(v, 2, *a), f(v, 5, *a)))
        liftrows = [y for y in rows if y[0] < up][-1:] + [y for y in rows if y[0] >= up][:3]
        put('lift', liftrows, top)
        idle = [y for y in rows if nxt - 0.37 <= y[0] <= nxt - 0.02]
        put('idle', idle)
        if kind == 'tap':
            cl = [y for y in rows if up + 0.03 <= y[0] <= up + 1.0]
            put('clock', cl); put('clock95', cl, top, .95)
            continue
        ps = x['slop']
        after = [y for y in rows if y[0] >= ps]
        put('start', [y for y in rows if ps - 0.02 <= y[0] < ps][-1:] + after[:3], top)
        put('early', after[1:5])
        moves = [y[0] for y in rows if ps <= y[0] < up - 0.02 and y[4]]
        last = moves[-1] if moves else min(up, ps + NOMINAL.get(prog, 1.0))
        M = last - ps
        out['geo'][gi] = (M, up - last)
        late = [y for y in rows if ps + 0.4 * M <= y[0] <= ps + 0.95 * M]
        put('late', late); put('late95', late, top, .95)
        hold = [y for y in rows if last + 0.08 <= y[0] <= up - 0.03]
        if len(hold) >= 4: put('hold', hold)
        put('after', [y for y in rows if up + 0.08 <= y[0] <= up + 0.5])
        if kind == 'fling':
            dc = [y for y in rows if up + 0.05 <= y[0] <= up + 1.0]
            put('decel', dc); put('decel95', dc, top, .95)
    return out


def reps(cfg, prog):
    return {k[2]: analyse(r, prog) for k, r in runs.items() if k[0] == cfg and k[1] == prog and (k[2] % 100 > 0 or os.environ.get('WARM'))}


def binp(n, k):
    return sum(math.comb(n, i) for i in range(k, n + 1)) / 2 ** n


def cell(C, R, keys, key, unit):
    cv = [C[x]['ph'][key][unit] for x in keys if key in C[x]['ph'] and key in R[x]['ph']]
    rv = [R[x]['ph'][key][unit] for x in keys if key in C[x]['ph'] and key in R[x]['ph']]
    both = [(a, b) for a, b in zip(cv, rv) if a is not None and b is not None]
    if not both: return None
    cv, rv = [a for a, _ in both], [b for _, b in both]
    n = len(both); k = sum(1 for a, b in both if a > b); p = binp(n, k)
    a, b = st.median(cv), st.median(rv)
    ok = p >= .05 and a <= b and q(cv, .95) <= q(rv, .95)
    v = ('PASS' if ok else 'FAIL') if n >= MINP else 'SHORT'
    return '%6.2f vs %6.2f (%.2fx) p95 %6.2f vs %6.2f %2d/%-2d p=%.3f %s' % (a, b, a / b if b else float('nan'), q(cv, .95),
                                                                             q(rv, .95), k, n, p, v)


ORDER = ['start', 'early', 'late', 'late95', 'hold', 'lift', 'after', 'decel', 'decel95', 'clock', 'clock95', 'idle']
print('lane %s: %d runs' % (lane, len(runs)))
print('AX states seen: %s' % sorted(set(tuple(r['ax'] or ['?']) for r in runs.values())))
progs = sorted(set(k[1] for k in runs))
for p in pairs:
    ref, cfg = p.split(':')
    for prog in progs:
        C, R = reps(cfg, prog), reps(ref, prog)
        if not C or not R: continue
        keys = sorted(x for x in C if x in R and not C[x]['void'] and not R[x]['void'])
        vo = sorted('%d:%s/%s' % (x, C[x]['void'] if x in C else '-', R[x]['void'] if x in R else '-')
                    for x in set(C) | set(R) if x not in C or x not in R or C[x]['void'] or R[x]['void'])
        print('%s vs %s [%s]: %d pairs maxload %.1f void %s drops %d vs %d' % (
            cfg, ref, prog, len(keys), max([max(C[x]['load'], R[x]['load']) for x in keys] or [0]), vo or '-',
            sum(C[x]['drops'] for x in keys), sum(R[x]['drops'] for x in keys)))
        for gi, kind in enumerate(PROGRAMS.get(prog, ['pull'])):
            for name in ORDER:
                b = cell(C, R, keys, (gi, name), 0)
                if b is None: continue
                i = cell(C, R, keys, (gi, name), 1)
                print('   g%d %-5s %-7s busy %s%s' % (gi + 1, kind, name, b, ' | Mins ' + i if i else ''))

if '--cells' in OPT:
    print('cells: the median and the 95th percentile of the per-run values over the valid runs')
    for cfg, prog in sorted(set((k[0], k[1]) for k in runs)):
        A = reps(cfg, prog)
        ok = [a for a in A.values() if not a['void']]
        vo = sorted('%d:%s' % (x, a['void']) for x, a in A.items() if a['void'])
        print('cell %s [%s]: %d of %d runs valid, drops %d%s' % (cfg, prog, len(ok), len(A), sum(a['drops'] for a in ok),
                                                                 ', void ' + ' '.join(vo) if vo else ''))
        for gi, kind in enumerate(PROGRAMS.get(prog, ['pull'])):
            geo = [a['geo'][gi] for a in ok if gi in a['geo']]
            if geo:   # what the script did: a move or a hold far from the program's is a broken run, not a cost
                print('   g%d %-5s moved %.2f s (%.2f to %.2f), then still %.2f s before the lift' % (
                    gi + 1, kind, st.median([x[0] for x in geo]), min(x[0] for x in geo), max(x[0] for x in geo),
                    st.median([x[1] for x in geo])))
            for name in ORDER:
                v = [a['ph'][(gi, name)] for a in ok if (gi, name) in a['ph']]
                b = [x[0] for x in v if x[0] is not None]; i = [x[1] for x in v if x[1] is not None]
                if not b: continue
                print('   g%d %-5s %-7s busy %6.2f p95 %6.2f%s  n=%d' % (
                    gi + 1, kind, name, st.median(b), q(b, .95),
                    ' | Mins %7.2f p95 %7.2f' % (st.median(i), q(i, .95)) if i else '', len(b)))

if '--profile' in OPT:
    for cfg in OPT['--profile'].split(','):
        for prog in progs:
            sel = [r for k, r in sorted(runs.items()) if k[0] == cfg and k[1] == prog and not analyse(r, prog)['void']]
            if not sel: continue
            per = []
            for r in sel:
                g0 = r['touch'][0]; t0 = g0.get('slop', g0['up'])
                per.append([y for y in sorted(set(r['rows'])) if y[0] >= t0][:45])
            print('profile %s [%s] %d runs: the median of each frame index after the first %s' % (cfg, prog, len(sel),
                  'slop' if 'slop' in sel[0]['touch'][0] else 'lift'))
            for name, i, f in (('busy', 2, '%.1f'), ('Mins', 5, '%.1f'), ('Mcyc', 6, '%.1f'), ('ev', 4, '%.0f')):
                col = [[x[n][i] for x in per if len(x) > n and x[n][i] is not None] for n in range(45)]
                if any(col): print('   %-4s %s' % (name, ' '.join(f % st.median(c) if c else '-' for c in col)))

if '--cadence' in OPT:
    for cfg in sorted(set(k[0] for k in runs)):
        hist = {}
        for k, r in runs.items():
            if k[0] != cfg or analyse(r, k[1])['void']: continue
            for x in r['touch']:
                if 'slop' not in x: continue
                for y in r['rows']:
                    if x['slop'] <= y[0] <= x['slop'] + 0.25 and y[4] is not None: hist[int(y[4])] = hist.get(int(y[4]), 0) + 1
        if hist:
            n = sum(hist.values())
            print('cadence %s: touch events per frame in the first 250 ms of a pull: %s' % (
                cfg, ' '.join('%d:%.0f%%' % (e, 100 * c / n) for e, c in sorted(hist.items()))))
    seen = {}
    for k, r in sorted(runs.items()):
        for name, v in r['notes'].items(): seen.setdefault((k[0], name), []).append(v)
    for (cfg, name), v in sorted(seen.items()):
        print('note %s %s: %s' % (cfg, name, ' '.join(sorted(set(v))[:12])))

if '--rows' in OPT:
    with op(OPT['--rows'], 'a') as out:
        for key in sorted(runs):
            r = runs[key]; a = analyse(r, key[1]); t0 = r['touch'][0]['down'] if r['touch'] else (r['rows'][0][0] if r['rows'] else 0)
            fmt = lambda x: '' if x is None else ('%.4f' % x).rstrip('0').rstrip('.')
            out.write('\t'.join([
                lane, str(key[2] // 100), key[0], key[1], str(key[2]), str(r['try']), a['void'] or '-',
                ','.join('%.2f' % x for x in r['runner']), '|'.join(r['ax']) if r['ax'] else '-',
                ' '.join('%s=%s' % kv for kv in sorted(r['notes'].items())) or '-',
                '|'.join(';'.join('%s:%.4f' % (k, v - t0) for k, v in sorted(g.items(), key=lambda kv: kv[1])) for g in r['touch']),
                ','.join(':'.join([fmt(y[0] - t0)] + [fmt(v) for v in y[1:]]) for y in sorted(set(r['rows'])))]) + '\n')
