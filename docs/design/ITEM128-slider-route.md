# Items 128 and 129 · A drag that starts on a slider in a ZTron view (design, ITEM128-s1, 2026-12-17 / 18)

Status: **built (D118)**. The user, 2026-12-18: "if no pure swiftui fix is able to give native parity, I accept UIKit import with
the usual 100% test cases coverage criteria. Open Item 129 must be brought to parity". §1–§3 hold the measurements behind the
route: item 128 on 2026-12-17, item 129 on 2026-12-18. §4 covers the demo spikes v1–v4. §5 describes the route as built (SPEC S2
amendment 2026-12-18), §6 the gates, and §7 what stays open.
Evidence: `docs/progress/ITEM128-s1-data/` (lanes, readouts, demo patches). Handoff: `docs/progress/ITEM128-s1.md`.

## 1. The item

`UIKitControlsUITests`, pager topology (`-ZTronControlsWheels -ZTronControlsTopology pager`): a slow horizontal drag from 0.1 to 0.8
of page 0's `Slider` width, to the right, so page 0's pager meets its leading edge. Rows `testWheelsPagerSlider` /
`testWheelsPagerSliderAbsorbing` (the second adds `ztronScrollPickersAbsorbDrags`, which changes nothing here).

| OS | native (`--native`, pager read by UIKit KVO) | ZTron today |
|----|----------------------------------------------|-------------|
| 17.5 | the pager rubber-bands to x −97 and springs back; the slider is never touched (0) | slider 76; the pager moves 2 pt, then stops |
| 18.5 | the pager to −99 and back; the slider is never touched (0) | slider 76; the pager does not move |
| 26.5 | the slider follows (71); the pager stays at 0 | slider 0; the pager rubber-bands to −99 |
| 27.0 | the slider follows (71); the pager stays at 0 | slider 0; the pager rubber-bands to −99 |

The native pager is `ScrollView(.horizontal)` with `.scrollTargetBehavior(.paging)` (17+). Its SwiftUI preference reader is not trusted
(PICKER-s1), so the native x range comes from KVO on the `UIScrollView`'s `contentOffset` (sanity row: the filler swipe pages, 0..386).

## 2. What takes the drag (diag lanes)

The demo trace records the `Slider`'s `onEditingChanged` (`s+` / `s-`), its first value change (`sv`), the pager's
`willBeginDragging` (`oB`) and the `pan.ev` / `gate.disabled` counters (readouts in the data folder):

- **Below 26.** ZTron: `s+@0 sv@0`, then on 17.5 one drag sample reaches each pan (outer and inner), then each is cancelled
  (`ev` 2 drags, 2 cancels, `oB@52`, x −2); on 18.5 no sample reaches either pan. Native: no `s+` at all.
  Reading: a ZTron view has no delayed content touches, so UIKit hands the touch to the `UISlider` at touch-down. The tracking
  slider then stops SwiftUI's one hosting-view recognizer when it tries to begin. That recognizer carries every gesture of the
  hosting view, both pans included (UIKITPAN-s5). Natively UIScrollView's delayed touches (150 ms) keep the touch from the slider,
  the pager's pan begins, and the slider never tracks. The spike below confirms it: once the slider's touch is held back,
  SwiftUI's pan begins and is not stopped.
- **26+.** ZTron: `oB@0`: the pager's SwiftUI pan recognizes at its first sample (10 pt) and moves the page. The content gate's
  `.disabled` (`gd` 58–59) then cancels the slider before the slider's own pan begins (26.5 `s-@12` with no `s+`; 27.0 no `s+`).
  In a plain vertical view the same drag moves nothing, so the gate stays open (`pendingBegin`) and the slider's pan begins about
  15 ms after the first sample. Native: `s+@0`, and the pager never moves.

Not involved: item 47's claim (it needs `.inNativeScrollView`), D60's UIKit pan (N only), D88 / D117's probe (passive; on or off
gives the same numbers), D86's attach as such (the pan is `.simultaneousGesture`, as everywhere).

## 2b. Item 129: what the slider's `onEditingChanged` sees (2026-12-18, probe lanes e1–e4)

A demo probe (`-ZTronSliderProbe`, `Probes/SliderEventProbe.swift` in `spike-item129.patch`) logs the slider's control events (`uD`
touchDown, `uX` touchCancel, `uU` touchUp), `vT` / `vF` (a value change with `isTracking` true / false), and the began / ended /
cancelled states of the slider's own recognizers (`g0` its pan, `g1` a recognizer that begins at touch-down) and of its ancestors'
(`h…`). The rows are the plain wheels rows.

| | trace (one drag) | `onEditingChanged` |
|---|---|---|
| native 26.5 / 27.0 | `g1B` at touch-down; `g0B` with `uD`; `vT` at each change; `uU` about 385 ms after the lift | one begin, one end |
| ZTron 26.5 | `uD` at touch-down (the touch reaches the slider at once); `g0B` with `uX` (its pan cancels the touch tracking); `vF` | an end, then a begin and an end |
| ZTron 27.0 | the same | a begin and an end at every value change (`vF`) |
| native under an app ancestor `DragGesture` | the gesture recognizes; `g0B` with no `uD`; `vF` | 27.0: once per value change; 26.5: one pair |
| 17.5 / 18.5, both | no recognizer of its own; touch tracking (`uD`, `vT`) | one begin, one end |

So from 26 the slider tracks cleanly only when its touch is still held back as its own pan begins (the held touch reaches it right
then: `uD` with `g0B`), and only when no SwiftUI recognizer of its ancestors recognizes. The second condition fails natively too,
under an app's ancestor gesture, which is why the opt-out exists (§5).

## 3. Why no pure-SwiftUI fix

