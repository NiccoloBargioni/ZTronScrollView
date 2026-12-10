#!/usr/bin/env python3
"""Exact-colour segments down a column (points). usage: segs.py <png> [x_frac=0.5] [scale=3] [y0] [y1] [tol=3]"""
import sys
from PIL import Image
import numpy as np
p=sys.argv[1]; xf=float(sys.argv[2]) if len(sys.argv)>2 else 0.5; sc=float(sys.argv[3]) if len(sys.argv)>3 else 3
im=np.asarray(Image.open(p).convert("RGB")).astype(int)
h,w,_=im.shape
y0=int(float(sys.argv[4])*sc) if len(sys.argv)>4 else 0; y1=int(float(sys.argv[5])*sc) if len(sys.argv)>5 else h
tol=int(sys.argv[6]) if len(sys.argv)>6 else 3
x=int(w*xf); col=im[y0:y1,x]
start=0
for i in range(1,len(col)+1):
    if i==len(col) or np.abs(col[i]-col[start]).max()>tol:
        if i-start>=3: print(f"y {(y0+start)/sc:7.2f} + {(i-start)/sc:6.2f}  rgb {tuple(col[start:i].mean(0).round().astype(int))}")
        start=i
