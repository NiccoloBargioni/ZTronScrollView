import sys, os, runpy
# runs.py <lane dir> <lane> <cfg> <speed>: per rep, stL, the 4 start rows, frames count, p95, void (via d100vv's functions)
d, lane, cfg, sp = sys.argv[1:5]
sys.argv = ['x', d, lane, 'x:x']
import io, contextlib
buf = io.StringIO()
with contextlib.redirect_stdout(buf):
    g = runpy.run_path(os.path.join(os.environ['BIN'], 'd100vv.py'))
R = g['reps'](cfg, sp); q = g['q']
for k in sorted(R):
    r = R[k]
    if r.get('void') and 'frames' not in r: print(k, r); continue
    print(k, 'void', r['void'], 'stL %.2f' % r['stL'], 'rows4', ['%.2f' % x for x in r['rows4']], 'n', len(r['frames']), 'med %.2f p95 %.2f max %.2f' % (q(r['frames'], .5), q(r['frames'], .95), max(r['frames'])), 'load', r['load'])
