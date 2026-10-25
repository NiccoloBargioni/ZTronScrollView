#!/usr/bin/env python3 -I
"""Per-frame evaluation coverage during the app-driven resizes: display-link ticks vs ContentTransform evaluations at
an intermediate size, the largest interval between them, the header probe evaluations and the threads.
usage: python3 -I scripts/seam/frames_check.py <seam-*.tsv>..."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import analyze as A  # noqa: E402

for path in sys.argv[1:]:
    ev = A.parse(path)
    for name, seg in A.segments(ev):
        if not name.startswith('resize'):
            continue
        fx = [e for e in seg if e['kind'] == 'fx.c']
        hb = [e for e in seg if e['kind'] == 'fx.hdrB']
        dl = [e for e in seg if e['kind'] == 'dl']
        w1 = fx[-1]['f']['w']
        mov = [e for e in fx if abs(e['f']['w'] - w1) > 0.01]
        if not mov:
            continue
        a, b = mov[0]['t'], mov[-1]['t']
        dlw = [e for e in dl if a <= e['t'] <= b]
        ts = sorted(set(round(e['t'], 3) for e in mov))
        gaps = [y - x for x, y in zip(ts, ts[1:])]
        hbw = [e for e in hb if a <= e['t'] <= b]
        print(f"{path.split('/')[-1]} {name}: window={1000*(b-a):.0f}ms dl={len(dlw)} fx.c(moving)={len(mov)} "
              f"maxInterval={1000*max(gaps):.1f}ms hdrB evals={len(hbw)} threads={sorted(set(e['th'] for e in mov))}")
