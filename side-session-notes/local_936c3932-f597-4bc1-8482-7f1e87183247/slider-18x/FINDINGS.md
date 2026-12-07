# iOS 18.x slider step of PanUITests.testControlsUsable — findings (DBG-s3, 2026-10-20)

Fix + tests: commit 9c27d26 on branch `claude/nifty-dubinsky-277c66` (worktree `/Users/admin/Documents/ZTronScrollView/.claude/worktrees/nifty-dubinsky-277c66`),
parent main `ecca598`; handoff `docs/progress/DBG-s3.md` in that tree (second commit 1f311fc: docs, Orchestration D34 / open item 11, STATE row; third f9558bd: records the user's D34 confirmation).

## One paragraph
On iOS 18.x the observer gesture's SwiftUI recognizer (`UIKitResponderGestureRecognizer`, `cancelsTouchesInView = true`; `SpatialEventGesture` and the zero-distance
`DragGesture` alike) goes `.began` with the first touch movement; UIKit withdraws the touch from the touch-based `UISlider`, which never gets `touchDown`
(value stays 0.2). 26+/27.0 pass because their slider is recognizer-based (pan + long press, `cancelsTouchesInView = false`), 17.5 because the fallback observer is
armed only while content moves. Fix (D34): `SpatialEventGesture` from iOS 26; 18.x takes the iOS 17 row; `GestureAttach`'s iOS 18 branch honours the arming flag.
D34 overrides the user amendment "iOS 18+ keeps SpatialEventGesture" (SPEC S2); **the user confirmed D34 on 2026-10-21** (18.x stays on the iOS 17 armed fallback; the D31 UIKit observer on 18.x, which works per `--uikit` on 18.5, is not wanted).

## Files here
- `diag-185-preferred-FAIL.log`, `diag-186-preferred-FAIL.log`: 18.5 / 18.6 failing drag (no `SLIDER event touchDown`, `hitView=nil` after the first move, a responder recognizer at st=1).
- `diag-185-uikit-OK.log`, `diag-175-preferred-OK.log`, `diag-260-preferred-OK.log`, `diag-270-preferred.log`: the same drag where it works.
- `DiagProbe.swift.txt` + `diag-hooks.patch`: the temporary probe (demo-only, UIKit; `ControlsScreen` background + `-ZTronDiag` forwarded by `PanUITests` from `ZS_DIAG=1`; not committed). Log path inside the probe is hard-coded.
- `exp.sh`, `expwt.sh`, `multi.sh`, `multi2.sh`, `full.sh`, `unit.sh`: runners used (one test ×N / one test per runtime on a fresh clone / whole demo UI suite / unit suite).
- `results-all.txt`: the whole run log (one line per run, with the raw xcodebuild log path); the summaries are in the handoff tables.

## Numbers
Slider after the XCUI drag (0.2 start): 17.5 0.9576 · 18.0 / 18.2 / 18.4 / 18.5 / 18.6 0.2 · 26.0 / 26.5 0.9343 · 27.0 0.9438 (before); every 18.x passes after the fix.
18.5 full demo UI suite (84 tests + 2 new): before 78 pass / 2 fail preferred, 77 / 3 forced; after 81 / 1 and 80 / 2 (keyboard step = DBG-s2; one load-flaky velocity test).
Unit 587 green on 18.5, 27.0, 17.5.

## Side findings worth a sibling's attention
- `PagerUITests.testPagerArbitration`: the "Q3 on 17.5" red is a device-width bug in the test (viewport 377 pt → edge x 523, the loop stopped at 508); fixed in 9c27d26, passes 3/3 on 17.5 both paths,
  on the 27.0 Pro Max (440 pt) and on 18.5.
- `ProofUITests.testNoClockTicksAtRest` is flaky on fresh clones (27.0 forced: 1/6 red on the unfixed tree, 2/6 on the fixed one).
- `testVerticalDragOnSliderScrolls` had an assertion that could never fail (`contains("y=0 ")`, no trailing space): now parses the offset.
- `xcrun simctl clone` of the iPhone 16 Pro Max 18.5 once got stuck in "creation state"; the others cloned fine.
