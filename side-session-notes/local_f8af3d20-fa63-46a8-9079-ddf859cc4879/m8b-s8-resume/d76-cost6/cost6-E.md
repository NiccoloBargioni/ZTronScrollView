# cost6-E: the D76 engine on the tip (rebase, re-baseline, cut attempts)

Branch `claude/d76-cost6-engine` (base 0d796b1): ad57fca (E5 port), 4c59f99 (HT6 port), 8cdbfd4 (attribution flags),
8dbc5a7 (refuted variants dropped = FINAL tree). Patch: `cost6-E.patch` = `git diff 0d796b1..HEAD`.
Apps: Ed (Debug, `.s6e.ed`) / Er (Release, `.s6e.er`) from 8dbc5a7. Sims s6e-27 (iPhone 18 Pro 27.0), s6e-175 (iPhone 15 Pro 17.5).

## 1. Rebase (step 1)
- Ported (by hand from cost5-E 9ca5607, `bin/port1.py`): `ScalingHeader/UIKit/HeaderRasterDensity.swift` with E3 `gate,objckvo`,
  E4 `fast,restskip,tickcache,bridgewarm`, P2 gate 2, warm2, the KVO observer, the tick (tip's `HeaderLiveInput.effectData`),
  `ZTronGapADebug` (A8 tally). New `ScalingHeader/HeaderRasterAttachment.swift` (pure SwiftUI slots + `withEffectData`).
  `HeaderFrameModifier` chrome: inner probe -> tick -> stretch effect -> clip -> layer group -> boundary probe.
  Demo: CostNative, GapVNative, S2VecLab, Spike28Lab, VerifyLab, SeamLab merge (tip's rows/refresher + spike pull, VerifyPara).
- Dropped (17.2 E2 gate hits): privwarm / privwarmb / fwarm / async (drawsAsynchronously) / the spike raster `self` path /
  views + csf variants / gap-A recipes, tokens uihid / elems and its UIKit-observer hooks / D77' group probe / class-name prints.
- Not ported: GapAProbe.swift, Spike28.swift, ZTRON_SPIKE_VARIANTS chains, the old probe slot types, the UI-test diffs and
  `scripts/seam/baseline.sh` tokens, HeaderStretchScaleTests change (tip's FirstUseWarm / FrameClockDriver kept as they are).
- cost5-C's r0 cut (HT6): `git diff 4a0f47b 4a6134c` (State/ScrollStateTypes, State/ZTronScrollState + 4 test rewrites) applies
  clean; it carries HT6's red ScrollTo row (cost6-H's item).
- §5.3 gate (`bin/gate53.py` on ScalingHeader/UIKit/*.swift): 0 hits on 8dbc5a7. UIKit outside the two dirs: comments only (tip).

## 2. Attribution (27.0 p D, load < 30; 5-6 reps per probe unless noted)
Per pulled frame, main thread (median ms): offK 0.7 | probes only (P3, engine inactive) 1.2-1.45 | engine without the
density write (noset) 1.15-1.5 | E 3.7-4.0 | NT 3.9-4.1.
- **Probes**: any UIViewRepresentable probe in the header subtree (inner alone, boundary alone, inner above the stretch effect,
  boundary as the header slot's background) turns SwiftUI's asynchronous renderer off for the whole pull: `sample` shows
  `com.apple.SwiftUI.AsyncRenderer` threads and ~80 busy main samples / 4 s in offK, no async thread and 195-270 in every probe
  variant; a probe outside the scroll view keeps async. Without probes the tick itself runs OFF MAIN (120/120 ticks on the
  async renderer), so the engine as designed (UIKit probe, main-thread writes in the same commit) needs the main-thread render.
  Cost +0.4-0.6 ms per frame, +0.7-1.2 ms in the rows after the pull start (P3 r1 1.1-1.3, r2 1.4-1.8 vs offK 0.1 / 0.4).
- **Engine code** (E4T trace, Debug): tick 0.13 ms (tickc; two notified `contentsScale` writes 0.064) + layout pass 0.056 per
  frame; first raise ~0.2 ms; first window sum 0.88 ms.
- **Redraw**: E - noset = 2.4-2.6 ms per pulled frame (two CGDrawingLayers, 2.7 MB at s 1 -> ~17 MB at 2.5); first raise
  (s ~1.001) ~1.2-1.5 ms. `nosnd` (no setNeedsDisplay) costs as noset because nothing redraws: held frames differ from E by
  17-32 k px (blur) -> refuted.
- Start rows: E's max row is the pull transaction row (r0) or the next; r0 E - offK = +0.06 / -0.35 / +0.23 / +0.46 (n f L M).
- Fast p95: the frames above NT's p95 are the release's R2-R6 (E 5.4-6.0 vs NT 4.6-5.5 at the same index) and the pull's
  top P12-P18 (E 4.4-5.0 vs NT 4.1-4.9): E's excess there is the probes' main-thread render + the engine code.

## 3. Cut attempts
| cut | §5 | result |
|---|---|---|
| no setNeedsDisplay after the density write (`nosnd`) | in | refuted: no redraw (held frames blurred, 17-32 k px vs E) |
| boundary probe as the header slot's static background (`boundslot`) | in | no gain: pulled med 3.68/3.80/3.71 vs E 3.78/3.69/3.69 (n f M, 6 reps); async still off |
| no boundary probe (`nobound`, diagnostic) | out (delta) | no gain: 3.85/3.62/3.62 |
| inner probe above the stretch effect (`innerout`) | in | async still off (sample) |
| engine micro-cuts | in | not attempted: whole engine 0.18 ms/frame (Debug), below the batch noise (+-0.15) |
No cut inside §5 is in hand: the excess is the probes' main-thread render (structural to a UIKit probe in the animated header)
plus the redraw itself.

## 4. A9 (b') batches (17 reps, ABAB rotated, load < 30 at every run)
Only batches with 16 valid pairs count. B1-27pD (14:19, pre-final build) ended short on every speed: not counted.
**27.0 p D, batch B2 on 8dbc5a7 (17 valid pairs x4; NT r0 n f L M 2.97 / 3.61 / 3.90 / 3.71):**
| row | n | f | L | M |
|---|---|---|---|---|
| stL E vs offK (med; p95) | FAIL 9/17, 3.14 vs 3.08; 4.38 vs 4.16 | FAIL 8/17, 2.96 vs 3.02; 4.82 vs 4.35 | FAIL 9/17, 3.29 vs 3.06; 5.45 vs 4.92 | FAIL 12/17 p .072, 3.96 vs 3.40; 5.08 vs 4.94 |
| median E vs NT | PASS 3.79 vs 4.12 | PASS 3.69 vs 3.90 | PASS 3.83 vs 4.12 | FAIL 4.00 vs 3.86 |
| p95 E vs NT | PASS 5.42 vs 5.62 | FAIL 13/17 p .025, 5.87 vs 5.66 | PASS 5.30 vs 5.56 | FAIL 5.82 vs 5.62 |
| plain off vs NT stL p95 | FAIL 5.14 | FAIL 8.55 | pass | FAIL 5.10 |
offK vs NT passes every row. The fast-p95 frames: release R2-R6 and the pull's top P12-P18 (section 2).
**17.5 D, batch B1 on 8dbc5a7 (17 valid pairs x4; E vs NT n 16 (2 voids); NT r0 n f L M 7.77 / 8.15 / 7.73 / 7.50):**
| row | n | f | L | M |
|---|---|---|---|---|
| stL E vs offK (med; p95) | FAIL 11/17, 4.36 vs 4.39; 6.20 vs 5.12 | FAIL 12/17 p .072, 3.98 vs 3.53; 5.92 vs 7.30 | PASS 8/17, 4.40 vs 4.51; 5.91 vs 6.49 | FAIL 7/17, 4.73 vs 4.29; 5.88 vs 5.91 |
| median E vs NT | PASS 3.91 vs 4.22 | PASS 4.03 vs 4.18 | PASS 3.81 vs 4.30 | PASS 3.87 vs 4.36 |
| p95 E vs NT | PASS 5.33 vs 5.83 | PASS 8/17, 6.14 vs 6.16 | PASS 5.46 vs 5.72 | PASS 8/17, 6.01 vs 6.18 |
| stL E vs NT | PASS 4.45 vs 7.77 | PASS 3.98 vs 8.15 | PASS 4.40 vs 7.73 | PASS 4.73 vs 7.50 |
offK vs NT passes every row. E's r1 / r2 rows 1.7-1.95 / 3.2-3.4 vs offK 0.06-0.08 / 2.2-2.8 (the probes' main-thread render).
**Unmeasured** (never passing): second batches on every lane; 27.0 p R; 27.0 f D (B1-27fD never got the lock before the
timebox); 17.5 R; the appear increment (item 62, report only).

## 5. Regression rows (E = E5 tokens, 8dbc5a7)
27.0 p D: A1 12 sizes 0 px, checkers 0 off (fast 2, normal 2, normal P25 2); A2 0 px (after and rest, groups A-E);
A4 1/1/1 every scenario (off and C); A5 one look (B, C at 60/120); A6 0 px + checker 0 off; A7 0 off incl. canvastick
(rb frames 239, rb-off 0); A8 lookups 355/237/81, misses 0, refusals 0; steps 0 off, deferrals/fixes 0.
17.5 D (s6e-175): A1 12 sizes 0 px, checkers 0 off x6; A2 0 px after and rest A-E; A4 over 6 launches: C 1/1/1 in 5/6
(launch 3 pull-C 1/2/1), off 1/1/1 in 5/6 (launch 1 fast-off and rest-off 1/2/1): the same 17.5 first-seen rate as off;
A6 0 px x6 + checkers 0 off; A7 0 off incl. canvastick (rb frames 238, rb-off 0); A8 lookups 355/239/85, misses 0,
refusals 0; steps 0 off, deferrals/fixes 0/0.
**A5 17.5: OPEN defect.** Group C at a 60 pt hold, launch 4 of 4 drew the UILabel ("Aa 0123", x 12-88 pt, y 79-91 pt)
with a different anti-aliased edge (343 px, max 247; not blurred, not stepped: same ink, another raster). Re-run x2
alone: 8 more C launches + 4 K launches all equal launches 1-3 and K. So 1 / 12 C launches, 0 / 6 K (K = the same app
without the E4 tokens). cost4-E saw one look over 4 launches; d76-magnified §16 records the same kind of 17.5 launch-
dependent raster for Canvas / drawingGroup text (r3). Not attributed (no per-layer decision log in the shots): next, log the
visit's decision for the label's layer per launch (contentsScale written, isOneToOne, filter, tie bias) and find the flip.
Hosted full (unit lock, own derived data) on 8dbc5a7:
- 27.0: 932 tests / 90 suites, 25 issues (11 known). Red: hostedScrollTo (HT6, cost6-H's item), item 44, item 54,
  anAnimatedWidthChangeAtHalfCover (load-flaky), aStretchingHeaderFollowsRowChangesAcrossTheKink (item 65, listed there),
  aFollowingHeaderGrowsAndShrinksWithItsContent forced .internal (alone 4/4 pass: order-dependent, item 65 class).
- 17.5: 932 tests / 90 suites, 19 issues (8 known), load 84-109. Red: hostedScrollTo (HT6), item 44, item 54,
  aResizeOpenedDuringARowsAnimationKeepsItsCurve forcedFallback sameTurn 1 issue (item 53 hitch; alone 3/3 pass).

## 6. Rule-text deltas (listed, never adopted)
None needed by anything kept. Leads (not built): (a) an engine that runs on SwiftUI's asynchronous renderer (no probe in the
animated subtree during motion; layer writes and the redraw off the main thread) would remove the probes' +0.4-0.6 ms and
the redraw from the main thread, but contradicts §5.2 (probes present while magnified, main-thread UIKit) and needs a
thread-safety design; (b) dropping the boundary probe (a geometric refusal) measured no gain.

## 7. Real 15.0 / 16.0 (M1 lane)
Not measured here (no 15/16 runtime on macOS 27). The M1 lane must check on real 15.0 and 16.0, Debug and Release:
- whether SwiftUI's asynchronous renderer runs there at all (`sample` the app during a pull: a
  `com.apple.SwiftUI.AsyncRenderer` thread in offK?). If it does not, the probes' +0.4-0.6 ms is absent on 15/16 and the
  start row / fast p95 gaps there are the redraw alone;
- the start row (rows r-1..r2, stL) E vs offK and the fast p95 E vs NT (n f L M), two batches of 16 valid pairs;
- A1 (12 sizes 0 px, checkers 0 off), A4 1/1/1 over >= 6 launches, A5 one look over >= 12 launches (17.5's 1/12 raster),
  A7 incl. canvastick: a 15/16 look difference is a defect.

## 8. Outcome: partly
- Rebase done (8dbc5a7, §5.3 gate 0 hits); regression rows unchanged on 27.0 p D and 17.5 D except A5 17.5 (1 / 12
  launches, OPEN above); hosted full on the final tree: only known / listed reds (27.0, 17.5).
- Start row vs offK: FAIL on 27.0 p D x4 and 17.5 D n f M (L passes) in one batch each. Fast p95 vs NT: FAIL on 27.0 p D
  f and M, PASS on 17.5 D f and M (one batch). Not done.
- Cause (attributed): any UIViewRepresentable probe in the animated header turns SwiftUI's asynchronous renderer off for
  the pull (+0.4-0.6 ms/frame, +0.7-1.2 ms at r1-r2), plus the redraw (2.4-2.6 ms/frame). No cut inside §5 found; the
  lead (an engine that runs on the async renderer without in-subtree probes) needs a rule-text delta (section 6).
