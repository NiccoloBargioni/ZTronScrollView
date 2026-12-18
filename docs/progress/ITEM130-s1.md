# ITEM130-s1 handoff · 2026-12-18 · Opus 5.5 · max (side session ITEM128-s1, continued)
Status: done for item 130 (D119, the slider route in every direction); new open item 131 (not the route's). Branch
`claude/clever-gates-ecddbc` = D118's commits + this one. Not pushed, not merged.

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
- Not measured: a touch on a slider while the content still moves (natively the touch would catch the scroll view), 15 / 16, an
  older SDK, `Toggle`.
- Cost kit not run (D100 paused); the route adds no per-frame work (the y walk runs once per touch on a slider below 26).

## Tests
(filled at the gate)