- **Below 26** the fix must keep a UIKit view from receiving a touch it was hit-tested for, for up to 150 ms. Nothing in SwiftUI runs
  before UIKit's hit test or delays a platform view's touches. `allowsHitTesting(false)` at rest would block every control. `.disabled`
  neither stops a tracking `UISlider` on 17.5 (the pager row applied it, `gd` 2, and the slider went on to 76) nor lifts the stop
  on SwiftUI's recognizer. An attach change (`.gesture`, `.highPriorityGesture`) keeps the same UIKit recognizer and so the same stop,
  and D86 measured that both break Buttons or nesting.
- **26+** the pan would have to leave the page still when a drag starts on a slider, yet still scroll and cancel a SwiftUI
  Button's press when a drag starts on the Button (S12). Both kinds of touch look the same to SwiftUI. Without the gate the slider's
  pan would begin, but the page would move with it: in the plain row SwiftUI's pan received 58 samples while the slider tracked. Only
  the hit view's class tells a slider from a Button, and that is UIKit.

## 4. The spikes (demo only, `-ZTronSliderSpike`)

| spike | rule | 17.5 / 18.5 pager | 26.5 / 27.0 |
|---|---|---|---|
| v1 | hold the slider's touch; at 4 pt horizontal recognize (discard). From 26 the pager's `isScrollEnabled` is switched off for the sequence | native (x −97 / −99, slider untouched) | item 128 native; item 129 not fixed |
| v2 | hold; at 4 pt horizontal recognize, discard and prevent SwiftUI's ancestor recognizers | native | item 128 native; 26.5 begin / end native, 27.0 still flips (`vF`: the discarded touch never reaches the slider) |
| v3 | hold, never recognize; SwiftUI's ancestors must wait for the hold (`shouldBeRequiredToFail`) | native | 27.0 still flips; 26.5 pager moved at the lift (SwiftUI released at the end) |
| v4 | the hold may be ended by the slider's own pan (its touch then reaches the slider as the pan begins); a block recognizes at 4 pt horizontal and prevents SwiftUI's ancestor recognizers | native | **native**: `g0B` with `uD`, `vT`, one begin / end, no ZTron sample, page still |

v4 instrumented (`v4q-27`). UIKit asked the block's `canPrevent` for SwiftUI's `UIKitResponderGestureRecognizer` on the
`_UIHostingView` (an ancestor of the slider) when that recognizer tried to begin. It asked the hold's `canBePrevented(by:)` for
the slider's `UIPanGestureRecognizer` (`view` = the `UISlider`) when the pan began. Those are the two relations the route relies
on, and both are answered from public values (`view`, `isDescendant(of:)`).

## 5. The route as built (D118; SPEC S2 amendment 2026-12-18)

The rules are in SPEC S2, the files are `Gesture/UIKit/SliderRouteCore.swift` (pure) and `Gesture/UIKit/SliderRoute.swift` (shell),
and the attach is `SliderRouteAttach` / `SliderRouteBackground` in `PanGestureAdapter.swift`. In short:

- **Members.** The outermost `ZTronScrollView` of a tree joins its window while its drags are on the SwiftUI path. It joins through
  a pure SwiftUI leaf: the window by `undoManager`, the frame by `onGeometryChange`, or a preference reader on 15 and under forced
  fallbacks. The registry keeps one entry per window; the first member installs the two recognizers and the last removes them.
- **Mode, per touch.** It is set at touch-down from the hit view's slider (the walk of five views) and the member containing the point:
  - a slider without recognizers of its own, under a tree that scrolls x there: `.discard` (v1);
  - a slider with its own: `.hold(blocks:)` (v4), with `blocks` = `ZTronControlDrags.control`;
  - anything else: `.off`, and the recognizers never receive the touch.
- **Decision** at 4 pt, shared by both recognizers (`SliderRouteSequence`). From 26 a horizontal decision also makes the views under
  the touch drop the sequence (item 47's `controlClaimed`), which its end undoes. This keeps the ZTron views still under
  `.ancestorGestures` too, where SwiftUI's samples still arrive.
- **Opt-out.** `ztronScrollUIKitPan(_:controlDrags: .ancestorGestures)` builds no block. An app's own drag gesture above the view
  then keeps seeing the drag, as above SwiftUI's `ScrollView`.

## 6. Gates (filled by the handoff)

See `docs/progress/ITEM128-s1.md` § Tests: the rows on 4 OSes and lanes, the nine suites against the base, the full unit suite, the
coverage and scope gates.

## 7. Open

- **Item 130 (new): a vertical drag that starts on a slider.** Measured with the scratch row `testDiagSliderVertical…`, 60 pt up,
  slow, from 0.1 of the slider's width:

  | | native | ZTron (with or without the route) |
  |---|---|---|
  | 17.5 | scrolls 50 | 1 |
  | 18.5 | scrolls 50 | 0 |
  | 26.5 / 27.0 | 0 (the slider's own pan takes it) | 50 |

  The route keeps today's behaviour there (the block steps aside for a vertical drag; below 26 the hold fails at 4 pt vertical).
  Extending the hold to vertical drags below 26, and the block to them from 26, is the likely fix. It needs native measurements
  away from the thumb first.
- **SDK linkage.** The mode keys on whether the slider has recognizers of its own, not on the OS. So an app built with an older SDK
  gets whichever `UISlider` its runtime gives it. Not measured with an older SDK (needs an older Xcode).
- **15.0 / 16.0** are not measured (the M1 lane). The route builds there; the leaf there is the preference reader.
- **`Toggle` (`UISwitch`)** in a pager: not measured; the route covers `UISlider` only.
- **`.ancestorGestures`** is unit-tested only: no UI row puts an app drag gesture above a slider in a ZTron view on 26+.
