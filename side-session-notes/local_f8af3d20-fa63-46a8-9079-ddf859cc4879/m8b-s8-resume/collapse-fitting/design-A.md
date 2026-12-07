# Design A (mechanism first): a header that collapses over content that fits

Requirement (user, 2026-11-09): "E se scorro verso l'alto vorrei avere la possibilità di far collassare l'header invece di
ricevere un bounce" ("When I scroll up, I'd like the option to collapse the header instead of getting a bounce").
Base: `claude/cool-stonebraker-0015c9` at 4e47af8 (read only). Proposed decision number: **D100**. The highest number in
`git log --all` and in every branch's `Orchestration.md` is D99, and the side-session notes reserve none above it.
Check again when the decision is recorded.

Notation (SPEC S10 "Geometry"): `R` is the resting height, `min` the minimum, `band = R − min` under `.compress` and `R`
under `.slideBehind` (`HeaderMetrics.band`, `ScalingHeader/HeaderTypes.swift:386`). `base = aci.top − hold.top`
(`HeaderMath.base`, `HeaderMath.swift:513-516`), `o′ = y + base`, `c_s` the zoomed content height, `V` the viewport height,
`aci` the adjusted content inset (including any refresh hold), `free = max(0, V − aci.top − aci.bottom − c_s)` (the slack,
`AxisGeometry.alignmentPadding`, `Packages/ZTronScrollPhysics/.../AxisGeometry.swift:106-110`), `a` the `.alignment`
anchor's `y`, `L = free · liftY` the D75 lift (`HeaderMath.lift`, `HeaderMath.swift:539-546`; `liftY = a` only under
`.headerFollows`, `ZTronScrollState.resolvedAlignment`, `State/ZTronScrollState.swift:640-647`).

## 0. Today, from the code

- Every offset bound comes from `AxisBounds(contentLength:viewportLength:insets:)`: `min = −aci.top`,
  `max = max(min, c_s + aci.bottom − V)` (`AxisGeometry.swift:36-43`). The state builds the bounds in
  `makeZoomGeometry` → `ResizeMath.geometry` (`ZTronScrollState.swift:691-695`, `Render/ResizeMath.swift:12-15`).
- With content that fits (`c_s + aci.top + aci.bottom ≤ V`, i.e. `c + R ≤ V` below the safe area), `max == min`, so
  `isScrollable` is false (`AxisGeometry.swift:52`). A drag up is pure overscroll past `max` and goes through the S6 rubber
  band.
- The header already reads that overscroll. With `o′ > 0`, `covered = clamp(o′, 0, band)` (`HeaderMath.swift:348-350`), so
  today the header shrinks by the rubber-banded distance during the drag and grows back with the spring. "Nothing
  collapses" means nothing stays collapsed. The default keeps this exactly as it is.
- Bounce (`BounceConfiguration.resolve`, `Packages/ZTronScrollPhysics/.../Bounce.swift:42-48`): `.automatic` bounces on an
  enabled axis, and `.basedOnSize` bounces only when `isScrollable || alwaysBounce`. A refresher forces bounce on its
  edge (`Gesture/PanCoordinator.swift:157-162`). On fitting content, `.basedOnSize` today means no rubber band at all.
- Header snap: the `.immediately` snap runs after the target behavior in the release pipeline
  (`Gesture/ReleasePipeline.swift:93-96`) through `HeaderSnapBehavior`, which exists only for `snap.mode == .immediately`
  (`ScalingHeader/HeaderSnap.swift:16-22`). It retargets a projected landing inside the open band `(0, band)` to the
  nearest position (`HeaderMath.nearestSnap`, `HeaderMath.swift:480-487`). `.afterFinishAccelerating` settles at rest
  (`HeaderSnap.swift:80-89`; called from `ReleasePipeline.swift:116` and `ZTronScrollState.swift:351`).

## 1. The effective range: the band reach

### 1.1 One rule, in the physics package

The physics package gets a new optional value on `AxisGeometry` (it is not the frozen ScrollArbitration API):

```swift
/// A minimum end bound: the end is at least `origin + length + freeShare · free(s)` (the scaling header's collapse
/// reach, D100). nil = UIScrollView bounds (default; every existing caller unchanged).
public struct AxisReach: Sendable, Equatable { public var origin, length, freeShare: CGFloat }
public var reach: AxisReach? = nil
public func bounds(at s: CGFloat) -> AxisBounds            // max = max(contentMax, origin + length + freeShare·free(s))
public func contentBounds(at s: CGFloat) -> AxisBounds     // today's bounds (no reach)
```

