# rest-expanded: `.collapse(rest: .expanded)` (Orchestration item 68, D108)

Agent rest-expanded, branch claude/d100-rest-expanded from d41c843, worktree S9/rest-expanded/w, PROGRESS in
S9/rest-expanded/PROGRESS. User ruling d76-magnified §18.11: a third rest for D100's `fittingScroll`, matching UIKit's
large title over content that fits (G0): 1:1 through the header's travel, the rubber band past it, always resting
expanded. `.bounce` stays the default.

## 1. G0b: UIKit's large title by content length (demo only)

Status: pending the UI lane (fold-ht6 holds `ui-first`; filled in when measured).

Method. The G0 page (`-ZTronShortHost uikit`, `UITableViewController`, `prefersLargeTitles`, `.always`) gains
`-ZTronG0Overflow <pt>` (after the first layout with the bar expanded, the table footer is sized so the content's own
range is `N` = that many points: `contentSize + adjustedInset.bottom − bounds + adjustedInset.top`) and a per-frame
recorder (`CADisplayLink`, demo only) from each lift: `offset − rest` and the bar height per frame until it holds still
for 10 frames (or 2.5 s), plus the settle time (the last frame more than 0.5 pt from the final offset). Configurations:
fits (3 rows), `N ≈ 20`, `N ≈ 45`, long (40 rows). Gestures (from 0.8 of the table): 300 pt held 0.3 s, 30 pt held 0.3 s,
50 pt lifted at once, a fling, and a partial collapse (26 pt) held still 1.0 s before the lift. Readout after each:
bar height and offset at rest, peak travel, smallest bar, the lift's offset and velocity, the release curve.
`ShortCollapseUITests.testG0bUIKitLargeTitleByLength` (prints `SHORT G0B` lines, asserts nothing), 27.0 and 17.5.

Table: (pending)

## 2. Design

Notation as SPEC S10: `o′` the header offset (0 at rest), `E = band + L` the travel, `N` the content's own range,
`V` the viewport height, `f` the S6 rubber band with `d = V`.

### 2.1 The rule

`.collapse(rest: .expanded)` is `.collapse` while a finger is down and `.bounce` at the lift: the travel is part of the
vertical MOTION range only while a touch holds the content (`ZTronScrollState.fittingTravelHeld`, a plain stored flag,
never published: no storage write at the touch-down or the lift, so no body, no observer, no cost there). Everything
that DRAWS or REPORTS keeps the travel (`HeaderMath.reach(_:)`, unchanged): the header's chains (lift consumed first,
`.collapse`'s picture at every `o′`), the overshoot, the indicator's range, the bottom pull's start, the backdrop tail,
`ZTronScrollGeometry.minimum/maximumContentOffset`, the snap's lift and the resize's reach. Only
`ZTronScrollState.makeZoomGeometry(_:reach:)`, the solver geometry of gestures, motions and commands, asks
`HeaderMath.reach(_:held:)`, which is `nil` for `.expanded` while nothing holds the travel. So the drawn picture is a
function of `o′` alone across the lift, and the lift itself writes nothing: only the release's motion moves the content.

### 2.2 The range during a drag (E = band + L)

The flag is set at a sequence's first event, before the coordinator reads its environment (`PanCoordinator.handle`:
`.touchDown` or the synthesized one of a `.dragChanged` from idle; `beginTracking()` too, for direct callers), so the
recognition, the baseline and every drag event see `.collapse`'s range: `o′ ∈ [−hold.top, max(N, E) + hold.bottom]`.
A drag up collapses the header 1:1 through `E` (the lift first under `.headerFollows`), past `E` rubber-bands with `f`
(`d = V`), as G0 (52 pt at 1:1, then `f`). A touch that catches the release's spring-back (D79) finds the caught
position inside the range: the drag continues 1:1 from where the content is drawn (no inverse rubber band).

### 2.3 The lift

