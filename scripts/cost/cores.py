#!/usr/bin/env python3
"""cores.py <kit dir> <raw dir> <lane> [cfg[,cfg..] | -] [frames=0]: which kind of core the main thread's frames ran on.

Reads the meter's raw logs (<raw dir>/<lane>*-b*.busy.log) of runs taken with the per-core-type split (BUSY ... l0i= l0c=
l0t= l1t=: the part of mi / mc retired on the host's core type 0, and the thread's CPU ms on types 0 and 1; the meter
writes them since 2026-12-27, design 2.9). Per cell, gesture and phase (phases.py's cut), medians over the frames of all
kept runs:
  busy, mi     the meter's busy ms and M instructions of a frame
  on type 0    the share of a frame's instructions retired on core type 0, and the share of the frames that ran wholly on
               type 0 ("all") or wholly on type 1 ("none")
  GHz          cycles per CPU ms on each type (the clock the core ran at)
  cyc/instr    cycles per instruction on each type
  Mcyc         M cycles of a frame that ran wholly on type 0 / wholly on type 1 (and how many such frames): the cost of a
               frame at one kind of core, which the host's choice of core does not move
With frames > 0 also each frame index around the slop. Which type is which: `sysctl hw.perflevel0.name` (an M3: 0 =
Performance); the clocks say it too (an M3's performance cores reach 4.05 GHz, its efficiency cores 2.75).
Why it matters: on this Mac an instruction costs 5-6x the cycles on an efficiency core, the main thread is moved there
about 0.3 s after a touch, and a heavier page is kept on the fast cores longer, so busy ms compare pages at different
kinds of core (design 2.9, R26)."""
import sys, glob, re, statistics as st
sys.path.insert(0, sys.argv[1])
import phases as P

def read(files):
    runs = {}
    for f in files:
        cur = None
        for line in open(f, errors='replace'):
            w = line.split()
            if line.startswith('RUN '):
                cur = dict(label=w[1], rows=[], touch=[], notes={})
            elif cur is None or not w:
                continue
            elif w[0] == 'BUSY':
                kv = dict(x.split('=') for x in w[1:])
                g = lambda k: float(kv[k]) if k in kv else None
                cur['rows'].append((g('t'), g('dt'), g('busy'), g('cpu'), g('ev'), g('ins'), g('cyc'), g('mi'), g('mc'),
                                    g('l0i'), g('l0c'), g('l0t'), g('l1t')))
            elif w[0] == 'TOUCH':
                t = float(w[2].split('=')[1])
                if w[1] == 'down': cur['touch'].append(dict(down=t))
                elif cur['touch']: cur['touch'][-1].setdefault(w[1], t)
            elif w[0] == 'NOTE':
                cur['notes'].update(x.split('=', 1) for x in w[1:] if '=' in x)
            elif w[0] == 'END':
                m = P.LABEL.match(cur['label'])
                if m:
                    key = (m.group(1), m.group(2), int(m.group(3))); tr = int(m.group(4))
                    if key not in runs or runs[key]['try'] <= tr:
                        cur['try'] = tr; runs[key] = cur
                cur = None
    return runs

def line(v):
    """One summary of rows v (each with the split): medians of busy, mi, share on type 0, GHz and cycles per instruction per type."""
    v = [y for y in v if y[9] is not None and y[7]]
    if not v: return None
    sh = [y[9] / y[7] for y in v]
    g0 = [y[10] / y[11] for y in v if y[11] and y[11] > 0.02]   # M cycles per ms = GHz
    g1 = [(y[8] - y[10]) / y[12] for y in v if y[12] and y[12] > 0.02]
    c0 = [y[10] / y[9] for y in v if y[9] > 0.05]
    c1 = [(y[8] - y[10]) / (y[7] - y[9]) for y in v if y[7] - y[9] > 0.05]
    p = [y[8] for y, x in zip(v, sh) if x > 0.95 and y[8]]
    e = [y[8] for y, x in zip(v, sh) if x < 0.05 and y[8]]
    f = lambda x, fmt: (fmt % st.median(x)) if x else '   -'
    return 'busy %5.2f  mi %6.2f  on type 0: %3.0f%% (all %2d%%, none %2d%%)  GHz %s / %s  cyc/instr %s / %s  Mcyc %s (%d) / %s (%d)' % (
        st.median(y[2] for y in v), st.median(y[7] for y in v), 100 * st.median(sh),
        100 * sum(1 for x in sh if x > 0.95) / len(sh), 100 * sum(1 for x in sh if x < 0.05) / len(sh),
        f(g0, '%4.2f'), f(g1, '%4.2f'), f(c0, '%4.2f'), f(c1, '%4.2f'), f(p, '%5.2f'), len(p), f(e, '%5.2f'), len(e))

def main():
    raw, lane = sys.argv[2], sys.argv[3]
    want = sys.argv[4].split(',') if len(sys.argv) > 4 and sys.argv[4] != '-' else None
    N = int(sys.argv[5]) if len(sys.argv) > 5 else 0
    runs = read(sorted(glob.glob('%s/%s*-b*.busy.log' % (raw, lane))))
    if not any(y[9] is not None for r in runs.values() for y in r['rows']): sys.exit('no row of these logs carries the split (l0i=): runs of a meter older than 2026-12-27')
    lv = sorted(set(r['notes'].get('perf.levels', '?') for r in runs.values()))
    print('%d runs, core types per run: %s' % (len(runs), ' '.join(lv)))
    for cfg, prog in sorted(set((k[0], k[1]) for k in runs)):
        if want and cfg not in want: continue
        sel = [r for k, r in sorted(runs.items()) if k[0] == cfg and k[1] == prog and k[2] % 100 > 0 and P.marks_ok(r, prog)]
        if not sel: continue
        kinds = P.PROGRAMS.get(prog, ['pull'])
        for gi, kind in enumerate(kinds):
            print('%s [%s] g%d %s, %d runs' % (cfg, prog, gi + 1, kind, len(sel)))
            per, ph = {}, {}
            for r in sel:
                rows = sorted(set(r['rows'])); x = r['touch'][gi]
                t0 = x.get('slop', x['up'])
                after = [y for y in rows if y[0] >= t0 - 0.135]
                if N > 0:
                    for i, y in enumerate(after[:N + 8]): per.setdefault(i - 8, []).append(y)
                d, _ = P.phase_rows(rows, r['touch'], prog)
                for (g, name), v in d.items():
                    if g == gi and not name.endswith('95'): ph.setdefault(name, []).extend(v)
            for i in sorted(per):
                s = line(per[i])
                if s: print('   frame %3d  %s' % (i, s))
            for name in P.ORDER:
                if name in ph:
                    s = line(ph[name])
                    if s: print('   %-6s     %s' % (name, s))

if __name__ == '__main__':
    main()
