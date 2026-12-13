# Item 107: the default-path cost residual of the D100 fold candidate (documented, diagnosis deferred)

Status: OPEN, documented. The diagnosis is deferred to a later session with a more capable model (user ruling, 2026-12-13): nothing
is diagnosed, bisected, profiled or changed here. This document says what the residual is, how it was measured, what was ruled out,
what was not tested, and gives a kit (`scripts/cost/`) that reproduces it with one command.

## 1. What the residual is

D = `claude/m8b-integ-7` (c573c1b; library, tests and demo tree equal afd417b's = 59fe225's library). T = the tip
`claude/cool-stonebraker-0015c9` (ef9bf89). D adds the D100 chain (fittingScroll, seams, seams2, first-use, rest-expanded,
resize83, expanded94, cost69/78) on top of T. On the default path (no `fittingScroll` option used) D costs slightly more per frame
at the start of a drag than T. Debug builds, one private simulator per batch, the same drags on both apps.

Measured by the T16 A/B harness (section 3), one-sided sign test over D/T pairs (k = pairs in which D > T), 34 pooled pairs on
27.0 (two batches of 17), 17 on 17.5 (one batch). "slop" = the frame of the first touch move of 10 pt or more; "start row" (stL)
= the last frame before it plus the three after it (max busy); n = 300 pt/s drag, f = 1000 pt/s. Times are main-thread busy ms.

| cell | D vs T | k/n | p |
|---|---|---|---|
| 27.0 forced (`-ZTronForceAllFallbacks`, the iOS 15-16 path), long (30 rows, `.bounce` header), n, slop row | median 1.86 vs 1.67 ms (p95 2.56 vs 1.84) | 27/34 | < .001 (strongest) |
| 27.0 forced, short (2 rows, `.bounce`), n, slop row | 1.63 vs 1.55 (p95 2.47 vs 1.64) | 25/34 | .005 |
| 27.0 preferred, short, n, p95 | 5.67 vs 5.53 (+2 %) | 26/34 | .001 |
| 27.0 preferred, short, n, start row | 4.24 vs 4.13 | 24/34 | .012 |
| 27.0 preferred, long, f, p95 | 5.47 vs 5.27 (+4 %) | 25/34 | .005 |
| 27.0 preferred, no header, n, start row | +0.21 ms | 23/34 | .029 |
| 17.5 (preferred path), long, n, start row | 7.16 vs 6.86 | 14/17 | .006 |
| 17.5, no header, n, median | 1.01 vs 0.74 ms (+36 %) | | .025 |
| 17.5, no header, n, start row | 5.92 vs 5.56 | 13/17 | .025 |
| 17.5, long, f, median | 0.92 vs 0.69 ms (+34 %) | | .025 |

Not significant (kept for balance): 27.0 preferred long n start row 5.12 vs 5.09 (14/34, p .885); forced long n p95 5.91 vs 5.69 ms
(+4 %, 22/34, p .061); most medians over all frames are equal within +-5 % on 27.0 (the single +16 % cell is the no-header n median
of a 0.7 ms frame). The tables are `scripts/cost/reference/vv-27p.txt`, `vv-27f.txt`, `vv-175.txt`.

Significant the other way (D cheaper than T: one-sided p for D > T at .95 or above): 27.0 forced no-header f median 1.14 vs 1.31 ms
(-13 %, D > T in only 4/34); forced short f median 1.87 vs 1.92 (10/34); forced no-header n median 1.07 vs 1.13 (12/34); 27.0
preferred short f start row 4.01 vs 4.27 (11/34) and p95 5.32 vs 5.54 (12/34). The proof run of section 7 has one such cell (forced
no-header f median 1.01 vs 1.05, 12/34).

Reading: most of the D > T cells sit at the first frames of a drag (slop row and start row, n). They occur on both paths and on both
OSes, with and without a header, but not in every lane (27.0 preferred long n: start and slop rows 14/34 each, p .885), and some
cells go significantly the other way (above). The size is 0.1 to 0.4 ms of a 16.7 ms frame in Debug. The strict A9 (b-prime) rule (sign test not failing and the
pooled median or p95 at or below T's) fails on most cells, in both directions, as item 78's first read did. About 100 cells are
tested per run: at p < .05 about five would be chance, at p < .01 about one, so a single cell proves nothing; the evidence is that
the same rows (slop, start row, at n) repeat in the same direction across several lanes. That is why the kit's proof is the forced long n
slop row (the strongest cell) in a fresh run, not the whole table.

## 2. How it was measured

A9 (b-prime) and the cost-round method of section 18.7 of the D76 doc (read-only; sections 5 and 7 are not touched here):

- Two demo apps on one device: D and T, each re-bundle-id'd (`dev.ztron.cost.D` / `.T`) and ad-hoc codesigned, both carrying the same
  scratch harness; T's page also gets D's `-ZTronShortNoHeader` switch (a reconstruction of D's `e714233` edit; the verify's own T edit
  was not saved).
- The tip is a config in every batch (D-long, T-long, D-short, T-short, D-nh, T-nh), so a pair is D and T in the same boot, minutes apart.
  Per rep the speeds and the configs rotate; odd reps forward, even reps reversed (the order within a pair alternates).
- One device boot per batch (iPhone-18-Pro on iOS 27.0, iPhone-15-Pro on iOS 17.5), light appearance, accessibility off, settle
  of 4 minutes after the install, rep 0 of each boot discarded (the warm-up), so rep 1 starts at least 5 minutes after the boot.
- A UI test (`ShortCostUITests/testCost`) launches the app per run, waits 2 s, and drags in SpringBoard's coordinate space (no query
  into the app around the drag): a 0.05 s press at 85 % of the scroller's height, 310 pt up at 300 or 1000 pt/s, 0.3 s hold, lift.
