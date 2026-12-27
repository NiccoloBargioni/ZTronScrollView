#!/usr/bin/env python3
"""Stage 0 of docs/design/COST-native-parity.md (its sections 4 and 5.0): the cost kit's runs read per phase of each gesture.

phases.py [--rows FILE] [--from FILE] [--profile CFG,CFG..] [--cadence] [--cells] [--loadmax N] <lane dir> <lane label> "ref:cfg ref:cfg ..." [minpairs=10]

Reads <dir>/<lane>-b*.busy.log (RUN blocks of D100BusyMeter) and <dir>/<lane>-b*.full.log (COSTRUN loads), as analyze.py does, or
with --from FILE the rows file an earlier --rows wrote (<lane dir> is then ignored). A run's label is
<cfg>-<program>-<rep>-t<try>; the last try of a (cfg, program, rep) counts. A program is the gesture script of one launch
(ShortCostUITests): n / f = one pull (item 108's run), n3 = pull, pull back, pull (the first and the second drag of a launch),
n2 = pull, pull, fl = a fling (no hold before the lift), fl2 = two flings in one launch, t = a tap (the floor pages' clock motions start at its lift).

Phases of a gesture with a slop (the first move of 10 pt), each one value per run, busy ms per frame and, where the meter logged
them, millions of instructions per frame: Mins = the whole process, Mmain = the main thread alone (the work the busy time is
spent on, in a unit that does not move with the host's load); Mev (early, late) = the main thread's instructions per touch
event of the phase: on a calm Mac one event arrives per frame and Mev = Mmain, on a loaded one some frames get none and the
work of one event spreads over two frames, so the per-frame median moves and the per-event number does not:
  down   the rows in [touch-down - LAG, touch-down + 40 ms): the dearest (the frame that receives the touch; no finger move yet)
  start  the rows within LAG before the slop and the 3 rows after it: the dearest
  early  the 2nd to 5th row after the slop: median
  late   the rows in [slop + 0.4 M, slop + 0.95 M], M = the last touch move - the slop: median; late95 = their 95th percentile
  hold   finger down and still: the rows in [last move + 80 ms, lift - 30 ms], at least 4: median
  lift   the rows within LAG before the lift and the 3 rows after it: the dearest
  after  the rows in [lift + 80 ms, lift + 500 ms]: median (a band's spring-back, a deceleration or a rest)
  decel  a fling only: the rows in [lift + 50 ms, lift + 1 s]: median; decel95 = their 95th percentile
  clock  a tap only: the rows in [lift + 30 ms, lift + 1 s]: median; clock95
  idle   the last 350 ms before the next touch-down or before the meter's end: median
Pcyc and Ecyc (runs of a meter that writes the split per core type, 2026-12-27 on; design 2.9, R26): the main thread's M cycles
of the frames that ran wholly on core type 0 (on this M3 the performance cores) and wholly on type 1 (the efficiency cores),
by the share of a frame's instructions retired on type 0 (above 95 % / below 5 %). An instruction costs 5 to 6 times the
cycles on an efficiency core, the host moves the thread there about 0.3 s after a touch and keeps a heavier page on the fast
cores longer, so busy ms compare two pages at different kinds of core; these columns compare them on one kind. A median or a
percentile needs three such frames in the phase; a dearest-frame phase gives the cycles of its frame with the most cycles,
if that frame ran wholly on the type. A pair counts where both runs have a value, so read the pair count of the column.
LAG = 26 ms. The meter stamps a row with the display link's timestamp and a touch mark with the clock at `sendEvent`. On the
simulators that timestamp is one frame older than the tick that closes the row (measured on 27.0 at 60 Hz, 320 runs of
2026-12-27: the row that counts an event marked at M has t = M - 17 to 18 ms; the next row, t = M - 1 ms, is the frame that
renders it). So the frame in which a mark's event is HANDLED lies up to one frame before the mark, and the one that RENDERS it
is the last row before the mark. Until 2026-12-27 start and lift began at the last row before the mark (analyze.py's stL still
does): they missed the handling frame on both pages, which is the native page's dearest frame of a first drag and half of the
ZTron page's lift. The other phases keep clear of the marks and did not move.
A run is VOID as in analyze.py: load >= 30 (app or runner reading; --loadmax N or COST_LOADMAX replace the 30), the host's idle CPU
share below COST_IDLEMIN percent in a sample beside the run (default 0 = never; hostidle.py's samples, each run's lowest filed as
the note host.idle.min, which a load average that wrapped cannot hide), missing touch marks,
meter lead < 0.3 s, the meter ends
before the last lift + 0.5 s, a host stall (a row inside a gesture with busy - cpu > 20 ms and busy > 3 cpu).
Verdict per (pair, program, gesture, phase), pairs by rep: PASS = the one-sided 5 % sign test does not fail AND the median and
the 95th percentile of the per-run values are at or below the reference's. Fewer than minpairs valid pairs: SHORT (no verdict).
--profile prints the median of every frame index of the first gesture (busy, instructions, cycles, touch events) per config;
--cadence prints how many touch events each pull frame received and the pages' NOTE values; --cells prints every cell by itself
(the median and the 95th percentile of the per-run values: the cells without a pair, and readings across programs, such as a floor
page's clock against a fling's decel); --rows FILE (.gz allowed) appends every kept run's rows (t:dt:busy:cpu:ev:ins:cyc:mi:mc,
and :l0i:l0c:l0t:l1t where the meter wrote the split).

attribute.py imports this file for the readers and for phase_rows(), so that a time profile is cut by the same rows."""
import sys, os, re, glob, math, gzip, bisect, statistics as st

