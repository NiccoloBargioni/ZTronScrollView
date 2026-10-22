# SHEET-s3 handoff · 2026-10-22 · Sonnet 5.5 (side session, builder; a PROPOSAL for the user) — 18.x: content wins inside bottom sheets (D46 follow-up (a), D47)
Status: done as a proposal — a `ZTronScrollView` with a vertical axis inside a `.sheet` keeps the drag on iOS 18.0–18.6 (B1 / D1a / D2 and the rest of `SheetUITests` read like 17.5 / 27.0 and like native where the content can scroll). Built on **DBG-s5's `PanGestureMode.adaptive`**, selected from iOS 18 instead of 26 for views with a vertical axis. One cost the user must accept or refuse: a vertical ZTron list inside a native horizontal `TabView` pager no longer turns the page under a horizontal swipe (same as 26+). Branch `claude/sweet-payne-efd027`, nothing pushed, nothing merged to main.
Base (decision 1): `main` 13bfa4a + DBG-s7 (`claude/suspicious-elbakyan-3d1622` a8e7106, fast-forward) + DBG-s5 (`claude/sharp-banach-dadf23` b84302c = DBG-s3 D34 + DBG-s4 D37 + DBG-s5 D40) merged in b733137 (conflicts only in `Orchestration.md` and `docs/progress/STATE.md`, both sides kept). Why: the change IS a selection rule inside DBG-s5's `.adaptive` (container latch, armed observer inside the `.gesture`, `sharesDrag`), and the tests it must update exist only on the DBG-s7 branch; on `main` alone there is no adaptive attach to select. Not included: SHEET-s2 (`ztronScrollYieldsToSheet`, `claude/strange-mendel-e1528c`): no textual conflict with `attached(…)`, but its `.subviews` mask has to go on the three attachments of `.adaptive` when it merges. Merging this branch brings DBG-s3/s4/s5 + DBG-s7 with it.

## What changed
Library (`Sources/ZTronScrollView/Gesture/PanGestureAdapter.swift`, 3 lines of logic, rest comments):
- `PanGestureMode.current` → `.adaptive` from iOS 18 (was 26; below 18 `.simultaneous`).
- `attached(usesSpatialEvents:usesUIKitObserver:axes:)`: below iOS 26 an `.adaptive` pan needs a vertical axis, otherwise `.simultaneous`; the observer exceptions (SpatialEventGesture 28+, D31 UIKit observer) still win. `PanGestureAdapter` passes its `axes`.
Tests / demo (SPEC S12 contract per OS, no library change needed to run them):
- `SheetUITests`: `expectSheetFixed` on A1–A4, B1, B2, C1–C3, D1a, D1b, D2, E1, E2, M1–M3 (ours never moves or dismisses the sheet, except the forced UIKit observer on 18.x: D31 keeps `.simultaneous`); content follows in B1 (`offMin ≤ 600`), B2 (`offMax ≥ 720`), C1–C3 (scrolled ≥ 150), D1a / D2 (`offMin ≤ 20`); S1 is now `testTheSheetTreatsOursLikeAnExclusiveDragOnEveryOS` (plain `.gesture` never moves the sheet, plain `.simultaneousGesture` moves it on 18.x only, ours never); new `testACarouselKeepsSharingTheVerticalDragWithTheSheetOn18x` (S2) and `testButtonRowsInTheSheetKeepTheirTapsAndScroll` (S3; demo `-ZTronSheetContent rows|carousel|buttons`, `taps=` in the readout).
- `MixedTopologyUITests`: carousel keeps the page scrolling (< 26), list wins (≥ 18), carousel scrolls horizontally, native-pager row (`-ZTronMixedPager`: expected failure ≥ 18, strict equality < 18); `UIKitControlsUITests` wheel strict from 18 (was 26); `PresentationUITests` + `-ZTronScreen presentation` (what `isPresented` reads where); `PanAttachTests` 7 (the new axis-rule test branches on the running OS); `ScrollDisabledUITests` comment only.
Docs: SPEC S8 / S12 (wheel bullet, last 18.x bullet), `design/M3-pan.md` §8, `design/SHEET-spike.md` §8, parity rows (sheet cooperation, `scrollDisabled`), Orchestration D47 / open items 10 and 12 / log row, STATE row.

