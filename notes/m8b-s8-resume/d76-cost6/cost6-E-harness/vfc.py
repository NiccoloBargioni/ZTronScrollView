#!/usr/bin/env python3
"""cost5-E vfc.py <vf files...>: regsum's checker line per file."""
import sys, re, os
def vf(f):
    L = [{k: float(x) for k, x in re.findall(r"(\w+)=([-\d.]+)", l)} for l in open(f, errors='replace') if l.startswith('VF t=')]
    mag = [v for v in L if v.get('nMag', 0) > 0]
    off = [v for v in mag if v['qminMag'] < 0.98 or v['qmaxMag'] > 1.02]
    plat = [v for v in L if v.get('nPlat', 0) > 0 and (v['qminPlat'] < 0.98 or v['qmaxPlat'] > 1.02)]
    rb = [v for v in L if v.get('nRB', 0) > 0 and (v['qminRB'] < 0.98 or v['qmaxRB'] > 1.02)]
    return 'frames %d mag %d off %d plat-off %d rb-off %d (rb frames %d)' % (len(L), len(mag), len(off), len(plat), len(rb), sum(1 for v in L if v.get('nRB', 0) > 0))
for f in sys.argv[1:]: print(os.path.basename(f), vf(f))