PROGRAMS = {'n': ['pull'], 'f': ['pull'], 'n3': ['pull', 'back', 'pull'], 'n2': ['pull', 'pull'], 'fl': ['fling'], 'fl2': ['fling', 'fling'],
            't': ['tap']}
NOMINAL = {'n': 1.0, 'f': 0.3, 'n3': 1.0, 'n2': 1.0, 'fl': 0.3, 'fl2': 0.3}   # the move's length when the log has no event counts
LABEL = re.compile(r'(.+)-([a-z][a-z0-9]*)-(\d+)-t(\d+)$')
ORDER = ['down', 'start', 'early', 'late', 'late95', 'hold', 'lift', 'after', 'decel', 'decel95', 'clock', 'clock95', 'idle']
# How a phase's rows become one value per run: the dearest row, the 95th percentile, or (the rest) the median.
TOP = {'down': None, 'start': None, 'lift': None, 'late95': .95, 'decel95': .95, 'clock95': .95}
LOADMAX = float(os.environ.get('COST_LOADMAX') or 30)
IDLEMIN = float(os.environ.get('COST_IDLEMIN') or 0)
PARTIAL = os.environ.get('COST_PARTIAL') == '1'   # read a run cut short by the meter's window (truncated())
LAG = 0.026   # how far before a mark the frame that handles the mark's event can lie (the docstring says why)
NF = 13       # a row's fields: t, dt, busy, cpu, ev, ins, cyc, mi, mc, and the meter's split per core type since 2026-12-27:
              # l0i, l0c (the main thread's M instructions and M cycles on core type 0), l0t, l1t (its CPU ms on types 0 and 1)
WHOLLY = (0.95, 0.05)   # a frame ran wholly on core type 0 / on type 1: the share of its instructions retired on type 0


def q(v, k):
    v = sorted(v)
    return v[min(len(v) - 1, max(0, math.ceil(k * len(v)) - 1))] if v else float('nan')


def op(path, mode):
    return gzip.open(path, mode + 't') if path.endswith('.gz') else open(path, mode)


def num(s):
    return None if s in ('', '-') else float(s)


def read_rows_file(path, lane):
    """The runs of a --rows file: {(cfg, program, rep): run}."""
    runs = {}
    for line in op(path, 'r'):
        p = line.rstrip('\n').split('\t')
        if len(p) != 12 or p[0] != lane: continue
        r = dict(label='%s-%s-%s-t%s' % (p[2], p[3], p[4], p[5]), **{'try': int(p[5])})
        r['runner'] = [float(x) for x in p[7].split(',') if x]
        r['load'] = None
        r['ax'] = None if p[8] == '-' else p[8].split('|')
        r['notes'] = dict(x.split('=', 1) for x in p[9].split(' ') if '=' in x)
        r['touch'] = [tuple((k, float(v)) for k, v in (x.split(':') for x in g.split(';') if x)) for g in p[10].split('|') if g]
        r['touch'] = [dict(g) for g in r['touch']]
        r['rows'] = [tuple(([num(x) for x in row.split(':')] + [None] * NF)[:NF]) for row in p[11].split(',') if row]
        runs[(p[2], p[3], int(p[4]))] = r
    return runs


