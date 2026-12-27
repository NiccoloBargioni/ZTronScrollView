#!/usr/bin/env python3
"""early.py <busy.log> [label substring]: a mid-lane look at a device's frame log: per run, the notes that say where the
rows went, the touch marks, and the second drag's finger frames (median M main-thread instructions per meter row with
touch events, and per touch event). Indicative only: the lane's own table is phases.py's."""
import sys, re, statistics
f = sys.argv[1]; want = sys.argv[2] if len(sys.argv) > 2 else ''
runs = []; cur = None
for l in open(f, errors='replace'):
    if l.startswith('RUN '):
        cur = dict(label=l.split()[1], rows=[], touch=[], notes={}); runs.append(cur); continue
    if cur is None: continue
    if l.startswith('BUSY '):
        d = dict(x.split('=', 1) for x in l.split()[1:] if '=' in x)
        try: cur['rows'].append((float(d['t']), int(d.get('ev', 0)), float(d.get('mi', 0)), float(d.get('busy', 0))))
        except (KeyError, ValueError): pass
    elif l.startswith('TOUCH '):
        p = l.split(); t = dict(x.split('=', 1) for x in p[2:] if '=' in x)
        cur['touch'].append((p[1], float(t.get('t', 0))))
    elif l.startswith('NOTE '):
        k, _, v = l[5:].strip().partition('=')
        cur['notes'][k] = v
keys = ('floor.drawn.y1', 'floor.drawn.y2', 'floor.drawn.y3', 'floor.scroll.y1', 'floor.scroll.y2', 'floor.scroll.y3',
        'floor.inert.scroll', 'floor.layout.blind', 'floor.scroll.driver', 'floor.uikit.move', 'floor.effect.main')
seen = {}
for r in runs:
    m = re.match(r'^(.*)-(n3|n2|n|fl|fl2|t)-(\d+)-t\d+$', r['label'])
    cell = m.group(1) if m else r['label']
    if want and want not in cell: continue
    slops = [t for k, t in r['touch'] if k == 'slop']; ups = [t for k, t in r['touch'] if k == 'up']
    downs = [t for k, t in r['touch'] if k == 'down']
    val = ev = ms = None
    if len(slops) >= 2:
        up2 = [u for u in ups if u > slops[1]]
        if up2:
            rows = [x for x in r['rows'] if slops[1] + 0.12 < x[0] < up2[0] and x[1] >= 1]
            if rows:
                val = statistics.median(x[2] for x in rows); ev = statistics.median(x[2] / x[1] for x in rows)
                ms = statistics.median(x[3] for x in rows)
    seen.setdefault(cell, []).append((val, ev, ms, len(downs), len(slops), len(ups), r['notes']))
for cell, v in seen.items():
    last = v[-1]
    vals = ' '.join('%s' % ('-' if a is None else '%.1f/%.1f/%.2f' % (a, b, c)) for a, b, c, *_ in v)
    notes = ' '.join('%s=%s' % (k.replace('floor.', ''), last[6][k]) for k in keys if k in last[6])
    print('%-18s d/s/u %d/%d/%d  row/ev/ms %s  %s' % (cell, last[3], last[4], last[5], vals, notes))