`free(s)` is `adjustedViewportLength − contentLength(at: s)`, clamped at 0. It is the same function as
`alignmentPadding`, so the reach's lift term is the content's own padding by construction. If D71 (on another branch)
redefines the slack, both follow it. `alignmentPadding` never reads `reach`, so the content's placement, the lift and
`ContentShapeShift` do not change.

### 1.2 The reach of a scroll view (`HeaderMath.reach(_ m: ScrollMetrics) -> AxisReach?`)

The reach is non-nil only when all of these hold: the option is `.collapse`, the header is vertical
(`HeaderMetrics.vertical`), and `band > 0`. A degenerate header (`min ≥ R`), a banner and a view without a header get
nil. Its fields, in content-offset terms:

- `origin = hold.bottom − base`: the header's rest `o′ = 0`, plus the bottom refresh hold, so a load-more hold still adds
  to the end, as it does for long content.
- `length = band`: `R − min` under `.compress`, `R` under `.slideBehind(parallax:)`, where `min` is ignored.
- `freeShare = liftY`: under `.headerFollows` the travel is `L + band` (section 4). It is 0 in the other cases.

So in `o′` the range is `[−hold.top, max(o′max_content, E)]` with `E = band + L`, and in content offsets:

```
y ∈ [ −aci.top ,  max( c_s + aci.bottom − V ,  E − base + hold.bottom ) ]
```

The option is stored in `HeaderSizing`/`HeaderMetrics` (beside `pull` and `collapse`, `HeaderSpec.swift:33-46`,
`HeaderTypes.swift:368-389`). The reach is therefore a pure function of `ScrollMetrics` plus the zoom. It is never
stored or published per frame, and no new storage channel is needed.

### 1.3 Which call sites take the reach

`ResizeMath.geometry` gets a required `reach:` argument, so the compiler lists all 49 construction sites
(`grep -rn 'ResizeMath.geometry(\|ZoomGeometry(\|AxisGeometry(\|AxisBounds(' Sources`). Each site then decides:

- **Bounds sites, which take the reach:**
  - `makeZoomGeometry`, so every pan, pinch, release and clamp gets it: `PanCoordinator.swift:141`,
    `PinchSession.swift:116/288/334`.
  - `HeaderSnap.swift:60/87`.
  - `PositionDriver.swift:136/186/235` (`scrollTo`, `setContentOffset`).
  - `TargetRegistry.swift:217`, `ScrollTargetBehavior.swift:69/126`, `ViewAlignedScrollTargetBehavior.swift:52`.
  - `RefreshCoordinator.swift:386` (`scrollToHold`) and the `.uikit` close clamp (`RefreshCoordinator.swift:418`).
  - `RefreshMath.signedPull` (`Refresh/RefreshEngine.swift:411-425`). Its bottom pull must start past the collapsed end,
    otherwise load more fires while the header collapses.
  - The resize clamp `g.clamped(o)` (`ResizeMath.swift:291`) and `insetChange` (`ResizeMath.swift:296-311`).
  - `ChromeLeaf.overshoot` (`Chrome/ChromeLeaf.swift:41-49`). It builds its `AxisGeometry` by hand, and without the reach
    the indicator would shrink as if overscrolled while the view rests collapsed.
- **Padding-only sites, which pass nil:** `ContentTransform.resolved` (`Render/ContentTransform.swift:94`),
  `ContentShape.swift:115/117`, and `setContentSize`'s `padOld`/`padNew` (`ZTronScrollState.swift:562-566`).
- **Content-bounds site, deliberately:** `ReachEdgeWatcher.distance` (`Refresh/ReachEdgeWatcher.swift:24-32`) uses
  `contentBounds`, so `onZTronScrollReachEdge(.bottom)` keeps firing at rest on content that fits, as today
  ("load the next page when the first one is short"). Open question 6.

### 1.4 Hand-over across fitting, partial fit and overflow

Let `o′max_content = max(0, c_s + aci.top + aci.bottom − V)` without holds. The end bound in `o′` is
`max(o′max_content, band + L)`, which is continuous in `c_s`:

