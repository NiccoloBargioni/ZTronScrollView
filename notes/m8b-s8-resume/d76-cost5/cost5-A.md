# cost5-A: the appear frame, round 5

Base: HT5 = fa4278b + cost4-T.patch + D11 narrowed to isDragging (scratch c19ea29). Candidate: dc0e8fb =
HT5 + cost4-A cuts 1, 2, 4 + cut3 fixed (b24d059) + A2 (argv flags read once). E1 was tried and reverted.
Patch: `cost5-A.patch` (= `git diff c19ea29 dc0e8fb`: library, tests, AppearLab demo harness).
It applies cleanly on branch tip b1a4a13, after the HT5 delta (fa4278b..c19ea29). The only Sources commit since fa4278b is
5a10e38 (ContentShape / ContentTransform / HeaderFrameModifier / HeaderLift / ScrollStateTypes / ZTronScrollState).

## 1. cut3 fixed (b24d059)

Round 4's cut3 hung the refresh hooks on RefreshHostSlot. That view is only built when specs is non-empty, so a reach-only
container and a container that gains a refresher later lost the hooks.
- front() is now `ZStack { Color.clear.modifier(RefreshHooks(...)); RefreshHostSlot(...) }.allowsHitTesting(false)`.
  The leaf is always present.
- RefreshHooks runs the old actions:
  - onAppear: `pan.refresh = coordinator`, announce, `apply()`, `syncReach`;
  - onDisappear: `cancelAll`, `removeReachWatchers`;
  - one `onChangeCompat(of: RefreshHookValues)` that diffs the signature (then `apply`) and the reach (then `syncReach`).
- New hosted tests, `Tests/ZTronScrollViewTests/RefreshIndicatorTests.swift`:
  - `aReachOnlyContainerRunsTheRefreshHooks(path:)`;
  - `aContainerThatGainsARefresherLaterIsWiredToThePan(path:)`.
- RefreshIndicatorTests on 27.0, both paths: 29/29.
- Order probe on 27.0 p and 27.0 f: exact (`cost5-A-order-p27.txt`, `cost5-A-order-f27.txt`).
  - Appear: container, then refresh hooks.
  - Step 1: position, limits, sizing, anchor, each once.
  - Step 2: refresh signature, then reach.

## 2. A2: argv flags read once (Debug only)

`PanGestureMode.current` and `PinchGestureAdapter.dragFollow` bridged `ProcessInfo.arguments` on every adapter init. dragFollow
did it on every pan change event too. Both are now `static let`. They are DEBUG-only launch flags, so there is no behaviour
change.

## 3. Attribution (27.0 p Debug, lldb, main thread, cold window = first AppearKindView.body to the sheet's)

| counter | nat | zt | extra |
|---|---|---|---|
| AG attributes | 1665 | 2195 | +530 |
| conformance misses | 62 | 272 | +210 |
| generic value metadata | 559 | 1674 | +1115 |
| mangled-name lookups | 919 | 3796 | +2877 |

Where the extra mangled-name lookups come from: SwiftUICore +1359, libswiftCore +713, the ZTron image +876.

Generic value metadata, the zt-minus-nat delta by type:

| type | extra |
|---|---|
| ModifiedContent | +136 |
| _GraphValue | +128 |
| StaticBody + DynamicBody | +70 (35 body-bearing types) |
| conditional / view-list machinery (_ConditionalContent, ConditionalMetadata, UnwrapConditional, DynamicViewList x3) | ~+150 |
| Array | +55 |
| Optional | +33 |
| ViewModifier content / body accessors | +22 each |
| AnyView children | +19 |
| Environment | +15 |

All of this is first-use instantiation of SwiftUI's generic graph machinery, once per distinct type. The sheet window has
the same 5 misses as native.

Measured cost of a miss (MissBench, 27.0): about 11 us for an app-image conformance, 2 us for a SwiftUI one, 0.5 us for
metadata. The 270 misses are therefore only about 3 ms. The remaining ~30 ms is the per-type instantiation and the graph
build for about 35 extra body types and 136 modifier layers. Static count of the library's types: 32 View types, 50
ViewModifier types, 20 ObservableObject classes, 35 `if #available` sites.

Cuts that target the per-type work did not move the frame (27.0 p Debug, 6-7 reps, paired against zt):
- E1, erasing the untaken cold branches behind AnyView: misses -19, 63.8 vs 68.6 ms, not significant. Reverted.
- `-ZTWarm`, warming the body types on a background thread: 67.7 ms, not significant. Diag only, never folded.
- cut3 alone (n3 = cuts 1, 2, 4 without cut3 against the candidate): 71.0 vs 68.6 ms. No gain.

17.5 Debug, the same cold-window counts:

| build | attrs | misses | metadata | lookups |
|---|---|---|---|---|
| candidate zt | 2388 | 288 | 2026 | 2925 (+1480 on background threads) |
| HT5 zt | 2478 | 394 | 2299 | 3560 |
| nat | 1747 | 63 | 527 | 471 |

The cuts remove the same kind of work on 17.5 as on 27.0.

