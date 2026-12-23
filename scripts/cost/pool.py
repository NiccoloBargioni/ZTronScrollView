#!/usr/bin/env python3
"""pool.py <outdir> <poolname> <lane1> [lane2...]: pools batches' busy.log / full.log / host.log into out/pool/<poolname>-bK.*; rep 0 of each lane dropped
(the discarded warm-up rep after the boot); lane k's reps are renumbered +100*k so that pairs are by (batch, rep)."""
import sys, re, os
out, pool, lanes = sys.argv[1], sys.argv[2], sys.argv[3:]
os.makedirs(out + '/pool', exist_ok=True)
lab = re.compile(r'(\S+-[a-z][a-z0-9]*)-(\d+)-(t\d+)')   # <cfg>-<program>-<rep>-t<try>
run = re.compile(r'(COSTRUN \S+-[a-z][a-z0-9]*)-(\d+)( try )')   # the runner's line: no -t<try> in its label
def renum(s, k):
    def f(m):
        return '%s-%d-%s' % (m.group(1), int(m.group(2)) + 100 * k, m.group(3))
    return lab.sub(f, s)
for k, lane in enumerate(lanes):
    for kind in ('busy', 'full', 'host'):
        src = '%s/%s-b0.%s.log' % (out, lane, kind)
        if not os.path.exists(src): continue
        if kind == 'host':   # hostidle.py's samples: absolute times, nothing to renumber
            open('%s/pool/%s-b%d.host.log' % (out, pool, k), 'w').write(open(src, errors='replace').read())
            continue
        dst = open('%s/pool/%s-b%d.%s.log' % (out, pool, k, kind), 'w')
        keep = True
        for line in open(src, errors='replace'):
            if kind == 'busy':
                if line.startswith('RUN '):
                    m = lab.search(line.split()[1]); keep = not (m and int(m.group(2)) == 0)
                    if keep: line = renum(line, k)
                if keep: dst.write(line)
            else:
                m = run.search(line)
                if m:
                    if int(m.group(2)) == 0: continue
                    line = run.sub(lambda x: '%s-%d%s' % (x.group(1), int(x.group(2)) + 100 * k, x.group(3)), line)
                dst.write(line)