- **Content that fits** (`o′max_content = 0`): `E = band + L`. As the content grows, `L = free · a` shrinks linearly to 0.
- **Partial fit** (`0 < o′max_content < band`, with `L = 0`): `E = band`. The content's bottom is reached before the
  header is fully collapsed, and the extra space shown below it is the reach.
- **Overflow** (`o′max_content ≥ band`): the reach no longer binds and the bounds are exactly today's.

No step occurs at either kink: `L` reaches 0 exactly where `free` does, and `max` is continuous. The reach is "engaged"
when `E − base + hold.bottom > contentMax`.

### 1.5 Content-size changes (rows, D75 transaction adoption)

`setContentSize` keeps the offset with `keptOffset` → `gNew.clamped(o)` (`ZTronScrollState.swift:554, 619-628`), and
inside `withAnimation(catchable(follow))` when the change came in an animated transaction (`ZTronScrollState.swift:596-603`,
D75/D79). With the reach in `gNew`:

- **Collapsed stays collapsed.** When the reach is engaged before or after the change, `keptOffset` maps the old offset
  through the header anchor instead of a plain clamp. It reuses `HeaderMath.resizeAnchor`/`resizeOffsetY`
  (`HeaderMath.swift:665-680`), extended by the dead zone of §4: `.top(x)`, `.lead(fraction)`, `.progress(p)` or
  `.collapsed`, realized in the new geometry and then clamped. Without this, a collapsed `.headerFollows` header whose `L`
  grew (rows removed) would partly re-expand. Under `.topAligned` and `.headerPinned`, `E = band` is constant and the
  clamp alone already keeps it.
- **Long to fitting while scrolled.** Today a shrink clamps the offset back to rest and the header expands. With
  `.collapse` the offset is clamped to `max(contentMax, E − base)`, so the header stays collapsed. This is intended and
  only happens with the option on.
- **Drawn path.** The offset write runs on the change's curve (`follow`). The header's `o′` is the animatable data of its
  slot (`HeaderLiveInput.offset`, `HeaderMath.swift:44-52`). `L` is evaluated per frame from the content's shape by the
  lift carriers (`HeaderLift.swift:160-232` and the `HeaderStretchLift*` pair at `HeaderLift.swift:236-358`). In the band
  the header's bottom is `top0 + R + L(t) − o′(t)`, the content's top term for term, so the seam holds whatever the kink
  does to `L(t)`. Past the band the content slides under the collapsed header, as long content does. No new transaction
  hook is needed: `setContentSize` already adopts the turn's animation.
- **Option change** (`.bounce` ↔ `.collapse`). This is a cold `HeaderSizing` change (the `headerSpecChanged()` path,
  like `fittingContent:`). When it leaves the offset out of the new bounds, the clamp is written in the turn's animation
  (`positionDriver.animationInTurn`, as `alignmentChanged` does at `ZTronScrollState.swift:668-689`). Unanimated, it lands
  in one frame, as native does.

## 2. Rubber band, deceleration, snap

- **Rubber band.** Nothing changes in `RubberBand.swift`. Past `max` (now the collapsed end) the pan's overscroll is
  `y − max` through S6's `f(x)` with `d = V`, and catching mid-bounce inverts it as before. With `bounces == false` the
  drag stops hard at both ends and the collapse still works inside the range, as on a UIScrollView.
- **Deceleration.** `ReleaseInput` takes `env.boundsY` (`ReleasePipeline.swift:82-85`). A fling whose natural rest lies
  past `E` decays, crosses the end and hands over to the critically damped spring (S6 "Decay that crosses an edge"), so
  the header lands collapsed with a native bounce. A release out of bounds springs back (`willDecelerate == true`).
- **Snap to the nearest end** (binding scope). `HeaderSnapBehavior.init?(state:)` (`HeaderSnap.swift:16-22`) also
  returns a behavior when the reach is engaged and `snap.mode == .disabled`, with positions `[0, 1]` and the
  `.immediately` semantics: velocity-aware on the projected landing, after the user's target behavior and before
  `willEndDragging`, so the delegate sees the snapped target (`ReleasePipeline.swift:93-98`).
  - A user `snap:` wins with its own positions and mode (`.afterFinishAccelerating` settles at rest through
    `settleHeaderSnap`).
  - The forced snap ends when the reach disengages (content longer than the band), and today's free rest returns.
  - In the partial-fit zone the forced snap also covers `(0, o′max_content)`. The rule is simple and continuous, at the
    price of mid-band rests in that zone (risk 7).