- A scratch meter in the app (`D100BusyMeter`: run-loop observers from after-waiting to before-waiting, closed by a CADisplayLink; a
  swizzled `sendEvent` stamps down / slop / up) records the main-thread busy time per display frame; the log is read back from the app's
  `tmp/busy.log`. `HeaderProbe` (a per-frame test reader) is dropped (`-ZTronCostNoProbe 1`).
- Windows: pull = [slop, slop + D + 20 ms], release = [up, up + D + 20 ms] (D = 1 s at n, 0.3 s at f). Void: 1-min load >= 30 at the
  start or end of a drag (the test retakes up to 3 times), no markers, meter lead < 0.3 s, no row within 0.1 s of the slop, a host stall.
  Load must be below 30 at a batch's start and end.
- Statistics (`analyze.py`): per cell the one-sided sign test over the (batch, rep) pairs; the pooled median / p95 over every window
  frame; the strict rule above. Batches are pooled (rep numbers +100 per batch). 17 valid pairs per cell and batch: two batches on 27.0
  (34), one on 17.5 (17).

## 3. What was excluded, and how

- Render and S4 counters: 39 keys identical D vs T on 27.0 and 17.5, no header and `.bounce` header, preferred and forced (content
  bodies 0): `CostCountScratchTests` (`scripts/cost/harness/instruments/`).