def read_busy(files, loads=None):
    """The RUN blocks of the meter's logs: {(cfg, program, rep): run}, the last try of each. A run: label, rows (t, dt, busy, cpu,
    ev, ins, cyc, mi, mc, l0i, l0c, l0t, l1t; absolute times; None where the meter did not write a field), touch (one dict per
    gesture: down, slop, up), ax, load, notes, try, runner (load readings)."""
    runs = {}
    loads = loads or {}
    for f in files:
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
                                    num(kv.get('ev', '')), num(kv.get('ins', '')), num(kv.get('cyc', '')),
                                    num(kv.get('mi', '')), num(kv.get('mc', '')), num(kv.get('l0i', '')),
                                    num(kv.get('l0c', '')), num(kv.get('l0t', '')), num(kv.get('l1t', ''))))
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
    return runs


def read_lane(d, lane):
    loads = {}
    for f in glob.glob('%s/%s-b*.full.log' % (d, lane)):
        for m in re.finditer(r'COSTRUN (\S+) try (\d+) load0 ([\d.]+) load1 ([\d.]+)', open(f, errors='replace').read()):
            loads['%s-t%s' % (m.group(1), m.group(2))] = [float(m.group(3)), float(m.group(4))]
    runs = read_busy(sorted(glob.glob('%s/%s-b*.busy.log' % (d, lane))), loads)
    # hostidle.py's samples beside the batch (monotonic time = the rows' clock, idle CPU percent over the 2 s before it): each
    # run's lowest and median sample become the notes host.idle.min / host.idle.med, which the rows file keeps.
    host = []
    for f in glob.glob('%s/%s-b*.host.log' % (d, lane)):
        for line in open(f, errors='replace'):
            w = line.split()
            try: host.append((float(w[0]), float(w[1])))
            except (IndexError, ValueError): pass
    host.sort()
    ts = [t for t, _ in host]
    for r in runs.values():
        if not host or not r['rows']: continue
        v = [x for _, x in host[bisect.bisect_right(ts, r['rows'][0][0]):bisect.bisect_right(ts, r['rows'][-1][0] + 2.5)]]
        if v: r['notes'].update({'host.idle.min': '%.0f' % min(v), 'host.idle.med': '%.0f' % st.median(v)})
    return runs


def phase_rows(rows, g, prog):
    """The rows of every phase: ({(gesture index, phase): [rows]}, {gesture index: (move length, hold length)}).
    rows sorted by time; g = the run's gestures, complete (the caller checked the marks). late95 / decel95 / clock95 are the
    rows of late / decel / clock (TOP says how a phase's rows become a value)."""
    kinds = PROGRAMS.get(prog, ['pull'])
    ph, geo = {}, {}
    for gi, (x, kind) in enumerate(zip(g, kinds)):
        up = x['up']
        nxt = g[gi + 1]['down'] if gi + 1 < len(g) else rows[-1][0]

        def put(name, v):
            if v: ph[(gi, name)] = v
        put('lift', [y for y in rows if up - LAG <= y[0] < up] + [y for y in rows if y[0] >= up][:3])
        put('down', [y for y in rows if x['down'] - LAG <= y[0] < x['down'] + 0.04])
        put('idle', [y for y in rows if nxt - 0.37 <= y[0] <= nxt - 0.02])
        if kind == 'tap':
            cl = [y for y in rows if up + 0.03 <= y[0] <= up + 1.0]
            put('clock', cl); put('clock95', cl)
            continue
        ps = x['slop']
        after = [y for y in rows if y[0] >= ps]
        put('start', [y for y in rows if ps - LAG <= y[0] < ps] + after[:3])
        put('early', after[1:5])
        moves = [y[0] for y in rows if ps <= y[0] < up - 0.02 and y[4]]
        last = moves[-1] if moves else min(up, ps + NOMINAL.get(prog, 1.0))
        M = last - ps
        geo[gi] = (M, up - last)
        late = [y for y in rows if ps + 0.4 * M <= y[0] <= ps + 0.95 * M]
        put('late', late); put('late95', late)
        hold = [y for y in rows if last + 0.08 <= y[0] <= up - 0.03]
        if len(hold) >= 4: put('hold', hold)
        put('after', [y for y in rows if up + 0.08 <= y[0] <= up + 0.5])
        if kind == 'fling':
            dc = [y for y in rows if up + 0.05 <= y[0] <= up + 1.0]
            put('decel', dc); put('decel95', dc)
    return ph, geo


