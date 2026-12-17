# PICKER-s3: the three red `testWheels{Plain,Nested,Pager}Picker` rows (design, then its audit)

Status: design v2 DONE after an audit of v1 (2026-12-15): `docs/design/PICKER-default-on.md`. No builds, tests or simulators: all runs are paused by the user since 2026-12-13.
User's requests: "design a fix strategy" (save checkpoints often), then "audit your design". Docs only, no code changed, nothing committed.
Read v2 first. Checkpoints 2, 4 and 6 below are v1's and partly wrong: A1 (cause), A9–A11 (order), A6 / A15 / A19 (gaps) correct them.

## Facts with sources
- Symptom: `pick` stays 0 after the drag; 27.0 / 26.5 / 18.5 red in every mode, 17.5 green (`UIKITPAN-s4.md:31`).
- Red at 426cb4d, 98ebadc, 0efa652 (`UIKITPAN-s4.md:32`). PICKER-s2's logs were green.
- 426cb4d is PICKER-s2's landing on main. Its branch merged main in at b92f6dd (dc4892e).

## Checkpoints
1. Suspect window = the merge b92f6dd (pre-merge f307321 vs main dc4892e). Next: diff both parents for the demo's wheels page,
   the test file and Gesture/; read PICKER-s1 / s2 for which lanes were green and after which commit.
2. **NOT A REGRESSION (root cause found in docs, 2026-12-15).** The bisect premise in `UIKITPAN-s4.md:32` is wrong: it compared two
   configurations, not two commits.
   - PICKER-s2's green lanes ran with `--picker` (`ZTRON_DEMO_PICKERS_ABSORB`: `ztronScrollPickersAbsorbDrags()` at the app root).
     The UIKITPAN gates run without it, and D88's default is off.
   - PICKER-s1 measured the same 3 failures without the flag on 2026-11-04: 10/13 on 27.0 / 18.5 / 26.5, 13/13 on 17.5
     (`PICKER-s1.md` Tests; Open 6; `design/PICKER-decline.md` §5 table "does not turn").
   - b92f6dd (merge) changed nothing under Demo / Sources; 55abc27..426cb4d is 2 source files, 7+/5- lines.
   - Cause: the `.simultaneousGesture` pan moves the content with the finger, so the 150 pt wheel sees ~10 of 60 pt and snaps back.
   So no bisect is needed. The work = default-path decision (D88) + honest tests.
   Next: confirm in raw logs (notes `local_40aafa88-…/PICKER-s1/b*.sum.log`), read the current code for what default-on costs.
3. Raw logs confirm: b185 / b265 / b27 (flag off) 3 of 13 fail at the pick assertion; p27b (flag on, same code) green. Next: cost and risk of default-on in PanGestureAdapter:60-130, 345-395, PickerProbeRoute, SPEC S12 1133-1160.
4. Two separate defects:
   - (T) Test: SPEC S14 (:1015) / S12 say the modifier-off failures stand as EXPECTED failures, but `wheelPicker` (UIKitControlsUITests:245)
     asserts `pick > 0` outside `requiredFix(...)`; only `assertNothingScrolled` is wrapped. So the gate is red by a test bug.
   - (P) Product: D84 (user: required on every OS / topology) is met only with the opt-in (D88, user: default off, "default on is a later call").
     By default a wheel Picker in a ZTronScrollView cannot be turned by a 60 pt drag on 18+.
   Default-on risks to design for: (a) 18+ uses a UIViewRepresentable anchor (broke nested views, unexplained; 17.x has the anchor-free
   `PickerProbeRoute`); (b) "outermost" = outermost ZTron view, so N sibling carousels in a native page = N window recognizers;
   (c) a ZTron view nested in a non-ZTronScrollView container (ZTronPages) still gets an anchor; (d) cost must be <= native (user).
5. D100 chain (claude/d100-cost107-kit) branched 2026-10-27, has no picker code, and already conflicts with main in PanGestureAdapter.swift,
   ZTronScrollView.swift: library edits should follow the fold; test-only edits need not. Highest D seen D115, item 127 (recheck before use).
   Next: write docs/design/PICKER-default-on.md (stages, experiments with go / no-go, fallback), then finish this handoff.
6. Design written: `docs/design/PICKER-default-on.md`. T first (S0, tests), then P = option B: anchor-free shared probe per window (S1),
   measure (S2, E1-E6), flip D88's default (S3).

## Open (user)
- Default on (B, then the flip) or opt-in (C): D84 and D88 pull apart here. It can wait for S2's numbers (design §8).
- After R0: the cause stated in SPEC S12 (line 1140).

