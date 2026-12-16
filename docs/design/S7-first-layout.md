# S7 · The first layout is everything delivered in its run-loop turn (D48)

2026-10-22 · follow-up (b) of DBG-s7 (D46, `docs/progress/DBG-s7.md`, `SHEET-spike.md` §7) · proposal, no new API · handoff `docs/progress/FIRSTLAYOUT-s1.md`.

## 1. Problem

On iOS 18.x a SwiftUI sheet lays its content out at the **large** size first and at the detent size right after (pane 402×768 → 402×430; a native
`ScrollView` shows the same trail). The first layout has no centre rule (`applyViewport`: "First layout and inset-only changes: no center rule"); the second
is a viewport size change, so S7 keeps the visible centre across it: a view nobody has touched opens a medium sheet at offset (768 − 430) / 2 = 169
(`ot=169`, one `didScroll`, `vp` 376). 26.x / 27.0 lay out at the detent from the start; 17.5 reports a zero-height pane first (ignored: "before the first
layout only the insets are recorded") and then the detent size. Goal: offset 0 on 18.x, without weakening S7 for rotation, Split View, Stage Manager or the
sheet's own later resizes.

## 2. Measured (DEBUG event log, `@t<turn>+<ms>`; `-ZTronScreen scrollDisabled -ZTronSDSheet -ZTronSDMedium`, iPhone 16 Pro / 15 Pro / 18 Pro clones, host load 5–900)

| Runtime | Viewport events | Run-loop turn | Gap |
|---|---|---|---|
| 18.0 | 402×713.7 (`vp first`) → 402×375.7 (`vp size`, resize opens, closes on the first tick "never-animated", offset 169) | **same turn** (`@t0`; the `endOfTurn()` hop of D18 had not run) | 35 ms |
| 18.5 | same | same turn | 47 ms |
| 18.6 | same | same turn | 54 ms |
| 18.5 `--forced` (GeometryReader + preference path) | same two viewports, same sequence | same turn | 33 ms |
| 17.5 | 28×0 (ignored) → 393×365 (`vp first`) | same turn | 15 ms |
| 27.0 | 402×381.3 (`vp first`) | one layout | — |

In the first turn the first viewport, the content size, the second viewport and the resize watch's first tick all carry one turn id: the whole transient is one
`beforeWaiting` pass of SwiftUI, 35–54 ms of main-thread work (two layouts of 60 rows). The effect's `probe.frames` reads 1 at the first viewport, 4 at the second
and 6 at the close: it counts evaluations of the transform effect, not displayed frames, so it cannot tell "drawn" from "laid out".

## 3. Which signal marks "still the first layout"

S7 preserves what was **visible**. Nothing a scroll view receives in the run-loop turn of its first viewport is visible yet: the frame is committed when
the turn ends. A size change delivered inside that turn has no visible centre to preserve, so it is the first layout again.

| Candidate | Verdict |
|---|---|
| Same presentation transaction / animation | not observable from an `onGeometryChange` action or a preference callback; the second layout is not animated (the watch closes "never-animated") |
| Time window since the first layout | arbitrary and load dependent (35–54 ms here, more on a busy host); long enough to catch a loaded sheet it also catches a rotation commanded right after launch (every `ResizeUITests` case and every XCTest that rotates with a short sleep) |
| Offset still at its initial value ("never touched") | alone it swallows every rotation of a view the user has only looked at, which is the common case S7 exists for |
| No frame drawn yet (`probe.frames == 0`) | `frames` is an evaluation count (1 → 4 → 6 inside the turn), 0 only before the first evaluation: unusable |
| **Same run-loop turn as the first viewport** | **measured on 18.0 / 18.5 / 18.6 and 18.5 `--forced`; needs no clock; the hop already exists (D18: one `DispatchQueue.main.async`); unit-testable by calling `endOfTurn()`** |

## 4. The rule (implemented in `ZTronScrollState.applyViewport`)

- `isInFirstLayoutTurn` is set when the first non-zero viewport arrives (the D18 hop is scheduled then) and cleared by `endOfTurn()`, and by the first intervention
  (`beginIntervention()`: finger, programmatic offset or zoom command, `scrollTo`) so a view that was moved is never treated as unseen. The library's own
  `defaultScrollAnchor(_:for: .initialOffset)` write is not an intervention, and it is a parameter of that one call (`placeInitialOffset`), not state: a delegate
  callback that scrolls while the placement is delivered is a real intervention and closes the turn.
- A viewport **size** change while it is set is applied like the first layout (`continueFirstLayout`): metrics and committed geometry are replaced, no resize
  commit, no intent, no clock; the offset keeps its start edge (`ResizeMath.insetChange`, no anchor: "at the start edge stays at the start edge", else clamped to
  the new bounds); the scale starts again from what the view had before the first layout clamped it into a range that depended on a viewport that never lasted
  (`firstLayoutZoom`, then `resolveZoomLimits()` clamps it into the final range, as a first layout does: fit, fill, any viewport-relative bound); the one-time
  initial offset is evaluated again in the final geometry (`PositionDriver.firstLayoutRestarted()`), and again when content that is sized from the final viewport
  arrives later in the same turn (`setContentSize` restarts it while the turn is open); observers see the new container size. No `didScroll` when the offset did not
  move (before: one).
- A developer `.sizeChanges` anchor does not apply inside the turn (nothing visible to keep); it applies from the next turn on, as before.
- Nothing else changes: later turns take the centre rule untouched (D16–D19).
- With D55 (a) (ported 2026-12-16, item 99): on iOS 27+ the `.initialOffset` anchor stays held after the turn until the first move, as
  SwiftUI 27.0 does, so a later content-size change applies it again there; below 27 the idle rule keeps the offset.
  `firstLayoutRestarted()` clears the hold with the one-time flag, and the placement in the final geometry holds it again
  (`FirstLayoutTests.theInitialOffsetFollowsContentThatArrivesAfterTheFinalViewport` asserts both).

## 5. What it must not swallow, and why it does not

| S7 case | Why it is not in the first turn |
|---|---|
| Rotation, Split View / Slide Over, Stage Manager, fold | they need a displayed view: ≥ 1 turn after the first layout (D18's several updates per rotation are all later). Unit: same sequence one `endOfTurn()` apart takes the centre rule. UI: `ResizeUITests` 13 cases |
| A user who scrolled | touches arrive in their own turns; and `track` / any command ends the window (unit: finger or `setContentOffset` between two same-turn layouts → centre rule) |
| The sheet's own later detent changes (drag to large and back) | later turns: `testSheetMediumDisabledViewFollowsTheViewportNotTheFinger` stays, and passes with start offset 0 |
| Content-size / inset changes | unchanged code paths (D16/D19) |
| A view created while its container rotates or resizes | its first turn may carry two sizes; the first was never drawn, the final geometry wins (an improvement: no spurious half-delta) |

## 6. Failure modes

1. A runtime that delivers the transient across turns (15, 16, 17.0–17.4, 26.1–26.4 are unmeasured; 17.5, 26.0, 26.5, 27.0 deliver one size): the rule does not fire and
   today's behaviour remains (offset = half the difference). It cannot regress S7. The strict test will show it on the first runtime that does.
2. The window is "no main-queue block has run since the first layout", a proxy for "no frame was committed" (the hop is enqueued from the update pass that also commits
   the frame, so it normally runs after it). A size change delivered by a run-loop source that was queued ahead of the hop (a scene geometry update right after launch) would be
   taken for the first layout although one frame of the previous size existed. Nobody could have scrolled or looked at it (a touch ends the window), the final geometry is
   what the user sees from the next frame on, and the offset is the start edge in both. Not constructed in any measured case; accepted.
3. A `scrollTo` / `scrollPosition` write in the first turn ends the window (the held request is replayed on layout as before and the centre rule moves the moved view: not
   worse than before). Separately, re-evaluating the initial offset supersedes a held request when it moves the offset, as the first evaluation always did
   (`PositionDriver.interventionBegan`); before D48 a request held across the transient could survive because the anchor ran only once. Narrow (a held request and an
   initial anchor together, and an anchor that moves at the second layout but not at the first).
4. Content sized from the viewport that arrives after the final viewport is covered for the initial offset (point 4 of the rule). A scale the app set before the first layout
   is restored as the first layout saw it; a scale the library clamped is clamped again in the final range.
5. Unit tests that feed two viewports back to back model one turn; they call `endOfTurn()` between (`ResizeStateTests`: three of them).
6. A size that SwiftUI animates inside the first turn (the container's own animation, e.g. a banner collapsed with `withAnimation` in `onAppear`) is not handled in
   lockstep: no commit is open, so the effect re-derives the centre from the target offset at the final geometry for the animated sizes. The final state is exact (start
   edge), shrinks draw it at every frame (clamped), and growth eases the content by up to half the change while the view grows (before D48 the commit captured at the first
   size clamped it at 0). Not handled on purpose: a start-edge focus on the closed commit fixes the frames but leaves a stale focus in the commit until the next resize and
   makes the DEBUG jump monitor compare frames measured at different focus points (measured: `testUserTreeZoomedDetailStaysCentredAcrossRotation` counted a jump at the first
   rotation frame, a pure artefact of the baseline); the case needs a real in-turn animation signal, which pure SwiftUI does not give.
7. A state object that outlives its view keeps its viewport: the window never opens for it and the centre rule applies as before (the sticky intent restores the previous offset
   after a medium → large → medium cycle).

## 7. Tests

Unit (`FirstLayoutTests`, both OS paths): same-turn change = first layout (offset 0, no commit / intent / clock, no `didScroll`); the same change one `endOfTurn()`
later takes the centre rule (S7 pinned); growth and shrink; insets of the final geometry; finger / command / zoom end the window; initial `.bottom` anchor evaluated in
the final geometry and still open for a third layout; `.sizeChanges` override only after the turn; three layouts in one turn; rotation in a view's first turn; zoom at fit
settles at the final fit, a scale that was never at fit is kept; the production hop ends the turn by itself.
Existing `ResizeStateTests` keep their meaning with the turn boundary made explicit. UI: `ScrollDisabledUITests.testSheetMediumStartsAtTheTop` loses its expected failure and OS branch (offset 0, `didScroll` 0, on every runtime with detents);
`testSheetMediumInitialBottomStartsAtTheBottomOfTheDetent` (the anchor in the final geometry: 1960 then 2298 on 18.5); `testSheetMediumDisabledViewFollowsTheViewportNotTheFinger`
starts at the middle of the content now (D17's sticky intent restores a start at 0 exactly after medium → large → medium, so the old 169-based formula no longer discriminates) and uses `centre − v / 2`;
`ResizeUITests` stay green.
