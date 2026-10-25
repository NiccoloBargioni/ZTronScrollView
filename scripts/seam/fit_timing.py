#!/usr/bin/env python3 -I
"""`.fit` timing: per segment, the measurement (m.fit: HeaderLayout, 16+; m.fitpref: measuring pass), the viewport commit
(w.vp), the deferred delivery (m.fitdeliver) and the state write (w.fit), relative to w.vp, plus the run-loop turns
(`rl`) between the commit and the delivery. usage: python3 -I scripts/seam/fit_timing.py <seam-*fit*.tsv>..."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import analyze as A  # noqa: E402

for path in sys.argv[1:]:
    ev = A.parse(path)
    print(path.split('/')[-1])
    for name, seg in A.segments(ev):
        vp = [e for e in seg if e['kind'] == 'w.vp']
        if not vp or name.startswith('inset'):
            continue
        t0 = vp[0]['t']
        s0 = vp[0]['seq']
        parts = []
        for e in seg:
            if e['kind'] in ('m.fit', 'm.fitpref', 'w.vp', 'm.fitdeliver', 'w.fit'):
                extra = ''
                if e['kind'] == 'm.fit':
                    extra = f"(w={e['f'].get('w')} n={e['f'].get('natural')})"
                if e['kind'] == 'm.fitpref':
                    extra = f"(n={e['f'].get('natural')})"
                parts.append(f"{e['kind']}{extra}@{1000*(e['t']-t0):+.1f}")
        deliver = [e for e in seg if e['kind'] == 'm.fitdeliver']
        turns = 0
        if deliver:
            turns = sum(1 for e in seg if e['kind'] == 'rl' and s0 < e['seq'] < deliver[0]['seq'])
        print(f"  {name:14s} turns(commit->delivery)={turns} " + " ".join(parts[:8]))
