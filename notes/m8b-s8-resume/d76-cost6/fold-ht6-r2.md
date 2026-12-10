# fold-ht6-r2: verification of claude/m8b-fold-ht6 at 9dae514 (2026-12-08)

Commit 9dae514e370ab956eaca75af5fd879c025a14863, tree 751710c04f45820b16a05cfc2bf4b6ba3223fa8d. 9cf8553 is an ancestor.
`git diff --stat 90280dc 9dae514`: docs only (M8b-s8-d76-magnified.md, M8b-cost6-ht6.md). Logs and status files: fold-ht6-r2-logs/ (this folder).

| lane | tests | result |
|---|---|---|
| hosted 27.0 (u27) | 935 in 91 suites | rc 65, 17 issues incl 11 known |
| hosted 17.5 (u175) | 935 in 91 suites | rc 65, 14 issues incl 8 known |
| demo UI 27.0 preferred (ui27p) | 207, 5 skipped | 0 failures |
| demo UI 17.5 preferred (ui175) | 207, 5 skipped | 3 failures (2 known on 17.5, 1 infrastructure) |
| demo UI 27.0 forced (ui27f) | 207, 25 skipped | 0 failures; no hang (P4/P5 fine) |

Totals match the expected numbers. Every lane finished.

## Reds
- HeaderSlideBehindTests.anAnimatedWidthChangeAtHalfCoverKeepsTheParallax (27.0 preferred): known load-flaky row.
- RefreshIndicatorLayerTests aHeaderlessHold... / HeaderFallbackSlotTests aWidthChangeInAHold... (forced, known issues): expected known issues.
- HeaderFallbackSlotTests.aRuntimeOverflowChangeFollowsTheSameSequence (progress 0.5, preferred and forcedFallback; both OS): red alone x2 on each OS on 9dae514 (rr1/rr2) AND red alone on 9cf8553 on 27.0 and 17.5 (rb-27, rb-175, same message, HeaderFallbackSlotTests.swift:533). Pre-existing, deterministic; not caused by HT6. (It is not in the known list; the 90280dc fold run did not report it. Not chased.)
- RefreshRetractTests.aResetThatSwiftUIAnimatesCarriesTheIndicatorWithTheContent (27.0: forcedFallback; 17.5: preferred and forced; RefreshRetractTests.swift:443, retracting-visibility monotonic): green alone x2 on 27.0 and x2 on 17.5 (rr1/rr2, 9dae514) and the whole RefreshRetractTests suite alone (22/22) green on 9dae514 and 9cf8553 on 17.5 (rs-175, rsb-175). Order/load flake in the 1400 s full-suite process. 1-min load samples during the 27.0 run: 149 (15:34), 107 (15:43), 2.4 (15:53); during the 17.5 run 2 to 11 (16:13, 16:22, 16:32), so on 17.5 it failed at low load.
- PagerUITests.testPagerArbitration, PanUITests.testControlsUsable (17.5): known 17.5 reds.
- HeaderUITests.testAHeaderButtonWorksAtPartialHeightAndHidesAtZero (17.5): "Lost connection to the application"; crash report ZTronScrollViewDemo-2026-12-08-163655.ips = EXC_BAD_ACCESS in XCTAutomationSupport runtime_issue_os_log_fault_callback after os_log quarantine, no library frame. Alone x2 on 9dae514 green (xr1/xr2, load 72/61). Infrastructure; base run not needed.

## Locks
unit.lock and ztron-ui-lane.lock: taken and released by the scripts (status files); UI lock held 15:31:44-16:32:53 (ui27p), 16:34:23-17:19:52 (ui175), 17:21:22-18:11:41 (ui27f), plus two short re-runs. Both free at the end.

## Cleanup
Worktrees w (9dae514) and wb (9cf8553), derived data (dd-unit, dd-ui, dd-base) and all fold-ht6-r2 devices deleted. No xcresult kept (red lanes' logs only).