- **Snap mapping with a lift** (`.headerFollows`, §4). `HeaderMath.snapOffset(progress:)` (`HeaderMath.swift:474-477`)
  and `offset(for:)` (`HeaderMath.swift:490-497`) map progress 0 to `o′ = 0` and progress `p > 0` to `L + p·band`.
  `.height(h)` becomes `L + (R − clamp(h))` and `.collapsed` becomes `E`. `nearestSnap` works on `(0, E)` with these
  candidates. With `L = 0` this is today's mapping bit for bit.
- **`snapHeader(to:)`.** It clamps with the reach (`HeaderSnap.swift:60`), so `.collapsed` works on fitting content
  (today it is clamped to rest, a silent no-op). Before the first layout it still waits (`pendingHeaderSnap`), and the
  PA5 defect (open item 59) is unaffected.
- **Target behaviors.** Paging and view-aligned targets resolve first and are clamped to `[min, max]`. The header snap
  then retargets a landing that falls in the open band (the existing order, design M8b Q3). A `scrollTo` or
  `scrollRectToVisible` is programmatic and is not snapped, so it may rest mid-band, as with long content (risk 9).

## 3. Must-cover matrix

Common to every row:

- Content offset range: §1.2.
- `contentSize`: the measured content, unchanged.
- `adjustedContentInset`: unchanged (`aci.top = safe.top + R + ci.top + hold.top`). The header is never part of the
  content's layout (S4.1).
- `top0 = safe.top` (`HeaderMath.top0`, `HeaderMath.swift:549-554`).

In each formula, `c = clamp(o″, 0, band)` and `p = c/band`. `o″ = o′` except under `.headerFollows` (§4).

- **`.compress`.** `E = band = R − min`.
  - Live height `R − c`; laid out at `h_L = R − c` (`HeaderMath.layoutHeight`, `HeaderMath.swift:372-375`).
  - Frame `(0, top0, W, R − c)`; `progress = p`; `stretch = g` under `.stretch`.
  - `obscuredDelta = −c` in the band (`HeaderMath.swift:576-591`).
  - Collapsed: the header is `min` tall at `top0`, and the content's top is at `top0 + min` (`.topAligned`). Past `E`
    the rubber band moves the content under the minimum header, as past any band.
- **`.slideBehind(parallax: 1)`.** `E = R` (`min` ignored, `collapsedHeight` 0, `HeaderTypes.swift:389`).
  - `h_L = R`; the header is translated by `−c` (`HeaderMath.collapseTranslation`, `HeaderMath.swift:378-391`).
  - Visible height `h_v = R − c`; `progress = c/R`.
  - Collapsed: the header lies entirely above `top0` and is clipped at the scroll view's frame, and the content's top is
    at `top0`. Nothing new is drawn.
- **`.slideBehind(parallax: k)`, `0 ≤ k < 1`.** As above with translation `−k·c`. Collapsed, the header occupies
  `[top0 − kR, top0 + (1 − k)R]`, and the content starting at `top0` covers it from the top.
  - With long content the content covers the header entirely.
  - With content that fits, a content shorter than `(1 − k)R` leaves the header's lower part showing below the content.
    The backdrop fills only the content's frame (`ZTronScrollView.swift:145-149`).
  - Proposal: under an engaged reach, the backdrop (when non-nil) extends from the content's bottom to the viewport's
    bottom. A small leaf in the same `.background` reads the metrics channel (cold: it changes with `free`, `E` and the
    insets) and sets the extra height. The view structure is unchanged, and no content body runs.
  - With `backdrop: nil` the header shows through, as already documented ("the content must paint its background").
  - Open question 7.
- **Snap with `.slideBehind`.** Positions are covered fractions, as today (D68). The ends are `o′ = 0` and `o′ = R`.
- **`fittingContent:`.** See §4 for the full rules.
  - `.topAligned` (`liftY = 0`): `E = band`.
  - `.headerPinned` (`liftY = 0`, content `pad = free·a`): `E = band`; the gap `pad` between header and content stays
    constant through the collapse.
  - `.headerFollows`: `E = band + L`, the lift being consumed first.