## Next (when the user resumes runs; item 106, then item 108, come first)
1. R0: the cause of P1, a hosted unit test on 17.5 / 18.5 / 26.5 / 27.0. No UI lane.
2. E0: the `--picker` rows on today's main, 18.5 / 26.5 / 27.0. E1: the same with `-ZTronClaimRoute sheetCheck`.
3. S0 (honest tests), then G if R0 confirms the gate, then S1. S1 does not wait for the D100 fold.
4. Done here: `UIKITPAN-s4.md`, `PICKER-decline.md` §5, Orchestration item 39 and session log.

Tests: none run. Usage: not measured.

## AUDIT of the design (2026-12-15, user "audit your design"; no runs). Findings, saved as confirmed
A1. **Root cause unproven, and contradicted.** Design §1 / checkpoint 2 repeat PICKER-decline §5's "the wheel sees about 10 pt and snaps
    back". Raw logs, modifier off, 18.5 / 26.5 / 27.0: the DATE wheel turns exactly as native (2026-05-15) while the content scrolls
    y = 50 under the same drag, in all topologies. `Picker(.wheel)`: pick = 0 with y = 50 (18.5, native page, `wheel-no-absorb`). So the wheel can
    see the whole drag; something resets or never commits `Picker`'s selection. Hypothesis (not measured): SwiftUI updates the
    picker's representable while the content moves and re-selects the bound row. If so, ANY content motion while a wheel spins resets it,
    and the decline hides only one trigger.
A2. The y of the three failing rows was never recorded (`continueAfterFailure = false`: the test stops before `info`).
A3. Modifier on = native values (pick = 2, 2026-05-15, y = 0) in p175 / p185 / p265 / p27b: the decline itself is well supported, at 2026-11-04.
A4. On TODAY's main the `--picker` lane ran on 17.5 only (r103-pickerlane-175, r2p-175), where the pick check passes with the modifier off too.
    Last `--picker` run on 18.5 / 26.5 / 27.0: 55abc27 (2026-11-07), before D60 N, D91, D101-D103 changed the attach and the coordinator.
A5. Missed fact: on 26.5 / 27.0 with D60's UIKit pan (N) and the modifier OFF, pick = 2, y = 0 = native (`wheel-no-absorb`): UIKit's own
    arbitration gives the wheel its drag. The options table omits this route.