**Why 17.5 "did not move" in round 4.** Round 4 never measured 17.5; it was a hypothesis. This round, 17.5 Debug cold improved
from 53.5 to 36.9 ms against HT5 (2/8 above).

**What remains on 17.5 is the sheet.** The sheet max is zt 51 against nat 27 ms, but the sums over the window are close
(R 56.1 against 53.0, D 56.4 against 50.6). Native spreads the second appearance over two frames; ZTron commits it in one. So
the 17.5 sheet row is frame packing, not extra work.

## 4. Results

Appear frame in ms: max busy row in [mark - 20, mark + 500]. Paired by rep, one-sided 5 % sign test, pooled median and p95.

| lane | row | candidate / native | above | verdict | HT5 | candidate vs HT5 |
|---|---|---|---|---|---|---|
| 27.0 p D | cold zt | 66.3 / 31.1, p95 76 / 71 | 5/6 | FAIL (6 reps) | 84.3 | PASS 1/6 |
| 27.0 p D | sheet zt | 40.0 / 46.0, p95 59 / 55 | 2/6 | FAIL (p95) | 45.8 | - |
| 27.0 p D | cold zth | 68.6 / 32.2, p95 86 / 41 | 8/8 | FAIL | 74.8 | PASS 3/8 |
| 27.0 p D | sheet zth | 42.1 / 42.2, p95 105 / 62 | 4/8 | FAIL (p95) | 44.5 | - |
| 27.0 p R | cold zt | 53.2 / 31.5, p95 85 / 40 | 7/7 | FAIL | 64.3 | PASS 2/7 |
| 27.0 p R | sheet zt | 42.4 / 39.4, p95 78 / 50 | 6/7 | FAIL | 45.4 | - |
| 27.0 p R | cold zth | 70.9 / 30.0, p95 74 / 54 | 7/7 | FAIL | 77.8 | PASS 2/7 |
| 27.0 p R | sheet zth | 50.1 / 46.4, p95 58 / 55 | 5/8 | FAIL | 46.1 | - |
| 17.5 D | cold zt | 36.9 / 34.8, p95 78 / 45 | 7/8 | FAIL | 53.5 | PASS 2/8 |
| 17.5 D | sheet zt | 51.2 / 27.0 | 8/8 | FAIL | 50.5 | - |
| 17.5 D | cold zth | 57.1 / 39.0 | 7/8 | FAIL | 58.8 | PASS 3/8 |
| 17.5 D | sheet zth | 45.8 / 24.7 | 7/8 | FAIL | 37.4 | - |
| 17.5 R | cold zt | 48.4 / 32.6 | 8/8 | FAIL | 52.6 | FAIL (p95 59 / 55) |
| 17.5 R | sheet zt | 50.5 / 27.7 (sums 56.1 / 53.0) | 8/8 | FAIL | 49.7 | - |
| 17.5 R | cold zth | 56.0 / 37.3 | 8/8 | FAIL | 58.4 | PASS 1/8 |
| 17.5 R | sheet zth | 44.8 / 28.9 (sums 49.3 / 53.4) | 7/8 | FAIL | 40.1 | - |
| 27.0 f D / R | all | unmeasured (cost-lock and load starvation, then the timebox) | | | | |

Notes on the 27.0 p rows:
- On 27.0 p Debug, cut3's own gain is n3 71.0 against the candidate 68.6 (5/7 above): no gain.
- The 27.0 p rows are measured to 6-8 reps. ztH and zth collided on the case-insensitive filesystem, and the zth Debug row was
  re-run in its own batch.

## 5. Regression rows (candidate dc0e8fb)

**Hosted suites (the p and f paths run in one run, through the `path:` parameters):**
- 27.0 full (b24d059): 928 tests, 23 issues (11 known), at load 234-345.
- 27.0 header and refresh subset, re-run against HT5:
  - candidate: 98 tests, 9 issues (3 known);
  - HT5: 96 tests, 12 issues (3 known);
  - both fail aReset and aRuntimeOverflow, the known tip failures;
  - the remaining frame-count rows differ run to run on both builds (load-flaky).
- 17.5 full: 928 tests, 14 issues (8 known). Only aReset and aRuntimeOverflow fail.

**Other rows:**
- HeaderUITests on 17.5: 20/20. On 27.0: unmeasured.
- 0 px at rest, HT5 against the candidate, 13 screens: 13/13 on 27.0 p Debug and 13/13 on 17.5 Debug.
  - 17.5 seam-lab counters are equal.
  - On 27.0 header.builder was 2 against 3 in one launch. That count is startup-order dependent on both builds (round 4).
  - content.body = 1 on both.
- Order probe: exact on 27.0 p and 27.0 f.

## 6. Outcome: open

The cold gap is about 35 ms on 27.0 and 16-19 ms on 17.5. It is the first-use instantiation of SwiftUI's generic graph
machinery for the container's distinct types: about 35 extra body types, 136 modifier layers, about 30 conditionals. It is
not native work: native's machinery is prebuilt in the shared cache.

Closing it needs a restructuring that cuts the distinct types by roughly 3-4x. That is not a cut, and it was not attempted
inside the timebox. The 17.5 sheet row is frame packing: native splits its second appearance over two frames.