- **`pull: .stretch`.** Unchanged for `o′ < 0`: the D69 scale `s = (h_L + g)/h_L`, with `.stretch` able to pull because
  the axis bounces (§6).
  - `.stretch` + `.headerFollows` keeps its built geometry at `o′ − L` (`HeaderLiveInput.at(offset:)` and `lifted`,
    `HeaderMath.swift:135-163`): the header is `R + L` at rest and shrinks by its grown `L` over the first `L` points,
    then compresses. Its `E = L + band` makes that whole travel reachable. Before this design the travel ended at
    `o′ = 0`, so the header could never compress outside a rubber band.
- **`stretchContent:` (D76).** No new rule.
  - `.keepTextSize`: laid out at `grownSize(W, R − c, g_l)`. Under `.headerFollows` at rest `g_l = L` shrinks to 0 over
    the first `L` points of the collapse, so the stack relayouts at a smaller size per frame. This is a header-only
    layout pass, as during a pull today.
  - `.keepTextMagnified`: scaled by `(h_L + g + L)/h_L`, so 1 once `o′ ≥ L`. Its M8b-s9 crisp path gates on
    `g_s > 0`, so it would also run during the first `L` points of a collapse (risk 5).
- **Refresher.** See §5. The top base, gap and overlay are unchanged (`HeaderMath.refreshTop`, `HeaderMath.swift:563-569`).
- **Snap options.** See §2: `.disabled` becomes a forced `[0, 1]` `.immediately` while engaged, and the user's
  `.immediately(at:)` or `.afterFinishAccelerating(at:)` wins with their positions.
- **`scrollBounceBehavior` and `canFollow`.** See §6.
- **`ZTronScrollGeometry`** (`State/ZTronScrollGeometry.swift`).
  - `contentSize` = the measured content (line 21) and `contentInsets` = `aci` (line 23) stay honest.
  - The offset may rest beyond `contentSize.h + contentInsets.bottom − containerSize.h` by up to `E − base + hold.bottom`
    minus that value. Readers that compute the end from the native formula see a collapsed fitting view as
    "overscrolled". Folding the reach into the reported `contentInsets.bottom` is the alternative, at the price of
    `contentInsets != state.adjustedContentInset` (open question 5).
  - `header` (lines 39-56) applies §4's `o″`, and `lift = L − clamp(o′, 0, L)` under `.preserve` `.headerFollows`
    (today `L`).
  - `visibleRect` and `bounds` are unchanged formulas.

## 4. `fittingContent:` and the lift L while the header collapses

- **`.topAligned`.** Content top = header bottom = `top0 + R − c`. Nothing to recompute.
- **`.headerPinned`.** Header pinned at `top0`. The content sits at `pad = free·a` below it and moves up rigidly. The gap
  stays `pad` through the collapse. Collapsed: header `min`, the gap, the content, the background. `L` is 0, so there is
  no lift, and `free` is not recomputed: it depends on `R` through `aci.top`, never on the live height (S10 Placement,
  `HeaderMath.lift` at the committed metrics).
- **`.headerFollows`.** This is the question "does L shrink?". The committed `L` stays (the slack is a function of `R`,
  not of the live height). What the lift draws is consumed first, then the band compresses:
  - `o″ = o′ − clamp(o′, 0, L)` and `lift_drawn = L − clamp(o′, 0, L)`.
  - For `0 ≤ o′ ≤ L`, header and content move up together, rigidly: the header keeps `R` and its top goes from
    `top0 + L` to `top0`.
  - For `o′ > L`, the header is at `top0` and compresses by `o′ − L`.
  - `E = L + band`. Collapsed, it looks like long content collapsed: header `min` at `top0`, content right below it, and
    the background `2L` below the content.
  - Why this and not "compress in place". Compressing in place gives `E = band` with the collapsed header floating `L`
    below the safe area: a `min`-tall bar mid-screen on centred content with a large slack. It also disagrees with the
    built `.stretch` `.headerFollows` geometry, which already consumes `L` before compressing. Open question 2 keeps the
    alternative.
  - The mapping is identical to the built `.stretch` case's `o′ − L` once `o′ ≥ 0`, which lets `.preserve` reuse the
    same machinery:
    - The two lift carriers (`HeaderStretchLiftBase`/`HeaderStretchLiftShift`, `HeaderLift.swift:254-358`) hand the
      per-frame `L` to the header's frame chain as a plain input.
    - `HeaderStretchLift.applies` (`HeaderLift.swift:244-247`) becomes "vertical and (`.stretch`, or `.preserve` with the
      reach engaged)".
    - `HeaderLiveInput.lifted`/`relifted`/`at(offset:)` (`HeaderMath.swift:135-185`) get a `.preserve` branch:
      `o2 = o − clamp(o, 0, lift)`, `translation = HeaderMath.translation(o: o2) − clamp(o, 0, lift)`, and `stretch` stays
      0.
    - The slot's `HeaderLiftHost` (`HeaderLift.swift:160-232`) keeps moving the slot down by the exact per-frame `L`.
    - Bottom edge `= L − clamp(o′, 0, L) + R − clamp(o′ − L, 0, band)` = the content's top, term for term, in the band.
  - For `o′ < 0` (a pull) `o2 = o` and the translation is today's: the `.openGap` and `.followContent` pulls are
    unchanged.
  - `obscuredDelta` (`HeaderMath.swift:576-591`) and `ZTronScrollGeometry.header` get the same branch (today they special
    case only `.stretch` with `l > 0`).