A6. **Header gap (also in today's modifier).** `ztronPickerProbeHub` is set on the scroll CONTENT only (ZTronScrollView.swift:140); `HeaderOverlay`
    (:148) and `RefreshOverlay` sit outside it. A `ZTronScrollView` in a scaling header sees no outer hub, counts as outermost and installs
    its own anchor inside the outer view's gestures: the setup that stopped nested drags (PICKER-decline §5.1). No demo or test row has it.
A7. E1 was overstated: `ControlClaimCore.place` reads the identity only with 2+ candidate windows. With one window the anchor-free route
    places at once on any OS. E1 is a multi-window question.
A8. E1-E3 for the anchor-free route on 18+ may need no code: the host follows `ControlClaimRoutePolicy.route`, which DEBUG can force by
    launch argument (`-ZTronClaimRoute`). The design put E1 after S1, which depends on its answer.
A9. 17.x fallback: in an app extension with no known window `place` answers `.anchor`, and a 17.x pager page in a sheet then goes large-only.
    Opt-in today; default-on would give that to extensions that never asked. The design missed it.
A10. "After the D100 fold" is wrong. That fold fast-forwards `claude/cool-stonebraker-0015c9`, not main; main and that line last met on 2026-10-27
     (184-254 commits ahead, 186 behind). Their ZTronScrollView.swift conflict is not near the probe. S1 can go on main first; its rows must be re-run
     after that line merges (it changes PanCoordinator and PanGestureAdapter).
A11. S0 step 2 edits `DemoApp.swift` on the very lines that already conflict with that line, so S0 is not "independent" as designed. The chain does
     not touch UIKitControlsScreen.swift / UIKitControlsUITests.swift: put the switch there.
A12. Gap 2 says a ZTron view in a native page is "not measured": the 4 native-page rows of `MixedTopologyUITests` passed with the modifier on
     (with the anchor) on 17.5 / 18.5 / 26.5 / 27.0 (PICKER-s2 r17 / r18 / r26 / r27). Only ZTronPages is unmeasured.
A13. A4 softened: `UIKitPanUITests.testWheelPickerAbsorbsTheDrag` (native page, modifier on) passes in D103's matrix on all 4 OSes. On 26.5 / 27.0 that
     is N's own observer, not the probe. Not re-run since 55abc27: the probe in plain / nested / pager on 18.5 / 26.5 / 27.0.
     It also makes the design's "today only `--picker` covers the feature" wrong.
A14. ZTronPages is not on this machine and no demo links it: E2's row and the "deciding row" cannot run as written.
A15. **Crash risk in option B.** The anchor-free route reads `UIApplication.shared` (SheetSceneWalk.foregroundScenes). An app-less test process has none
     and "the library's own scene source would trap" (Tests/…/ClaimHooksTrait.swift). Today only 17.x with the opt-in gets there. B + default-on would
     run it in every process on 17+: any package's unit or snapshot tests that host a ZTronScrollView, and this repo's own hosted suites.
     The guard tests for `.appex` only. Needed: use the lookup only when the main bundle is an `.app`.
A16. The three red rows assert `pick > 0`; "content also scrolls" is already an expected failure there. The date wheel passes the same check with the
     same drag and y = 50. So two defects are mixed up: P1 `Picker(.wheel)` loses its selection while the content moves (unexplained), and P2 the
     content scrolls (D84). P1 may have its own fix, without UIKit and without touching D88.
A17. **Strong root-cause candidate, in our code: the content gate.** `TransformHost` (ContentTransform.swift:202-211) puts `.disabled(true)` /
     `allowsHitTesting(false)` on the content as soon as a drag is recognized (`isDragging`), so a Button under the finger is cancelled.
     That flips `isEnabled` for every platform view in the content mid-touch. It fits all the data: the pan recognizes after 10 pt (y = 60 - 10 = 50;
     "the wheel sees 10 pt"); modifier on and N never start a drag, so the gate stays open and pick = 2. UIDatePicker is a UIControl, UIPickerView is not,
     which may be why only the date wheel survives. Not measured yet. Reading ContentGate.swift next.
A18. The gate did this before: it evicted a focused text field mid-drag until D72 / DBG-s3b gave text editing its own means (shield + mask). `.disabled` is
     kept for drags because it is "the one thing that ends a press that began under the finger" on every OS. So it cannot simply go.
     Cheap proof, no UI lane: a hosted unit test puts `Picker(.wheel)` in a ZTronScrollView, moves the UIPickerView to row 2 without the delegate, feeds a
     recognized drag to the coordinator and reads `selectedRow` back; same for UIDatePicker; control = a plain `.disabled` flip with no ZTron.
     Consequence to measure: the gate also closes when the user drags the content ELSEWHERE while a wheel is still spinning. D88 does not cover that.
A19. By reading: `UIKitObserverAttach` (PanGestureAdapter.swift:381-397) switches between `content.background {…}` and bare `content` when the probe
     turns on or off, so flipping `ztronScrollPickersAbsorbDrags` at run time on 17+ rebuilds the user's content (state lost). SPEC S12:1157 says the flip
     "changes nothing else". D60's form avoids it on purpose (UIKIT-pan.md:315, review C-8).
A20. Smaller errors: "outer off, inner default on" cannot happen (the environment hands `false` down); `requiredFix` reads the lane's ZS_PICKER, so a
     modifier-on row in the default lane would be silently wrapped as an expected failure; E5's diagonals cannot equal native with a static cone and would
     have vetoed the plan; E6 left out the unit suite; the cost kit is on the M8b line, not on main; `pick > 0` should be native's value (2).
A21. The gate (A17) does not explain 17.5 by itself: our pan begins there too (y = 1 in all 7 wheel rows of b175) and the wheel still turns. Either the two
     flips fall in one frame there, or only the flip back open at the lift loses the pick. R0 must test closing and opening separately, on 17.5 and 18.5+.
A22. "A wheel in an 18.x sheet is unmeasured" was too broad: SHEET-s5's rows K6 / K7 (demo spike with the proxy scroll view) equal native on 17.5 / 18.5 / 27.0.
     Unmeasured: a wheel in a sheet on our ordinary path.
A23. S3 left out the lanes: after the flip the default lanes test "on", so an explicit-off lane must keep the way out tested. E4 left out native and
     modifier-off in the same interleaved batch (user rule: total <= native), and rows whose content animates.
A24. v1 §8 did not tell the user that two of their rulings meet here: D84 (wheels native everywhere, required) and D88 (UIKit recognizer behind a
     modifier, default off). On by default puts a passive UIKit recognizer in every app's window on 17+.
A25. The identity that tells windows apart was measured on 17.5 only; two scenes and extensions only with unit fakes (UIKIT-control-claim §10.7).
A26. Support for A17, measured on the M8b line before this audit (its open item 17, FIXED 2026-10-27 there): `TransformHost`'s `.disabled`, re-created on
     every frame, made SwiftUI lay out every control in the content again on 27.0 and never on 17.5 (18.5 / 26.5 not measured). P1 fails on 27.0 and not on 17.5 too. On main the gate is a leaf of its own (D72),
     so there it can only happen when the gate closes or opens. Still not a measurement of the wheel: R0 stays first.
     `git merge-tree` main + that line: ContentTransform, PanGestureAdapter, ZTronScrollView, ZTronScrollState and DemoApp conflict, and that line has no D72 text rule,
     so a gate fix (option G) has to be carried through that merge by hand.