`endDrag` and `endCaughtTouch` clear the flag first and read the vertical bounds again (`liftFittingTravel`), keeping
the drag's bounce flags (the content returns through the band, as `.bounce`'s does, also under
`scrollBounceBehavior(.basedOnSize)`: the drag bounced, so the release does). An offset in `(N, E]` (or past it) is then
out of bounds: ReleaseSolver rule 1, `bounceBack` from the lift offset seeded with the pan's last motion velocity, the
UIKit-calibrated spring `.bounce` releases with: velocity-aware, continuous in position and velocity at the lift, no
frame written by the lift itself. A fling up overshoots and comes back; a fling down hands over at the top edge as any
bounce does. The refresh's lift (`RefreshCoordinator.lift`) runs before, unchanged: a pull past the trigger opens the
hold and the release springs to it, as on `.bounce`.

Every other end of a touch goes through `endFittingHold()`: a tap, an ignored or undecided sequence (the coordinator's
end-of-sequence), a combined pan + pinch release, a sheet yield. It clears the flag and, when nothing else moves the
content (no motion, no transaction, no open resize, not tracking or zooming), springs an offset left in the travel back
into the range with the same solver (rule 1 from rest, as `endCaughtTouch`). A pinch keeps the flag while it runs
(its offsets and its bounce use the range it started with, so neither jumps at the pinch's start or settle); its end
(`.endZooming`) or its bounce's settle calls `endFittingHold()` once the pan's sequence is over too.

### 2.4 Overflow by less than the travel, long content

`0 < N < E`: while held, `.collapse`'s range `[0, E]`; at the lift the content's own `[0, N]`: an offset past `N`
springs back to `N` (the header `N / E` collapsed), one inside `[0, N]` releases as on any content (decay, the `snap:`
rules). (To be checked against G0b's `N ≈ 20 / 45` rows: if UIKit returns to expanded or snaps to collapsed there,
the lifted range changes to match, in `HeaderMath.reach(_:held:)` only.)
`N ≥ E`: the option is inert, as `.collapse` (the reach adds nothing): long content behaves as with `.bounce`.

### 2.5 `snap:` with `.expanded`

`rest:` applies with `snap: .disabled` only; any other `snap:` decides with its own positions, inside the lifted range
at the lift. Over content that fits that range is `{0}`: every snap target clamps to rest, so `.expanded` never rests
collapsed where UIKit cannot. `snapHeader(to:)`, `scroll(to:)`, `scrollTo(_:anchor:)`, `setContentOffset`,
`scrollRectToVisible` and `ZTronScrollPosition.scrollTo(edge:)` clamp into the range at rest: over content that fits
they leave the header expanded (`.collapsed` and `.bottom` included). Recommended pairing: `snap: .disabled` (the
default) over content that fits; on long content (where the option is inert) the large title's own snapping is the
header's `snap:` (G0b's long rows decide which one matches UIKit; documented then).

### 2.6 `fittingContent: .headerFollows`

`E = band + L` with the lift `L = slack · a`: the drag first raises header and content together through `L`, then the
band; the release brings both back down the same way (one chain, one curve). `.topAligned` / `.headerPinned`: `L = 0`.

### 2.7 A refresher

Pull: unchanged (the travel is below rest, the pull above). During a hold a drag up collapses 1:1 (held) and the
release springs back to the hold's rest (`o′ = −hold.top`): the indicator shows again. `endRefreshing()` while the finger
holds the header collapsed: the hold closes as under `.collapse` while held; the release then springs to the new rest.
`endRefreshing()` during the release's spring-back: the motion is retargeted into the new range by D100's R5 path
(`HeaderMath.reach` there is the drawing reach, kept), which keeps the header's place, then ends at the new rest.

### 2.8 `pull: .stretch`

The `.stretch` header shrinks from `R + L` to `R` over the first `L` points, then compresses (D75 / D100 geometry,
unchanged); the release springs back through the same picture.

### 2.9 Runtime switches (mirroring 135ca1b)

