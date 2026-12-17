# Item 128 · A drag that starts on a slider in a ZTron pager (design, ITEM128-s1, 2026-12-17)

Status: cause measured on 17.5 / 18.5 / 26.5 / 27.0, and a demo-only spike of the route below is native on all four. The library
route is **not built**. Its default use is UIKit on 17+, which SPEC S2 (amendment D88) and CLAUDE.md forbid until the user accepts it
(user rule 2026-11-03: "SPEC S2 / S16 and the CLAUDE.md non-negotiables change only after the user accepts the evaluated design").
Evidence: `docs/progress/ITEM128-s1-data/` (lanes, readouts, the demo patch). Handoff: `docs/progress/ITEM128-s1.md`.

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

## 4. The spike (demo only, `-ZTronSliderSpike`, `Demo/ZTronScrollViewDemo/Probes/SliderSpike.swift` in the patch)

One `UIGestureRecognizer` on the window. It fails at touch-down unless the touch is the only one and its hit view, or one of that view's
first four superviews, is an enabled `UISlider`. It prevents nothing, cannot be prevented, and recognizes simultaneously with everything.

- **Below 26:** `delaysTouchesBegan` and `cancelsTouchesInView`. It holds the slider's touches back until one of these happens:
  - 4 pt of travel, mostly horizontal: it recognizes, so the held touches are discarded;
  - 4 pt of travel, mostly vertical: it fails, so the slider gets the touch;
  - 150 ms pass: it fails, as UIScrollView's delay does;
  - the touch ends: it fails, so a tap reaches the slider.
- **26+:** it delays nothing. For the sequence it turns the pager's `isScrollEnabled` off, which emulates the coordinator's decline.
  The library would instead drop the drag in the coordinator, as D88 does for pickers.

| OS | spike (default lane) | native |
|----|----------------------|--------|
| 17.5 | `kD@0 kR@103 oB@134`, x −97..0, no `s+` (slider 0) | x −97..0, slider never touched |
| 18.5 | `kD@0 kR@93 oB@129`, x −99..0, no `s+` (slider 0) | x −99..0, slider never touched |
| 26.5 | `kN@0 s+@159`, x 0..0, slider ≥ 40 | x 0..0, slider 71 |
| 27.0 | `kN@0 s+@158`, x 0..0, slider ≥ 40 | x 0..0, slider 71 |

Both pager slider rows turn their strict expected failure into an unexpected pass on all four OSes, so the row now holds native's
value. The other pager rows keep their results: filler swipe, horizontal swipe on the wheel, and wheel picker / date picker (the
default lane's known items 37–39).

## 5. Proposed route (D118 if the user accepts it)

- **Where.** `Sources/ZTronScrollView/Gesture/UIKit/`, a pure core plus a UIKit shell, as D31 / D60 / D101. One recognizer per
  window, installed through D117's machinery: the leaf route (W1) on 17+, the D31 anchor on 15–16. `PickerProbeRegistry` stays
  as it is (S3 pending); the route gets a sibling registry or a second recognizer kind.
- **Members.** Only `ZTronScrollView`s whose declared axes hold `.horizontal` (pagers, carousels) join. The choice is constant per
  view, so the structure never flips (S4). A view on the sheet proxy's path (D87) stays out, because the proxy is a real
  `UIScrollView`. So does a view on D60's path: its delegate already refuses slider touches.
- **Touch-down rule.** The touch is the event's only one. Its hit view, or one of that view's first four superviews, is an enabled
  `UISlider` (the claim's `is` / `isEnabled` walk). The point lies in a member's viewport that can take a horizontal swipe there
  (D101's axis walk, `PanCoordinator.scrollsHorizontally(under:)`). Otherwise the recognizer fails at once, and the touch is delivered
  with no delay.
- **Below 26: hold and discard.** As spiked: hold the touch until 4 pt of travel (mostly horizontal: recognize and discard; mostly
  vertical: fail), until 150 ms pass (fail), or until the touch ends (fail).
- **26+: decline.** Nothing is held. The members under the touch learn that the sequence began on a slider, and a mostly horizontal
  first drag sample is declined as D88 declines a picker drag. A caught motion settles, a nested container passes over the view, no
  offset is written and the gate stays open. The slider's own pan keeps the drag.
- **Cost.** Nothing per frame. At a touch-down, a walk of at most five views and one axis walk.
- **Gates.**
  - 100 % coverage of the new files (`scripts/coverage-uikit.sh --run` lists their suites); the scope gate lists them.
  - Pure core tests: the touch-down rule, the 4 pt and 150 ms decisions, the OS split.
  - Hosted shell tests: hold, discard and fail; the decline.
  - The two rows lose their `XCTExpectFailure` on 17.5 / 18.5 / 26.5 / 27.0 in the default, `--picker`, `--forced` and `--uikit` lanes.
  - The nine suites against the base, the full unit suite on 4 OSes.
- **SPEC.** S2 amendment (UIKit on 17+ by default, scoped as above), an S12 bullet ("a drag that starts on a `Slider` in a
  horizontally scrolling view: below 26 the view's, from 26 the slider's, as natively"), S14 rows.

## 6. Options (the user's decision)

- **A, recommended: the route on by default, scoped as in §5.** The two rows hold native's value in every lane. It is a new default
  UIKit object on 17+, but only in apps that show a horizontally scrolling ZTron view, and it does no work until a touch lands on a slider.
- **B: opt-in** (for example an option of `ztronScrollUIKitPan`). The default stays the inverse of native: a documented divergence
  that the parity rule (D74) argues against.
- **C: decide it with S3** (PICKER-default-on's flip). It uses the same per-window mechanics. If S3 flips, every 17+ app already
  has one recognizer per window, and this route adds the hold-and-discard behaviour below 26 and the decline from 26.

## 7. Open

- **SDK linkage.** An app built with an SDK older than 26, running on a 26 runtime, may keep the old `UISlider` (no pan of its own).
  The route could then key on the slider having a gesture recognizer of its own (the public `gestureRecognizers`, no class match)
  instead of the OS version. Measuring it needs an older Xcode.
- **A vertical drag that starts on a slider below 26** (UIKIT-control-claim §6.1, the "control does not scroll a plain view" item):
  the route fails at 4 pt vertical, which leaves today's behaviour. Holding the touch for vertical scroll views too would cover that
  item as well. It is not in this scope.
- **`Toggle` (`UISwitch`) in a pager:** not measured; the route covers `UISlider` only.
- **Found in passing (open item 129).** On 27.0 the `Slider`'s `onEditingChanged` inside a ZTron view flips begin / end at every
  value change of a drag; native gives one begin and one end. 26.5 adds a spurious end before the begin. The value is right. It is
  not item 128.
