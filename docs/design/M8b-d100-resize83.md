# M8b D100 follow-up: item 83 (a) and (c), the header and the content through an animated resize, option change or install

Status: DESIGN ONLY (no library code changed). Track `d100-resize83-design`, branch `claude/d100-resize83` from `claude/d100-pause` (971c556), 2026-12-12.
Orchestration items 83 and 116; handoff `docs/progress/M8b-d100-seams2.md`; probes `Tests/ZTronScrollViewTests/SeamProbeTests.swift`
(`aChangeInsideAnOpenResizeClampsNoFrameEarly`: `.simultaneous` is (a), `.install` / `.installControl` are (c)).
Evidence: traces and tables in `R/d100/resize83.md` (logs `out/a27`, `out/a175`, `out/p27`, `out/p175`, `out/t27` under the scratch folder; scratch
instrumentation `RZ83` and the family probe `ResizeFamilyScratch` were never committed).

The user's bar for this item (2026-12-09 ruling, task text): during any animated resize, option change or header install / removal the drawn
header and the drawn content move together on the transaction's curve: no 60 Hz step of 0.5 of the change or more, |seam| <= 1 pt, the end
state exactly as without animation; no content body re-run (S4); a rotation mid-motion keeps the visible centre (S7); no per-frame work while
no such motion is in flight (the default path keeps the tip's cost).

## 1. Reproduction (step 1)

`SeamProbeTests` on `claude/d100-pause`, 27.0 (iPhone 18 Pro) and 17.5 (iPhone 15 Pro), both paths (`preferred`, `forcedFallback`): every row below is
identical on the four lanes (27.0 / 17.5 differ by at most 1 pt). 18.6 and 26.5 were not run (see Open).

| case | what is drawn (frame 1 = the first frame after the change) | verdict |
|---|---|---|
| (a) `.simultaneous`: `withAnimation(0.8) { width.narrow = true; fittingScroll = .bounce }` over collapsed 3 rows | content 126 -> 481 on the curve (max step 0.036 of the change); header 126 -> **305 at frame 2 (179 pt = 0.50)**, stays 305 for the whole resize, then **305 -> 481 (176 pt) in one frame at the close**; seam -179 ... +176 | D100's: needs `fittingScroll` (no travel on the tip). Not the tip's. |
| (a) the same change from mid-collapse (`o' = band/2`) | header 214 -> 393 (179 pt = 0.67) at frame 2, content on the curve | D100's |
| (a) `.animatedLater` (the change 0.3 s after the resize began) = item 83 (b) | both stay 126 until the resize closes, then both open together (seam <= 0.17) | green (b) |
| (a) control: the same option change alone, animated | header and content on the curve (seam <= 0.17) | green |
| (c) `.installControl`: `withAnimation(0.4) { headerOn = true }`, 3 rows, no resize | content 361 -> 481 in **one frame (frame 3, 1.00 of the change)**; the header is absent for 2 frames, then drawn at 481 | **the tip's too** (tip `install/rest/animatedAlone` and pause `bounce-install/rest/animatedAlone`: the same 361 -> 481 step) |
| (c) `.install` inside a resize (0.3 s in), `fittingScroll: .collapse` | content 361 -> **126 (-235 pt, 3.98 of the change) at the install frame**, header drawn at 302, seam -176 ... -162 for the rest of the resize; **ends at content 302 / offset -123, not 481 / -302** (the state ends scrolled by the lift: `o' = L`) | D100's end state and step (the tip, and the pause head with `.bounce`, keep the content on 361 -> 481 with a transient seam of -120 and end at 481) |

So: the header-follows-content mismatch of an install is pre-existing (it is a library behaviour the tip has: an install is never animated); the
`.collapse` parts of (a) and of (c) in a resize are D100's.

## 2. Trace (step 2)

Scratch instrumentation (never committed): one line per evaluation of `ContentTransform.effectValue`, `HeaderLiftBase.lift`, `HeaderStretchLiftShift.body`,
`HeaderLiveInput` construction, every state event (`dbg`), every `setHeaderMetrics`, and the sampler's drawn frame. 27.0 preferred; the forced path is the
the same in every DRAWN number below (the 15-16 path draws the header through `HeaderFallbackFrame` + `HeaderTranslation`, the same `HeaderLiveInput`); the internals (events, inputs) were read on the preferred path only.

### 2.1 (a): the first parting frame is the viewport commit of the same update

```
1.580 EV vp size 402x874 -> 241.3x874 ... wasOpen:false step:false                       (the layout pass reports the new width)
1.580 LIVE open=true anchor=collapsed follows=false p=1 fs=bounce keepsLC=false keepsB=false    (the new spec adopted WITHOUT the latch)
1.583 SLIFT l=0 base=0 consumes=false                                                    (the chain stopped consuming the lift)
1.583 LIFT L=179 (HeaderLiftBase, the host)                                              (the host's lift is the same as before: the height did not change)
1.584 CT  open=true oIn=-302 oOut=53 pad=179 pHdr=b302 band176 reach f0.50 -> curHdr reach nil
1.589 SAMPLE header=305 content=126
1.623 SAMPLE header=305 content=126     ... 1.914 content 156, header 305 ...   2.457 EV close: header input switches to follows-offset, o' = 0: header 305 -> 481
```

Why the first frame is wrong:

1. `state.headerSpec` is written in the body (`ZTronScrollView.swift:142`); `headerSpecChanged()` runs afterwards from `ContainerHooks.onChangeCompat`
   (`ZTronScrollView.swift:284`). In an update that also moves the viewport the layout pass reaches `applyViewport` first, and `resolvedHeader` adopts the new
   spec there. `resolvedHeader` keeps the D100 latches only when `fittingScroll` is unchanged (`ZTronScrollState.swift:~945`); the decision "a `.collapse -> .bounce`
   change away from rest sets `keepsLiftConsumed`" lives only in `headerSpecChanged` (`HeaderHost.swift:96-104`). The later `headerSpecChanged` finds
   `next == m.header` and returns (`HeaderHost.swift:105`): no latch, and also no `fittingScrollChanged` (no range retarget).
2. Without the latch `HeaderStretchLift.consumesLift` is false from frame 1, so the chain stops subtracting the lift `L` (consumed share 1 at the `.collapsed`
   anchor) while the lift host (`HeaderLiftBase`, evaluated per frame at the drawn size) still adds `L = 179`: header bottom `126 + 179 = 305`.
3. While the resize is open the header's input is the captured anchor (`HeaderResizeAnchor.collapsed`, p = 1: `HeaderFrameModifier.liveInput`, the open-resize branch,
   which exists for bit-stability across the unanimated commit). The content is not on the anchor: `ContentTransform` realises the intent at the drawn size from the
   presented snapshot, whose reach `HeaderResize.lerp` shrinks to none along the curve (item 83's fix), so the content opens 126 -> 481 on the curve. The header
   keeps `p = 1` for the whole resize and re-derives from the offset only at the close (the second step, +176).

(a) is therefore three defects: D-a1 the adoption of a spec change outside `headerSpecChanged` (no latch, no range work); D-a2 the open-resize header input is an
anchor that cannot express "the anchor moves with the presented range"; D-a3 the close hands the header from the anchor to the offset-follow input without a
common value (the step at the close). d100-seams2's reading (item 116: "L is the new geometry's at once", `HeaderLiftBase` reading the new alignment) is not what the trace shows: here `L` is constant (a width
change does not move the vertical slack); the lift only mismatches because the chain's consumption left.

