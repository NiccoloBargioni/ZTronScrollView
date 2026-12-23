# Item 108: the D100 fold candidate's frame cost against native (C2 / A9 (b'), the native-comparison kit; run 2026-12-23: FAIL)

Status 2026-12-22: the kit is built (`scripts/cost/run.sh -N`, this branch); the run against native is NOT done (it needs an idle
Mac, 1-min load below 30, about 3 hours for two batches on each of the three lanes). The user's ruling (2026-12-13): run it as a
reproducible kit like item 107's; a failure does not block by itself, it is documented (cells, method, what was not run, candidate
causes) and reopened when a more capable model is available.

## 1. What is compared

- **D** = this branch's demo (`claude/d100-item106`, library tree = the D100 chain's, afd417b's Sources plus nothing), the
  short-content page (`-ZTronScreen shortContent`): a `ZTronScrollView` under a `.fixed(min: 64, max: 240)` scaling header with
  `fittingScroll: .bounce`, `fittingContent: .headerFollows`, `pull: .preserve`, the `.system` refresher, `defaultScrollAnchor(.center)`,
  30 rows (`long`), 2 rows (`short`), and the same page without a header (`nh`, `-ZTronShortNoHeader 1`: the no-header default path).
  The chrome (buttons, counters, readout) sits above the scroller and does not change while a drag runs; `-ZTronCostNoProbe 1` drops
  the header's per-frame test reader.
- **NT** = the same app's native page, `-ZTronShortHost nativeScroll` (T16 baseline b, `ShortNativeScrollScreen`): a SwiftUI
  `ScrollView` with a 240 pt gradient header view above the same `HeaderRow`s (50 pt), bordered and padded like the ZTron scroller,
  no chrome; with `-ZTronShortNoHeader 1` the header view is dropped (`harness/D.patch`, scratch only).
- The same drags on both: a press of 0.05 s at (0.5, 0.85) of `short.scroller`, 310 pt up at 300 pt/s (`n`, 1.03 s) or 1000 pt/s
  (`f`, 0.31 s), held 0.3 s, lifted (SpringBoard coordinates, no query into the app around the drag).
- Lanes: 27.0 preferred (`27p`), 27.0 forced = the iOS 15-16 path (`27f`), 17.5 (`175`).

Known differences that are part of what is measured, not noise: the ZTron page's chrome makes its viewport about 250 pt shorter
than the native page's (fewer rows visible; the view tree is the same 30 rows); the refresher and the centre anchor exist only on
the ZTron side; the forced lane runs the ZTron page on the iOS 15-16 path while the native page is SwiftUI's own on 27.0.

## 2. Method (the item 107 kit, `scripts/cost/README.md`)

`D100BusyMeter` (main-thread busy per display frame, run-loop observers closed by a display link, touches stamped by a swizzled
`sendEvent`), windows pull = [slop, slop + D + 20 ms] and release = [up, up + D + 20 ms], rows `med` / `p95` over the window
frames, `stL` = the last row within 20 ms before the slop plus the 3 after it (max busy), `slop` = the first row after the first
move of 10 pt. One device boot per batch, rep 0 discarded, configs and speeds rotated ABAB / BAAB, void rules (load >= 30 at
start or end, no markers, meter lead, host stall), pairs by (batch, rep), one-sided 5 % sign test, pooled medians.

Pass (the user's rule, 2026-11-07, and A9 (b'), 16.11 (3)): the ZTron page's total per-frame cost is at or below native's: for each
lane, config and speed, `med`, `p95` and `stL` of D against NT, where a cell passes when the sign test does not fail (p >= .05) and the
pooled median (p95) is at or below NT's; the start row is decided on two independent batches of 16 valid pairs and passes only when
both pass. +20 % above native is unacceptable whatever the test says.

## 3. The command

    scripts/cost/run.sh -N -l 27p:2,27f:2,175:2 -c long,short,nh

