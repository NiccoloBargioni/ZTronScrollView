# d100-build notes (2026-11-10, branch `claude/d100-fitting-scroll` from 0d796b1)

## Commits
- e4eefe1 Docs: SPEC S6/S7/S9/S10/S11 text, Orchestration D100 line, design copied to docs/design.
- 7485edd Physics: `AxisReach` in `AxisGeometry` (+ `AxisReachTests`), physics 123/123.
- 7fe2ea2 Library: the public API (`ZTronHeaderFittingScroll`, `fittingScroll:` on `withScalingHeader`) and every listed site;
  `HeaderFittingScrollStateTests` (29 tests x 2 paths, unhosted state).
- a44c8b4 Hosted suite `HeaderFittingScrollHostedTests` and the five fixes it found (below).
- (last) Docs: handoff `docs/progress/D100-build.md`, Orchestration D100 line updated.

## What the hosted suite found and fixed (a44c8b4)
1. Slow path (an inset animation: the transform is off its fast path while the drawn insets differ from the committed ones):
   `ResizeMath.intent` read the header anchor from the committed slack with the DRAWN offset. When `L` grows (a bottom
   inset or a refresh hold going away under `.headerFollows`), a collapsed header read as inside the band: a 75 pt (30 pt for
   the hold) one-frame step of the content, then a slide back. Fix: `intent(…, liftInsets:)`: the lift at the drawn insets
   when no resize is open.
2. `.uikit` hold close: the kept travel was animated on the clock after the bounds changed (header and content moved 30 pt
   and back). Now it is written unanimated in the same storage batch as the hold.
3. Backdrop tail: `.alignmentGuide(.bottom) { $0[.top] }` inside the backdrop's overlay was ignored, so the tail drew over the
   content instead of below it. Now `.frame(height: h).offset(y: h)`.
4. `withAnimation { fittingScroll = .bounce }` under `.headerFollows` was unanimated, because no transaction reached the hook.
   Fix: `AlignmentKey.fittingScroll`, so the alignment ticket changes and the hook sees the transaction.
5. `.collapse → .bounce` while collapsed (`.preserve .headerFollows`): the chain stopped consuming the lift at once, so the
   header stepped `L` (119 pt). Fix: `HeaderMetrics.keepsLiftConsumed` latch. It is set while drawn `o′ > 0` and released in
   `beginIntervention()` / the next spec change / after an unanimated clamp, once drawn `o′ ≤ 0`, where both chains agree.

## Open (not fixed in this build)
- PRE-EXISTING (control tests, not D100): on the preferred path, the first frame of the first drag after hosting draws the
  header one frame ahead of the content. The step is 4 pt with `.topAligned`; 7 pt (header behind) with `.headerFollows`.
  `controlTheFirstDragOnOverflowingBounceContentKeepsTheSeam` shows the same on overflowing `.bounce` content. It is under
  `withKnownIssue`, intermittent.
- PRE-EXISTING (D75, not D100): a `.uikit` hold reset at rest under `.headerFollows`. Content and header step 30 pt down
  together in one frame (`L` grows by `a · hold`), then the clock brings them back 60 pt. The seam holds.
  Shown by `controlAUIKitHoldResetAtRestKeepsTheFollowingSeam`, which prints the step and asserts only the seam.
- `endRefreshingWhileCollapsedMovesNothing` preferred `.followsUIKit` failed twice inside the full D100 hosted run on 27.0:
  the header was left 30 pt low, that is, the frame chain's lift carriers were stale after the bounds change. It passed when
  run alone (3 tests). Order- or load-dependent. Classify it after the full runs.
- `solveTarget` (scrollTo anchors) is not dead-zone aware: `scrollTo(id:anchor:)` while the header is inside `L` uses the band rule.
- Backdrop tail: ignores the D79 catch pin. Its leaf re-runs per frame while the offset moves (only under
  `.slideBehind(k < 1, backdrop:) + .collapse`, vertical).
- T16 (cost ≤ native) not measured: it belongs to the demo/UI step.
- `HeaderResize.lerp` of the reach takes b's reach when either side is nil.

## Demo hooks needed for the UI step (from draft §5.8)
- `ShortContentScreen` controls: `short.scroll` (bounce / collapse), `short.collapse` (compress / slide1 / slide<k>), and a
  `short.readout` leaf (progress, height, lift, stretch, o′).
- Launch arguments: `-ZTronShortScroll bounce|collapse`, `-ZTronShortCollapse compress|slide1|slide<k>`,
  `-ZTronShortRest nearest|anywhere`, `-ZTronShortSnap none|immediately|after|mid`, `-ZTronShortBounce automatic|basedOnSize|never`,
  `-ZTronShortRefresher 0|1`, `-ZTronShortBackdrop 0|1`.
- The seam lab: `-ZTronSeamFittingScroll collapse`.
- The UI tests T1–T19 (draft §6), `ShortCollapseUITests.swift`. Also T16 cost and G0 (Q11).