### 2.2 (c) alone (`installControl`): the animation is evaluated once and replaced

```
1.693 EV align 0.5,0.5/0 -> 0.5,0.5/0.5 txAnim:true                                       (liftY published in the install's animation)
1.695 EV setHeaderMetrics R=240 ...   1.695 EV vp inset follows the transaction's animation
1.698 EV vp inset insets [62..] -> [302..] insetsChanged:true txAnim:true R:-1 -> 240
1.700 SLIFT l=168 base=347 ; LIFT L=299 insTop=62 oy=-62                                  (first evaluation: the animation's start values)
1.701 CT  plain=false oIn=-62 oOut=-62 insTop=62 pInsTop=302 (commit.current already 302)  content top 361
1.702 SLIFT l=179 base=179 ; LIFT L=179 insTop=302 oy=-302                                (2 ms later: the FINAL values, the animation is gone)
1.703 CT  plain=true  oIn=-302 insTop=302                                                 content top 481
1.704 SAMPLE header=nil content=361   1.714 SAMPLE header=nil content=481   (header layer absent until the 3rd frame, then at 481)
```

The inset / offset write is made in the transaction's animation (`withAnimationIfAny(follow)`, `ZTronScrollState.swift:~1165`, the safe-area-inset mechanism) and the
host's first evaluation draws the animation's start; one evaluation later (1 ms of drawn time) the same attributes are evaluated with the FINAL values and the
animation is gone. The header's metrics are published by the same write, so its layout never sees an animation either: its height goes from 0 (no metrics:
`visibleHeight` 0, layer absent) to `R` at once, at the final position (the header layer is absent for the first 2-3 drawn frames, then at 481).
Removal at rest does not show it (`remove/rest/animatedAlone` is green; a removal from collapsed steps 1.51).

### 2.4 What replaces the (c) animation (second scratch run, 27.0 preferred; storage setters logged)

```
1.539 EV vp inset follows the transaction's animation ; vp inset [62..] -> [302..] txAnim:true
1.539 SET metrics   insTop 62 -> 302   hdr false -> true     from applyViewport (batch)           (publish 1: flushes SwiftUI synchronously, 15 ms)
1.554 SET targetOffset -62 -> -302                           from writeBoth <- applyViewport (batch)  (publish 2, same batch, same withAnimationIfAny scope)
1.571 CT plain=false oIn=-62  insTop=62     (the animation's frame 0)
1.572 CT plain=true  oIn=-302 insTop=302    (1 ms later: the end; the content is drawn at 481 from the next display frame)
```

