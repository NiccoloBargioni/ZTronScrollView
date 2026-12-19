# Item 134 · A drag that never moves the content reports no drag callbacks (design, ITEM134-s0, 2026-12-19)

Status: design, not built. Nothing was run for it; §3 says what to measure first. Build it on `claude/clever-gates-ecddbc` after
steps 1–3 of `docs/progress/wheel_picker_fixes_handoff.md` (the merge of items 131 and 132): the fix touches `PanSession.swift`
and `PanCoordinator.swift`, which both fix branches changed. Line numbers below are the item 132 branch's (`claude/item132-diagonal-offset`,
b544e9c). Oracle: native. Next free decision number at the time of writing: D122 (`git log --all`; D120 is item 131's, D121 item 132's).

## 1. The item

Open item 134 (`Orchestration.md` on `claude/item132-diagonal-offset`, found by ITEM132-s1): on the SwiftUI path a drag the pan
recognized (10 pt along the drag) but that never moves the content calls `willBeginDragging`, `willEndDragging` and
`didEndDragging` at the lift, and the phase passes through `.interacting`. Natively `UIScrollView`'s pan never began, so none of
that happens. It happens for:

- a horizontal drag on a vertical view (and the mirror), on every OS;
- since D121, a shallow diagonal that never travels 10 pt along the axis the view moves on;
- on 27.0, a drag more than 60° off a one-axis view's axis (`PanSession.offAxisCutoff`): the drag fails and never moves;
- the handoff's step 3 case follows from the last point: on 27.0 a 70° drag on a pager page whose content fits moves nothing, and
  with today's code its lift still reports the pager's drag callbacks.

