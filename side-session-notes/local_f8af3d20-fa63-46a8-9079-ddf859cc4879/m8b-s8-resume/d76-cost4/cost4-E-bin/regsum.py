#!/usr/bin/env python3
"""cost3-E regsum2.py <reg-dir>: A1 (C vs K 0 px per size; checker), A2 (off vs C after; off-after vs C-rest), A4 counters,
A5 (one look: C launches vs C-1 per group/hold; K launches K-1 vs K-2), A6 (K vs C), A7 + steps (vfc: mag / plat / RB off 1:1), A8."""
import sys, os, re, glob
import numpy as np
from PIL import Image
d = sys.argv[1]
def diff(a, b, top=186, bot=None):
    if not (os.path.exists(a) and os.path.exists(b)): return 'missing'
    x = np.asarray(Image.open(a).convert('RGBA')).astype(int); y = np.asarray(Image.open(b).convert('RGBA')).astype(int)
    if x.shape != y.shape: return 'shape'
    h = x.shape[0]; bot = bot or (h - 90)          # crop the status bar and the home indicator rows (harness C1)
    m = np.abs(x[top:bot] - y[top:bot]).max(axis=2); n = int((m > 0).sum())
    return f'{n}px' + (f' max{int(m.max())}' if n else '')
S = '1.04 1.08 1.12 1.16 1.20 1.24 1.28 1.32 1.36 1.40 1.44 1.48'.split()
if os.path.isdir(d + '/a1'):
    print('A1 12 sizes (K vs C):', ' '.join(f"{s}:{diff(f'{d}/a1/K-{s}.png', f'{d}/a1/C-{s}.png')}" for s in S))
def vf(f):
    L = [{k: float(x) for k, x in re.findall(r"(\w+)=([-\d.]+)", l)} for l in open(f, errors='replace') if l.startswith('VF t=')]
    mag = [v for v in L if v.get('nMag', 0) > 0]
    off = [v for v in mag if v['qminMag'] < 0.98 or v['qmaxMag'] > 1.02]
    plat = [v for v in L if v.get('nPlat', 0) > 0 and (v['qminPlat'] < 0.98 or v['qmaxPlat'] > 1.02)]
    rb = [v for v in L if v.get('nRB', 0) > 0 and (v['qminRB'] < 0.98 or v['qmaxRB'] > 1.02)]
    return 'frames %d mag %d off %d plat-off %d rb-off %d (rb frames %d)' % (len(L), len(mag), len(off), len(plat), len(rb), sum(1 for v in L if v.get('nRB', 0) > 0))
for sub in ('a1', 'a6', 'a7', 'st'):
    for f in sorted(glob.glob(f'{d}/{sub}/*.vf')): print(f'{sub.upper()} checker {os.path.basename(f)}: {vf(f)}')
if os.path.isdir(d + '/a2'):
    print('A2 after (off vs C):', ' '.join(f"{g}:{diff(f'{d}/a2/x{g}-off-after.png', f'{d}/a2/x{g}-C-after.png')}" for g in 'ABCDE'))
    print('A2 rest (off-after vs C-rest):', ' '.join(f"{g}:{diff(f'{d}/a2/x{g}-off-after.png', f'{d}/a2/x{g}-C-rest.png')}" for g in 'ABCDE'))
for f in sorted(glob.glob(f'{d}/a4/*.log')):
    c = [re.sub(r'.*SPIKE28 counters ', '', l.strip()) for l in open(f, errors='replace') if 'SPIKE28 counters' in l]
    keep = []
    for x in c:
        m = {k: v for k, v in re.findall(r'(content\.body|header\.builder|header\.content)=(\d+)', x)}
        keep.append('/'.join(m.get(k, '?') for k in ('content.body', 'header.builder', 'header.content')))
    print(f'A4 {os.path.basename(f)[:-4]}: {" ; ".join(keep)}')
if os.path.isdir(d + '/a5'):
    for g in 'BC':
        for h in (60, 120):
            cs = sorted(glob.glob(f'{d}/a5/{g}-h{h}-C-*.png')); ks = sorted(glob.glob(f'{d}/a5/{g}-h{h}-K-*.png'))
            r = [diff(cs[0], c) for c in cs[1:]] if cs else []
            rk = [diff(ks[0], k) for k in ks[1:]] if ks else []
            print(f'A5 {g} h{h}: C launches vs C-1: {r} | K-2 vs K-1: {rk} | C-1 vs K-1: {diff(cs[0], ks[0]) if cs and ks else "-"}')
if os.path.isdir(d + '/a6'):
    for e in ('field', 'uilabel', 'uidraw'):
        print(f'A6 {e}:', ' '.join(f"h{h}:{diff(f'{d}/a6/pv-{e}-h{h}-K.png', f'{d}/a6/pv-{e}-h{h}-C.png')}" for h in (60, 120)))
for f in sorted(glob.glob(f'{d}/a8/*.log')):
    s = [l.strip() for l in open(f, errors='replace') if 'GAPA summary' in l or 'GAPA lookup' in l]
    summ = [re.search(r'lookups=\d+ hops=\{[^}]*\} misses=\d+ refusals=\d+', l).group(0) for l in s if 'summary' in l and re.search('lookups=', l)]
    print(f'A8 {os.path.basename(f)[:-4]}: {summ[-1] if summ else "no summary"}')
for f in sorted(glob.glob(f'{d}/st/*.log')):
    t = open(f, errors='replace').read()
    print(f'ST {os.path.basename(f)[:-4]}: deferrals/fixes lines {t.count("deferred")}/{t.count(" fix ")}')