No `unanimated { }` call and no `setHeaderObscured` ran between the animated write and the replacing evaluation (both were logged: none) - the scratch guess "an unanimated write after the
follow write" is REFUTED. What the log does show: the follow write is TWO publishes of one batch (metrics, then target), and on the 27.0 Observation storage the first publish flushes SwiftUI's
transaction synchronously (`withMutation` -> `flushTransactions`; the same behaviour `setRefreshHold(_:keepingOffset:)` documents: "the transform host's body ran with the new insets and the OLD offset").
The hosts are evaluated for each publish and the second evaluation of the combined `TransformVector` attribute lands on its end values with no running animation. Why removal (also metrics then offset)
does not lose its animation is NOT isolated: spike S2 (section 7) compares the two publish sequences and the hosts' evaluations. Until S2, M-C1's mechanism is a hypothesis with two candidates
(publish order / one combined publish of the pair), not a decision.
### 2.3 (c) in a resize (`install`): the install is folded into the resize's track

```
1.835 EV setHeaderMetrics R=240 open=true
1.835 EV vp inset folded 241.3x874 insets [62..] -> [302..] o:(-0,-123)                   (unanimated; target re-resolved from the resize intent)
1.836 CT size=364 open=true oIn=-123 oOut=145 pad=271 insTop=302 pInsTop=117.6 prevInsTop=62 curInsTop=302 prevHdr=nil curHdr=b302   -> content top 126
```

