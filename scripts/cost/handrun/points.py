#!/usr/bin/env python3
"""points.py <tap-space width> <tap-space height> [screen points wide=402 high=874] [scroller frame x y w h = 6 62 390 778]

The kit's n3 drags (ShortCostUITests: press 0.05 s, drag 310 pt at 300 pt/s, hold 0.6 s, lift) as touch_path point lists
for the desktop app's simulator tool, in the tool's tap space (its screenshot says the size; 721 x 1568 for an iPhone 18
Pro). `pull` goes up from (midX, minY + 0.85 height) of the scroller's frame, `back` returns; a run of n3 is pull, back,
pull. The scroller's frame is what the UI test's calibration prints for the cell (`COSTCAL <args> frame ...` in a lane's
full log); it cannot be asked of the app here, since asking reads the accessibility tree. One point every 17 ms.
The tool's hold is a pause without events: UIKit's scroll view decelerates after it (design 2.17)."""
import sys, json
a = [float(x) for x in sys.argv[1:]]
W, H = a[0], a[1]
pw, ph = (a[2], a[3]) if len(a) >= 4 else (402.0, 874.0)
fx, fy, fw, fh = a[4:8] if len(a) >= 8 else (6.0, 62.0, 390.0, 778.0)
sx, sy = W / pw, H / ph
x = (fx + fw / 2) * sx
y0, y1 = (fy + 0.85 * fh) * sy, (fy + 0.85 * fh - 310) * sy
n = round(310 / 300 * 1000 / 17)     # 61 moves of 17 ms
def path(p, q):
    pts = [{'x': round(x, 1), 'y': round(p, 1)}, {'x': round(x, 1), 'y': round(p, 1), 'dt_ms': 50}]
    for k in range(1, n + 1):
        pts.append({'x': round(x, 1), 'y': round(p + (q - p) * k / n, 1), 'dt_ms': 17})
    pts.append({'x': round(x, 1), 'y': round(q, 1), 'dt_ms': 600})
    return pts
for name, (p, q) in (('pull', (y0, y1)), ('back', (y1, y0))):
    pts = path(p, q)
    print(name, len(pts), 'points', sum(t.get('dt_ms', 0) for t in pts), 'ms')
    print(json.dumps(pts, separators=(',', ':')))
