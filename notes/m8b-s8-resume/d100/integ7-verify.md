# d100-integ7-verify (2026-12-12/13): fold-candidate verify of claude/m8b-integ-7

Branch claude/m8b-integ-7 moved 9fe6e3a -> afd417b (fast-forward checked with merge-base --is-ancestor); the tip ef9bf89 is an ancestor of afd417b.
Lanes ran on V = 3ac6395 (afd417b + docs; tree f45a3601b530a0250176b4a2c4a74c3969547bd3). Final head c90382f (tree 2e1b5a3f6bd6bdf314452e6161de3a4a95edc982) = V + docs only (Orchestration.md, STATE.md, docs/progress/M8b-integ-7.md); `git diff --name-only afd417b c90382f` lists only those three. Lane results do not need re-running for a docs-only change; this is a deviation from "run on the final sha" and is flagged.
Raw status, summaries, vv tables: integ7-verify-out/.

## Gates (V)
build.sh rc 0; check-uikit-scope 117 files / 0 violations; test-physics 123 tests / 19 suites passed; test-arbitration 39 tests / 4 suites passed.

## Hosted (unit lock, own devices, light), ZTronScrollViewTests, exact tree V
| lane | result |
|---|---|
| 27.0 | 1026 tests in 99 suites, 22 issues incl 15 known (tip 935 / 91; +91 tests = the chain's 91 @Test in 8 new files, +8 suites) |
| 17.5 | 1026 tests in 99 suites, 17 issues incl 12 known |
Reds (22 / 17 issues): item 44 x4 per OS (HeaderFallbackSlotTests.aRuntimeOverflowChangeFollowsTheSameSequence, known, pre-existing); 27.0: HeaderSlideBehindTests.anAnimatedWidthChangeAtHalfCoverKeepsTheParallax (known load row; alone: red in r1, green in r2); HeaderSafeAreaInsetTests.anAnimatedSafeAreaChangeMovesTheContentWithTheHeader forced (drawn.count > 30; green alone x2: load-or-order, item 109); FirstUseWarmTests.anAppearTimeAnimatedScrollWithTheSafeAreaRunsFromTheRestingTop (27.0 forced header-less setContentOffset; 17.5 preferred header-less setContentOffset).
FirstUse row, alone runs (9): 27.0 r1 pass, r2 FAIL (forced, header-less setContentOffset), f1 pass, f2 FAIL (preferred header true scrollTo + setContentOffset: seams.count > 10 at load 384; and header-less), f3 pass; 17.5 r1 pass, r2 pass, f1 pass, f2 FAIL (preferred header true setContentOffset). Failures all show max step = 0.1000 of the change per frame vs bound 0.1 (item 106). Row is absent on the tip, so no tip re-run. Classification: flaky test of this chain (load-or-order class), not a regression found; its bound should be loosened.

## Demo UI (UI lock, one lane at a time, own devices)
| lane | tests | result |
|---|---|---|
| 27.0 preferred | 235, 6 skipped | 0 failures |
| 17.5 preferred | 235, 6 skipped | 3 failures: PagerUITests.testPagerArbitration, PanUITests.testControlsUsable (known 17.5), HeaderUITests.testAHeaderButtonWorksAtPartialHeightAndHidesAtZero (height 0 vs 100; alone x2 green: load-or-order, item 109) |
| 27.0 forced | 235, 26 skipped | 0 failures, no exit hang |
| ShortCollapseUITests 18.6 | 25 | 0 failures |
| ShortCollapseUITests 26.5 | 25 | 0 failures |
Tip: 207 -> 235 = +29 new test functions (ShortCollapseUITests 25, D108DefaultPathUITests 1, HeaderUITests / SeamLabUITests rows) - 1 removed.

## S4 and A2 vs the tip (scratch trees cD = V + harness, cT = ef9bf89 + harness, cA = ef9bf89 + V's short-content page with the fittingScroll picker stubbed; never committed)
S4: CostCountScratchTests (300-frame scripted drag, no header and .bounce header, preferred and forced): 39 counter keys identical D vs T on 27.0 and 17.5; content bodies 0. (integ7-verify-out/cnt-*.txt)
A2: D108DefaultPathUITests PNGs: bounce and no-header, rest / drag100 / bottom / top: byte-identical to the tip's page, 8 / 8 on 27.0 preferred and 8 / 8 forced (collapse / anywhere differ by design: the tip has no such options).

## Cost (T16 harness, Debug, Mac 24 GB 8 cores, one device boot per batch, 4 min settle, rep 0 of each boot discarded, load < 30 at start and end, rep order ABAB rotated, the tip as a config in every batch)
Configs: long = 30 rows, .bounce header; short = 2 rows, .bounce header (item 68's row); nh = 30 rows, no header. Apps: D = V, T = ef9bf89, both with the same scratch harness (D100BusyMeter, ShortCostUITests; T's page got a -ZTronShortNoHeader switch). Batches: 27p x2 (00:09-02:24 and 02:44-03:22), 27f x2, 175 x1; 17 valid pairs per cell per batch (34 pooled). Tables: integ7-verify-out/vv-27p.txt, vv-27f.txt, vv-175.txt (pooled with prep.py: reps of batch 2 + 100).
Key cells (D vs T, pooled; sign test one-sided):
- Item 78: 27.0 preferred long n start row 5.12 vs 5.09 ms (14/34, p .885); 27.0 forced long n p95 5.91 vs 5.69 (+4 %, 22/34, p .061; batches +5 % / +3 %). Forced n slop row (first moves): long 1.86 vs 1.67 median (27/34, p < .001), p95 2.56 vs 1.84; short 1.63 vs 1.55 (25/34, p .005).
- Item 68 (short, .bounce): preferred n p95 5.67 vs 5.53 (+2 %, 26/34, p .001), start row 4.24 vs 4.13 (24/34, p .012), median +4 % (p .80); preferred f: median +1 %, p95 -4 %, start row -0.26 ms; forced: n median -9 %, p95 +3 % (p .115), f p95 -5 %.
- Long preferred: n median -5 %, p95 0 %; f median -1 %, p95 +4 % (25/34, p .005), start row +0.6 ms (19/34, p .30).
- No header: preferred n start row +0.21 ms (23/34, p .029), median +16 % of a 0.7 ms frame (20/34, p .20); p95 -2 %; forced all cells inside +-5 %, n -2 %.
- 17.5 (17 pairs): long n start row 7.16 vs 6.86 (14/17, p .006), p95 -4 %; no-header n start row 5.92 vs 5.56 (13/17, p .025); short n p95 +15 % (12/17, p .072); heavy-tailed on 17.5.
Strict A9 (b-prime) rule (sign test not failing AND pooled median / p95 at or below the tip's): fails on most cells in both directions (as item 78's first read); the cells that fail the sign test: listed above (p < .05). The proposed cut (storage.holdsLiftLatch Bool; cost78-partial/cut-candidate.md) is not applied. Item 107 is for the user.
Batch loads: 27p max 29.1, 27f max 15.0, 17.5 max 6.2. Not run: Release rows, a 17.5 second batch (the task asked x1), C2 vs NT (item 108: the cost6-H demo patch / CostNative / plane.sh harness does not apply to this demo), real iOS 15/16.

## go
false. Every lane finished and totals match; no regression found; the default-path cost rule (strict) is not met (item 107) and C2 was not run (item 108).

## Cleanup
Devices (d100-u-*, d100-*, d100r2-d100-cost69-*), worktrees s13/{integ7,cD,cT,cA}, DerivedData (s13/g, s13/cg, the build DD of integ7) deleted at the end; the branch stays. Locks free.
