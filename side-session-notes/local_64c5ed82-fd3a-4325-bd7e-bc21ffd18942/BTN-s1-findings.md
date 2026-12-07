# BTN-s1 findings (Q3-s2 "drag from a Button moves 56 pt")

Not a Button defect. The spike's Button centre sat 66 pt from the screen's left edge; the -120 pt XCUI drag ran off the
screen. After the edge no touch moves arrive (native's offset freezes there too); the lift comes ~117 ms later. UIKit flings
with the pre-pause velocity; ZTronScrollView's tracker rests (newest sample older than 64 ms, SPEC S6) and the content
stays at 66 - 10 (hysteresis) = 56 pt.

Demo `-ZTronScreen buttonDrag` (two axes, 900 x 1600, Button at `-ZTronBDLeading`), native lane `-ZTronBDNative`.
- Button 160 pt in (finger stays on screen): ZTron 384 = background 384 (17.5), 381 vs 375 (27.0).
- Button 40 pt in (spike spot): ZTron 64, native 474 (17.5 and 27.0). Background at x = 66, no Button: same 64 / 480.
- Fast on-screen drag + hold 0.05-0.5 s: native 445 for each hold; ZTron 110 (rest) from 0.1 s. Slow drag + 0.3 s hold: both 110.
- Gate levers (hit-testing, .disabled, mask) off one by one or all: no change. Bordered and default style: both stop at screen x = 0.

Decision D49: keep the S6 rest rule for now; follow-up = measure UIKit's pan velocity per sample in the native lane and on a
device. For spike/demo UI tests that want a fling: keep the finger on screen, hold <= 50 ms.
Handoff: docs/progress/BTN-s1.md (commit on branch claude/compassionate-newton-8100c1).