## Measured (iPhone 16 Pro, private clones; full tables in `SHEET-spike.md` §8)
- Sheet, 18.5, before → after (`SheetUITests` + `ScrollDisabledUITests`, 70 tests, base 70/70, `adaptive` 69/70 with only the old S1): B1 sheet +140 / content 660 → sheet fixed / content 660 → 520 (= native); D1a dismissed → content to 0 (−16) (= native); D2 sheet to 582 → content to 0 (−132) (= native); A1 / A3 / A4 / C1–C3 / D1b / E1 / E2: sheet fixed like 17.5 / 27.0 (no double movement, `both` 0).
- Topologies (18.5, `MixedTopologyUITests`): horizontal carousel in a native page: page 50 before and after (axis rule); vertical list in a native page: page 50 / list 0 → page 0 / list 50; **vertical list in a native `TabView` pager: tab 1 → tab 0 (the cost)**; the wheel (`UIKitControlsUITests`) strict green on 18.5 (was y = 50).
- DBG-s5's matrix under `adaptive` on 18.5 (whole suite, candidate c6c11d1): NestedPager 14/14, Refresh 14/14 (catch + load-more), Pan 9/10 (the known keyboard step), Zoom, Image, Targets, Observation, Pager, Proof all green; 181 executed, 4 skipped, 3 red = `ContentOverlayUITests.testBannerAndTintFollowTheContentRect` + `PanUITests.testControlsUsable` (both red on the unchanged base too, control lane W2: 178 executed, 4 red: those two + `ScrollDisabledUITests.testNativeScrollViewScrollsWhenEnabled` (AX server lost) + `UIKitControlsUITests.testMenuPressDragReleasePicksAnItem`) + `UIKitControlsUITests.testColorPickerOpensAndReportsAColor` (flake: 6/6 green alone).
- `isPresented` (18.5): sheet 1, cover 1, popover 1, push 1, root 0, `TabView` page 0, **root of a `NavigationView` inside a sheet 0, `TabView` page inside it 0** → a presentation-keyed rule would miss the typical settings sheet; the sheet cannot be detected from inside the content.