def med(v, i):
    x = [r[i] for r in v if r[i] is not None]
    return st.median(x) if x else None


def top(v, i, k=None):
    x = [r[i] for r in v if r[i] is not None]
    if not x: return None
    return max(x) if k is None else q(x, k)


def per_event(v):
    """The main thread's instructions per touch event over the rows (None without the counter or without an event)."""
    if any(y[7] is None or y[4] is None for y in v): return None
    e = sum(y[4] for y in v)
    return sum(y[7] for y in v) / e if e > 0 else None


def on_type(v, lvl):
    """The rows of v that ran wholly on core type `lvl` (0: on this M3 the performance cores; 1: the efficiency cores)."""
    out = []
    for y in v:
        if y[9] is None or not y[7] or y[8] is None: continue
        s = y[9] / y[7]
        if (s > WHOLLY[0]) if lvl == 0 else (s < WHOLLY[1]): out.append(y)
    return out


def type_cycles(v, name, lvl):
    """The main thread's M cycles of a phase's rows on one core type, the unit in which two pages compare when the host runs
    them on different kinds of core (design 2.9, R26): the median (or the phase's percentile) over the rows that ran wholly on
    that type, at least three; for a dearest-frame phase (down, start, lift) the cycles of the frame with the most cycles, if
    that frame ran wholly on the type. None without the split or without such rows."""
    if name in TOP and TOP[name] is None:
        w = [y for y in v if y[8] is not None]
        if not w: return None
        d = max(w, key=lambda y: y[8])
        return d[8] if on_type([d], lvl) else None
    x = [y[8] for y in on_type(v, lvl)]
    if len(x) < 3: return None
    return q(x, TOP[name]) if name in TOP else st.median(x)


def marks_ok(r, prog):
    kinds = PROGRAMS.get(prog, ['pull'])
    g = r['touch']
    return not (len(g) != len(kinds) or any('up' not in x for x in g) or any('slop' not in x for x, k in zip(g, kinds) if k != 'tap'))


def truncated(r, prog):
    """With COST_PARTIAL=1: a run whose meter window closed before the program's last gestures (XCUI takes about 10 s
    before each gesture on a native page of 3000 rows, so a three-drag program does not fit the 24 s window). At least two
    complete gestures, and less time between the last lift and the last row than between any lift and the next
    touch-down, so that no gesture can be missing in between or after. Its gestures are read as the program's first ones;
    the pair and cell lines count such runs (`partial`)."""
    if not PARTIAL: return False
    kinds = PROGRAMS.get(prog, ['pull'])
    g = r['touch']
    if not (2 <= len(g) < len(kinds)) or not r['rows']: return False
    if any('down' not in x or 'up' not in x for x in g) or any('slop' not in x for x, k in zip(g, kinds) if k != 'tap'): return False
    gaps = [g[i + 1]['down'] - g[i]['up'] for i in range(len(g) - 1)]
    return max(y[0] for y in r['rows']) - g[-1]['up'] < min(gaps)


