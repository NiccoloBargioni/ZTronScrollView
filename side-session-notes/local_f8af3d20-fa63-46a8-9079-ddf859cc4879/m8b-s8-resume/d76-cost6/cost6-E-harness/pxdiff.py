#!/usr/bin/env python3
"""pxdiff.py a.png b.png: differing pixels and max channel delta."""
import sys
from PIL import Image, ImageChops
a, b = (Image.open(p).convert('RGBA') for p in sys.argv[1:3])
if a.size != b.size: print('size', a.size, b.size); sys.exit(1)
w, h = a.size; box = (0, 0, w, h)
d = ImageChops.difference(a.crop(box), b.crop(box)).convert('L')
n = sum(1 for v in d.getdata() if v); print('%s vs %s: %d px differ, max %d' % (sys.argv[1].split('/')[-1], sys.argv[2].split('/')[-1], n, max(d.getdata())))
