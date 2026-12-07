# Full demo UI suite after M8-1 — findings (2026-10-20, side session "awesome-stonebraker")

Commit with the doc results: `546095a` on branch `claude/awesome-stonebraker-4fe43f` (worktree
`/Users/admin/Documents/ZTronScrollView/.claude/worktrees/awesome-stonebraker-4fe43f`), parent = main `dbee893`, touches only
`Orchestration.md` (step 3b, +6 lines) and `docs/progress/M8-s1.md` (Open 6 + Tests line). NOT yet on `main`:
land with `git cherry-pick 546095a` in the main checkout (neither file has uncommitted edits there as of 14:33).

## Results (tested tree b091ab1 = 5b9a6f7 overlay + 07d8f54 M6 s3 session 3; docs-only above 304e021)
62 tests executed per run (f985f95's 55 + `TargetsUITests` 7); the 4 `CalibrateUITests` skip by design.

| run | device | passed | failed | skipped | note |
|---|---|---|---|---|---|
| 27.0 preferred | iPhone 18 Pro 897F9D8D | 58 | 0 | 4 | 864 s of tests, no runner restarts |
| 27.0 forced | clone of iPhone 17 27.0 (E70E7FCC, deleted) | 58 | 0 | 4 | clean re-run, 931 s; attempt 1 on 897F9D8D was killed (below) |
| 17.5 preferred | iPhone 15 Pro 7279872B | 56 | 2 | 4 | 693 s |
| 17.5 forced | clone of 7279872B (80676CA7, deleted) | 56 | 2 | 4 | clean re-run, 681 s; attempt 1 disturbed (below), same two failures |

17.5 failures (identical on both paths):
1. `PagerUITests.testPagerArbitration` PagerUITests.swift:69 `XCTAssertEqual failed: ("0") is not equal to ("1") - swipe at the trailing edge pages` = known spike Q3.
2. NEW `PanUITests.testControlsUsable` PanUITests.swift:138 `field.typeText("a")`: `Failed to synthesize event: Neither element nor any descendant has keyboard focus.
   Event dispatch snapshot: TextField, {{20.0, 356.0}, {353.0, 34.0}}, identifier: 'ctl.text'`.
   Mechanism seen in the evidence (`controls-17.5-*`): the tap on `ctl.text` starts the keyboard-avoidance shift of the centred VStack (field y 356 → 342 → 320
   during the retries), then the layout goes back to 356 and no keyboard element exists in the hierarchy: the field gained and lost focus within ~0.3 s.
   The recording frames are in `controls-17.5-after-tap-frames.png` (top row: no change; bottom row: layout moves up ~25 pt then back, never a keyboard).

## NOT the overlay: bisect of testControlsUsable on 17.5 (private clones of 7279872B, preferred path, 5 runs each)
| commit | what | result |
|---|---|---|
| 89bbe55 | previous integrated verification (docs on f985f95) | 5/5 pass |
| b0ab38a | M7 s1 (ObserverHub, observers) | 5/5 pass |
| 8ad77c2 | **M6 s3 position (ZTronScrollPosition, PositionDriver, PositionTicket)** | **5/5 fail** |
| 17fc47a | parent of the overlay (M6 s3 cache fix) | 5/5 fail on clone A and 5/5 on clone B |
| 5b9a6f7 | M8-1 overlay | 5/5 fail |
| b091ab1 | main at test time | 10/10 fail |
(e650494 between b0ab38a and 8ad77c2 is docs only.) On 27.0 the same test passes in both paths, so the effect is iOS < 18 native-path specific
(untested on 18.x/26.x). `ScrollContainer.body` gained in 8ad77c2: `.modifier(PositionTicket(ticket:))` (a `GeometryEffect` with an animatable ticket),
`.transaction { state.positionDriver.noteTransaction($0) }`, `.onAppear`/`.onChangeCompat(of: position)`, anchors written in body. Candidate causes only,
nothing was investigated or changed (verification task). Not fixed; the owner is M6 s3's area. `testControlsUsable` already had a 17.5 history (M3-s3: the
zero-distance observer stealing touches from UIKit-backed controls, fixed by `CatchArming`).

## Run hygiene — what went wrong and how it was handled
* At 13:53–13:54 another session started UI-test runs on the very simulators I was using (xcodebuild pids 35903 on 27.0 897F9D8D, 35904 on 17.5 7279872B,
  scratchpad `…/bc5c01b1-…/scratchpad/wt2`, `-derivedDataPath .build/dd-u27`, `TargetsUITests/…`). Same bundle ids, same runner: installing/launching theirs kills mine.
  27.0 forced: runner SIGKILL after 47 passes at `TargetsUITests.testProxyFirstMatchAgainstNativeReader` ("Early unexpected exit, operation never finished
  bootstrapping"), `ZoomUITests` never ran, rc 65. 17.5 forced: "Restarting after unexpected exit" in `ProofUITests.testWithAnimationScroll` (that test has
  NO pass/fail line in the log; the filtered summary and a `failed` grep both miss it). Always check `Executed N tests` vs 62, "Restarting after" and the
  xcresult `passedTests+failedTests+skippedTests == totalTestCount`.
* Fix used: `xcrun simctl clone <idle shut-down device> <name>` → private device per lane (the UIKit-observer session does the same: `ztron-uikit-b-27`).
  27.0 clone of the iPhone 17 C937B8D9, 17.5 clones of 7279872B (I shut 7279872B down once, when no xcodebuild was using it; it is Shutdown now and boots on demand).
  All three clones were deleted at the end.
* `-collect-test-diagnostics never` removes the 600 s "collecting diagnostics" wait after a failing run (extra args pass through `scripts/test-demo-ui.sh`).
* Preferred runs were not disturbed (no restarts, totals 62). Other sessions' unit runs on the same devices did not hurt (xctest only); only UI runs collide.
* `scripts/test-demo-ui.sh` has uncommitted edits in the shared checkout (not mine); I used the committed version.

## Not done / suggestions
* No fix for `testControlsUsable` (task: verification only). A debugger session on 8ad77c2's `ScrollContainer.body` additions is the follow-up (proposed as a card).
* Not run: iOS 18.x / 26.x, iOS 15/16 (no runtime here). Unit suites were not re-run (task scope).
