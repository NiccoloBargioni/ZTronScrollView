# Item 108: the D100 fold candidate's frame cost against native (C2 / A9 (b'), the native-comparison kit)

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

Not run yet (2026-12-22). When run, this section records: the date, the Mac and Xcode, the commit of D, every lane's table (copied to
`scripts/cost/reference/nt-<lane>.txt` with `runs.tsv` appended to `reference/`), the cells above native, and for a failure the
candidate causes and what was not run.