- To `.expanded` from `.collapse` at rest collapsed: the travel leaves the range: `fittingScrollChanged` clamps to rest
  in the change's animation (`withAnimation`: on the curve, the header with it, both chains consume the lift so the
  picture is continuous) or in one frame unanimated, as `.collapse → .bounce`. A viewport change during that animation
  keeps the drawn position (`HeaderMath.resizeReach` keeps the travel for `.expanded`) and `closeResize` resumes the
  rest on the clock (`resumeLatchedSwitch` covers `.expanded` too).
- To `.expanded` from `.collapse` while held, or back: the held range is the same: nothing moves; the lift follows the
  option of the moment.
- From `.expanded` to `.bounce` while held or during the spring-back: D100's latch (`keepsLiftConsumed`) keeps the
  picture; while held the drag is rebased on the change of range (`PanSession.rebase` at the drawn position, the
  coordinator's drag events while the header is or was `.expanded`): the content stays where it is drawn and
  rubber-bands from there.
- From `.bounce` to `.expanded` away from rest (held, or `.bounce`'s spring-back): a new latch,
  `HeaderMetrics.keepsBounce`, keeps `.bounce`'s picture and range (no lift consumed, no travel) until the drawn content
  is back at rest (`releaseLiftLatch()` ends both latches): the touch and its release stay `.bounce`'s, the next touch
  is `.expanded`'s. Without it the chain would start consuming the lift mid-drag (the header's top edge steps by
  `min(o′, L)` under `.headerFollows .preserve`) and the range would gain the travel under the finger.
- Any switch at rest moves nothing.

### 2.10 A viewport change or rotation mid-gesture (S7)

While held the motion range is `.collapse`'s and the resize's reach (`resizeReach`) is the travel: as under `.collapse`.
At the lift the release springs back in the committed geometry. During the spring-back a resize interrupts it at the
drawn position (the travel kept in the resize's reach, so nothing is clamped in one frame) and `closeResize` resumes the
rest on the clock (`resumeLatchedSwitch`, generalised: `.expanded`, nothing holding, an offset outside the range).

### 2.11 Inert cases, iOS 15–16

A banner (no vertical axis), a header without a band, a zero viewport, an unresolved header: `reach` is `nil` both
ways, so `.expanded` = `.bounce` there. The 15–16 path (forced lane): the same code (the flag is not storage; the
DragGesture fallback's first `.dragChanged` from idle sets it before its environment, like the synthesized touch-down);
the only difference is where a catch happens (at recognition on the fallback), which is the same for every option.

## 3. Build

- `HeaderTypes.swift`: `Rest.expanded` (DocC), `.bounce`'s text points to it; `HeaderMetrics.keepsBounce`.
- `HeaderMath.swift`: `reach(_:held:)` (`nil` for `.expanded` unheld, and under `keepsBounce`).
- `ZTronScrollState.swift`: `fittingTravelHeld`, `makeZoomGeometry` passes it, `liftFittingTravel`, `endFittingHold`,
  `beginTracking` / `endTracking`, `resumeLatchedSwitch` generalised, `resolvedHeader` keeps `keepsBounce`.
- `ReleasePipeline.swift`: `endDrag` / `endCaughtTouch` lift the travel before reading the bounds.
- `PanCoordinator.swift`: the flag at a sequence's first event; `endFittingHold` at the sequence's end, a pinch's end,
  a zoom bounce's settle; the drag rebase on a range change under `.expanded`.
- `HeaderHost.swift`: `keepsBounce` set on `.bounce → .expanded` away from rest; `releaseLiftLatch` ends it.
- `HeaderLift.swift` / `HeaderBackdropTail.swift`: `keepsBounce` = no lift consumed, no tail.
- SPEC S10: one line for `.expanded`; `.bounce`'s line points to it.
- Demo: `short.scroll` "Expanded", `-ZTronShortScroll expanded`, `-ZTronSeamFittingScroll expanded`; G0b's
  `-ZTronG0Overflow` and recorder; the ZTron page's `-ZTronShortCurve 1` recorder (release timing).

## 4. Results

(pending)