Two batches per lane (the A9 (b') rule for the start row), 18 reps per batch (17 pairs per cell and batch, 34 pooled), long + short +
no-header, both speeds. Wall clock: one build (1-20 min), then about 30 min per batch with the 4 min settle, so about 3 h in all;
the machine must be idle (the gate waits for a 1-min load below 30 and voids a drag at 30 or more). Shorter checks:
`-l 27p -c long` (one batch, the long row only, about 35 min) or `-r 2 --settle 20` (the pipeline only, one pair per cell).

## 4. How to read the result

`out/table-<lane>.txt` per lane: `D-long vs NT-long n: <pairs> ... med <D> vs <NT> k/n p=... | p95 ... | stL ... | slop ...`. Item 108
is answered per lane: the rows at or below native pass; a row above native is the finding, with its size (the pooled medians) and
its p. About 72 cells are tested (3 lanes x 3 configs x 2 speeds x 4 rows): at p < .05 about 4 would fail by chance, so a single cell
is not a finding; a row above native in both batches, or across lanes, is.

## 5. Results

Note, 2026-12-23: `COST-native-parity.md` re-reads these runs by phase of the drag. Its §2.4 corrects four readings below: the
"about 2x" medians pool drag frames with idle frames, the 27.0 spike is on the native page too, the header does add cost (up
to 0.7 ms per frame), and the six passing cells compare a native fling with a ZTron rest. The tables and the verdict (FAIL)
stand.

Run on 2026-12-22 23:02 to 2026-12-23 04:55 (this Mac: macOS 27.0, Xcode 27.0, 24 GB), D = 567876c on `claude/d100-item106` (the library
tree = the D100 chain's), `scripts/cost/run.sh -N -l 27p:2,27f:2,175:2 -c long,short,nh` (18 reps per batch, settle 240 s). Tables:
`scripts/cost/reference/nt-27p.txt`, `nt-27f.txt`, `nt-175.txt`; every kept run: `reference/nt-runs.tsv.gz`; the lanes' progress and status
lines: `reference/nt-run-2026-12-23.log`.

**Verdict: FAIL on every lane.** 66 of the 72 cells fail (p = 0.000, 30-34 of 34 pairs on 27p and 175, 16-17 of 17 on 27f); the six passing
cells are the medians of the fast drag for `long` and `nh` on each lane (p >= .061), and their p95 and start rows fail. The user's +20 % line is
passed by a wide margin everywhere. Pooled medians, ms of main-thread busy per frame, D vs NT (`n` = 300 pt/s, `f` = 1000 pt/s; `drops` =
window frames with an interval over 25 ms, summed over the cell's D runs vs its NT runs, both speeds):

| lane (pairs per cell) | cfg | med n | med f | p95 n | p95 f | start row (med) n / f | drops D vs NT |
|---|---|---|---|---|---|---|---|
| 27p (33-34, two batches) | long | 0.99 vs 0.51 (+96 %) | 1.10 vs 1.21 (-9 %, pass) | 4.63 vs 2.77 (+67 %) | 4.25 vs 2.60 (+63 %) | 4.22 vs 1.31 / 4.28 vs 1.34 | 84 vs 0 |
| | short | 2.24 vs 1.05 (+114 %) | 2.11 vs 1.12 (+87 %) | 4.59 vs 2.43 (+89 %) | 4.31 vs 2.26 (+90 %) | 3.66 vs 1.25 / 3.90 vs 1.13 | 83 vs 1 |
| | nh | 0.97 vs 0.53 (+84 %) | 0.86 vs 1.28 (-33 %, pass) | 4.17 vs 2.68 (+55 %) | 3.92 vs 2.61 (+50 %) | 3.59 vs 1.27 / 3.72 vs 1.27 | 90 vs 0 |
| 27f (16-17, one batch) | long | 1.06 vs 0.41 (+156 %) | 0.93 vs 1.37 (-32 %, pass) | 5.04 vs 3.13 (+61 %) | 5.44 vs 2.83 (+92 %) | 3.63 vs 1.03 / 6.70 vs 1.17 | 38 vs 0 |
| | short | 2.47 vs 1.07 (+130 %) | 2.21 vs 1.25 (+77 %) | 4.91 vs 2.83 (+73 %) | 5.31 vs 2.52 (+110 %) | 3.06 vs 1.00 / 5.99 vs 1.03 | 42 vs 0 |
| | nh | 0.91 vs 0.45 (+100 %) | 0.97 vs 1.38 (-29 %, pass) | 4.42 vs 3.29 (+34 %) | 4.92 vs 3.17 (+55 %) | 3.52 vs 1.06 / 6.52 vs 1.08 | 47 vs 0 |
| 175 (34, two batches) | long | 0.69 vs 0.13 (+427 %) | 0.86 vs 1.19 (-27 %, pass) | 6.45 vs 2.73 (+137 %) | 5.54 vs 2.52 (+120 %) | 4.47 vs 0.98 / 4.38 vs 0.96 | 13 vs 0 |
| | short | 3.13 vs 0.88 (+257 %) | 2.66 vs 0.83 (+221 %) | 6.07 vs 2.25 (+170 %) | 5.89 vs 2.21 (+166 %) | 2.67 vs 0.95 / 2.65 vs 0.88 | 11 vs 0 |
| | nh | 0.64 vs 0.15 (+335 %) | 0.61 vs 1.15 (-47 %, pass) | 6.02 vs 2.56 (+135 %) | 5.70 vs 2.54 (+124 %) | 3.70 vs 0.99 / 3.73 vs 0.98 | 7 vs 0 |

What the tables say (facts of this run, no diagnosis):

1. The same picture on the three lanes (the iOS 15-16 path included) and with or without the header: at the median of a normal drag the
   ZTron page keeps the main thread busy about twice as long per frame as native (0.6-1.1 ms vs 0.1-0.5), 1.3-2.7 times as long at the
   95th percentile (3.9-6.5 ms vs 2.2-3.3), and 3-6 times as long in the start row, the frames around the first move (2.7-6.7 ms vs
   0.9-1.3).
2. The fast drag's median passes for `long` and `nh` only because native's median rises at that speed (1.2-1.4 ms: more rows scroll in
   per frame and the lazy stack realizes them) while the ZTron page's does not move (0.6-1.1 ms at both speeds). The ZTron cost is a
   per-frame cost of the drag path itself, not row work.
3. `short` (2 rows: the content is shorter than the viewport, so the whole drag is the rubber band, on the ZTron side the D100 bounce
   path) is the dearest ZTron cell at both speeds, 2.1-3.1 ms at the median against native's band at 0.8-1.25 ms; the band costs the
   ZTron page 2-3 times its in-range frame, native about 2 times its own.
4. Dropped frames: on 27.0 the ZTron page drops 1.1-1.5 window frames per drag, native none (1 in 816 runs); on 17.5 0.1-0.25 vs none.
5. `nh` equals `long` on the ZTron side on every lane, so the scaling header is not the cause. The known differences of section 1 (the
   chrome, static during the drag; the shorter viewport, in the ZTron page's favour; the refresher and the centre anchor, ZTron only)
   are not ruled out as contributors by this run.

Candidate causes, all untested here: the per-frame main-thread work of the drag path (the touch observer and engagement, the state
writes per event and the SwiftUI graph updates they cause, the geometry and header preferences, the refresher's pull observer and the
centre anchor); the D100 bounce / fitting path at the band (`short`); the first frames' work at the start row (3-6 times native on every
lane). `D100BusyMeter` runs on both sides and is not a candidate. Item 107 (`COST-item107.md`: D against the tip under the same kit) and
this result are one diagnosis: item 108 shows the gap is against native and present without the header, so it is the library's standing
per-frame cost on this page, not something the D100 chain added.

What was not run: the first 27f batch was lost to the host (other sessions' work pushed the 1-min load to 379-756 at 01:35-01:57; the gate
waited its 300 s maximum on three tries of the first run, then the runner could not terminate the app and xcodebuild exited 65 after
1056 s with 3 runs). 27f therefore rests on one batch of 17 pairs per cell, so the start row's two-batch rule is not met there in form;
every 27f cell fails at 16-17 of 17 and matches the two-batch lanes, so the verdict does not depend on it. A second 27f batch
(`scripts/cost/run.sh -N -l 27f -c long,short,nh`, about 50 min) completes the form. The first 27p batch ran while XCUITest logged 17
"Critical process xctest crashed" events from processes outside the kit and retried 9 drags; its kept runs all saw a load below 30
(maxload 28.7-29.4 in the table). Accessibility state as the app read it: 27.0 lanes start=3 end=70, 17.5 start=47 end=47, the same on
both sides of each lane. Lane wall clocks: 27p1 92 min (load 40-90 at the lock), 27p2 51, 27f2 79 (load 76 at the lock), 175 twice 30.

Status: item 108 is answered (FAIL) and reopened as a diagnosis item per the user's ruling of 2026-12-13 (a failure is documented and
reopened later, with a more capable model); it does not block the fold by itself.