- **What the content does.** Always the same: it moves up by `o′` (its transform's offset), and its alignment padding
  (`free·a`) is untouched, because `alignmentPadding` ignores the reach. The content never resizes, its proposal never
  changes, and no body runs.

## 5. The refresher

- **Pull down at the top: as today.** `min = −aci.top`, the pull is `o′ < 0`, and the indicator's base and placement are
  unchanged (`refreshTop`, S9/S10 "Refresh with the header").
- **From a collapsed fitting header.** A drag down first travels the band inside the bounds, 1:1: the header expands
  (and under `.headerFollows` the block rides back down by `L`). Only past rest does the rubber band and the trigger start.
  This is exactly what long content does, because the band is part of the scroll range.
  - A fling down from collapsed decays through the band and bounces at the top (a short `.stretch` growth under
    `.stretch`), but does not refresh: the trigger is a drag threshold (`.whilePulling`/`.onRelease`), not a fling, as
    with UIRefreshControl.
- **While refreshing.** The user can drag up out of the hold. The content passes `o′ = 0` and collapses the header inside
  the band, which is "scroll away and back" (S9). The hold's indicator goes with the content's edge (open item 19 rule).
  On `endRefreshing` while collapsed, `closeHold`'s inset rule leaves a scrolled-away view still
  (`RefreshCoordinator.swift:400-425`). The reach's end does not move, because `base` excludes `hold.top`.
- **Bottom (load more).** The pull starts past the collapsed end (`RefreshMath.signedPull` with the reach, §1.3), and a
  bottom hold adds `hold.bottom` to the end (`AxisReach.origin`).
- **Bounce.** A refresher still forces bounce on its edge (`PanCoordinator.swift:157-162`). Nothing changes.

## 6. `scrollBounceBehavior` and `canFollow`

- `env.boundsY` comes from `makeZoomGeometry` (`PanCoordinator.swift:141-156`), so with an engaged reach
  `boundsY.isScrollable` is true. Then:
  - `.automatic`: bounces, as today (the axis is enabled).
  - `.always`: bounces.
  - `.basedOnSize`: bounces at both ends, because the view now has a scroll range.
  - `bounces = false`: no rubber band anywhere. The collapse and the snap still work inside the range.
- Recommendation: treat the reach as part of the scroll range. A UIScrollView whose range is extended (by inset or size)
  bounces under `.basedOnSize` semantics, and the user opted into movement.
  - The alternative (`isScrollable` from `contentBounds`) keeps `.basedOnSize` rigid: the collapse works with hard stops,
    and a `.stretch` pull is lost.
  - The default `.bounce` path is untouched either way, because the reach is nil: today's "fitting content does not bounce
    under `.basedOnSize`" survives.
  - Open question 4.
- The DEBUG note "`.stretch` on a view whose vertical axis cannot bounce" must read the same resolved bounce.
- **`canFollow`** (`Gesture/ArbitrationParticipant.swift:44-79`, `canScroll` on `env.boundsY`). An inner view with an
  engaged reach can follow an upward finger until collapsed and a downward one until expanded. In a vertical ZTronPages
  pager, the page first collapses its header and then pages, as long content scrolls to its end first. `ScrollArbitration`
  is not touched (S16): only the inner's bounds answer differs. `.innerWhenZoomed`, `.inner`, `.outer` and `.custom` are
  unaffected (`.custom` receives `canFollow` from the same test).

## 7. Rotation (S7), keyboard, zoom

- **Rotation and resize.**
  - The intent captures the header anchor (`HeaderMath.resizeAnchor`, `HeaderMath.swift:665-670`). `HeaderResize`
    (`HeaderMath.swift:6-15`, lerped with the drawn geometry) gains `lead` (the `L` of the snapshot, the dead zone of §4)
    and `reach` (on or off, with `freeShare`).
  - Anchors: `.top(x)` at or above rest, `.lead(x/L)` in the dead zone, `.progress((x − L)/band)` in the band,
    `.collapsed` at `x ≥ E`.
  - `resizeOffsetY(.collapsed)` becomes `max(centred, E_new − base)` (`HeaderMath.swift:674-680`), and the clamp at
    `ResizeMath.swift:291` uses the reach. Without it, the new geometry would clamp a collapsed fitting header back to
    rest in the first drawn frame.
  - Content that fits has nothing to centre (`centred = −aci.top`), so the header's collapse progress is what is
    preserved (S7 "Scaling header: keeps its collapse progress").
  - Content that overflows after the resize (landscape) falls into the long-content centre rule continuously, because
    `L_new = 0` and `E_new = band`.
  - The in-flight frames resolve through `ResizeMath.resolve` with the lerped `HeaderResize`, so the reach moves on the
    drawn curve.
  - Open item 46 (rotation of a stretching `.headerFollows` header) is not fixed by this design and now also concerns
    `.preserve` `.headerFollows` with the reach.
- **Keyboard.**
  - D64: `R` and `min` never change.
  - The keyboard enters `aci.bottom`, so `free`, `L` and `E` shrink, and the content may start to overflow.
    `insetChange` keeps the offset and clamps with the reach (`ResizeMath.swift:296-311`).
  - A collapsed header stays collapsed (`o′ ≥ E_new` since `E` only shrank).
  - Scrolling a focused field into view may move into the band, which is correct (UIKit reveals the field the same way).
  - Open item 48 (the 17.5 keyboard step) is unaffected.
- **Zoom.**
  - The header lives in viewport space and ignores the scale.
  - `E(s) = band + liftY·free(s)` is evaluated at the bounds' scale, so a pinch changes `L` and `E` together, as it
    already changes the lift.
  - Zoom limits (fit/fill) never read the reach.
  - A zoomed view whose content overflows behaves as long content.
  - A banner (no vertical axis) has a nil reach, so the option is inert there and DEBUG notes it. D15's zoomed vertical
    pan is long content by definition (`HeaderMath.headerOffset`, `HeaderMath.swift:519-528`).

## 8. Cost, S4 and 15/16 parity

- **What changes per frame.**
  - Per pan event: one `max` and one multiply-add in `bounds(at:)` (`peekEnvironment`, `PanCoordinator.swift:138-156`).
  - Per clock tick: nothing new; the motion's bounds are captured at release.
  - Per drawn frame:
    - `.topAligned` and `.headerPinned`, any collapse mode, any pull: the header and content leaves that already run
      when long content collapses the header (`TransformHost`'s `ContentTransform`, the header slot `Layout`/fallback
      frame, `HeaderStretchEffect`/`Clip`/`Fade`), with the same inputs. Zero new leaves, zero new subscriptions.
    - `.preserve` `.headerFollows` with an engaged reach: additionally the two lift carriers that `.stretch`
      `.headerFollows` runs today, plus one clamp in `at(offset:)`.
    - `.stretch` + `.keepTextMagnified` + `.headerFollows`: D76's crisp engine is active during the first `L` points of a
      collapse (gate `g_s > 0`). Today it runs only at rest and in pulls.
- **Baseline for "≤ native".** Native SwiftUI has no collapsing header over fitting content. The reference is a native
  `ScrollView` scrolling (the user's rule of 2026-11-07: total per-frame cost ≤ native, +20 % unacceptable). The comparison already measured for long-content
  collapse applies unchanged to the first bullet. The two carriers need a counter-and-time run against that baseline
  before shipping (risk 5).
- **No content body re-runs, by construction.**
  - The reach is a state value read by gesture handlers, solvers and leaves, never by a body.
  - The offset reaches the content only through `ContentTransform` (a `GeometryEffect` in the `TransformHost` leaf).
  - The collapse reaches the header only through its frame leaf and render-time effects (S10 Performance).
  - The option change is one cold `HeaderSizing` change, the `fittingContent:` path, whose counters (M8b-s8 s8) showed
    content bodies 0 and the header builder at most once.
  - The `.slideBehind` backdrop tail of §3 is a leaf in the background, sized by a cold metrics read.
  - Tests assert `content.body == 0` and `header.builder == 0` across drag, collapse, rubber band, snap, fling, refresh
    from collapsed and rows changes while collapsed. `headerLift.body` and `header.slot` are bounded, on 16+ and on the
    forced 15–16 path.
- **15/16 path.**
  - The range, physics, snap and anchors are shared state code.
  - The header geometry comes from `HeaderLiveInput.at(offset:)`, consumed by both the 16+ `HeaderSlotLayout` and the 15
    `HeaderFallbackFrame`/`HeaderTranslation` (`HeaderMath.swift:44-52`).
  - The lift carriers are `Animatable` `ViewModifier`s/`GeometryEffect`s (iOS 13 API).
  - The backdrop tail is a `.frame(height:)`.
  - So there is no look difference. The forced 15–16 lane verifies it.

## 9. API (D100)

```swift
/// D100 (user, 2026-11-09): what a drag up does on content that fits below the resting header (c + R ≤ V).
public enum ZTronHeaderFittingScroll: Hashable, Sendable {
    /// The default, as before: no scroll range; a drag up rubber-bands (the header follows the rubber band and springs
    /// back with it).
    case bounce
    /// A drag up collapses the header through its band (`.compress`: R − min, `.slideBehind`: R; with `.headerFollows`
    /// the lift first), as content that overflows would; past the band it rubber-bands. A release snaps to the nearest
    /// end, or to `snap:`'s positions when set. Inert on a banner and on a header without a band.
    case collapse
}
// withScalingHeader(size:collapse:pull:snap:fade:background:overflow:fittingContent:fittingScroll:stretchContent:header:)
//   fittingScroll: ZTronHeaderFittingScroll = .bounce          (ScalingHeaderAPI.swift:78-91)
// The deprecated `scalingBehavior:` spelling forwards `.bounce`.
```

## 10. Tests

- **Host physics** (`scripts/test-physics.sh`):
  - `AxisReach` bounds: nil is identical to today.
  - Fitting, partial and overflow kinks are continuous.
  - `freeShare` matches `alignmentPadding`.
  - Hold terms.
- **Hosted unit tests** (`HeaderFittingCollapseTests`, 17.5 and 27.0, forced 15–16 variant):
  - Range per mode × fitting case.
  - Rubber band past `E`.
  - Snap ends, velocity-aware, and user positions win.
  - Fling into a bounce.
  - Rows ± while collapsed, animated and unanimated, with the seam ≤ 0.5 pt from the presentation tree.
  - Option toggles.
  - Refresh from collapsed; drag up out of a hold.
  - Load more past `E`; reach-edge unchanged.
  - Rotation keeps progress, collapsed and lead.
  - Keyboard.
  - Pinch.
  - `.basedOnSize`.
  - Nested `canFollow`.
  - Counters as in §8.
- **Demo UI** (the "Short content" page, `Demo/ZTronScrollViewDemo/ShortContentScreen.swift`):
  - Add `short.fittingScroll` (Bounce/Collapse) and `short.collapse` (Compress/Slide 1/Slide 0.5) pickers, plus
    `-ZTronShortFittingScroll`/`-ZTronShortCollapse` launch arguments.
  - Test drag up → header at `min` (or covered); release mid-band → nearest end; fling; drag down from collapsed → expand
    → refresh; rows while collapsed; counters.
  - Run on 17.5, 18.x, 26.x and 27.0 in the one machine-wide lane (mkdir lock
    `$(git rev-parse --git-common-dir)/ztron-ui-lane.lock`), with private clones.

## 11. Not measured

No native measurement was run. The binding scope already decides the behaviour (collapse, snap, stay), and nothing in
the mechanism depends on what UIKit's large title does with short content. If the orchestrator wants the reporting
question (open question 5) settled against UIKit, a spike app can read UIKit's `contentSize`/`adjustedContentInset`
after a large title collapses over short content (open question 9).
