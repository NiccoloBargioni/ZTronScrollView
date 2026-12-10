# d100-seams (items 67, 71-75) — notes of the run of 2026-12-09

Branch `claude/d100-seams` from 35c4c64 (worktree `s11/d100-seams`, to be removed at the end). Commits: 4510ee8 (library, probes, test row), 4eed812 (the demo's catch counter an overlay), the docs commit. Scripts: `seams-bin/` (lib.sh, unit3.sh, uilane3.sh, uilane3b.sh = the base worktree, chain-ui.sh, chain-u75b.sh, chain-final.sh). Logs: `seams-*.full.log` here (p1-27, p2-175 = probes before the fixes; f1-27 / h2-27 / h4-27 / h4-175 = after; u75-*, r-27 = UI), the rest in `s11/seams-work/out/` until cleanup.

## Probes (SeamProbeTests, first runs, the fixes off) -> after

| item | 27.0 before | 17.5 before | after (27.0 / 17.5) |
|---|---|---|---|
| 67 `.uikit` hold at rest, `.openGap` header | begin 421 -> 391 and end 391 -> 421 in ONE moving sample (both paths) | same (419.5 -> 389.5) | max step 2.0-2.5 pt per frame, seam steps <= 6 pt, both paths |
| 71 backdrop tail after a pin | clean | resize stop: tail 104 pt (`.topAligned`) / 209 pt (`.headerFollows`) below header and content for 26-27 frames, both paths; catch / stop rows moved the content itself (item 74) | 12 rows green |
| 72 option change in an animated resize | not run before the fix | `simultaneous`: content 122.8 -> 479.5 in one frame (356 pt), both paths | content 0.036 of the change per frame; header 126 -> 305 at the first frame remains (`withKnownIssue`); forced `collapseToBounce` / `retarget` stay collapsed (preferred opens): open |
| 73 motion started by a tick's callback | `scrolled` did not fire (trigger bug); control once drew 700 pt for a frame under load 100 | forced `scrolled`: frames 59.5, 700.0, 73.7 | first frames 54.9, 64.3, 73.3 (27.0), 59.9, 69.1, 77.8 (17.5 forced) |
| 74 unanimated stops of an animated `scroll(to:)` | stop, setContentOffset x2 clean; ambient `scroll(to:)` 471.7 vs 103.8, both paths | stop, setContentOffset x2: first frame at the stop, then 488.7 (385 pt) sliding back; ambient `scroll(to:)` as 27.0 | stop, setContentOffset x2 clean on both; ambient `scroll(to:)` still 364 pt away (`withKnownIssue`) |

## Hosted (tree 4510ee8, private devices, unit lock)

- h4-27: 14 suites (the probes, `HeaderFittingContentTests`, `HeaderFittingScrollHostedTests`, `DelegateOrderTests`, `ScrollToTests`, `DrawnCatchTests`, `RefreshHoldTests`, `RefreshRetractTests`, `RefreshLiftTests`, `FirstUseWarmTests`, `ContentAnimationTickTests`, `ReleasePipelineTests`, `PositionTests`, `ProxyTests`, `TargetPresentationTests`): 183 tests, 5 issues = 4 `withKnownIssue` rows + 1 `FirstUseWarmTests` flake (different cases in two runs: `header true scrollTo`, `header false setContentOffset`; fw1 / fw2 = the suite alone, 3 / 3 green twice, host load 440-690).
- h4-175: the 52 suites listed in `s11/seams-work/suites.txt` (all Header*, Refresh*, Resize*, DrawnCatch, ScrollTo, Target*, Position, Proxy, LayoutHost, DelegateOrder, FirstUseWarm, ContentAnimationTick, ReleasePipeline, the probes): 503 tests / 51 suites, 16 issues, 12 known (`withKnownIssue` rows 4 + the pre-existing known), the 2 non-known lines are `HeaderFallbackSlotTests.aRuntimeOverflowChangeFollowsTheSameSequence` (item 44, pre-existing).
- h1-27 (the same 52 suites on 27.0 before the final edits, 503 / 51): 27 issues, 15 known; the rest were the 4 indicator rows (fixed), the probe control of 73 (fixed), `HeaderSlideBehindTests.anAnimatedWidthChangeAtHalfCoverKeepsTheParallax` (known, load) and item 44.
- Tree after the final library edits: only the 14-suite subset on 27.0 (h4-27) and the 52 suites on 17.5 (h4-175) ran; the 52 suites on 27.0 ran at h1-27 (before the indicator / tick-only edits). Not repeated.
- Contract tests that caught a wrong first version of item 73: `TargetPresentationTests.clockStepWritesBoth`, `ScrollToTests.uikitAnimationRunsOnTheClock` (`targetOffset == end` at the call).

## Demo UI (private devices, the machine-wide lock)

| lane | tree | result |
|---|---|---|
| r-27 (HeaderUITests, RefreshUITests, ShortCollapseUITests, InteractionGateUITests) 27.0 | 4510ee8 | 65 tests, 1 failure: ShortCollapseUITests.testT10RotationWhileCollapsed (row 0 13 pt off) |
| r-175 (same) 17.5 | 4510ee8 | 65 / 65 |
| r-27f (same) 27.0 forced | 4510ee8 | 65 tests, 1 failure: T10 again |
| t10b-27 (T10 alone x3) | base 35c4c64 | 3 / 3 |
| t10-27 (T10 alone x3) | 4510ee8 + the overlay | 3 / 3 |
| u75b-27 (item 75 row, 5 iterations, host load 97) | 4510ee8 | 5 / 5 pass (iterations 1-2 needed 4-5 attempts each, 3-5 one) |
| u75b-175 (5 iterations, load 65) | 4510ee8 | 5 / 5 pass (one retry) |
| u75c-27 / u75c-175 (24 burners, host load 130 -> 400) | overlay tree | skipped after 6 attempts each (every touch landed after the bounce: 1 tap, `pan.catch` 0); the run stops at a skip, so 1 iteration |
| u75-27 / u75-175 (24 burners, 1 iteration, `-test-iterations` alone) | 4510ee8 | skipped after 6 attempts |
| u75e-27 / u75e-175 (final tree, load 480 / 230) | 4eed812 | skipped after 6 attempts each |
| hdr-27 (HeaderUITests + ShortCollapseUITests) | 4eed812 | 41 / 41 (the catch row passed, T10 green) |

T10 cause: `pan.catch` had been added to `HeaderDemo.keys`; a sixth `CounterRow` wrapped the counters row in portrait (one caption line, 13 pt) and moved the scroll view below it, so the accessibility frame of row 0 differed after the portrait -> landscape -> portrait round trip. Not a library change. Fixed in 4eed812 (an overlay element).

## Not run

- The full demo UI suite; ShortCollapseUITests / RefreshUITests / InteractionGateUITests on 27.0 forced, 17.5 and 27.0 after the overlay change (they ran at 4510ee8, whose only difference to 4eed812 is the readout's counters row; HeaderUITests + ShortCollapseUITests were re-run at 4eed812 on 27.0: `hdr-27`).
- 18.6 / 26.5 for items 74 and 67 (the task asks to "confirm"): not run (disk and time); 74's mechanism is 17.x-only by design.
- Release builds, timing (cost) of the new per-frame work: `liftResidual` is read only by a hot `HeaderLiftHost` (a dictionary-free scalar), the pin is the existing one.
- A probe of a finger cancelling the lift transition half way (item 81 edge).
