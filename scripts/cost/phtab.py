#!/usr/bin/env python3
"""phtab.py <phases-<lane>.txt> [unit] [pair substring ...]: the pair lines of a phases.py output as a compact table.

unit = Mmain (default: the main thread's instructions per frame, in millions), Mev (per touch event; early and late only),
Mins (the whole process) or busy (ms). One row per (pair, gesture), one column per phase: candidate / reference (ratio),
the medians of the per-run values. The verdicts (sign test, p95) stay in the phases.py output; this is for reading a unit
across phases at a glance, e.g. the instruction units of a batch taken on a loaded Mac."""
import sys, re

PHASES = ['down', 'start', 'early', 'late', 'late95', 'hold', 'lift', 'after', 'decel', 'decel95', 'clock', 'clock95', 'idle']
HEAD = re.compile(r'^(\S+) vs (\S+) \[(\S+)\]: (\d+) pairs')
ROW = re.compile(r'^   g(\d) (\S+)\s+(\S+)\s+(.*)$')
CELL = re.compile(r'^\S+\s+([0-9.]+) vs\s+([0-9.]+) \(([0-9.na]+)x\)')


def main():
    path = sys.argv[1]
    unit = sys.argv[2] if len(sys.argv) > 2 else 'Mmain'
    want = sys.argv[3:]
    pair, rows, order = None, {}, []
    for line in open(path):
        line = line.rstrip('\n')
        m = HEAD.match(line)
        if m:
            pair = '%s vs %s [%s] n=%s' % m.groups()
            if want and not any(w in pair for w in want): pair = None
            continue
        if line.startswith('cells:'): break
        m = ROW.match(line) if pair else None
        if not m: continue
        g, kind, phase, rest = m.groups()
        for part in rest.split(' | '):
            part = part.strip()
            c = CELL.match(part)
            if c and part.split()[0] == unit:
                key = (pair, 'g%s %s' % (g, kind))
                if key not in rows: rows[key] = {}; order.append(key)
                rows[key][phase] = '%s/%s (%sx)' % c.groups()
    last = None
    for key in order:
        if key[0] != last:
            print(key[0]); last = key[0]
        print('  %-8s %s' % (key[1], '  '.join('%s %s' % (p, rows[key][p]) for p in PHASES if p in rows[key])))


if __name__ == '__main__':
    main()
