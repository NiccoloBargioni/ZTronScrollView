#!/usr/bin/env python3
"""pool.py <out dir> <lane> <dir1> <dir2> ...: merges batches (rep numbers offset by 100 per batch) for d100vv's pooled verdicts."""
import sys, os, re, glob, shutil
out, lane, dirs = sys.argv[1], sys.argv[2], sys.argv[3:]
os.makedirs(out, exist_ok=True)
for i, d in enumerate(dirs):
    for f in glob.glob('%s/%s-b*.busy.log' % (d, lane)) + glob.glob('%s/%s-b*.full.log' % (d, lane)):
        kind = 'busy' if f.endswith('.busy.log') else 'full'
        txt = open(f, errors='replace').read()
        txt = re.sub(r'(-[nf]-)(\d+)(-t\d+)', lambda m: '%s%d%s' % (m.group(1), int(m.group(2)) + 100 * i if int(m.group(2)) > 0 else 0, m.group(3)), txt)
        open('%s/%s-b%d.%s.log' % (out, lane, 100 * i + i, kind), 'w').write(txt)