def analyse(r, prog):
    """-> dict(void=reason or None, load=, drops=, ph={(gesture index, phase): (busy, the process's instructions or None,
    the main thread's instructions or None, the main thread's instructions per touch event or None: early and late, the main
    thread's cycles on core type 0 or None, on core type 1 or None: type_cycles)}, geo=)."""
    if 'an' in r: return r['an']
    kinds = PROGRAMS.get(prog, ['pull'])
    rows = sorted(set(r['rows']))
    g = r['touch']
    ld = max(r['runner']) if r['runner'] else -1
    out = dict(void=None, load=ld, drops=0, ph={}, geo={}, partial=0)
    r['an'] = out
    if not marks_ok(r, prog):
        if not truncated(r, prog):
            out['void'] = 'nomark'; return out
        out['partial'] = len(g)
    if not rows:
        out['void'] = 'norows'; return out
    first = g[0].get('slop', g[0]['down'])
    idle = num(r['notes'].get('host.idle.min', ''))
    if ld >= LOADMAX: out['void'] = 'load%.0f' % ld
    elif idle is not None and idle < IDLEMIN: out['void'] = 'idle%.0f' % idle
    elif rows[0][0] > first - 0.3: out['void'] = 'lead%.2f' % (first - rows[0][0])
    elif rows[-1][0] < g[-1]['up'] + 0.5: out['void'] = 'short'
    for x in g:
        span = [y for y in rows if x['down'] - 0.05 <= y[0] <= x['up'] + 1.0]
        bad = [(y[2], y[3]) for y in span if y[2] - y[3] > 20 and y[2] > 3 * y[3]]
        if bad and not out['void']: out['void'] = 'stall%.1f/%.1f' % max(bad)
        out['drops'] += sum(1 for y in span if y[1] > 25)
    sel, out['geo'] = phase_rows(rows, g, prog)
    for key, v in sel.items():
        f = (lambda v, i: top(v, i, TOP[key[1]])) if key[1] in TOP else med
        out['ph'][key] = (f(v, 2), f(v, 5), f(v, 7), per_event(v) if key[1] in ('early', 'late') else None,
                          type_cycles(v, key[1], 0), type_cycles(v, key[1], 1))
    return out


def binp(n, k):
    return sum(math.comb(n, i) for i in range(k, n + 1)) / 2 ** n


