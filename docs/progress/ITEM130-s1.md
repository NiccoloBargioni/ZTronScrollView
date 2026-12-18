# ITEM130-s1 handoff · 2026-12-18 · Opus 5.5 · max (side session ITEM128-s1, continued)
Status: done for item 130 (D119, the slider route in every direction), gated on 17.5 / 18.5 / 26.5 / 27.0; new open items 131,
132 (not the route's) and 133 (a PICKER-s4 test). Branch `claude/clever-gates-ecddbc` = D118's commits + 2ae22fe, 28a527d,
017ca6b and the gate record. Not pushed, not merged.

The user, in this session: "Reach parity on item 130" (D119).

## What was measured (design `docs/design/ITEM128-slider-route.md` §8)
Scratch rows `testM130…` with the slider event probe and a touch probe (`docs/progress/ITEM130-s1-data/measure-probe.patch`, on
e7b69ed), native and ZTron with D118, 17.5 / 18.5 / 26.5 / 27.0, plain / nested / pager:
- below 26 UIScrollView's pan takes a drag from a slider along an axis it scrolls (y 50 for a vertical drag, thumb or track); the
  slider gets the touch otherwise;
- from 26 the slider's own long press begins at touch-down on the thumb and fails at once on the bare track; its pan receives every
  touch. A drag from the thumb is the slider's in any direction (nothing scrolls); one from the track is the scroll views';
- after a press longer than 150 ms the touch is the slider's on every OS: nothing scrolls, no pager pages;
- near 45° UIKit's outcome is a race (60 right / 40 up: 18.5 nested scrolls 30, the other rows give it to the slider);
- ZTron with D118 differed: vertical thumb drags scrolled 50 on 26+ (the slider cancelled) and 0–1 below 26; a horizontal drag from
  the bare track stopped a pager on 26+ (D118's block took every horizontal drag: a D118 regression, fixed here); after a press
  ZTron scrolled.

## Changed
- `Sources/ZTronScrollView/Gesture/UIKit/SliderRouteCore.swift`: `.discard(scrollsX:scrollsY:)`; `holdStep` by axis;
  `sliderTakes(ownBegan:)`; `blockStep(_:sliderTakes:)`; `viewsDrop(_:mode:sliderTakes:)` (from 26 when the slider took the touch,
  below 26 when the hold fails at 4 pt); `viewsDropAtTheInterval(_:)`.
- `Sources/ZTronScrollView/Gesture/UIKit/SliderRoute.swift`: `SliderRouteOwner` (the claim's owner plus the y walk); the sequence
  reads the slider's own recognizers' `state` at the decision and drops the views once (`yieldToSlider`), also at the interval;
  both axis walks at touch-down for sliders without recognizers of their own; the block receives every routed touch, is
  continuous where it blocks and holds the touch to its end, and its reset alone ends the drop (the hold's no longer does).
- `Sources/ZTronScrollView/Gesture/PanCoordinator.swift`: `scrollsVertically(under:)`, sharing `scrolls(_:under:)` with
  `scrollsHorizontally(under:)` (unchanged behaviour).
- `Sources/ZTronScrollView/Gesture/UIKit/ZTronUIKitPanOptIn.swift`: `ZTronControlDrags` docs (from 26, a drag in any direction
  from a slider's thumb). No API change.
- Tests: `SliderRouteCoreTests` (the new rules), `SliderRouteShellTests` (both axes, the thumb test with a test recognizer whose
  state is set, the interval drop, the y walk on real coordinators); `FakeClaimOwner` gains the y walk.
- Demo: `UIKitControlsUITests` gains twelve rows (vertical and mostly vertical drags from the thumb and vertical drags from the bare
  track in plain / nested / pager, a swipe from the bare track in the pager, a press then a vertical drag from the thumb and the
  track), each asserting native's per-OS offsets, value and editing reports.
- `docs/SPEC.md`: S2 amendment (D119) and pointers in D118's; S11 `ZTronControlDrags`; S12 bullets; S14 "Sliders".
- `docs/design/ITEM128-slider-route.md` §8; `docs/progress/ITEM130-s1-data/` (readouts, the measurement patch, scripts).
- `Orchestration.md`: D119, item 130 fixed, item 131 new, status, session log.

## Decisions
- D119 (user "Reach parity on item 130"): see Orchestration. The thumb test is UIKit's own outcome (a recognizer of the slider has
  begun), read once at 4 pt, with no class match; `numberOfTouches` cannot tell (the slider's pan holds every touch).
- The mostly horizontal diagonal (60 / 40) is not asserted: UIKit's outcome there is a race; the route keeps D101's static 45°.
- A drag whose touch reached the slider at the interval is the slider's (UIScrollView never takes a touch back from a control):
  measured on all four OSes.
- The drop lasts to the touch's end: UIKit resets a recognizer about 1 ms after it ends or fails (route trace, lanes dZ-27 / dZ-175),
  and D118 undid the drop at either recognizer's reset. The block now receives every routed touch and holds it to its end
  (continuous where it blocks, possible otherwise); only its reset ends the drop. This also closes the same hole in D118's
  `.ancestorGestures` mode, which no UI row covers.
- An independent review (a fresh agent on 2ae22fe) found no bug in the single-finger paths and two ways the longer drop could
  outlive its touch, fixed in the fix round: another finger while a touch is routed (the sequence notes it; then no drop and no
  block, so a pinch stays the views'), and a removal of the recognizers mid-touch (it now ends the routed touch, as the claim's
  recognizer does). Its third finding, a double drop by the claim and the route on one view below 26 in a native page with
  `.inNativeScrollView`, re-declines a declined sequence and ends with the touch: left as is, recorded in design §8.4.

## Open
- Item 131 (new): ZTron's nested arbitration gives a 34° swipe in a pager to the vertical page; native gives it to the pager.
- Item 132 (new): a diagonal drag scrolls 2–4 pt more than native (ZTron's pan starts 10 pt along the drag, UIKit's along the
  axis); the mostly vertical slider rows assert who takes the drag below 26, not the distance.
- Item 133 (new): `PickerAbsorbModifierTests.switchingAtRunTimeKeepsTheContentsStateAndRunsNoContentBody` re-runs content bodies on
  this machine at D118's base too (Tests above); its owner is the PICKER-s4 line.
- Not measured: a touch on a slider while the content still moves (natively the touch would catch the scroll view), 15 / 16, an
  older SDK, `Toggle`.
- Cost kit not run (D100 paused); the route adds no per-frame work (the y walk runs once per touch on a slider below 26).

## Tests
Commits: 2ae22fe (the build), 28a527d (the review's fix round), 017ca6b (the coverage fix round: the recognizers branch on their
own phase). The UI gate ran on 28a527d; 017ca6b changes nothing an app runs (UIKit honours the route's state writes, so the
phase and the state agree), and its unit suites and coverage ran on it. Readouts in `docs/progress/ITEM130-s1-data/readouts/`.
- **Slider rows** (D118's six and the twelve new ones), native and ZTron, 17.5 / 18.5 / 26.5 / 27.0 (lanes v2Z / v2N, vN-27):
  18 / 18 everywhere, each equal to native. The only gap is item 132's 2 pt on the mostly vertical rows below 26 (52 against
  50; the rows assert 45-55).
- **The nine suites** (UIKitControls, MixedTopology, NestedPager, Pager, Pan, ButtonDrag, UIKitPan, Header, ControlClaim),
  default lane, against D118's gate plus the twelve rows: 27.0 110 / 1 / 17 (base 99 / 0 / 17), 17.5 125 / 0 / 3 (113 / 0 / 3),
  18.5 124 / 1 / 3 (113 / 0 / 3), 26.5 111 / 0 / 17 (99 / 0 / 17). Both reds are
  `NestedPagerUITests.testAutomaticVerticalListScrollsAndHorizontalPages` (no slider on that screen): the second swipe touched
  the pager while it still settled from the first (ox 297.5, phase 3, `pan.catch=1`), so the touch caught it. Alone under the
  lock it passed 12 / 12: 3 at 28a527d and 3 at the base e7b69ed, on 27.0 and on 18.5 (ly 144 each).
- **`UIKitControlsUITests`** in the `--picker`, `--forced` and `--uikit` lanes on 4 OSes: 43 / 43 in all 12 lanes.
- **Full unit suite** at 28a527d: 18.5 1280 / 1280; 27.0 1277 / 1280 (`AvailabilityTests.asyncOSPathScopesDoNotInterleave`, the
  known OS-path scope race of ITEM99-s1 / PICKER-s4, 3 / 3 alone); 17.5 and 26.5 1279 / 1280 (`ChromeLeafTests`' body
  counter, the known load flake, 3 / 3 alone each). 0 feedback-loop warnings.
- **Route and claim suites** (SliderRouteCore, SliderRouteShell, ControlClaimShell, ControlClaimRoute, ControlClaimDecline: 99
  tests) at 017ca6b: green on 17.5 / 18.5 / 26.5 / 27.0.
- **Coverage** (`scripts/coverage-uikit.sh --run` at 017ca6b, 27.0 with 17.5 for the forced UI run): `SliderRoute.swift` 100 %
  (lines 393 / 393, regions 250 / 250, functions 118 / 118), `SliderRouteCore.swift` 100 % (33 / 33, 42 / 42, 15 / 15),
  `ZTronUIKitPanOptIn.swift` 100 % (8 / 8, 6 / 6, 6 / 6). The gate's overall FAIL is only the inherited `ControlClaim.swift`
  99.4 % and `UIKitPanRecognizer.swift` 98.2 % (untouched, as at D118's gate). The first coverage run, at 28a527d, had
  `SliderRoute.swift` at 99.7 %: the unit suites run on 27.0, where UIKit ignores a state a shell test scripts, so the
  state-dependent branches never ran; 017ca6b fixed that.
- **`PickerAbsorbModifierTests.switchingAtRunTimeKeepsTheContentsStateAndRunsNoContentBody`** (PICKER-s4 S1) went red in the
  coverage gate's unit run on this afternoon's machine: content bodies 3 -> 4 to 7 across four flips. It is red at D118's base
  e7b69ed as well, alone and on the same simulator, in 7 of 9 runs (and at 2ae22fe / 28a527d / 017ca6b in every run alone); it
  passed in this branch's full suite and first coverage run. No view of the route changed in D119. Recorded as open item 133
  for its owner; the coverage numbers above come from a scratch copy of the gate script that reports a red unit run instead of
  aborting (the committed script is unchanged).
- **Scope** (`scripts/check-uikit-scope.sh`): 0 violations, 135 files.
- **The coordinator's build check** (lanes tZ / tN on 28a527d with the drag trace: `trace-callbacks.patch`): every ZTron drag
  callback (willBeginDragging, willEndDragging, didEndDragging, willBeginDecelerating, didEndDecelerating of the controls' view
  and its outer) and native's scroll phases (iOS 18+ `onScrollPhaseChange`) around the 18 slider rows, 26.5 and 27.0. For every
  sequence the slider takes (thumb drags in any direction, the press rows) no ZTron view reports any drag callback, during or
  after it, and native's scroll views stay idle. Where the views take the drag (track drags, the track swipe) ZTron's begin /
  end callbacks fall where native's interacting / decelerating phases do. The spike's late willBeginDragging (`kE` then `iB`,
  its `isScrollEnabled` toggle) does not happen with D118 / D119's decline.
