# PICKER-default-on · Fix strategy for the red `testWheels{Plain,Nested,Pager}Picker` rows

Status: PROPOSAL v2 (2026-12-15), design only. An audit of v1 found that its data contradict its cause, that its order was wrong, and several gaps;
the findings and their evidence are A1–A26 in `docs/progress/PICKER-s3.md`. Nothing here was built or run: the user paused all runs on 2026-12-13, and item 106, then
the item 108 kit, come first when they resume. Items 37–39; D84, D86, D88. Builds on `PICKER-decline.md` (mechanism, measurements) and
`UIKIT-control-claim.md` §10 (finding the window without a UIKit view, D103).

**As built (PICKER-s4, 2026-12-17, branch `claude/picker-s4`; handoff `docs/progress/PICKER-s4.md`).** R0 confirmed the gate, by the second of §1's
two guesses: an update makes SwiftUI select the bound row again (§1's "Likely cause" is answered; PICKER-decline §5 has the correction).
E0 / E1 ran at 1ab375f with the old rows (`pick > 0`, y = oy = 0); their readouts show pick 2 and 2026-05-15 in both, so the leaf route goes on
18+ too. S0: built; eight of the nine absorbing rows are hard, the pager slider row is item 128's expected failure. G: measured and not
shipped; it is partial and, by construction, gives the content the disabled look for 2 frames; DEBUG `-ZTronGatePulse` only. S1 was built as
§4 (D117), with three differences:
- The registry's member is the probe route, not the hub.
- The hub only marks the outermost view (item 47).
- A view inside another ZTron view uses its tree's window (`PickerProbeScope`) instead of an anchor of its own, when its own search fails
  and the app asked (`true`).
S2 measured E2 for plain, nested and pager only (not the native page, nor a carousel or wheel in a header). E3: the nine suites with the flip
at 706bcbc, before the fix rounds; at ae2733f the three control suites with the flip, and the nine with the modifier on (4 OSes) and off
(27.0 / 17.5); results in the handoff. Part of E7. E4, E5a / E5b and E6 were not run. S3 waits for the user.

## 1. What is known

The rows are not a regression. They fail whenever `ztronScrollPickersAbsorbDrags` (D88, off by default) is off, and they failed the same way on
2026-11-04. Measured that day with one 60 pt drag, the same in plain, nested and pager:

| | `Picker(.wheel)` | date wheel | content y |
|---|---|---|---|
| native, 17.5 / 18.5 / 26.5 / 27.0 | pick 2 | 2026-05-15 | 0 |
| modifier on, all four | pick 2 | 2026-05-15 | 0 |
| modifier off, 17.5 | pick 2 | 2026-05-15 | 1 |
| modifier off, 18.5 / 26.5 / 27.0 | **pick 0** | 2026-05-15 | 50 (see note) |

Note: 50 is from the date wheel rows, and from a `Picker` in a native page on 18.5. The failing `Picker` rows stop before they read y.

That is two product defects and one test defect:

- **P1. `Picker(.wheel)` loses its selection** on 18.5 and later. Cause not known. `PICKER-decline.md` §5 and SPEC S12 say the content follows the
  finger, so the wheel sees about 10 pt and snaps back. The date wheel contradicts that: under the same drag, with the content moving the same
  50 pt, it turns as far as natively.
- **P2. The content scrolls under the wheel**, which D84 forbids. Cause known: our `.simultaneousGesture` pan runs beside the wheel's own pan.
- **T. The test reports P1 as an unexpected failure.** `wheelPicker` asserts `pick > 0` outside `requiredFix` (`UIKitControlsUITests.swift:245`);
  only the "did not scroll" part is wrapped, although SPEC S12 says these rows stand as expected failures.

**Likely cause of P1, not measured when written (measured since: PICKER-s4 R0, see the as-built note above): our content gate.** When a drag is recognized, `TransformHost` puts `.disabled(true)` and
`allowsHitTesting(false)` on the whole content (`ContentTransform.swift:202`, policy in `ContentGate.swift`), so that a Button under the finger does
not fire. This reaches every UIKit view in the content while the wheel is turning. It can lose the pick in two ways: the touch on the wheel is
cancelled, or SwiftUI updates the picker's UIKit view and selects the bound row again.

- For it: with the modifier on, and with D60's UIKit pan, our drag never starts, the gate stays open, and the wheel turns.
- For it: the same `.disabled` is known to reach controls differently per OS. On the M8b line (open item 17 there) it made SwiftUI lay out every control
  in the content again on 27.0 and never on 17.5, as P1 (18.5 and 26.5 were not measured there).
- For it: the same gate used to end text editing in mid-drag, until D72 gave text its own rule.
- Not explained: on 17.5 our pan begins too (y = 1), so the gate flips there as well, if only for a moment, and the wheel still turns.

If it is the cause, D88's modifier hides it only for drags that start on the wheel. The gate closes for any drag, so a wheel that is still
spinning when the user drags the content somewhere else would lose its pick as well.

## 2. Options

| Option | P1 | P2 | Verdict |
|---|---|---|---|
| A. D88's modifier on by default, today's code | drags on the wheel only | yes | Not yet: §3 |
| **B. One shared probe per window, no UIKit view in the content, then on by default** | drags on the wheel only | yes | **Recommended for P2** |
| **G. Make the gate spare the wheel**, if R0 confirms the cause | yes | no | **Goes with B.** No UIKit. Designed after R0 |
| C. Keep the modifier opt-in | with it on | with it on | Fallback if B misses a criterion. D84 stays unmet by default |
| D. Another SwiftUI attach (`.gesture`, `.highPriorityGesture`) | – | – | Rejected, measured (D86): freezes Button drags, or breaks the slider and the wheel |
| E. A SwiftUI marker that the app puts on every picker | drags on the wheel only | yes | Only if a UIKit recognizer by default is refused |
| F. D60's UIKit pan for every view | yes (26.5 / 27.0, native page) | yes | Not now: accepted for two scenarios only, and it builds nothing below 26, where 18.5 fails too |

G has no design yet on purpose. On 18 and later `.disabled` is the only measured way to end a Button's press when a drag begins on it
(`DBG-s3b.md`), so it cannot simply be removed, and the fix depends on whether closing the gate or opening it again loses the pick.

## 3. What on-by-default would expose in today's code

1. **A UIKit view behind the content on 18+.** 17.x finds the window without one; 18+ still uses a zero-size `UIViewRepresentable`. Inside a nested
   ZTron view that view stopped the nested view's drags, for an unknown reason (PICKER-decline §5.1). A representable inside anything SwiftUI
   animates also turns its off-main renderer off: +0.4–0.6 ms per frame (measured for D76, `docs/claude-memory/cost-measurement-harness-facts.md`).
2. **Headers and refresh overlays.** The probe hub is in the environment of the scroll content only (`ZTronScrollView.swift:140`). A `ZTronScrollView`
   in a scaling header therefore counts as outermost and installs its own UIKit view inside the outer view's gestures: the setup of point 1.
   The opt-in has this gap today, and no test covers it.
3. **Processes without an app.** Finding the window without a UIKit view reads `UIApplication.shared`. In a unit-test process without an app that
   traps, according to the note in `ClaimHooksTrait.swift`. On by default, any package that hosts a `ZTronScrollView` in its tests would get there.
4. **App extensions on 17.x** fall back to the UIKit view, which makes a pager page in a sheet large-only. Only apps that opted in are exposed today.
5. **One recognizer per outermost view.** N carousels in a native page install N window recognizers, and each walks the superviews at every touch-down.
6. **Switching the modifier at run time rebuilds the content on 17+** (by reading, `PanGestureAdapter.swift:381-397`): the content moves between two
   branches and loses its state. SPEC S12 says the switch changes nothing else.

## 4. Design for B

- **Every view registers itself.** Each `ZTronScrollView` finds its window with a pure SwiftUI leaf (`PickerProbeHost`'s route) and adds its
  `PickerProbeHub` to a `@MainActor` registry for that window. The registry owns one passive `UIKitTouchObserverRecognizer` (`feedsCore: false`) per
  window: the first hub installs it, the last to leave removes it. A report goes to every hub of the window. That is safe for the reason in
  PICKER-decline §2: a view reads a report only through its own drag samples. The "outermost view" rule, the hub in the environment and the placement
  rule go away, and with them gaps 2 and 5.
- **Three states instead of two.** The environment value becomes unset, on or off.
  - *Unset* after the flip: the probe runs where the window is found without a UIKit view. Where it is not (no app, an extension that has seen no key
    window, windows that cannot be told apart) there is no probe, and the view behaves as it does today with the modifier off. This closes gaps 1, 3 and 4.
  - *On*: the app asked for it, so the fallback to the UIKit view stays.
  - *Off*: nothing is installed.
- **The window search reads `UIApplication.shared` only when the main bundle is an `.app`.** Today's guard looks for `.appex` only.
- **Constant structure.** The leaf sits in a `background { if enabled { … } }` that is always there, as `UIKIT-pan.md:315` does for D60. Closes gap 6.
- **Unchanged:** the attach (D86), the decline and its 45° cone, iOS 15–16 (the D31 recognizer carries the report), and views on D60's UIKit pan, whose own
  observer reports.

## 5. Stages

**Before any library code**

- **R0 · Cause of P1** (test files). A hosted unit test, so no UI lane: `Picker(.wheel)` in a `ZTronScrollView`; move its `UIPickerView` to row 2 with
  `selectRow`, which leaves the binding at 0 as in mid-spin; feed a recognized drag to the coordinator, as `SheetYieldTests` does; read `selectedRow` while
  the drag is held, and again after it ends, and count `updateUIView`. The same with a `UIDatePicker`. Controls without ZTron: `.disabled` alone, `allowsHitTesting` alone, moving
  content alone. On 17.5, 18.5, 26.5 and 27.0.
  Row 0 after a flip means SwiftUI selected the bound row again. Row 2 throughout means a cancelled touch or another cause; then two demo rows with a real
  finger decide, with y, `selectedRow` and `isUserInteractionEnabled` read during the drag.
- **E0 · Today's modifier on today's main.** `--picker`: `UIKitControlsUITests` and `MixedTopologyUITests` on 18.5, 26.5 and 27.0. They last ran there on
  2026-11-07, before D60, D91 and D101–D103 changed the attach and the coordinator. Go: row 2 of §1's table.
- **E1 · Without a UIKit view on 18+.** The same rows with `-ZTronClaimRoute sheetCheck` (DEBUG), which the probe's route already follows. Go: equal to E0.
  An OS that fails keeps the UIKit view, and B has to be reconsidered for it.

**S0 · Honest tests** (`UIKitControlsUITests.swift`, `UIKitControlsScreen.swift`)

1. `wheelPicker` reads `info` before it asserts the pick, so y is always recorded. The pick must equal native's value (2), not only exceed 0. It goes
   inside `requiredFix`, strict on 18+, so the fix announces itself; on 17.5 it stays a hard assertion.
2. `requiredFix` takes the modifier state of the launch, not of the lane. It reads `ZS_PICKER` today, so a modifier-on row in the default lane would turn into
   an expected failure without anyone noticing.
3. The three topologies run with the modifier on in the default lane too, as hard rows. The switch goes in `UIKitControlsScreen.swift`: `DemoApp.swift` already
   conflicts with the M8b line.

Done when the default lane has 0 unexpected failures on 4 OSes, and breaking the decline on purpose turns the new rows red.

**G · The gate** (only if R0 confirms it; after S0, so its rows exist). Its rows must show that a drag from a Button still does not fire it, on every OS. The M8b line has its own version of the gate, so the two
meet in that merge.

**S1 · Library, default unchanged** (§4). It can land on main before the D100 fold, because that fold goes to the M8b line
(`claude/cool-stonebraker-0015c9`), not to main. Re-run the rows when that line merges: it changes `PanCoordinator.swift`, `PanGestureAdapter.swift` and the
gate, and it does not have D72's text rule. Tests: one recognizer for N hubs, removed with the last; a hub that changes window; two windows; nested views;
a view in a header; no app; an extension; switching at run time keeps the content's `@State`. Coverage 100 % in `Gesture/UIKit`, scope gate 0.

**S2 · Measure** (§6).

**S3 · Flip** (needs the user: it changes D88). SPEC S2 / S3 / S11 / S12 / S14 and the `ZTronCapability` docs; the default-off tests of
`PickerAbsorbModifierTests` become explicit-off tests; the `requiredFix` wrappers go; an explicit-off lane replaces `--picker`, so the way out stays tested.
Items 37–39 close for the measured OSes. Real 15.0 / 16.0 wait for the M1 lane.

## 6. Go criteria

| # | Question | Go |
|---|---|---|
| E2 | Wheels with the probe: plain, nested, pager, native page, a carousel in a scaling header, a wheel in a header | pick and date equal to native, y = ox = oy = 0 |
| E3 | `MixedTopology`, `NestedPager`, `Pager`, `ButtonDrag`, `Pan` with the probe on | Same numbers as with it off |
| E4 | Cost of 1 and 20 sibling carousels: touch-down, scrolling, content that animates. Native, modifier off and B in the same interleaved batch | Total ≤ native at median and p95 (user rule). If modifier off already misses that (item 107), B also adds nothing to it. One recognizer per window |
| E5a | A wheel touched during a deceleration; a pinch from a wheel; a wheel in a sheet on our ordinary path; a spinning wheel while the content is dragged elsewhere | Equal to native, measured in the same run |
| E5b | Diagonals at 30°, 45° and 60°, slow and fast | Equal to native at 30° and 60°. 45° is recorded only: UIKit's limit depends on speed, so a fixed cone cannot match it at every speed |
| E6 | Two windows (iPad): which window is found on 18.5 / 26.5 / 27.0. Measured on 17.5 only | Right window or no probe, never a wrong window |
| E7 | Full demo UI suite on 17.5 / 18.5 / 26.5 / 27.0, preferred, `--forced` and `--uikit`; full unit suites; content bodies evaluated when the flag changes | No failure that modifier-off does not have; no content body |

A "no" sends that row back to S1, or the plan to option C. E4 needs the cost kit, which is on `claude/d100-cost107-kit`, not on main. A ZTronPages page cannot be
measured here: the package is not on this Mac.

## 7. Risks

- R0 may not confirm the gate. B still fixes P2, and with it every drag that starts on a wheel. A pick lost by other motion would then stay open as its own item.
- Apps whose users scroll by dragging from a wheel lose that. It is native behaviour, and the modifier turns it off.
- `TextEditor`, `Map` and web views keep today's behaviour: a general rule would name `UIScrollView`, which SPEC S2 forbids.

## 8. Decisions for the user

1. **Two of your rulings meet here.** D84: wheels behave natively on every OS and in every topology. D88: the UIKit recognizer stays behind a modifier that is off by
   default. B with the flip satisfies D84 and puts one passive recognizer in every app's window on 17+; C keeps D88 and leaves D84 unmet by default.
   It can wait for S2's numbers: R0, E0, E1, S0, G and S1 are useful either way.
2. After R0: correct the cause stated in SPEC S12 (line 1140) and PICKER-decline §5.