def main():
    global LOADMAX
    OPT = {}
    for o, n in (('--rows', 1), ('--from', 1), ('--profile', 1), ('--cadence', 0), ('--cells', 0), ('--loadmax', 1)):
        if o in sys.argv:
            i = sys.argv.index(o)
            OPT[o] = sys.argv[i + 1] if n else True
            del sys.argv[i:i + 1 + n]
    d, lane, pairs = sys.argv[1], sys.argv[2], sys.argv[3].split()
    MINP = int(sys.argv[4]) if len(sys.argv) > 4 else 10
    if OPT.get('--loadmax'): LOADMAX = float(OPT['--loadmax'])

    runs = read_rows_file(OPT['--from'], lane) if '--from' in OPT else read_lane(d, lane)

    def reps(cfg, prog):
        return {k[2]: analyse(r, prog) for k, r in runs.items()
                if k[0] == cfg and k[1] == prog and (k[2] % 100 > 0 or os.environ.get('WARM'))}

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
            pa = (sum(1 for x in keys if C[x]['partial']), sum(1 for x in keys if R[x]['partial']))
            print('%s vs %s [%s]: %d pairs maxload %.1f void %s drops %d vs %d%s' % (
                cfg, ref, prog, len(keys), max([max(C[x]['load'], R[x]['load']) for x in keys] or [0]), vo or '-',
                sum(C[x]['drops'] for x in keys), sum(R[x]['drops'] for x in keys),
                ' partial %d vs %d' % pa if any(pa) else ''))
            for gi, kind in enumerate(PROGRAMS.get(prog, ['pull'])):
                for name in ORDER:
                    b = cell(C, R, keys, (gi, name), 0)
                    if b is None: continue
                    i = cell(C, R, keys, (gi, name), 1)
                    m = cell(C, R, keys, (gi, name), 2)
                    e = cell(C, R, keys, (gi, name), 3)
                    c0 = cell(C, R, keys, (gi, name), 4)
                    c1 = cell(C, R, keys, (gi, name), 5)
                    print('   g%d %-5s %-7s busy %s%s%s%s%s%s' % (gi + 1, kind, name, b, ' | Mins ' + i if i else '',
                                                                  ' | Mmain ' + m if m else '', ' | Mev ' + e if e else '',
                                                                  ' | Pcyc ' + c0 if c0 else '', ' | Ecyc ' + c1 if c1 else ''))

    if '--cells' in OPT:
        print('cells: the median and the 95th percentile of the per-run values over the valid runs')
        for cfg, prog in sorted(set((k[0], k[1]) for k in runs)):
            A = reps(cfg, prog)
            ok = [a for a in A.values() if not a['void']]
            vo = sorted('%d:%s' % (x, a['void']) for x, a in A.items() if a['void'])
            pa = sorted('%d:%d' % (x, a['partial']) for x, a in A.items() if not a['void'] and a['partial'])
            print('cell %s [%s]: %d of %d runs valid, drops %d%s%s' % (cfg, prog, len(ok), len(A), sum(a['drops'] for a in ok),
                                                                       ', void ' + ' '.join(vo) if vo else '',
                                                                       ', partial (run:gestures) ' + ' '.join(pa) if pa else ''))
            for gi, kind in enumerate(PROGRAMS.get(prog, ['pull'])):
                geo = [a['geo'][gi] for a in ok if gi in a['geo']]
                if geo:   # what the script did: a move or a hold far from the program's is a broken run, not a cost
                    print('   g%d %-5s moved %.2f s (%.2f to %.2f), then still %.2f s before the lift' % (
                        gi + 1, kind, st.median([x[0] for x in geo]), min(x[0] for x in geo), max(x[0] for x in geo),
                        st.median([x[1] for x in geo])))
                for name in ORDER:
                    v = [a['ph'][(gi, name)] for a in ok if (gi, name) in a['ph']]
                    b = [x[0] for x in v if x[0] is not None]; i = [x[1] for x in v if x[1] is not None]
                    m = [x[2] for x in v if x[2] is not None]
                    e = [x[3] for x in v if x[3] is not None]
                    c0 = [x[4] for x in v if x[4] is not None]; c1 = [x[5] for x in v if x[5] is not None]
                    if not b: continue
                    print('   g%d %-5s %-7s busy %6.2f p95 %6.2f%s%s%s%s%s  n=%d' % (
                        gi + 1, kind, name, st.median(b), q(b, .95),
                        ' | Mins %7.2f p95 %7.2f' % (st.median(i), q(i, .95)) if i else '',
                        ' | Mmain %7.2f p95 %7.2f' % (st.median(m), q(m, .95)) if m else '',
                        ' | Mev %7.2f p95 %7.2f' % (st.median(e), q(e, .95)) if e else '',
                        ' | Pcyc %6.2f p95 %6.2f n=%d' % (st.median(c0), q(c0, .95), len(c0)) if c0 else '',
                        ' | Ecyc %6.2f p95 %6.2f n=%d' % (st.median(c1), q(c1, .95), len(c1)) if c1 else '', len(b)))

    if '--profile' in OPT:
        for cfg in OPT['--profile'].split(','):
            for prog in progs:
                sel = [r for k, r in sorted(runs.items()) if k[0] == cfg and k[1] == prog and not analyse(r, prog)['void']]
                if not sel: continue
                per = []
                for r in sel:
                    g0 = r['touch'][0]; t0 = g0.get('slop', g0['up'])
                    per.append([y for y in sorted(set(r['rows'])) if y[0] >= t0][:45])
                print('profile %s [%s] %d runs: the median of each frame index after the first %s' % (
                    cfg, prog, len(sel), 'slop' if 'slop' in sel[0]['touch'][0] else 'lift'))
                for name, i, f in (('busy', 2, '%.1f'), ('Mins', 5, '%.1f'), ('Mcyc', 6, '%.1f'), ('Mmain', 7, '%.1f'),
                                   ('Mmcyc', 8, '%.1f'), ('ev', 4, '%.0f')):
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
                r = runs[key]; a = analyse(r, key[1])
                t0 = r['touch'][0]['down'] if r['touch'] else (r['rows'][0][0] if r['rows'] else 0)
                fmt = lambda x: '' if x is None else ('%.4f' % x).rstrip('0').rstrip('.')
                out.write('\t'.join([
                    lane, str(key[2] // 100), key[0], key[1], str(key[2]), str(r['try']), a['void'] or '-',
                    ','.join('%.2f' % x for x in r['runner']), '|'.join(r['ax']) if r['ax'] else '-',
                    ' '.join('%s=%s' % kv for kv in sorted(r['notes'].items())) or '-',
                    '|'.join(';'.join('%s:%.4f' % (k, v - t0) for k, v in sorted(g.items(), key=lambda kv: kv[1])) for g in r['touch']),
                    # nine fields, or all thirteen for a row with the split: a file of older runs is written as it always was
                    ','.join(':'.join([fmt(y[0] - t0)] + [fmt(v) for v in (y[1:] if y[9] is not None else y[1:9])])
                             for y in sorted(set(r['rows'])))]) + '\n')


if __name__ == '__main__':
    main()
