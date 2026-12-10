# d100-cost69 (item 69), 2026-12-09, tree D = 9fe6e3a (integ-7), T = ef9bf89 (the tip)
Harness: R/d100/cost2 patch + `@bid=` token in ShortCostUITests (two apps side by side, dev.ztron.cost.D / .T), costlane3.sh,
d100vv.py (+ slop row, rep 0 = warm-up dropped), pool.py. Config: long content (30 rows), `.bounce`, `follows`, refresher on.
Rows: med / p95 = frames in the drag window (pull + release), start = max busy of the rows r-1..r2, slop = the row at the slop.
All timing runs at 1-min load < 30 (forced batches up to 29.8). Pairs: valid pairs of one rep. Scripts and logs: cost69/bin, scratch g/out.

| lane / batch | speed | pairs | frame med D vs T | frame p95 D vs T | start row D vs T (sign) |
|---|---|---|---|---|---|
| 27.0 p Debug rep1 | n / f | 17 | +3 % / +2 % (f 13/17 p .025) | +4 % / +2 % | 4.87 v 4.76 / 4.47 v 4.35 |
| 27.0 p Debug rep2 | n / f | 17 | -20 % / -3 % | +4 % / +1 % | 4.93 v 4.70 (14/17 p .006) / 4.69 v 4.50 |
| 27.0 p Debug att1 | n / f | 17 | +6 % / -4 % | +4 % / +4 % | 5.14 v 5.01 / 4.94 v 4.97 |
| 27.0 p Debug att2 | n / f | 17 | +1 % / +3 % | -1 % / -12 % | 4.14 v 4.29 / 3.76 v 4.70 |
| **pooled 4 batches** | n | 68 | -1 % | +3 % (41/68 p .057) | 4.86 v 4.71 (44/68 p .010) |
| | f | 68 | +1 % | +2 % (36/68 p .36) | 4.53 v 4.51 (38/68 p .20) |
| 27.0 forced Debug frc1 | n / f | 17 | +28 % (13/17 p .025) / -12 % | +11 % (15/17 p .001) / +27 % | 4.07 v 4.26 / 7.47 v 7.68 |
| 27.0 forced Debug frc2 | n / f | 17 / 16 | -13 % / +16 % | +14 % / -26 % | 3.83 v 3.47 / 7.79 v 8.04 |
| **pooled forced** | n | 34 | +7 % | +9 % (24/34 p .012) | 3.95 v 3.80 (21/34 p .115) |
| | f | 33 | -2 % | -2 % | 7.76 v 7.83 |
| 17.5 Debug | n / f | 17 | -5 % / +28 % (0.68 v 0.53 ms, 7/17) | +3 % / 0 % | 5.76 v 5.63 (11/17) / 5.72 v 5.83 |
| 27.0 p Release | n / f | 17 | -8 % / -22 % | -1 % / +1 % | 3.30 v 3.07 (10/17) / 2.90 v 2.83 |
Loads: p batches <= 25.6, forced <= 29.8 (frc1 29.6, frc2 29.8), 17.5 <= 25.9, Release <= 17.4.
Attribution (scratch `#if COSTCUT_*`, never committed; diff in s-tree-cuts.diff): A = old `.background` (no ContentBackdrop),
B = beginIntervention reads storage.metrics (no snapshot copy), C = HeaderMath.reach returns nil, E = old consumesLift,
SALL = A+B+C+E, plus D0 = d41c843 (without item 64). 27.0 p n+f (att1, att2) and forced (frc2): none separates from D or T at
16-17 pairs (e.g. forced n p95 vs T: D +14 %, SALL +6 %, SA +12 %, SB +13 %, SC +8 %, SE +3 %; sign tests 9-12 of 15-17). The
noise between configs (+-15 % p95, +-0.2 ms start row) is larger than the residual.
Micro (hosted Debug, D only, T not run: disk): chromeSample 895 ns, makeZoomGeometry+bounds 849, peek 305, liftApplies 311.
Hence D100's additions (a few calls of a few hundred ns per event) are at most a few tens of us per frame, an order below the +0.15 ms.
Info (T16, 27.0 p D, collapse vs bounce, short content): top n med -5 %, p95 -3 %, start +0.54 ms; follows n med -6 %, p95 -2 %,
start +0.18; f: top med -25 %, p95 -22 %; follows med +1 %, p95 -7 %, start +0.4.