## Decisions
- Selection rule = the view, not the presentation (not detectable); exclusive pan only for views with a vertical axis (the sheet's drag is vertical; horizontal carousels keep sharing with native pages and, in a sheet, with the sheet); containers / arbiter participants keep `.simultaneous` as in D40. No new API.
- A disabled view and a view whose content fits freeze the sheet on 18.x now (they did not by accident before): consistent with every other OS; `ztronScrollYieldsToSheet` (SHEET-s2) is the explicit way; an automatic yield for inert views (mask when `!canScroll`) is a follow-up, not built: it would also change 17.5 / 26 / 27.0.
- `PresentationUITests` and the pager probe stay in the repo as characterization (they are the evidence for the two rules above).

## Open
- User: accept or refuse the pager cost (SPEC S12 last bullet, D47); refusing leaves only an explicit opt-in on 18.x. Merge order and the SHEET-s2 mask (above).
- Not measured: the interactive back swipe of a `NavigationStack` over a full-screen vertical ZTron list (XCUITest cannot pop even a native screen with an edge swipe: probe built and removed); the exposure is the same exclusive pan 26+ has had since D40. iOS 15 / 16 / 18.1 / 18.3 (no runtime on this Mac); 18.2 / 18.4 only by DBG-s7's sheet tests (the attach is the same code).
- The presentation transient (169 pt at medium, D46 (b)) is untouched.

## Next
1. User decides the pager cost, then merge DBG-s5 → DBG-s7 → this branch (or this branch alone: it already contains the other two).
2. Follow-up session: SHEET-s2 integration on top (mask on `.adaptive`) + the automatic yield for inert views on every OS.
3. A pager recipe for apps (SPEC S12): ZTronPages / arbiter, not a native `TabView`.

## Tests
Every lane on its own device (`simctl clone` of the warmed iPhone 16 Pro / 15 Pro / 18 Pro, a fresh `simctl create` of the same type when the clone was "stuck in creation state"), own derived data, `-collect-test-diagnostics never`, host load 5–1000, 2–3 lanes at a time, starts 170 s apart. Whole demo UI suite (`scripts/test-demo-ui.sh`, 183 executed per lane), tree 36ac614 (= the final tests; later commits are docs, comments, the pager / velocity assertions below):

| OS | path | executed | skipped | red |
|---|---|---|---|---|
| 18.0 | preferred | 183 | 4 | `TargetsUITests.testNativeAndZTronTargetVelocityUnits` (SwiftUI 18.0's own `ScrollView` reports `native.vy` 0.0; the unchanged base fails 6/6 identically) → test now an expected failure on 18.0 only, `TargetsUITests` 7/7 on 18.0 |
| 18.0 | `--forced` | 183 | 24 | the same one |
| 18.5 | preferred | 183 | 4 | `PanUITests.testControlsUsable` (DBG-s2, keyboard focus; red on the unchanged base too: control lane, 178 executed, 4 red = it + `ContentOverlayUITests.testBannerAndTintFollowTheContentRect` + two load flakes) |
| 18.5 | `--forced` | 183 | 24 | the same one (red on the base too) |
| 18.6 | preferred | 183 | 4 | the same one (red on the base too, control) |
| 18.6 | `--forced` | 183 | 24 | the same one |
| 27.0 | preferred | 183 | 5 | **0** |
| 27.0 | `--forced` | 183 | 25 | **0** |
| 17.5 | preferred | 183 | 5 | `PanUITests.testControlsUsable` (red on the base too, control) + two that did not count: the pager row (my first assertion expected tab 1 on 17.5, it reads 0 there too: fixed) and `ImageUITests.testStatelessSnippetZooms` (the app died in the OS: `XCTAutomationSupport runtime_issue_os_log_fault_callback` strcmp(NULL) after "log quarantined due to high logging volume", crash report 05:31, nothing of ours) |
| 17.5 | `--forced` | 183 | 25 | the same keyboard step + the pager row + `MixedTopologyUITests.testVerticalDragOverANativeBand` (the same OS crash, 05:36). Re-run of `MixedTopologyUITests` + `ImageUITests` with the final assertions: 9/9 green on 17.5 preferred and on `--forced` |

Targeted (same final tests): 18.2 and 18.4 `SheetUITests` + `ScrollDisabledUITests` + `MixedTopologyUITests` 77/77 each; 26.5 those + `UIKitControlsUITests` 86/86; 18.5 whole suite with the candidate before the probes were added (c6c11d1): 181 executed, 3 red = the two pre-existing + the ColorPicker flake (6/6 green alone, then also green in the final-tree lane). Unit: full suite **667 tests / 57 suites green on 27.0 and on 17.5**; `PanAttachTests` 7/7 on 18.5 (the axis-rule test takes the below-26 branch there). `scripts/build.sh` (library, generic iOS Simulator) clean. The 18.0 lanes were the only ones started before the velocity test change; `TargetsUITests` was re-run on 18.0 after it (7/7).

Reproduce one lane: `scripts/test-demo-ui.sh "platform=iOS Simulator,id=<private clone>" [--forced] -derivedDataPath <own> -collect-test-diagnostics never [-only-testing:ZTronScrollViewDemoUITests/SheetUITests]`; the DEBUG attach switch for A/B runs is `TEST_RUNNER_ZS_DEMO_PANMODE=simultaneous|adaptive|gesture` (SheetUITests, ScrollDisabledUITests) and `TEST_RUNNER_ZS_PAN_MODE=…` (PanUITests, UIKitControlsUITests, MixedTopologyUITests). The lane scripts (clone with retries, pre-boot, watchdog, queue) are in the group's notes folder (`side-session-notes/local_35d0e747…/sheet-s3/`).
Usage: not measured