- Thread CPU of `track()` (the state-side per-frame work): D vs T differ by 0-3 us over 6 interleaved rounds (`CostCpuScratchTests`).
  An earlier read of +24 to 39 us/frame did not hold up. The candidate cut from d100-cost78 (`storage.holdsLiftLatch` Bool instead of
  `beginIntervention`'s snapshot copy) is unsupported and was not applied.
- The no-header config shows it too (27.0 preferred n start row, 17.5 n median and start row): the residual is default-path work
  outside the header code.
- Pixels: A2 PNGs (bounce and no header; rest, drag100, bottom, top) byte-identical to the tip's page, 8/8 preferred and 8/8 forced.
- The cause is unattributed.

## 4. Not run

27.0 Release builds; a second 17.5 batch (the verify ran one); C2 against native (item 108: the cost-round harness does not apply to
this demo); real iOS 15/16 (the forced path on 27.0 stands in for it); any profiler (Time Profiler / xctrace) and any bisect.

## 5. Candidate causes (named by the tracks' notes; all untested)

- seams2's `CompletionObserver` on every OS (it carried the transaction hook only on 17+ with completions before) in
  `Render/ContentTransform.swift`.
- Item 84's `awaitsFirstSample` / `drawnTargetOffset` reads (`TransformHost`, `HeaderFrameModifier`, `HeaderBackdropTail`, `HeaderLift`).
- Item 85's `ambientToken` / `contentTransactionSeen` in `ZTronScrollState`.
- (`holdsLiftLatch`: unsupported, see section 3.)

None of these was tested. The instrument for each is the forced long n slop row of the kit. A bisect is `git log ef9bf89..afd417b -- Sources`.

## 6. The kit

`scripts/cost/` (README.md there has every option):

    scripts/cost/run.sh -D c573c1b -l 27f:2 -c long,nh      # the strongest cell: 27.0 forced, long + no-header, 2 batches (34 pairs)
    scripts/cost/run.sh -D c573c1b -l 27f:2,175:1 -c long,nh # the proof run of section 7 (adds one 17.5 batch, 17 pairs)

Requirements: a Mac with the iOS 27.0 (and for `175`, iOS 17.5) simulator runtimes, Xcode, 8 GB free, an idle machine (nothing else
may load it; the 1-min load must stay below 30). Wall clock: about 11 s per drag, about 30 min per batch of 18 reps with long + nh (settle time included). What to expect: the verify's tables (`reference/vv-*.txt`) show the forced long n slop row at D > T, 27/34, p < .001; the proof run
of section 7 (same Mac model, same method, fresh batches) did NOT reproduce it (17/33, p .50), so a run today may land anywhere between
the two; about 5 of 100 cells are below p .05 by chance. A different Mac changes the absolute times (compare D with T only inside one
run) and may move the size of the effect.

How to read the proof: if the forced long n slop row is D > T with p < .05 in the pooled forced lane, the residual reproduces; if not,
it did not reproduce in that run (chance, load, a smaller effect: undecided) and the table says by how much. Do not retake batches to chase a result.

### Bisecting with it

`-D <sha>` takes any commit whose demo the harness patch applies to (the page needs `ShortContentScreen.swift` with
`HeaderProbe(header: header)`, `-ZTronShortNoHeader` and the `-ZTronShortScroll` / `-ZTronShortFitting` / `-ZTronShortRows` launch
arguments, and `DemoApp.init`). Run the strongest cell per candidate (`-l 27f:2 -c long`, about 40 minutes) and read the `D-long vs
T-long n` slop row against T in the same batch. The commits of `git log ef9bf89..afd417b -- Sources` where the demo does not yet
have the page's options need a refreshed `harness/D.patch` (README, "Refreshing the harness").

## 7. Reproduced on

Run 2026-12-13 12:59 to 14:29 (after the smoke run, 12:48-12:59), Apple M3 Mac, 8 cores, 24 GB, macOS 27.0, Xcode 27.0 (27A266a), simulators iOS 27.0
(24A434, iPhone-18-Pro) and iOS 17.5 (21F79, iPhone-15-Pro), Debug. Command: `scripts/cost/run.sh -D c573c1b -l 27f:2,175:1 -c long,nh`
(T = ef9bf89, 18 reps per batch, rep 0 discarded, 4 min settle; the kit as committed at 5e00ab9; no script changed after the smoke run). Batches: 27f1 13:00-13:30 (144 runs), 27f2 13:31-14:03 (147: 3 retakes), 175 14:04-14:29 (144). Batch start / end loads 2-15, no
batch voided, no retake of a batch. Tables: `scripts/cost/reference/proof-2026-12-13-27f.txt`, `proof-2026-12-13-175.txt` (per-run values
in `runs.tsv.gz`, lanes `proof-2026-12-13-*`).

**The forced long n slop row did not reproduce.** Pooled 27.0 forced (33 valid pairs; three cells each lost one pair, voided at load 32-34: long n, nh n, long f): D-long vs T-long n
slop row median 1.75 vs 1.77 ms, D > T in 17/33, p .50 (the verify: 1.86 vs 1.67, 27/34, p < .001). p95 2.14 vs 2.25.

Other cells of this run (D vs T, k/n D > T, one-sided p):

| lane | cell | D vs T | k/n | p |
|---|---|---|---|---|
| 27.0 forced | long n p95 | 5.27 vs 5.00 (+5 %) | 22/33 | .040 |
| 27.0 forced | long n start row | median 4.14 vs 4.06 | 20/33 | .148 |
| 27.0 forced | long n median | 0.95 vs 0.78 (+22 %) | 17/33 | .500 |
| 27.0 forced | nh n p95 / start row / slop | 4.00 vs 3.95 / 4.05 vs 4.14 / 1.55 vs 1.53 | 18/33, 16/33, 17/33 | .36, .64, .50 |
| 27.0 forced | long f p95 / slop | 5.36 vs 5.26 / 2.08 vs 1.93 | 13/33, 19/33 | .92, .24 |
| 27.0 forced | nh f p95 / start row | 5.05 vs 4.79 (+5 %) / 6.71 vs 6.27 | 22/34, 20/34 | .061, .196 |
| 17.5 | nh n start row (= slop row) | 5.24 vs 5.17 (p95 6.07 vs 5.67) | 13/17 | .025 |
| 17.5 | nh n p95 | 5.96 vs 5.43 (+10 %) | 11/17 | .166 |
| 17.5 | nh n median | 0.81 vs 0.85 (-5 %) | 8/17 | .685 |
| 17.5 | long n start row | 6.11 vs 6.07 | 9/17 | .500 |
| 17.5 | long f median | 0.65 vs 0.73 (-11 %) | 9/17 | .500 |
| 17.5 | nh f start row | 4.45 vs 4.35 | 12/17 | .072 |

Reading, plainly: of the verify's strongest cells, the forced long n slop row (27/34, p < .001) did not come back; the 17.5 no-header n start
row did (13/17, p .025 both times, +0.07 ms here against +0.36 ms there); the forced long n p95 is again D > T by 4-5 % (22/33, p .040; the
verify 22/34, p .061); the 17.5 medians (+34 %, +36 % in the verify) did not come back (-11 %, -5 %). Three of the 32 cells here are below
p .05 in the direction D > T (long n p95 on forced; nh n start and slop rows on 17.5, which are the same frames there): two independent hits,
about what chance gives for 32 cells (1.6 expected). So this run
neither confirms nor refutes the residual: the residual, if real, is smaller than the verify's cells suggested, and the verify's strongest
cell was probably partly chance (the strict pooled-median rule was not met in the verify either). Loads: the host load during drags reached 27-28
here (the verify's forced lane stayed below 15), below the 30 void line but higher; this may add noise to the forced cells.
Not retaken (no batch was voided). The kit's reproduction criterion (forced long n slop row D > T with p < .05) is therefore NOT met. A later
diagnosis should treat the D > T sign at the first frames as unproven at the 0.1-0.4 ms level, and start with a larger sample (for example `-l 27f:4 -c long`,
68 pairs) before attributing anything.
