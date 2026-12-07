# BTN-s2 raw data (2026-10-25)
`<os>[-<sweep>].bds`: the `BDS …` lines of `ButtonDragSweepUITests` (17 = iOS 17.5, 27 = 27.0, 18 = 18.6; no suffix = presets,
`-t` threshold, `-f` fine threshold, `-c` calibration flings). Native lines carry `|| rest= T= P= O=` (BDNativeProbe, see
Demo/ZTronScrollViewDemo/ButtonDragScreen.swift).
- `python3 -I analyze.py 17.bds [--detail]`: per-drag table (pan velocities, gap, decel fit, ZTron port at lift / newest).
- `python3 -I verify.py 17 27 18 17-t 27-t 17-c 27-c 17-f 27-f`: pan `.ended` == last `.changed`, the 250 pt/s gate, hold spread.
- `python3 -I score.py <files…>` (`V=1` per case): candidate tracker rules replayed on the native touch timelines.
- `python3 -I model.py cal <.build/cal/runN>`: UIKit-like estimator on the stored calibration finger samples.
Findings and recommendation: docs/progress/BTN-s2.md in the repo.
