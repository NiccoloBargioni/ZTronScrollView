# D100-build handoff · 2026-11-10 · Opus 5.5 · workflow subagent (d100-build)
Status: partial. The library, the physics, the unhosted and hosted tests and the SPEC text are done on
`claude/d100-fitting-scroll` (from 0d796b1). Still to do: the demo page, the UI tests T1–T19, T16 cost, G0 (Q11), and the
D100 confirmation at merge (Q12).
Changed:
- Packages/ZTronScrollPhysics `AxisGeometry`: `AxisReach`, `reach`, `bounds` / `contentBounds` / `freeLength` (+ `AxisReachTests`).
- ScalingHeader:
  - `ZTronHeaderFittingScroll` and the `fittingScroll:` parameter.
  - `HeaderMath`: the reach, travel and keepTravel, the `.lead` anchor, the snap through the lift.
  - `HeaderLift.consumesLift`, which includes `keepsLiftConsumed`.
  - `HeaderSnap` and `HeaderHost` (`fittingScrollChanged`, the lift latch).
  - `HeaderBackdropTail.swift` (new, Q8 b).
- Render:
  - `ResizeMath.geometry(…, reach:)` is now required.
  - The resolve clamp uses the presented reach.
  - `intent(…, liftInsets:)`.
- State:
  - `makeZoomGeometry(_:reach:)`.
  - Content-based reach-edge and anchors.
  - `keptOffset` and the inset path use keepTravel.
  - A `fittingContent:` change keeps the travel.
  - `AlignmentKey.fittingScroll`.
  - `ZTronScrollGeometry.minimum/maximumContentOffset`.
- Refresh: the `signedPull` reach; the `.uikit` hold close writes the kept travel in the bounds' batch.
- Chrome: the indicator over the grown range (Q5); the overshoot at E.
- Tests: `HeaderFittingScrollStateTests` (29), `HeaderFittingScrollHostedTests` (9), and the `HeaderFittingContentTests`
  rig (`Setup.fittingScroll` / `refresh`, `Option.fittingScroll`).
Decisions: none new beyond D100 (Q1–Q12, skeptic changes). Build choices:
- The lift latch: a `.collapse → .bounce` change away from rest keeps the `.preserve` chain consuming until the drawn
  `o′ ≤ 0`. Without it the header steps by `L`.
- The slow path reads the header anchor's lift at the drawn insets of an inset animation. Without it a growing `L` gave a
  75 pt step.
Open:
- `endRefreshingWhileCollapsedMovesNothing` preferred `.followsUIKit`, 27.0: red in suite runs, green alone. The header is
  left 30 pt (= ΔL) low after the hold ends: the frame chain's lift carriers keep the old `L`, while `HeaderLiftHost` has the
  new one.
- Pre-existing, not D100, shown by two control tests:
  - The preferred path's first drag frame after hosting draws the header one frame off the content (4–7 pt), under
    `withKnownIssue`.
  - A `.uikit` hold reset at rest under `.headerFollows` steps content and header 30 pt together.
- `solveTarget` is not dead-zone aware. The backdrop tail ignores the D79 catch pin. `HeaderResize.lerp` takes b's reach
  when either side is nil.
Next:
1. The demo `ShortContentScreen` hooks and `ShortCollapseUITests` T1–T19. The hooks are listed in the notes folder,
   `m8b-s8-resume/d100/d100-build.md`.
2. T16 cost against native.
3. The `.followsUIKit` stale carriers above.
Tests: physics 123 / 123 (19 suites). D100 suites (state + hosted, 38 tests): 17.5 green; 27.0 green alone.
Full hosted, base 932 / 90 at 0d796b1, now 970 / 92:
- 27.0: reds are the known items 44 and 54, `anAnimatedWidthChangeAtHalfCoverKeepsTheParallax` (load), and
  `anAnimatedSafeAreaChangeMovesTheContentWithTheHeader` (load, 3 / 3 green alone), plus the `.followsUIKit` case above.
- 17.5: reds are items 44 and 54 only.
Usage: n/a (workflow subagent).