D121 left these callbacks in place on purpose ("callbacks are when a drag is given", out of item 132's scope) and gave such a lift
zero velocity, so nothing flings. The user's rule applies: a difference from native is a defect to fix, not a known limit.

## 2. Today's path

- **Session.** `PanSession.handle`, `.dragging` + `.dragEnded` (`PanSession.swift:211-218`): `engaged = drag.engaged`; a waiting or
  failed drag releases from `env.presentationOffset` with `zero: !engaged`. `.cancelled` (l. 219-221) releases from `drag.current`
  with `zero: true`. Neither tells the coordinator whether the drag ever engaged.
- **Coordinator, the begin.** `.beginDragging` at the recognition only sets `pendingBegin` (`PanCoordinator.swift:541-545`): the
  delegate's `willBeginDragging` and the content gate wait for the first real movement, `.setOffset` more than 0.01 pt from the
  presentation (l. 550-553), which calls `state.beginDragging()` (phase `.interacting`, `ContentLock.disables`).
- **Coordinator, the lift.** `performRelease` (l. 609-617): `if pendingBegin { pendingBegin = false; state.beginDragging() }`,
  then `refresh?.lift(cancelled: r.zeroVelocity)` and `state.endDrag(r, …)` with `notifiesDrag` at its default `true`
  (`ReleasePipeline.swift:80`): `willEndDragging` and `didEndDragging(false)` fire, the phase goes `.tracking → .interacting →
  .idle` within the lift, and `ContentLock.disables` (`ContentGate.swift:47`, `isDragging`) is true for that frame: the content
  takes `.disabled(true)` for one frame at the lift (D11: that cancels a press in flight) and shows the disabled look for a frame
  unless the pulse knob hides it.
- **The shape wanted exists.** D60's `.settle` (l. 566-572, `UIKitPanDeclineTests.aDeclinedCatchSettlesWithoutDragCallbacks`): a
  zero-velocity release with `notifiesDrag: false`, no `beginDragging`; paging and targets still snap, an overscroll springs back,
  plain content stays.
- **The proxy path must keep its callbacks.** `proxyWillEnd` (l. 740-757) also reaches `performRelease` with `pendingBegin` still
  set when the proxy's offset never moved (the sheet took the drag). There UIKit's own pan began (`willBeginDragging` came from
  the proxy's `UIScrollView`), so the callbacks at the lift are native. Any fix keyed on `pendingBegin` alone would break that.
- **An engaged drag that could not move.** A drag that engages at an edge of a view that does not bounce writes an offset equal to
  the presentation: `pendingBegin` stays set and the callbacks come at the lift. Natively the pan began (the recognizer does not
  read the bounds), so those callbacks are right too. Same lesson: the decision is the session's engagement, not the movement.

## 3. Native: known, and to measure first

Known: `UIScrollView`'s pan begins at D121's engagement (measured for offsets on 17.5 / 18.5 / 26.5 / 27.0, design
`ITEM132-diagonal-drags.md` §2), and the delegate's drag callbacks are that pan's begin and end (SPEC S11, l. 1079). So a drag
that never engages has no drag callback, `isDragging` stays false, and SwiftUI's phase (18+ `onScrollPhaseChange`) never reads
`.interacting`. This is code-derived. Measure before building, with ITEM130-s1's kit (`docs/progress/ITEM130-s1-data/README.md`:
`trace-callbacks.patch`, demo only, on 28a527d; tags `i` / `o` + B / W / E / D / S for the controls' view and its outer, `ni` / `no`
+ T / I / D / A / Z for native's phases, `tE` the lift), one UI lane at a time under `.git/ztron-ui-lane.lock`, private clones, 17.5 /
18.5 / 26.5 / 27.0, native and ZTron:

| Row | Drag | Expected natively |
|---|---|---|
| A | 60 right, slow, on the vertical list at rest | no drag callback; phases idle → (tracking) → idle |
| B | 60 right / 8 up (never 10 along y) | as A |
| C | 27.0: 70° on the fitted pager page (the handoff's step 3 row) | 27.0: nothing moves, no callback; 17.5 / 18.5 / 26.5: the pager moves with B / W / E / D |
| D | a tap on a decelerating list (catch, no movement) | record (D60 settled a declined catch without drag callbacks) |
| E | catch, then 60 right on the vertical list; pager between pages, plain, overscrolled | record where it rests and which callbacks |
| F | at the top of a non-bouncing list, 60 down (engaged, clamped) | B / W / E: the pan began |
| G | 60 right on a `.refreshable` list while it refreshes | nothing from this touch |

Decision rule: A, B and C silent → build §4. If native reports drag callbacks in A or B, item 134 is not a defect: close it and
turn SPEC S6's open-item sentence into the measured statement, nothing built. D and E decide §4.3.

## 4. The rule (proposed D122)

### 4.1 Statement

A drag speaks its drag callbacks and enters `.interacting` only once its content starts to follow the finger (D121's engagement,
`UIScrollView`'s pan begin). A drag that never engages, still waiting at the lift or failed by the 27.0 cutoff, is a tracking
touch that ended: no `willBeginDragging`, `willEndDragging` or `didEndDragging`, phase `.tracking → .idle`, the content gate never
closes, and the refresh engines hear the lift as today. Its release still runs as today: zero velocity, a paging snap or a caught
bounce settles (with `willBeginDecelerating` / `didEndDecelerating` if it moves), plain content stays. An engaged drag whose content
could not move keeps its callbacks. The proxy path (D87) and the UIKit pan's `.settle` (D60) are unchanged.

### 4.2 Mechanics (two files, one Bool)

- `ReleaseRequest` (`PanSession.swift:71`) gains `var engaged = true`: "the content followed the finger at some point; false for the
  lift or cancel of a drag still waiting or failed (D121): no drag callbacks, no `.interacting`".
- `PanSession.handle`: `.dragEnded` passes `engaged: drag.engaged` (it already computes it); `.cancelled` passes `drag.engaged` too
  (a system gesture that takes a waiting drag: natively the pan never began). `request(_:origin:time:fallback:zero:)` gains the
  parameter. `rebase` keeps engaging at once.
- `PanCoordinator.performRelease`: `if pendingBegin { pendingBegin = false; if r.engaged { state.beginDragging() } }`, then
  `state.endDrag(r, …, notifiesDrag: r.engaged)`. `refresh?.lift(cancelled: r.zeroVelocity)` stays as it is: the engines already
  read such a lift as cancelled, and the branch's gate was green with that.
- Nothing else moves: `.settle`, `proxyWillEnd` / `proxyCancel` / `SheetRelease.request` (their requests keep `engaged == true`),
  `endPanOwnedByPinch`, the DEBUG `gatePulse` (set in `beginDragging` only). `cancelForSheetYield` closes an open drag with
  `endDragWithoutDeceleration`; the build session checks whether that speaks the end callbacks for a drag that never engaged and, if
  it does, applies the same Bool there.
- Why on the request and not on `pendingBegin`: §2's proxy and clamped-edge cases, where `pendingBegin` is still set at a lift whose
  callbacks are native.
- Rejected: emitting `.settle` from the session at such a lift. It drops `liftTime`, the lock and the caught velocity, and skips
  `refresh?.lift` (D60's settle relies on the touch end's `.endSequence` to tell the engines, which the `.dragging` phase never
  emits): more change for the same result.

### 4.3 The caught cases (rows D and E)

Default: D60's answer, a settle without drag callbacks; a paging snap or a spring-back speaks the deceleration callbacks. If row D
or E shows that natively the catch itself begins the drag (callbacks at a lift without movement), the catch is the begin: treat
`r.caughtAt != nil` as engaged in `performRelease` (one condition), and D60's `.settle` stays as it is (its touch declined the pan).

### 4.4 Readers and SPEC

- `onZTronScrollPhaseChange` / `ZTronScrollPhaseReader` see idle → tracking → idle, as native's 18+ phases in row A.
- SPEC S6 (D121 amendment, the sentence "Its drag callbacks still come at the lift … (open item 134)") becomes: "It reports no
  drag callback and never enters `.interacting`: `UIScrollView`'s pan never began (item 134, D122)". S11's delegate order gains
  "a drag whose content never starts to follow the finger (S6, D121) has no begin and no end". S12's "a drag that moves nothing … must
  leave the content interactive" gains "and ends without drag callbacks". `ITEM132-diagonal-drags.md` §4 (the lift bullet) and §7;
  `Orchestration.md` item 134 → fixed, D122 text.

## 5. Tests

Unit (`scripts/test.sh -only-testing:…`, both OS paths where the harness allows):

- `PanEngagementTests`: the release of a never-engaged lift and of a cancelled waiting drag carries `engaged == false`; an engaged
  lift `true`; a failed lift (cutoff 60, a 70° drag on a vertical view) `false`.
- New `SilentLiftTests`, on `UIKitPanDeclineTests`' pattern (`makeSide`, `ReleaseDelegate.log`, a phase log from `state.peek.phase`
  after each step or the phase reader): rows A, B, C (cutoff 60), F, a cancel, each with and without a catch (pager between pages,
  plain, overscrolled, as `aDeclinedCatchSettlesWithoutDragCallbacks`). Asserts: `dragCallbacks == []` (rows A–C, cancel), the
  phase never `.interacting`, `ContentLock.lock(…)` from the state never `disables`, `isTracking` false after, the offset unchanged
  (A–C) or snapped (caught pager); row F keeps B / W / E.
- Proxy anti-regression: `proxyBegin` then `proxyWillEnd` with no moving `proxyDidScroll` still speaks the three callbacks (find the
  existing `SheetProxyBindingTests` / coordinator row that asserts the begin at the lift; keep it).
- Refresh: a reset that arrives during a never-engaged drag retracts at the lift as today (`RefreshRetractTests`' pattern).

UI (demo, 17.5 / 18.5 / 26.5 / 27.0, one lane at a time): promote the trace patch's callback tags into the demo under a launch
argument (or keep the patch in a scratch worktree for the native comparison only). Rows: A on `PanUITests`' list (ZTron: no `i*`
tag; native: never interacting), C = the handoff's step 3 row with the callback assertion added. The nine suites of the handoff's
step 4 run in the default lane: the fix is on a release path every drag takes.

Gate: `scripts/check-uikit-scope.sh` (no `Gesture/UIKit/` file changes); the coverage gate does not apply to `PanSession.swift` /
`PanCoordinator.swift`, so the new branches are covered by the unit rows above.

## 6. Cost, risk, scope

- No per-frame work: one Bool per release.
- Risk: a delegate that counted on `willEndDragging` for a non-moving drag. The SPEC is 1:1 with `UIScrollViewDelegate`; parity wins.
- Not here: the merge itself (handoff steps 1–2), item 133 (`ITEM133-flip-reruns.md`), the pickers' decline (D84 / D88 / D117),
  item 131's arbitration.

## 7. Order

1. Handoff steps 1–3 (merge, one 60° constant, the 27.0 fitted-page row). 2. §3's measurement. 3. §4 with §5's unit rows.
4. The UI rows and the nine suites. 5. SPEC, the item 132 design, Orchestration (item 134 fixed, D122), the handoff.