`applyViewport`'s "inset-only change while a resize is open" branch (`ZTronScrollState.swift:~1121`) folds the install into the open commit: `current` takes the new insets
and header (302, `b302`), `previous` keeps the old (62, `prevHdr = nil`), the write is unanimated and the target re-resolved from the resize intent (captured before the
header existed: a centre-preserving intent, no header anchor). `ResizeMath.presented` then interpolates the insets 62 -> 302 along the RESIZE's progress (117.6 at the
install frame, which is already 0.23 into the resize) and `HeaderResize.lerp(nil, b)` returns `b` at once. So (i) the content takes 235 pt of the install in the
install frame (the inset is the resize's progress, not the install's), (ii) the header geometry (`base` 302) and the inset (117.6) disagree for the whole resize, which
puts the realised offset (145 -> -123) on a track of its own, (iii) the realised end offset is the centre rule's `-123` (`o' = L`), not the start edge: the install
needs "the start edge stays the start edge" (the unfolded inset branch has it: `ResizeMath.insetChange`, "at the start edge the content stays at the start edge"), the folded one does not.

## 3. The family (step 3): what steps, per case

Probe `ResizeFamilyScratch` (scratch, 100 cases x both paths, `R/d100/resize83.md` has the table and `out/a27.tab`): 3 resize kinds (none, width, bottom inset), each change
animated / unanimated inside the resize, alone, or 0.3 s later; starts at rest, mid-collapse, collapsed, refreshing (an open refresher hold), mid `scroll(to:)`. A row is a
STEP when the content or the header moves 0.5 of its change or more in one display frame, a SEAM when |header bottom - content top| > 1 pt on any frame. 27.0 and 17.5, preferred
and forced: identical (the only differences are 1 pt in a seam).

Steps / seams on `claude/d100-pause` (all others in the table of the notes were green: `fittingScroll` changes at rest or unanimated-alone, `behavior`, `stretchContent`, `pull`
changes in a resize, swap at rest, remove at rest in a resize, the controls):

| group | rows | what is drawn |
|---|---|---|
| option change in a resize, away from rest | `fs .collapse -> .bounce` from collapsed or mid, animated with the resize | header 179 pt step at frame 2 + 176 at the close (a) |
| the same, UNANIMATED right after the resize began | `fs-collapse-to-bounce/{mid,collapsed}/unanimatedWith` | no step, but the END STATE is wrong: content and header stay collapsed (126) 1.8 s later though the option is `.bounce` (without a resize the same change opens to 481). Same cause as D-a1 (no latch, no range work at the adoption). NEW finding (item 120) |
| `fittingContent:` change in a resize while collapsed | `fit-follows-to-top`, `fit-top-to-follows` / collapsed / animatedWith | content steps 179 pt (126 -> -53 for the whole resize, back at the close) with the header still: seam -179 / +179. D100's (`.collapse` consumes the lift; the tip has no travel). NOT traced (the scratch trace covered (a) and (c) only): hypothesis, `alignmentChanged` publishes unanimated while a resize is open (`isResizeOpen ? nil : animationInTurn`, R1-RC1-1), so the content's pad changes by the lift share at once while the header's consumption follows the anchor; M-A2's track would carry it if the alignment's `liftY` change is part of the track's `to`; to be traced in the build step |
| `fittingContent:` change in a resize at rest | `fit-*/rest/animatedWith` | content AND header step 1.00 together (481 <-> 302), seam 0. **The tip's too** (tip rows `fit-*/{rest,mid}/animatedWith`: both step 1.00): an unanimated layout change of the alignment, not a parting |
| header install, no resize | every `install/*/animatedAlone`, `unanimatedAlone` (`.collapse`, `.bounce`, long content, `.topAligned`) | content steps 1.0-4.1 of its change in one frame; header pops at its final place (c). Tip: the same (`install/rest/animatedAlone` 361 -> 481 step 1.00) |
| header install, in a resize | `install/rest/{animatedWith,animatedLater}`, `topaligned-install`, `slideBehind-install`, `install/refreshing`, `inset-install` | content steps 3.9-9.1 of the change in the install frame, seam -120 ... -240 for the rest of the resize (c); `.collapse` ends at the wrong offset (2.3). Tip: seam -120 / -81, no content step (`.bounce`-like) |
| header removal | `remove/collapsed/animatedAlone`, `bounce-remove/rest/animatedAlone`, `long-remove/rest/animatedAlone` | content steps 1.51 (126 -> 361); the header slides to 64 (seam -120 ... +298) / +-29. Tip: `remove/rest/animatedAlone` seam -120 ... 298, header to 64: pre-existing for `.bounce` |
| header swap (size change) in a resize | `swap/collapsed/animatedWith`, `swap/{rest,collapsed}/animatedLater` | header 126 -> 86 at frame 2 (seam 40), -43 / 31 later: the new `R` takes the header's layout at once while the content's inset follows the resize track. Tip `swap/rest/animatedLater` -45 (pre-existing); the collapsed rows are D100's |
| bottom-inset (safe-area) resize | `inset-fs-collapse-to-bounce/collapsed/animatedWith` | both step 1.39 together (126 -> 381, seam <= 1); `inset-install/rest/animatedWith` seam 80 |
| refresher showing | `fs-collapse-to-bounce/refreshing/animatedWith` seam 60 (header 451, content 511: the hold's 60 pt); `install/refreshing` step 9.1 | the 60 pt is the refresh hold (a seam by design under `.openGap`); the install step is (c) |
| slide-behind | `slideBehind-fs-collapse-to-bounce/collapsed/animatedWith` header step 0.60, seam -299 ... 120 | (a) with the larger travel |
| `.collapse -> .bounce` with a `scroll(to:)` in flight (`scrolling/animatedLater`) | ok | |

Not probed (open list in section 8): rotation (not hostable: a window rotation needs UIKit's transition), a finger holding the content during the change, an open lift transition
(`liftTransition`), `hold` + resize at the same time, `stretch` + `.collapse` combinations in a resize, 15-16 on a real device.

## 4. Target per case (step 4)

One rule for all of them: **the drawn header state and the drawn content state are one pure function of the same inputs on every frame**: the drawn size (the resize's progress `t`,
`ResizeMath.progress`, unclamped), the presented snapshot (content size, insets, header geometry incl. reach), the transaction's animated inputs (offset, insets) and the committed
option set. The content already is such a function (`ContentTransform.resolved(size:)`); the header is not (it takes a captured anchor, plain lift values and an unanimated install),
and the lift host already evaluates the content's function per frame for the lift only (`HeaderLiftBase`). The bar is met when the header takes the same function.

| case | content draws | header draws |
|---|---|---|
| (a) option change that moves the range inside an animated resize (`.collapse -> .bounce` from collapsed or mid) | from the old range's end (126) to the new rest (481) on the resize's curve, as now (reach lerp) | the same `o'` per frame: `p` 1 -> 0 and the consumed lift share 1 -> 0 along the same curve (the bottom edge is the content's top at every frame); the `.collapse` chain keeps consuming `L` until the content rests (`keepsLiftConsumed`), then releases |
| (a') the same change UNANIMATED during the resize | as the unanimated change without a resize (the end state 481), reached on the resize's curve like (a) (the range change is the resize's, the option is committed) | as (a) |
| (a'') a `fittingContent:` change in a resize while collapsed | from the old alignment's picture to the new on the resize's curve | the same |
| (c) install, no resize | its no-header place (361) -> its with-header place (481) on the install's curve; the inset lerps with the header's height | grows IN on the install's curve: layout height 0 -> `R` (`R + L` lifted) with its bottom edge on the content's top (`headerFollows`: top edge rising from 361 to 241 while the content falls 361 -> 481; `topAligned`: top edge at the slot's top, bottom 62 -> 302); opacity by SwiftUI's default (not specified further) |
| (c) removal, no resize | with-header place -> no-header place on the curve | shrinks out: height `R` -> 0 with the bottom edge on the content's top (the reverse) |
| (c) install / removal / swap inside an animated resize | the sum of the two motions: the resize's track (size) and the install's own track (inset, header), each on its own curve and not on the other's progress | as the content: the header's height and lift follow the install's track, its width the resize's; the end state exactly as the same change after the resize (start edge stays the start edge) |
| swap (header size change) in a resize | the inset follows the swap's curve | the layout height follows the swap's curve (not the new `R` at once) |

"Exactly as without animation" end states: install ends at `o' = 0` (start edge) for content at rest; a `.collapse -> .bounce` ends at the bounce's rest; none ends scrolled by the lift.

## 5. Mechanism

### 5.1 (a): one adoption point, the anchor on the presented track

M-A1 (cause of D-a1, small, necessary whatever else is chosen): one function `HeaderMetrics.adoptingSpec(old:next:drawnOffset:)` (the latch decision of
`headerSpecChanged`, `HeaderHost.swift:94-104`: `keepsLiftConsumed` for `.collapse -> .bounce` away from rest, `keepsBounce` for the mirror) called by BOTH
`headerSpecChanged` and `resolvedHeader` (`ZTronScrollState.swift:~945`, which keeps a latch only for an unchanged option today). The spec adopted by a viewport commit carries the
latch; the later `headerSpecChanged` then compares equal as today (no second write). The unanimated-in-a-resize end-state defect (item 120) is this same adoption: with the latch set at
the commit, `closeResize` already resumes the switch on the clock (`resumeLatchedSwitch`, item 83 (b)).

M-A2 (the header on the presented track, D-a2 / D-a3): the open-resize header input stops being a constant anchor when the anchor is not invariant across the resize.
At the commit, `applyViewport` knows both ends: the captured intent's anchor (`from`: `.collapsed`, `p = 1`, consumed 1) and the anchor of the realised target in the final geometry
(`to`: the commit's `r.offset` at the final viewport through `HeaderMath.resizeAnchor`: `.top(0)`, `p = 0`). Store `HeaderResizeTrack(from:to:)` in `ResizeCommit` (cold, `nil` when
the anchors are equal within a tolerance, which is every resize today: the input is then bit for bit as now, the D51 / D62 bit-stability premise). With a track the header's progress and
consumed share are the track's interpolation at the drawn size's progress, linear (`lerp(from, to, ResizeMath.progress(size, previous.viewport, current.viewport))`), which equals the
content's drawn `o'` because the content's `o'(t)` is linear in the same `t` (the presented snapshot is a lerp in `t`; clamp and realised offset are both linear here: verified from the
trace, `oOut` 53 -> -302 linear in the width) and the header's bottom edge is linear in `(p, consumed)`.
Two ways to get `t` into the header, both on the consumers that already take animatable data:
 - M-A2a (size-driven, 16+ only): `HeaderSlotLayout.placeSubviews` computes `t` from its own `bounds` (`LiftSpan` reconstructs the viewport from the slot, as the lift does); `HeaderStretchEffect` /
   `HeaderStretchClip` / `HeaderFadeOverlay` are `GeometryEffect`s with the size. Deterministic, curve-agnostic (springs, retargets: `progress` is unclamped like the content's). Does not exist on the 15-16
   path, whose frame modifiers (`HeaderFallbackFrame`) do not see the animated size in their body.
 - M-A2b (animatable scalar `k`, both paths): `HeaderLiveInput.effectData` gains `k`; the state publishes the track's `k: 0 -> 1` in the transaction's animation (`withAnimationIfAny(positionDriver.animationInTurn)`
   at the commit, as the inset follow does), so SwiftUI interpolates `k` with the layout's curve. Precedent: `lift` already rides `effectData` "on the layout's curve in an animated resize".
   Risk: an unanimated write of the same input (the close's re-render) must not cancel it on 27.0 (the item 83 (a) attempt 1, adopting the metrics write in the transaction's animation, changed nothing: the metrics
   publish is not the header input's animation).
 Recommended: M-A2b (one mechanism, both paths), validated by spike S1 (section 7). Fallback if S1 fails on either OS: M-A3.
M-A3 (fallback, no new per-frame work, proven by item 83 (b)): the option change of a transaction that also resizes is DEFERRED to the resize's close, as (b) is: at the commit keep the old option's
picture (`resizeReach` keeps the old travel via the latch, so the content stays collapsed with the header: both 126 as in `animatedLater`), and `closeResize` resumes the switch on the clock
(`resumeLatchedSwitch`, a `setContentOffset(animated: true)`: the existing path, seam <= 0.17, both paths, all four lanes green). Header and content move together always; the cost: the option's own
motion runs after the resize, not on its curve (0.8 s of resize, then the clock's ~0.5 s opening). That departs from "on the transaction's curve" for the OPTION part only, so it is a decision for the user
(D114, section 9) and not taken here.

At the close the header's input is the follows-offset one at `o' = 0` = the track's `to`: no common-value step (D-a3). The latch releases when the drawn content rests (`releaseLiftLatch`, already at `closeResize` /
`beginIntervention`).

### 5.2 (c): install is a track of its own, and its animation must survive the mount

M-C1 (the animation survives, alone): the follow write publishes the inset / header metrics and the offset as ONE animated update the hosts see once: either (i) the offset is published before the metrics inside the same
`withAnimationIfAny(turn)` scope so the first flush already carries the pair's end (the hosts then animate the pair from the previous drawn state), or (ii) the pair is one mutation (`ObservationStorage` / `ChannelStorage`: one `withMutation` on a
combined record, `republishTarget`'s pattern). Decided by spike S2 (the same pair with the removal's order, the one that keeps its animation). The mount of the header slot must add no unanimated publish after it (none was seen). Result:
the content's inset / offset animate on the install's curve and the header's layout height animates 0 -> `R` because the metrics publish (resting 0 -> 240) is seen in the animation.
M-C2 (the header grows with the install): `HeaderLiveInput`'s layout height is `liveHeight(width, containerHeight, natural, live)` from `live.metrics`; with `metrics == nil` it is 0 (nothing drawn). Mounted before the metrics
resolve (cost4-A already mounts the slots from the first evaluation with a header configured) and published in the install's animation, the layout interpolates 0 -> `R`, its bottom edge on the lifted content's top (`HeaderLiftHost`
adds the per-frame lift). No new view, no new per-frame leaf.
M-C3 (inside a resize: the install has its own track): the folded branch (`applyViewport`, "an inset-only change while a resize is open") is changed for a HEADER change (the header's `resting` or presence changed):
 - `previous` (and `outer`) are shifted by the change (`ResizeMath.shifted`, as a safe-area step does: "an UNANIMATED change of the model while a transition is in flight is drawn as a step of the whole drawn track"),
   so `presented()` carries no install share; the install's share is the ANIMATED insets (`plus(p.insets, animatedInsets, minus: current.insets)` is exactly that composition: with `current` = new and `previous` shifted,
   `p.insets = current.insets` and the animated inset supplies 62 -> 302 on the install's curve);
 - the header snapshot of a missing side is virtual, not `nil`: `HeaderResize.lerp(nil, b)` returns `b` at once today. Install: `previous.header` = `b` with `band 0, reach nil` shifted like the insets; removal: the mirror;
 - the intent is re-captured at the install with the start-edge rule: content at the start edge stays at the start edge (the unfolded inset branch has it; the folded one realises a centre-preserving intent captured
   before the header: the `-123` end state, section 2.3);
 - the write is made in the install's animation (`follow`), not `unanimated`, exactly as the unfolded branch.
M-C4 (swap): the same as install with both sides present: the `R` change enters through the animated insets and the layout's height animation (the header's `liveHeight` reads the committed `R`: its layout
animation must be the transaction's, the same publish rule as M-C1).

### 5.3 Why these are at the cause

(a): the header is the only drawn thing not derived from the presented snapshot while a resize is open, and the spec is adopted by a path that skips the transition's bookkeeping; M-A1 removes the second, M-A2 the first.
(c): the install is two things (a header appears, the content's inset grows) published in one animated write that a second unanimated write replaces, and in a resize it is read off the wrong track (the resize's progress);
M-C1 / M-C2 restore the animation, M-C3 gives the install a track of its own. None of them is a clamp or a per-frame correction of a symptom.

### 5.4 Alternatives and trade-offs

| alternative | trade-off | verdict |
|---|---|---|
| a per-frame translation correction `Delta(t) = contentTop(t) - headerBottom(t)` in `HeaderLiftHost` | the host already evaluates the content function per frame; but a translation cannot change the header's HEIGHT (`p` 1 -> 0 is 64 -> 240 pt of layout): the collapsed header would slide down detached and snap to full height at the close | rejected |
| seams2's suggestion: the lift host consumes the resize's reach share at the drawn size, the anchor interpolates to the new rest | the first half is not needed (here `L` is constant; the consumption left with the latch, M-A1); the second half is M-A2 | folded into M-A1 + M-A2 |
| M-A3, defer the option to the close (item 83 (b)'s mechanism) | proven, no new per-frame work, zero seam; the option's motion is not on the resize's curve | fallback, D114 |
| drop the open-resize anchor entirely: always follow the offset | the anchor is there for bit-stability of the unanimated commit (D51, D62: a 1-ulp change re-sets the frame without animation); every ordinary resize would regress | rejected |
| content follows the header (freeze the content until the header is ready) | the content is already right and is the part users read | rejected |
| install as a cross-fade / transition | an `.opacity` transition on an overlay does not move the content with the header; the content's step is the defect | not enough alone; opacity stays SwiftUI's default on top of M-C2 |

## 6. Constraints

- iOS 15-16 (forced) path: the same `HeaderLiveInput`, `ContentTransform` and `ResizeMath`; the header's frame is built from modifiers (`HeaderFallbackFrame`, `HeaderTranslation`), so M-A2a (size-driven) does
  not apply there and M-A2b (animatable `k` in `effectData`, which `HeaderTranslation` and the other effects already carry for `lift`) is the one mechanism; the install's height growth (M-C2) rides `HeaderFallbackFrame`'s
  existing `liveHeight`-equivalent frame, whose inputs change in the animated write. The forced lane rows are 1:1 with the preferred ones (the probe runs both). Real iOS 15 / 16 devices are not available here: the
  forced path on 17.5 / 27.0 is the stand-in the earlier tracks used. No look difference is accepted: any row that differs on the forced path is a defect.
- S4: nothing here re-evaluates a content body. The new inputs (`HeaderResizeTrack`, `k`) live in `ResizeCommit` / `HeaderLiveInput`, which are read by the header's leaf and the lift host only; the counters
  (`content.body`, `header.builder`) stay 0 in every probe row (the family probe records `Bodies.content`; the new hosted rows assert it, as `SeamProbeTests` rows do).
- S7 (rotation keeps the visible centre): the track is an additional header-side interpolation; the content's intent / `realize` are untouched, so the centre rule is. A rotation is a resize of both axes:
  `ResizeMath.progress` is on the axis of the larger delta, the same as the content, so the header's `t` equals the content's. The install's start-edge intent (M-C3) is only for a header change in the resize (a rotation
  carries no header change). Rotation mid-motion (an option change or install during a system rotation) is not hostable: unit-level rows on `ResizeMath` plus the UI lane (open list).
- Cost: nothing per frame while no such motion is in flight. M-A1 / M-C3 are cold (a commit); M-A2's track is `nil` unless the anchors differ (then it exists only while the resize is open: the same window the
  anchor input is read today); `k` is one more `CGFloat` in `effectData` (the five consumers' animatable pair grows by one scalar: measured by the cost batch, d100-cost78's harness, before it is accepted; no hot leaf is added; the lift host
  and the carriers are unchanged). The default path (no option change, no install, no resize) executes none of it: the `HeaderLiveInput` it builds is bit for bit the tip's. The install's animation survival (M-C1) removes a unanimated
  write; it adds none.
- `ScrollArbitration`, SPEC S2 / S16, the non-negotiables, D76 5 / 7: untouched. No UIKit, reflection or private API.

## 7. Test plan (step 4 end)

Probe rows (new `Tests/ZTronScrollViewTests/ResizeTrackTests.swift`, hosted, both paths, 27.0 and 17.5 for every row; 18.6 and 26.5 for the (a) / (c) core rows, as `SeamProbeTests` ran there):
1. `SeamProbeTests.aChangeInsideAnOpenResizeClampsNoFrameEarly`: the `withKnownIssue` of `.simultaneous` goes; `.install` / `.installControl` leave the `observed` set; both get the full assert block (content max step <= 0.25 of the change,
   header the same, `seamsWithin(0.5)`).
2. The family table of section 3 as rows (the scratch `ResizeFamilyScratch` cases, kept as a parametrized `ResizeTrackTests.family`): per case the content and the header step < 0.5 of their change, |seam| <= 1 pt except the rows that are a hold by design (documented in the row), end state equal to the unanimated
   change without a resize (final offset, content top, header bottom). Includes the UNANIMATED rows (item 120's end state).
3. `S4`: `Bodies.content` and `header.builder` unchanged across every row.
4. Unit rows: `HeaderMetrics.adoptingSpec` (one function, both callers: a viewport commit carrying a spec change sets the latch exactly as `headerSpecChanged` does); `HeaderResizeTrack` (nil when anchors are equal: the `HeaderLiveInput` of an ordinary
   resize is `==` the tip's), interpolation at `t < 0` and `t > 1` (spring overshoot, retarget), `ResizeMath.shifted` for an install's previous snapshot, the virtual header side.
5. Spike S1 (BEFORE any library change; a scratch row, 2 OSs x 2 paths, go / no-go): publish a header input scalar in the transaction's animation at the resize commit and let the close re-render it unanimated; the drawn header
   follows the scalar's curve and is not cancelled. Spike S2 for the install: the follow write's two publishes (2.4) re-ordered / combined on the removal's pattern; the content's inset and the header's layout height animate from the first frame (drawn rows 361 -> 481 with no step above 0.25 of the change).
6. The existing suites that pin D100 (the 52 hosted suites, `HeaderFittingScrollHostedTests`, `HeaderFallbackSlotTests`, `HeaderFittingResizeTests`, `HeaderFittingMotionHostedTests`, `RefreshRetractTests`) must stay green on 27.0 and 17.5, plus the known list.
7. UI rows (demo, the machine-wide UI lane): `ShortCollapseUITests`: an option toggle with a width change and a header toggle on the lab (items: `header.toggle`, the seam lab's width), asserting no `content.body` / `header.builder` and the end state; the existing `HeaderUITests` / `RefreshUITests` / `ShortCollapseUITests` / `InteractionGateUITests` on 27.0, 17.5, 27.0 forced.
8. Timing (cost.lock batch, A9 (b-prime) criteria): the default path against the tip, one config per batch, with the new `k` in `effectData`; and a resize + option-change run for the frame cost.

## 8. Open (not probed or not decided)

- Rotation (a system rotation with an option change or a header install inside it), the finger holding the content during the change, an open lift transition (`liftTransition`), a refresher hold released in the same transaction,
  `.stretch` + `.collapse` options changed in a resize, 18.6 and 26.5, real iOS 15 / 16, `.fit` headers (the natural height measured inside the install's transaction).
- Whether the install's header should fade (SwiftUI's default insertion opacity) on top of the growth: not specified; the bar is geometry.
- The `adoptingSpec` function may also have to run for `behavior` / `pull` changes (cold fields of `HeaderMetrics`): the family shows no step for them (all green), so they are listed, not changed.

## 9. Decision for the user (D114, only if S1 fails)

D114 (OPEN, proposal): if spike S1 shows that the header cannot follow the content's curve in the open resize on either OS without the cancellation risk, the option change of a transaction that also resizes
is deferred to the close (M-A3, item 83 (b)'s mechanism): the resize runs on its curve, the option's motion after it on the clock, header and content always together. Recommended default: M-A2b if S1 passes (on the curve),
M-A3 otherwise. No other decision is needed: M-A1, M-C1..C4 and the end-state fixes (items 120, 121) are defects, not options.


## 10. Build record (d100-resize83-build, 2026-12-12): where the build departs from the design, and why

The design check's verdict (go: false, F1-F10) applied. What was built, per case, and the departures:

- **(a) M-A1 only, no M-A2.** `adoptLatches` (HeaderHost.swift) is the one latch decision, called by `headerSpecChanged` and by `resolvedHeader` for a changed option. Departure: section 5.1 recommended
  M-A1 + M-A2b (header track `k`); check F1 showed the latch is read by the header chain (HeaderLift.swift consumesLift) AND the content's `resizeReach` (HeaderMath.swift), so M-A1 alone defers the
  option's motion to the resize's close (item 83 (b)'s mechanism, section 5.1's M-A3) and a header track on top would open the header while the content stays put. The build therefore IS M-A3 by construction;
  whether to keep it is the user's D114 (Orchestration item 123). M-A2 (and F3's five interleavings, F7's piecewise-linear track, F8's `.expanded` target, F9's cost) are NOT built. Result: header and content
  parted by <= 0.3 pt, steps 0.07-0.10, end state open (27.0 both paths). Section 5.1's claim that item 120's unanimated variant is the same adoption is wrong (F2): not fixed.
- **(c) alone: no fix.** M-C1's two variants were built and refuted (offset before metrics; each publish in its own animation), preferred and forced path alike: the step stays 361 -> 481 at frame 3. The mechanism
  of section 2.4 (the 27.0 synchronous flush) is therefore not the cause (the forced path has no such flush). Item 122. M-C2 (header growth) not built (depends on it).
- **(c) in a resize: M-C3 partly.** Built: the trigger is header PRESENCE (F4 (a): not `resting`), `previous` and `outer` shifted, start-edge intent re-captured for a content at the start edge, in the folded
  branch only. Not built: the animated write (needs item 122), the virtual header side (the shift keeps `HeaderResize.lerp(nil, b)` returning `b`, which draws the header at its new place from the install frame:
  seam 0), the settle-window and unfolded same-transaction branches (F4 (b), (c)), removal and swap rows, `alignmentChanged`'s track (F4 (d), F6), the lift write's track.
- Measured on 27.0 (preferred and forced): `.install` in a resize: content step 235 pt (3.98) -> 120 pt (1.0), seam -176...0 -> 0.00, end -123 -> -302. `.installControl` unchanged (1.0).
- S4 and S7: no content body path touched (only the viewport commit's metrics and the folded branch's commit bookkeeping); the rotation-mid-motion case was not run (not hostable).

## 11. Ruling D114 (user, 2026-12-13) and the alternative kept for a reopening

- Ruled: the deferral built in §10 (M-A1 alone) stays. An option change adopted inside an animated resize keeps header and
  content on the old picture for the whole resize; both open together at the close, on the clock. The user's reason: the case
  is extremely rare, and the minimal fix has no one-frame step and never parts header and content.
- Kept for a reopening (not built): M-A2, the header on the presented track (§5.1), preferred variant M-A2b (an animatable `k`
  in `HeaderLiveInput.effectData`, both paths). It needs the latch's two roles split first (the header chain vs the content's
  `resizeReach`, design check F1), so the content opens on the transaction's curve with the header within 1 pt.
- What a reopening must do first: spike S1 (§7) on 17.5 and 27.0, both paths; the five interleavings of design check F3; the
  per-frame cost against the tip (the user's rule: at or below native, item 107's kit is the instrument). Open items that touch
  it: item 120 / 121's unanimated variant (cause unproven, design check F2), item 122.
