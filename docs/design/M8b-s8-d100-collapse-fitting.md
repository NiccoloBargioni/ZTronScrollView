# Draft: collapsing the header over content that fits (`fittingScroll:`, D100)

Drafter, 2026-11-10. Base `claude/cool-stonebraker-0015c9` at 4e47af8 (read only). Sources: `design-A.md` (mechanism
first) and `design-B.md` (parity and API first) in this folder. Nothing was built or measured. The code claims below were
checked at 4e47af8 wherever the two designs disagreed (section 0).

The requirement (user, 2026-11-09): "E se scorro verso l'alto vorrei avere la possibilità di far collassare l'header invece
di ricevere un bounce" ("When I scroll up, I'd like the option to collapse the header instead of getting a bounce").

Notation: SPEC S10 "Geometry". `R`, `min`, `band` (`.compress`: `R − min`; `.slideBehind`: `R`). `aci` is
`adjustedContentInset`, which INCLUDES the header's resting height `R` and the refresh holds. `base = aci.top − hold.top`
(`HeaderMath.base`). `o′ = y + base`. `L = slack·a` is the D75 lift: `slack = max(0, V − aci.top − aci.bottom − c·s)` (holds
included, as `alignmentPadding` computes it today; D71 would exclude them), and `a = liftY` is non-zero only under
`.headerFollows`. `N = c·s + (aci.top − hold.top) + (aci.bottom − hold.bottom) − V` is the content's own range, holds
excluded (`N ≤ 0` means the content fits; without a hold `slack = max(0, −N)`). `E = band + L` is the travel. In `o′` the
content's own end is `N + hold.bottom` and the travel's end is `E + hold.bottom`.

---------------------------------------------------------------------------------------------------------------------------

## 0. Where the designs disagreed, checked against the code

| Claim | A | B | Code at 4e47af8 | Draft takes |
|---|---|---|---|---|
| Today's `.bounce` already gives a transient collapse | yes | yes | `HeaderMath.headerOffset` returns `o.y + base` unclamped (HeaderMath.swift:519-528); `covered` clamps to `[0, band]` (348-350) | both agree: the default is unchanged. That it matches native (a UIKit large title over short content) is NOT measured; G0 (Q11) would measure it |
| Where the extension lives | `AxisGeometry.reach: AxisReach?` (origin, length, freeShare), derived per call from `ScrollMetrics` by `HeaderMath.reach(m)` | `AxisGeometry.upperFloor` + `upperFloorAddsPadding: Bool`, the floor stored cold in `ScrollMetrics.rangeFloor` | `alignmentPadding = max(0, free)·alignment` (AxisGeometry.swift:104-108). B's Bool adds `free·alignment`, which equals `L` only because the content's alignment equals `liftY` under `.headerFollows`; under `.headerPinned` the Bool must be false | **A**: `freeShare` names the lift share explicitly, and with no stored copy there is no staleness or second write path |
| Geometry construction sites | 49, via a required `reach:` on `ResizeMath.geometry` | required `floor:` on `ResizeMath.geometry` | 49 matches (`grep 'ResizeMath.geometry(\|ZoomGeometry(\|AxisGeometry(\|AxisBounds('`), 20 of them in ZTronScrollState. Only 10 are direct `ResizeMath.geometry(` calls; about 30 are `makeZoomGeometry(…)` calls, which take the reach from inside that one function; the rest are hand-built. (Skeptic: the draft's padding-only list missed `ResizeMath.resolve`'s clamp, ResizeMath.swift:289-291, the slow path of `ContentTransform.resolved`; see step 3.) `ChromeLeaf.overshoot` builds `AxisGeometry` by hand (ChromeLeaf.swift:42-48; B calls it "overscroll"). `IndicatorMath.thumb`/`layout` compute the extent from content + insets without any geometry (ScrollIndicators.swift:150-196; only B lists it). `ReachEdgeWatcher.distance` takes a `ZoomGeometry` from its caller | A's argument, **plus** B's indicator site; ChromeLeaf and IndicatorMath get the reach explicitly |
| `.preserve .headerFollows` rise-first, how | reuse the `.stretch` lift carriers (`HeaderStretchLiftBase/Shift`) and add a `.preserve` branch in `HeaderLiveInput.at(offset:)/lifted/relifted` | a `consumesLift` flag "in the existing lift and header effects" | `HeaderLiftHost` moves the slot down by the exact `L` (HeaderLift.swift:160-232), but the header's frame chain has no `L` under `.preserve`: `lifted`/`relifted` return `self` unless `.stretch` (HeaderMath.swift:155-185), and `HeaderStretchLift.applies` is `.stretch`-only (HeaderLift.swift:244-247). Compressing at `o″ = o′ − clamp(o′,0,L)` needs `L` inside the chain per frame, and only the carriers deliver it | **A**. B's flag would still need the carriers |
| Snap today | `.immediately` only (HeaderSnap.swift:16-22) | same | confirmed; `nearestSnap` returns nil outside `(0, band)` (HeaderMath.swift:480-487); `snapHeader(to:)` clamps with `makeZoomGeometry` (HeaderSnap.swift:60) | both |
| Rows change while collapsed under `.headerFollows` | map through the header anchor, then clamp | "max is continuous, the offset is kept" | `keptOffset` clamps the old offset into `gNew` (ZTronScrollState.swift:619-628). If rows are removed, `L` grows, so `E_new > o′_old` and the header partly re-opens | **A** (anchor mapping) |
| Resize settles to the nearer end | no | `settleHeaderSnap` on resize close | `resizeOffsetY(.progress)` keeps the progress (HeaderMath.swift:674-680). A rest mid-travel after a resize is only possible when an app command placed it there, and a settle would move an app-placed position, which B itself rules out | **A** (no settle) |
| API type | `enum { case bounce, collapse }` | struct: `.bounce`, `.collapse`, `.collapse(rest:)` | `ZTronHeaderCollapseBehavior` is a struct for the same reason (HeaderTypes.swift:111) | **B**: an enum cannot gain `.collapse(rest:)` later without breaking the `.collapse` spelling and `switch` users |
| Geometry accessor | none | `minimumContentOffset`/`maximumContentOffset` | `ZTronScrollGeometry` is a lazy view over storage (ZTronScrollGeometry.swift); computed members cost no storage, and `==` is unchanged | **B**, as Q2 (recommended) |
| Backdrop under `.slideBehind(parallax: k < 1)` | extend the backdrop | not covered | the backdrop is the content's `.background` and covers exactly the content's frame (ZTronScrollView.swift:145-149). Collapsed, the header spans `[top0 − kR, top0 + (1 − k)R]` | **A**. The skeptic replaced the cold tail of height `E`, which would paint the backdrop below short content at rest, with a tail revealed by the collapse, as Q8 (b) |
| Bounce under `.basedOnSize` | scrollable, so it bounces | same | `.basedOnSize → isScrollable || alwaysBounce` (Bounce.swift:42-48); `env.boundsY` comes from `makeZoomGeometry` (PanCoordinator.swift:141-156) | both, as Q6 |
| Load-more pull | starts past `E`; a bottom hold adds `hold.bottom` | `floor = E − A` absolute (no `hold.bottom`) | `RefreshMath.signedPull` builds hold-free bounds (RefreshEngine.swift:411-425) | **A**: the end moves by the bottom hold, as for long content |
| `.headerFollows` travel | `L + band` | `L + band` | the orchestrator's binding wording says "ONLY the band" | `L + band`, as Q1. Skeptic: this departs from the binding scope, so Q1 BLOCKS build step 4 (the `.headerFollows` mapping). Steps 1–3 hold either way: `freeShare` is `liftY` or 0 |

---------------------------------------------------------------------------------------------------------------------------

## 1. SPEC amendments (exact text, ready to paste)

### 1.1 S10 "API (amended)": the parameter

Anchor: insert after the line (SPEC.md:523)
`        fittingContent: ZTronHeaderFittingContent = .topAligned,         // D75 (user, 2026-11-02; built 2026-11-08, M8b-s8 s8 / s9 / s10): .topAligned / .headerFollows / .headerPinned`

```
        fittingScroll: ZTronHeaderFittingScroll = .bounce,               // D100 (user, 2026-11-09): .bounce / .collapse / .collapse(rest:)
```

In the same block, change the deprecated overload's comment (SPEC.md:527). Replace
`amended 2026-11-08, D75, `fittingContent: .topAligned`). It has no`
with
`amended 2026-11-08, D75, `fittingContent: .topAligned`; amended 2026-11-10, D100, `fittingScroll: .bounce`). It has no`
and in its last comment line (SPEC.md:529) replace `without `collapse:`, `fittingContent:` and `stretchContent:`` with
`without `collapse:`, `fittingContent:`, `fittingScroll:` and `stretchContent:``.

### 1.2 S10 "API (amended)": the type

Anchor: insert after the line (SPEC.md:556)
`public enum ZTronHeaderStretchContent: Hashable, Sendable { case keepTextMagnified, keepTextSize }`

```swift
/// D100 (user, 2026-11-09): what scrolling does when the content is too short to scroll the header away (its own range
/// `N = c·s + aci.top + aci.bottom − V` is shorter than the header's travel `E`; S10 "Collapsing over content that fits").
/// A struct, like `ZTronHeaderCollapseBehavior`, so both `.collapse` and `.collapse(rest:)` can be written.
public struct ZTronHeaderFittingScroll: Hashable, Sendable {
    public enum Rest: Hashable, Sendable {
        case nearestEnd   // the default: a release inside the travel goes to the nearer end (velocity-aware), while N < E
        case anywhere     // rests where it lands (a UIScrollView whose range grew by the travel)
    }
    public static let bounce: Self                     // the default: nothing added (today's and the native transient collapse)
    public static let collapse: Self                   // = .collapse(rest: .nearestEnd)
    public static func collapse(rest: Rest) -> Self    // the range's end is at least the travel; past it the rubber band
}
extension ZTronScrollGeometry {
    public var minimumContentOffset: CGPoint { get }   // D100: the offset range the gestures and commands use (with the travel)
    public var maximumContentOffset: CGPoint { get }
}
```

(Drop the `extension ZTronScrollGeometry` lines if Q2 is answered "no accessor".)

### 1.3 S10 "Behavior", Placement: the rule

Anchor: insert after the "Transitions" sub-bullet of "Content that fits", which ends at SPEC.md:718
(`catches the clamped offset where it is drawn (D79); the shape runs through it (it is not pinned).`), and before
`- **Horizontal scroll views:**` (SPEC.md:719).

```
- **Collapsing over content that fits (D100, user 2026-11-09: an option; design `docs/design/M8b-s8-d100-collapse-fitting.md`):**
  what a drag up does when the content is too short to scroll the header away is `withScalingHeader(…, fittingScroll:)`
  (`ZTronHeaderFittingScroll`). Too short: the content's own range `N = c·s + aci.top + aci.bottom − V` (holds excluded) is
  shorter than the header's travel `E = band + L` (`band` as in Geometry: `.compress` `R − min`, `.slideBehind(parallax:)` `R`,
  `min` ignored; `L` the D75 lift, `slack·a` under `.headerFollows`, 0 under `.topAligned` and `.headerPinned`, evaluated at the
  bounds' zoom, so a pinch moves `L` and `E` together).
  - `.bounce` (the default, and today's behaviour; a UIKit large title over short content is expected to shrink with the rubber
    band and come back, but this has not been measured: G0): nothing is added to the range. On content that fits a drag up is overscroll (S6 rubber band), the
    header compresses (or is covered) by the rubber-banded distance and comes back with the bounce; with
    `scrollBounceBehavior(.basedOnSize)` and no refresher there is no drag at all.
  - `.collapse` (= `.collapse(rest: .nearestEnd)`) and `.collapse(rest: .anywhere)`: the end of the vertical offset range is at
    least the travel, `max = max(c·s + aci.bottom − V, E − (aci.top − hold.top) + hold.bottom)` (`aci` with the holds), i.e.
    `o′ ∈ [−hold.top, max(N, E) + hold.bottom]`; `min` and everything else are unchanged. A drag up collapses the header 1:1 through `E`; past `E` it
    rubber-bands like any edge (S6 `f(x)`, `d = V`); a fling whose rest lies past `E` decays, crosses the end and hands over to
    the edge spring; with `bounces = false` it stops hard at both ends. The range is continuous in the content's size: `L`
    reaches 0 where the slack does, and once `N ≥ E` the bounds are exactly the content's (the option is inert on long
    content). Inert on a banner (no vertical axis), without a band (`min ≥ R` under `.compress`), at a zero viewport (D90)
    and while the header is unresolved (a DEBUG note, once).
  - The header through the travel. `.topAligned` / `.headerPinned`: as over long content, `c = clamp(o′, 0, band)`
    (`.headerPinned` keeps the gap `slack·a` between header and content). `.headerFollows` `.preserve`: the lift is consumed
    first: for `0 ≤ o′ ≤ L` header (height `R`) and content rise together (drawn lift `L − clamp(o′, 0, L)`), then the header
    compresses or is covered at `top0` with `o″ = o′ − clamp(o′, 0, L)` (under `.collapse` only: with `.bounce` the rubber-banded
    header keeps compressing in place, the established look). `.headerFollows` `.stretch` (both `stretchContent:` cases): the
    built geometry at `o′ − L` (the header shrinks from `R + L` to `R` over the first `L` points, then compresses); only the range
    is new. Collapsed is the same picture in every case and as over long content: the header at `min` (`.compress`) or covered
    (`.slideBehind`) at `top0`, the content's top on its bottom edge (`.headerPinned`: below the gap). `progress` counts the band
    only; `ZTronHeaderGeometry.lift` reports the drawn lift.
  - `.slideBehind(parallax: k < 1)`: collapsed, the header spans `[top0 − kR, top0 + (1 − k)R]`; content shorter than `(1 − k)R`
    leaves its lower part uncovered. Q8 decides what covers it. Recommended (b): when `backdrop:` is set, a tail of the
    backdrop below the content's frame, in the content's space, revealed with the collapse. Its visible height is
    `max(0, (1 − k)·c − ci.top − h_c)` under `.topAligned` (`ci.top` the developer inset, `h_c` the content's drawn height;
    minus the gap under `.headerPinned`), the part of the header below the content's bottom edge, so at rest it draws nothing
    and the look at rest is unchanged. It is drawn by one render-time effect in the backdrop's `.background` leaf, only
    under `.slideBehind(k < 1)` with `.collapse` and a backdrop, and is the identity otherwise, so the structure never
    changes. A cold tail of height `E` (option a) would paint a backdrop-coloured band of height `E` below short content at
    REST, a look change wherever the backdrop differs from what is behind the scroll view. Without a backdrop the header
    shows there ("The content must paint its background").
  - Release. With `snap: .disabled` and `rest: .nearestEnd`, while `N < E`, a landing projected inside the open travel `(0, E)`
    goes to the nearer end (`o′ = 0` or `o′ = E`), velocity-aware, through the `.immediately` pipeline (after the target
    behavior, before `willEndDragging`), and stays there: the rest is in range. Any other `snap:` decides with its own positions
    and mode (position 0 at `o′ = 0`, `p > 0` at `o′ = L + p·band`). `rest: .anywhere` rests where it lands. App commands
    (`scroll(to:)`, `scrollTo(_:anchor:)`, `setContentOffset`, `scrollRectToVisible`) clamp into the range and are never
    snapped; `snapHeader(to:)` reaches every target (`.collapsed` → `o′ = E`; `.height(h)` → `L + R − clamp(h, collapsedHeight,
    R)` when `h < R`, and the expanded rule when `h ≥ R`, as `.expanded` / `.progress(0)`). `scrollToTop()` goes to rest.
    `ZTronScrollPosition.scrollTo(edge: .bottom)` goes to the grown end (collapsed), because it is a motion command clamped
    into the motion range like `scroll(to:)`, which is Q7(b). A pinch that ends inside the open travel rests where it ends:
    the nearest-end rule is a release rule, as `.immediately` is today.
  - Pull and refresh: from rest as before (S9, "Refresh with the header"). From collapsed, a drag down travels back 1:1 (under
    `.headerFollows` the header rides back down by `L`) and then pulls, in one drag; a fling down expands, bounces at the top and
    never triggers a refresh. During a hold a drag up scrolls out of it and collapses the header. `endRefreshing()` while
    collapsed: nothing visibly moves. Under `.topAligned` / `.headerPinned` the offset is kept, because `y_max` does not
    depend on `hold.top`. Under `.headerFollows`, while holds narrow the slack (until D71), the hold's end grows `L`, and so
    `E`, by `a·H`. The hold's inset change therefore maps through the header anchor (`.collapsed` → `E_new`), or the kept
    `o′` would re-open the header by `a·H`. A bottom (load-more) pull starts past `E`, and its hold adds `hold.bottom` to
    the end. `onZTronScrollReachEdge` and `defaultScrollAnchor(_:for: .initialOffset / .sizeChanges)` use the
    content's own range: a short first page still reaches its bottom edge at rest, and a `.bottom` start is expanded.
  - Bounce and nesting: while `N < E` the axis counts as scrollable, so `.basedOnSize` bounces (`.bounce` on fitting content
    still does not); `canFollow` (S12) is true until the end in the finger's direction, so a vertical outer (a ZTronPages pager)
    takes over upward only once the header is collapsed and downward only once it is expanded.
  - Changes keep the header's state, then clamp into the new range, in the change's animation (D75 adoption, D79 catch): content
    size, `fittingContent:`, `collapse:` (`keepProgress`), insets, refresh holds and the keyboard (D64: `R` and `min` never
    change), zoom, and
    rotation (S7: the resize anchor is `.top`, the lift share, the band progress or `.collapsed`). A header collapsed over content
    that grows past the travel or shrinks from long to fitting stays collapsed. `.collapse → .bounce` while collapsed opens the
    header on the change's curve (in one frame unanimated); `.bounce → .collapse` moves nothing.
  - Reporting: `ZTronScrollGeometry.contentSize` stays the measured content and `contentInsets` the adjusted insets;
    `minimumContentOffset` / `maximumContentOffset` give the range with the travel. They read the metrics and the zoom; a
    value geometry (`ZTronScrollGeometry(contentOffset:contentSize:…)`, no header) returns the content's bounds. The native
    formula `contentSize.height + contentInsets.bottom − containerSize.height` underestimates the end by up to `E − N` while
    collapsed. The vertical indicator draws over the grown range (extent `V + max − min`, that is `V + max(N, E)` plus the
    holds), and its rubber-band shrink starts past `E`.
  - Cost (S4): `E` is derived from the committed metrics and the zoom, read by gesture handlers, solvers and leaves, never by a
    body. A collapse over fitting content costs per frame what a collapse over long content costs. `.preserve`
    `.headerFollows` with `.collapse` adds what `.stretch` `.headerFollows` already runs: the two lift carriers, and the
    header frame modifier's body per frame, because it reads the target offset while it lifts. That cost is keyed by the
    configuration, not by `N`, so it is also paid over long content where the option is otherwise inert. Gating it on
    `N < E` would have to keep the carriers on through an animated way out, which is why `fittingContent == .headerFollows`
    keeps them on today; T16 measures the long-content case. `.slideBehind(k < 1)` with a backdrop adds the tail's
    per-frame leaf (Q8 b). No content body and no
    header builder runs because of the drag, the collapse, the snap or the rubber band; an option change is one cold
    `HeaderSizing` change (the header builder at most once). 15–16 share the range, the physics, the snap and the header's
    live-input mapping: no look difference.
```

### 1.4 S10 "Behavior": cross-references inside S10

a) The bounce note. Anchor: SPEC.md:852-854, the sentence
`Nothing here forces bounce: `.stretch` shows only when the vertical axis can bounce (scrollable content with `.automatic`, or`.
After `forces bounce on its edge (S9).` (end of SPEC.md:854) append:
```
 With `fittingScroll: .collapse` (D100) fitting content counts as scrollable while the travel binds, so `.stretch` can pull
  under `.basedOnSize` too.
```

b) "Refresh with the header". Anchor: the last sentence of SPEC.md:897, `Load-more at the bottom is unaffected by the header.`
Replace it with:
```
Load-more at the bottom is unaffected by the header, except under `fittingScroll: .collapse` (D100), where a bottom pull on
content shorter than the travel starts past the collapsed end.
```

c) "Snapping". Anchor: append to the paragraph that ends at SPEC.md:1148 (`… from the band it goes to the content's top
rest, the hold's gap included.`):
```
With `fittingScroll: .collapse` (D100) the band is the travel `E = L + band` over content shorter than it: `.disabled` snaps a
release to the nearer end (`rest: .nearestEnd`), positions map `p > 0` to `o′ = L + p·band`, and `snapHeader(to:)` is no
longer limited by the content's bounds there.
```

### 1.5 S6, S7, S9, S11 cross-references

S6 "Geometry". Anchor: after SPEC.md:186 `- Per axis: min = −inset(start); max = max(min, contentSize + inset(end) − viewport).`
```
  - Exception (D100): a scaling header with `fittingScroll: .collapse` raises the vertical `max` to at least its travel
    (S10 "Collapsing over content that fits"); the rubber band, deceleration and edge springs then use that `max`.
```

S7. Anchor: SPEC.md:266 `- **Scaling header:** keeps its collapse progress.`, append to the line:
```
 Over content that fits with `fittingScroll: .collapse` (D100) it keeps the lift share, the progress or the collapsed state in
  the new travel.
```

S9 "Reach edge". Anchor: after SPEC.md:416 (`  it is the only reach-edge API; the scaling header's former `scrollViewDidReachBottom` is gone.`)
```
  It reads the content's own bounds: a scaling header's collapse travel (S10, D100 `fittingScroll: .collapse`) never delays it.
```

S9 "Behavior". Anchor: after SPEC.md:420 `- **Bounce:** attaching a refresher makes its edge bounce …`
```
- With a scaling header and `fittingScroll: .collapse` (D100), a bottom pull starts past the collapsed end; a top pull from a
  collapsed header first expands it (S10 "Collapsing over content that fits").
```

S11. Anchor: SPEC.md:1216 `// ZTronHeaderSnapTarget: see S10. No `height(min:max:)` …`. Insert before it:
```
// ZTronHeaderFittingScroll (D100: .bounce / .collapse / .collapse(rest:)) and ZTronScrollGeometry.minimum/maximumContentOffset:
// see S10.
```
S11. Anchor: SPEC.md:1318 `    // ZoomScrollGeometry gains `header: ZTronHeaderGeometry?` for reader / geometry-change transforms.` Append the line:
```
    // D100: … and `minimumContentOffset` / `maximumContentOffset` (the range with a fitting header's collapse travel).
```

---------------------------------------------------------------------------------------------------------------------------

## 2. Orchestration decision line

D-number **D100**. Evidence (2026-11-10, checked from the main checkout):
- `git log --all --format='%s%n%b' | grep -oE '\bD[0-9]{2,3}\b'`: the highest is D99 (a5761e5, "M8-6 D99: user chose ours on
  every OS…", on `claude/m8-2-7-chrome-763730` only).
- `Orchestration.md` per ref (`git show <ref>:Orchestration.md`): main D89, `claude/cool-stonebraker-0015c9` D92,
  `claude/m8-2-7-chrome-763730` D99 (line 553), and every other branch D95 or lower.
- Every worktree's working-copy `Orchestration.md` is also D99 or lower.
- `git grep -E '\bD1[0-9]{2}\b'` over every ref's `*.md` finds nothing.
- The side-session notes mention D100 only in `design-A.md` and `design-B.md` (this proposal).
- Re-check at merge (memory: D-numbers collide across sessions).

Line for `## Decisions (keep)` (after D75's entry, the decision it extends):

```
- D100 (user, 2026-11-09: "E se scorro verso l'alto vorrei avere la possibilità di far collassare l'header invece di ricevere un
  bounce"; design `docs/design/M8b-s8-d100-collapse-fitting.md`, from side-session designs A / B and their draft) Collapsing the
  header over content shorter than its travel is an OPTION: `withScalingHeader(…, fittingContent:, fittingScroll:
  ZTronHeaderFittingScroll = .bounce, stretchContent:, header:)`; `.bounce` = today (the native transient collapse with the
  rubber band); `.collapse` = `.collapse(rest: .nearestEnd)` / `.collapse(rest: .anywhere)`: the vertical range's end is at least
  the travel `E = band + L` (`.compress` `R − min`, `.slideBehind` `R`; `.headerFollows` consumes the lift first), the rubber band
  past it, a `.disabled` snap goes to the nearer end while `N < E` (any `snap:` wins). Mechanism: `AxisReach` in
  ZTronScrollPhysics (`AxisGeometry.reach`, `bounds` / `contentBounds`), `HeaderMath.reach(m)` derived from the committed
  metrics (never stored), a required `reach:` on `ResizeMath.geometry` (10 direct callers, `ResizeMath.resolve`'s draw clamp
  among them) + `makeZoomGeometry` (the funnel for about 30 sites) + ChromeLeaf / IndicatorMath; `.preserve`
  `.headerFollows` reuses the `.stretch` lift carriers. Content-based: reach-edge, `defaultScrollAnchor` `.initialOffset` /
  `.sizeChanges`. Reporting: `contentSize` / `contentInsets` honest, `ZTronScrollGeometry.minimum/maximumContentOffset` new.
  Cost: per frame = a long-content collapse (+ the two carriers and the frame modifier's per-frame body for `.preserve
  .headerFollows`, on long content too), ≤ native measured by T16.
  DESIGNED 2026-11-10, NOT BUILT; user questions Q1–Q12 (draft §7).
```

---------------------------------------------------------------------------------------------------------------------------

## 3. Public API

```swift
/// What scrolling does when the content is too short to scroll the header away: the `fittingScroll:` parameter of
/// `withScalingHeader` (D100). "Too short" means the content's own range (`contentSize + insets − viewport`) is shorter than
/// the header's collapse travel: content that fits below the resting header, and content that overflows by less than the
/// travel. A struct, like ``ZTronHeaderCollapseBehavior``, so both `.collapse` and `.collapse(rest:)` can be written.
public struct ZTronHeaderFittingScroll: Hashable, Sendable {
    /// Where a drag released inside the travel comes to rest when `snap:` is `.disabled` (any other `snap:` decides).
    public enum Rest: Hashable, Sendable {
        /// The default: the nearer end, expanded or collapsed, velocity-aware (as `.immediately(at: [0, 1])`), while the
        /// travel is longer than the content's own range. Longer content rests where it is released, as without `.collapse`.
        case nearestEnd
        /// Where it is released, as a scroll view whose range grew by the travel.
        case anywhere
    }

    /// The default, and the native behaviour: the travel adds nothing to the range. A drag up on content that fits
    /// rubber-bands; the header compresses with the rubber band and comes back with the bounce.
    public static let bounce = ZTronHeaderFittingScroll(kind: .bounce)
    /// `.collapse(rest: .nearestEnd)`.
    public static let collapse = ZTronHeaderFittingScroll(kind: .collapse(.nearestEnd))
    /// The range is at least the header's collapse travel, so a drag up collapses the header 1:1 and it can stay collapsed:
    /// `.compress` collapses through `R − min`, `.slideBehind` through `R` (`min` ignored), and with `fittingContent:
    /// .headerFollows` the header first rises with the content (a `.stretch` header first shrinks back to its resting
    /// height). Past the travel it rubber-bands like any edge. A release rests per `rest`. Inert on a banner (no vertical
    /// axis) and on a header without a band.
    public static func collapse(rest: Rest) -> Self { ZTronHeaderFittingScroll(kind: .collapse(rest)) }

    enum Kind: Hashable, Sendable { case bounce, collapse(Rest) }
    let kind: Kind
}
```

Signature (ScalingHeaderAPI.swift:78-91). It is source compatible: the parameter is defaulted, its label is new, and it sits
right after `fittingContent:`.

```swift
public func withScalingHeader<Header: View>(size: ZTronHeaderSize, collapse: ZTronHeaderCollapseBehavior = .compress,
                                            pull: ZTronHeaderScalingBehavior = .preserve,
                                            snap: ZTronHeaderSnap = .disabled, fade: ZTronHeaderFade? = nil,
                                            background: ZTronHeaderBackground? = nil,
                                            overflow: ZTronHeaderOverflow = .uncapped,
                                            fittingContent: ZTronHeaderFittingContent = .topAligned,
                                            fittingScroll: ZTronHeaderFittingScroll = .bounce,
                                            stretchContent: ZTronHeaderStretchContent = .keepTextMagnified,
                                            @ViewBuilder header: @escaping (ZTronHeaderProxy) -> Header) -> Self
```

The deprecated `scalingBehavior:` overload forwards `fittingScroll: .bounce`. Its `renamed:` string is unchanged, because
it already lists the member without the fitting parameters.

Doc comment for the parameter list (between `fittingContent:` and `stretchContent:`):

```
///   - fittingScroll: what scrolling does when the content is too short to scroll the header away
///     (``ZTronHeaderFittingScroll``): `.bounce` (the default, as a native scroll view) rubber-bands, and the header follows
///     the rubber band and comes back; `.collapse` makes the range at least the header's collapse travel, so a drag up
///     collapses the header, a release rests at the nearer end (expanded or collapsed) and stays there, and past the travel
///     it rubber-bands. `snap:` positions, when set, replace the nearer end. The content's size, insets and edges are
///     unchanged: reach-edge callbacks and `defaultScrollAnchor(_:for:)` see the content, while
///     ``ZTronScrollGeometry/maximumContentOffset`` includes the travel. A change at run time animates in the transaction
///     it is made in (`withAnimation`), and lands in one frame otherwise; removing `.collapse` opens a collapsed header.
```

Storage:
- `HeaderSpec.fittingScroll` and `HeaderSizing.fittingScroll` sit beside `fitting` (HeaderSpec.swift:6-46).
- `HeaderMetrics.fittingScroll` sits beside `pull` (HeaderTypes.swift:368-389). `HeaderMetrics` has no `fitting` field; the
  lift is `ScrollMetrics.alignment.liftY`.
- `HeaderSizing.resolve` and `HeaderMath.metrics` carry it, as they carry `pull`.
- The observer hub's frozen geometry copies then carry it, inside `metrics.header`. A change is a cold `headerSpecChanged()` change, on the
`fittingContent:` path. No new per-frame channel is needed.

`ZTronScrollGeometry` (State/ZTronScrollGeometry.swift):

| member | `.bounce` / long content | `.collapse`, `N < E` |
|---|---|---|
| `contentSize` | measured | measured (unchanged) |
| `contentInsets` | `adjustedContentInset` | `adjustedContentInset` (unchanged, no phantom inset) |
| `minimumContentOffset` (new, computed) | `(−aci.leading, −aci.top)` | same |
| `maximumContentOffset` (new, computed) | the content bounds' max | `y = E − base + hold.bottom` |
| `header.progress` / `height` | today | the band's position; 0 while the lift is consumed |
| `header.lift` | `L` (`.preserve .headerFollows`) | `L − clamp(o′, 0, L)` |
| `header.stretch` | `L + g` (`.stretch .headerFollows`) | falls to `g` once `o′ ≥ L`, as built |

Both offsets are computed from the metrics and the zoom (two channels: a reader of them wakes on a metrics publish or a
zoom change), and are kept out of `==`, as `header` is. A geometry-change observer over the whole geometry therefore does
not fire on an option change that moves only the range; a transform `{ $0.maximumContentOffset }` does fire.

---------------------------------------------------------------------------------------------------------------------------

## 4. Behaviour table

Demo values (Short content page, `.fixed(min: 64, max: 240)`, 50 pt rows, centred): `R = 240`, `min = 64`. The band is
176 under `.compress` and 240 under `.slideBehind`. `L = slack/2` under `.headerFollows`. "Collapsed" is measured in the
presentation tree (hosted) or from `short.readout` (UI). Tolerances: 0.5 pt for positions and 0.01 for progress.

### 4.1 Travel and the collapsed picture (`fittingScroll: .collapse`, content that fits, `N ≤ 0`)

| `collapse:` × `fittingContent:` | `.preserve` | `.stretch` `.keepTextMagnified` | `.stretch` `.keepTextSize` |
|---|---|---|---|
| `.compress` × `.topAligned` | `E = 176`. Collapsed: header frame `(0, top0, W, 64)`, content top `top0 + 64`, progress 1 | same, `stretch` 0 | same |
| `.compress` × `.headerPinned` | `E = 176`. Collapsed: header 64 at `top0`, content top `top0 + 64 + slack·a` (gap constant through the drag, ≤ 0.5 pt drift) | same | same |
| `.compress` × `.headerFollows` | `E = L + 176`. `0 ≤ o′ ≤ L`: header height 240, top `top0 + L − o′`, bottom = content top. Then header at `top0`, height `240 − (o′ − L)`. Collapsed: as `.topAligned`, lift 0 | `E = L + 176`. `0 ≤ o′ ≤ L`: top at `top0`, height `240 + L − o′`, scale `(240 + L − o′)/240`. Then compresses. Collapsed: as `.topAligned` | as magnified, laid out at `grownSize(W, 240, L − o′)` (text at its point size) |
| `.slideBehind(parallax: 1)` × `.topAligned` / `.headerPinned` | `E = 240`. Collapsed: header translated by −240 (off screen, clipped), content top `top0` (`.headerPinned`: `top0 + slack·a`), progress 1 | same | same |
| `.slideBehind(parallax: 1)` × `.headerFollows` | `E = L + 240`: rises by `L`, then slides with the content | `E = L + 240`: shrinks back by `L`, then slides | same |
| `.slideBehind(parallax: 0.5)` × any | `E = 240` (`+ L` under `.headerFollows`). Header moves up `0.5·c`. Collapsed, the header spans `[top0 − 120, top0 + 120]` and is covered by content + backdrop tail. With rows < 120 pt and a backdrop, no header pixel shows below the content (pixel probe); with `backdrop: nil`, the header shows there (documented) | same | same |
| any × `fittingScroll: .bounce` (regression) | max = min; a drag up of `d` shows the header at `R − f(d)` (or covered by `f(d)`); after release it is back at rest within 1 s, progress 0 | same | same |
| any, content overflowing by `0 < N < E` | `E = band` (`L = 0`). The header collapses fully; the space shown below the content is the reach | same | same |
| any, `N ≥ E` | identical to `.bounce` (bounds equal, bit for bit) | same | same |

### 4.2 Gestures and changes (every row of 4.1 unless stated; `rest: .nearestEnd`, `snap: .disabled`)

| Interaction | Measurable expectation |
|---|---|
| Drag up `d ≤ E` from rest, held | `o′ = d` minus the pan's start slop, as on long content (1:1, no rubber band). Header per 4.1. `content.body` 0 and `header.builder` 0 |
| Drag up `d > E`, held | `o′ = E + f(d − E)` with S6's `f`, `d = V` |
| Release, landing `< E/2` (velocity-aware) | Rests at `o′ = 0` (lift `L`, `stretch` = `L` under `.stretch .headerFollows`). `willEndDragging`'s target already says so |
| Release, landing `≥ E/2` | Rests at `o′ = E` and is still there 3 s later |
| Fling up (≥ 3000 pt/s) | Lands at `o′ = E` after an edge spring (overshoot ≤ the S6 spring's); `willDecelerate` true |
| Release past `E` | Springs back to `E` (`willDecelerate` true) |
| `rest: .anywhere` | Rests at the projected landing, clamped to `[0, E]` |
| `snap: .immediately(at: [0, 0.5, 1])` | Rests at `0`, `L + 0.5·band` or `E`. `.afterFinishAccelerating`: settles there after the decay |
| From collapsed, drag down `d` | Expands 1:1 over `E`, then pulls (`.openGap` gap / `.followContent` / `.stretch` growth) in one drag. With the refresher, the trigger fires once the displayed (rubber-banded) pull past rest reaches the trigger, i.e. after `E` plus the finger travel a pull from rest needs |
| From collapsed, fling down | Expands, top-edge spring (`.stretch`: brief growth), no refresh |
| During a hold (`o′ = −H`), drag up | Leaves the hold, then collapses. `endRefreshing()` while collapsed: header still collapsed, and the header's and the content's drawn frames unchanged (Δ ≤ 0.5 pt). The offset is unchanged under `.topAligned` / `.headerPinned`, and moves to `E_new` under `.headerFollows` (`L` grows by `a·H` until D71) |
| Bottom refresher pull | Starts at `o′ > E` (no load-more while collapsing). Its hold extends the end by `H` |
| `onZTronScrollReachEdge(.bottom)` | Fires at rest on fitting content, as before (once per arrival) |
| `snapHeader(to: .collapsed)` | `o′ = E`. `.progress(0.5)` → `L + 0.5·band`. `.height(100)` → `L + 140` (`.compress`). `.height(240)` (= R) and `.progress(0)` → expanded (no move at rest) |
| `scroll(to:)`, `scrollTo(id, anchor: .top)` | Clamped to `[−aci.top, max]`, never snapped (a `scrollTo` of a lower row can rest mid-travel) |
| `ZTronScrollPosition.scrollTo(edge: .bottom)` on fitting content | `o′ = E` (collapsed), per Q7(b) |
| Pinch ending inside `(0, E)` | Rests where it ends (no snap; the release rule only) |
| Animated rows +1 while collapsed, up to overflow | Header still collapsed (progress 1), seam ≤ 0.5 pt per frame, `content.body` = inserted rows only |
| Rows removed while collapsed (`.headerFollows`, `L` grows) | Still collapsed (anchor `.collapsed`), seam ≤ 0.5 pt |
| Long → fitting, while at the bottom (animated) | Header stays collapsed. The clamp moves on the change's curve (D75), seam ≤ 0.5 pt |
| `fittingContent:` change while collapsed | Still collapsed (`keepProgress` + lift share) |
| `.collapse → .bounce` while collapsed, `withAnimation` | Header opens on the curve (≥ 20 frames at 0.5 s, steps ≤ the curve's). Unanimated: one frame |
| `.bounce → .collapse` | Nothing moves (Δ = 0) |
| Rotation while collapsed / mid-travel / in the dead zone (S7) | Collapsed stays collapsed; progress kept ± 0.01; lift share kept; no jump frame (seam ≤ 0.5 pt). Open item 46 still applies to `.stretch .headerFollows` |
| Keyboard shown while collapsed | Still collapsed (`E` shrinks with `L`, offset clamped), `R` and `min` unchanged (D64) |
| Pinch (zoomable) | `E(s) = band + liftY·free(s)`. Header and content glued (seam ≤ 0.5 pt) |
| `.basedOnSize` | `.bounce`: no drag. `.collapse`: collapses and rubber-bands past `E` |
| `bounces = false` | Collapses 1:1, hard stop at `0` and `E` |
| Nested in a vertical outer | The inner follows upward until `o′ = E`, then the outer takes over. With `.bounce`, the outer at once |
| `defaultScrollAnchor(.bottom, for: .initialOffset)` | Starts at `o′ = 0` (expanded) |
| Scroll indicator | Shown while scrolling, over extent `V + max(N, E)` (plus the holds; `= V + E` while `N < E`). Its shrink starts past `E` |
| Banner / `min ≥ R` / `V = 0` / unresolved header | Inert (bounds as `.bounce`), DEBUG note once |
| Accessibility | No new element or action. Collapsed `.compress` header with `min 64` stays in the tree at its live frame. `min 0` / fully covered: hidden and not hittable (PA4 check) |

---------------------------------------------------------------------------------------------------------------------------

## 5. Mechanism, file targets, cost

1. **Physics** (`Packages/ZTronScrollPhysics/Sources/ZTronScrollPhysics/AxisGeometry.swift`, not ScrollArbitration).
   - Add `public struct AxisReach { origin, length, freeShare }` and `AxisGeometry.reach: AxisReach? = nil`.
   - `bounds(at:)` returns `max = max(contentMax, origin + length + freeShare·free(s))`, where `free(s) = max(0,
     adjustedViewportLength − contentLength(at: s))`, the same slack `alignmentPadding` uses.
   - Add `contentBounds(at:)`, which is today's formula.
   - `alignmentPadding` never reads `reach`, so placement, the D75 lift and `ContentShapeShift` are unchanged.
   - From design A; B's `upperFloorAddsPadding: Bool` was not taken (section 0).
2. **Reach** (`ScalingHeader/HeaderMath.swift`). `HeaderMath.reach(_ m: ScrollMetrics) -> AxisReach?` is a pure function
   that is never stored (A).
   - nil unless `.collapse`, a vertical header, `band > 0` and `V > 0` (D90, from B).
   - Otherwise `origin = hold.bottom − base`, `length = band`, `freeShare = liftY`.
   - `RefreshMath.signedPull` builds it from the hold-free insets (`origin = −base`).
3. **Sites** (`Render/ResizeMath.swift:12-15`). Give `ResizeMath.geometry` a required `reach:` argument.
   - Bounds sites take the reach: `makeZoomGeometry` (ZTronScrollState.swift:691), the pan and pinch environments,
     HeaderSnap.swift:60/87, `PositionDriver`, the target behaviors, `RefreshCoordinator` `scrollToHold`/`closeHold`, the
     resize clamp and `insetChange`.
   - The draw clamp takes the reach (skeptic). `ResizeMath.resolve` (ResizeMath.swift:289-291) clamps the drawn offset with
     its own `ResizeMath.geometry`. It is the slow path of `ContentTransform.resolved`, which draws every frame of a resize,
     a rotation or an inset or keyboard animation, and it also runs in `setContentSize` while a resize is open (ZTronScrollState.swift:526).
     - With nil there, a collapsed header over fitting content would get its content drawn at the content's own end on
       every slow-path frame, while the header stays collapsed: a seam break of up to `E − N` for the whole animation.
     - It takes the reach of the presented snapshot (`p.header`, with `HeaderResize.reach` interpolated like `band`).
   - The resize settle clamp at ZTronScrollState.swift:458-460 takes the reach too.
   - Padding-only sites pass nil: `ContentTransform.resolved`'s fast path (ContentTransform.swift:94), `ResizeMath.realize`'s
     padding (ResizeMath.swift:155), `ContentShape` (ContentShape.swift:115/117), `setContentSize`'s `padOld`/`padNew`,
     `alignedIDs` (ZTronScrollState.swift:863) and `alignedPadMoves` (:938).
   - `ReachEdgeWatcher`'s caller passes `contentBounds`.
   - Hand-built sites take the reach explicitly: `ChromeLeaf.overshoot` (ChromeLeaf.swift:42-48) and
     `IndicatorMath.layout`/`thumb` (ScrollIndicators.swift:150-196; the extent becomes `V + max − min`).
   - The `.sizeChanges`/`.initialOffset` anchors use `contentBounds`, then clamp into the bounds (B).
4. **Snap** (`ScalingHeader/HeaderSnap.swift:16-22`, `HeaderMath.swift:474-497`).
   - `HeaderSnapBehavior.init?` also returns a behavior while the reach binds, with `snap == .disabled` and
     `rest == .nearestEnd`: positions `[0, 1]`, `.immediately` semantics.
   - `snapOffset`/`offset(for:)`/`nearestSnap` take the lift share: `p > 0 ↦ L + p·band`, `.collapsed ↦ E`, and the open
     interval is `(0, E)`.
   - `.height(h)` maps through the same progress: `p = (R − clamp(h, collapsedHeight, R))/band`, so `h ≥ R` (p = 0) is
     expanded, `o′ ≤ 0`, and does not move a resting view. A plain `L + R − h` would scroll a resting `.headerFollows` view
     by `L` for `.height(R)`.
   - `HeaderMath.solveTarget` gains the dead zone, so `obscuredDelta` follows the drawn lift.
5. **`.preserve .headerFollows` rise-first** (A, `ScalingHeader/HeaderLift.swift:236-358`, `HeaderMath.swift:135-185`).
   - `HeaderStretchLift.applies` becomes: vertical and (`.stretch`, or `.preserve` with `.collapse`).
   - `HeaderLiveInput.lifted`/`relifted`/`at(offset:)` get a `.preserve` branch: `o2 = o − clamp(o, 0, L)`,
     `translation = translation(o2) − clamp(o, 0, L)`, `stretch` 0.
   - `HeaderLiftHost` keeps moving the slot by the exact `L`, so the bottom edge equals the content's top term for term.
   - `obscuredDelta` (HeaderMath.swift:576-591) and `ZTronScrollGeometry.header` get the same branch.
   - Both OS paths read `HeaderLiveInput`, the 16+ `HeaderSlotLayout` and the 15 `HeaderFallbackFrame`/`HeaderTranslation`.
6. **Changes** (`State/ZTronScrollState.swift:514-628`, `HeaderMath.swift:6-15, 203-210, 665-680`).
   - `HeaderResize` gains `lead` and `reach`, and `HeaderResizeAnchor` gains `.lead(fraction)` (A).
   - `resizeOffsetY(.collapsed) = max(centred, E_new − base)`.
   - `keptOffset` maps through the anchor when the reach binds before or after the change, then clamps.
   - `HeaderMath.keepProgress` (HeaderMath.swift:594-606) gets the same mapping. Its collapsed branch becomes
     `max(o + base_new, E_new)` for `x ≥ E_old`, and the dead zone keeps its lift share. It is used on the `collapse:` /
     `min` change path (ZTronScrollState.swift:1043-1047) and the header-change inset path (:1068-1070).
   - Refresh holds (skeptic): `RefreshCoordinator.closeHold` → `setRefreshHold(followsOffset: true)` and its `.uikit`
     clamp (RefreshCoordinator.swift:416-420) map a collapsed header to `E_new`. Under `.headerFollows` the hold's end grows
     `L` by `a·H` while holds narrow the slack, and without the mapping the header re-opens by `a·H`.
   - An option change clamps in `positionDriver.animationInTurn`, as `alignmentChanged` does.
7. **Backdrop tail** (`ZTronScrollView.swift:145-149`; the `.background` sits before `ContentSizeMeasure`, so the measured
   size is unaffected). Applies only if Q8 is answered (a) or (b).
   - The `.background` gets one leaf: the backdrop, plus a tail rect below the content's frame, `allowsHitTesting(false)`.
   - (b), recommended: the tail's drawn height is a render-time effect of `o′`, `max(0, (1 − k)·c − ci.top − h_c)`. The
     leaf is hot only under `.slideBehind(k < 1)` with `.collapse`, a backdrop and the reach binding, and is the identity
     otherwise.
   - (a): a cold height `E`, which is visible at rest.
   - The structure is unchanged in both, and no content body runs (the leaf is a sibling of the content in its
     `.background`).
8. **API, demo.** `ScalingHeaderAPI.swift`, `HeaderTypes.swift`, `HeaderSpec.swift`, `ZTronScrollGeometry.swift`. Demo:
   `ShortContentScreen.swift` gets `short.scroll` (Bounce/Collapse), `short.collapse` (Compress/Slide 1/Slide 0.5) and a
   fixed-size `short.readout` leaf (progress, height, lift, stretch and `o′` as its accessibility value).
   - Launch arguments: `-ZTronShortScroll bounce|collapse`, `-ZTronShortCollapse compress|slide1|slide<k>`,
     `-ZTronShortRest nearest|anywhere`, `-ZTronShortSnap none|immediately|after|mid`,
     `-ZTronShortBounce automatic|basedOnSize|never`, `-ZTronShortRefresher 0|1`, `-ZTronShortBackdrop 0|1`.
   - Seam lab: `-ZTronSeamFittingScroll collapse`.

Build order: one step per green commit. (1) physics + `AxisReachTests`. (2) reach + required argument + sites, with
`.topAligned` and `.headerPinned` complete. (3) snap. (4) the `.preserve .headerFollows` mapping. (5) changes and anchors.
(6) indicators, geometry, backdrop. (7) demo + UI. (8) cost runs.

**Cost argument.**
- Per pan event: one `max` and one multiply-add in `bounds(at:)`.
- Per clock tick: nothing new; the bounds are captured at release.
- Per drawn frame, `.topAligned`/`.headerPinned`, any collapse mode and pull: the same leaves and inputs as a long-content
  collapse (TransformHost/ContentTransform, the header slot layout or fallback frame, stretch/clip/fade effects). Zero new
  leaves, subscriptions or preferences. The indicator leaf does one `max` more.
- `.preserve .headerFollows` with `.collapse`: in addition, what `.stretch .headerFollows` runs today.
  - That is the two Animatable carriers, plus `HeaderFrameModifier`'s body per frame (`lifting` makes it read
    `storage.targetOffset`, HeaderFrameModifier.swift:104-115), plus one clamp.
  - `lifting` is keyed by `fitting == .headerFollows` or `liftY ≠ 0`, not by `N`, so long content pays it too, although the
    range there is identical to `.bounce`.
  - A gate on the reach would have to keep the carriers on through an animated rows or option change that ends the reach.
    That is the reason the `fitting == .headerFollows` disjunct exists today.
  - T16 measures the long-content case against `.bounce`.
- `.slideBehind(k < 1)` with a backdrop, under Q8 (b): one hot leaf with one render-time effect for the tail.
- `ResizeMath.resolve`'s clamp: one `max` more per slow-path frame (resizes only).
- `.stretch .keepTextMagnified .headerFollows`: D76's crisp path stays on through the first `L` points (gate
  `g_s = (1 − m)(g + L − clamp(o′,0,L)) > 0`) and switches off at `o′ = L`. Open item 60 (C2, an expensive engine-switch
  frame) may show there.
- No content body runs: the offset reaches the content only through `ContentTransform`, the reach is read by handlers,
  solvers and leaves only, and an option change is one cold `HeaderSizing` change (M8b-s8 s8 counters on that path: content
  0, header builder ≤ 1).
- 15–16 parity: range, physics, snap, anchors and `HeaderLiveInput` are shared. The carriers are iOS 13 Animatable APIs,
  and the tail is a `.frame(height:)`, so there is no look difference. Verified on the forced lane, and on real 15.0/16.0
  once the M1 lane exists.

**How cost is measured** (T16, design B; user rule 2026-11-07: total per-frame cost ≤ native, +20 % unacceptable):
- Signposted busy ms per frame over a 1 s scripted collapse drag, release build, median and P90 over 4 runs on 17.5 and
  27.0.
- Configurations: `.compress .topAligned .preserve`; `.compress .headerFollows .preserve` (carriers);
  `.compress .headerFollows .stretch .keepTextMagnified` (crisp switch); `.slideBehind(0.5) .topAligned` with a backdrop
  (the tail leaf, Q8 b).
- Long-content scroll (skeptic): `.compress .headerFollows .preserve` with `.collapse` against `.bounce`, 30 rows. The
  option is meant to be inert there, so it must cost ≤ `.bounce` × 1.0, or the carriers need a gate.
- Baselines: (a) the same drag on a native `NavigationStack` large-title `List` with 5 rows (its transient collapse);
  (b) a native `ScrollView` scroll of the same content; (c) ZTron's long-content collapse.
- Pass: ≤ (a) and ≤ (b). It must also be ≤ (c) × 1.0 for `.topAligned`/`.headerPinned`, and is reported for the carrier
  configurations.
- Counters over every UI test: `content.body` 0, `header.builder` 0, `headerLift.body` bounded (≤ 1 per frame, only while
  the reach binds), `header.slot` 0 on 16+.

---------------------------------------------------------------------------------------------------------------------------

## 6. Test plan

**Physics (host), `scripts/test-physics.sh`.** New suite `AxisReachTests`:
- nil gives bounds identical to today, on 200 random geometries.
- The reach below, at and above `contentMax`.
- `freeShare·free(s)` equals `alignmentPadding(at: s)/alignment` when `alignment == freeShare`.
- Continuity across the fit, partial and overflow kinks (Δmax ≤ 1e-9 over a 1e-6 step).
- The hold terms; NaN and ±∞; `isScrollable`, `clamped`, `overscroll`, `nearestEdge`.

**Hosted unit** (`scripts/test.sh -only-testing:ZTronScrollViewTests/<Suite>`). Lanes: 17.5 and 27.0, plus 27.0 `--forced`
(the 15–16 path) for the suites that draw. New suites in `Tests/ZTronScrollViewTests/`:
- `HeaderFittingScrollRangeTests`
  - The range for every 4.1 cell: compress / slide 1 / slide 0.4 × top / pinned / follows × preserve / stretch (both
    `stretchContent:`), at zoom 1 and 2, with and without top and bottom holds.
  - Partial fit; `N ≥ E` equal to `.bounce`.
  - `.bounce` bit for bit: bounds, and the header geometry at 10 rubber-banded offsets.
- `HeaderFittingScrollReleaseTests`
  - Nearest end, velocity-aware; `willEndDragging` sees it.
  - `rest: .anywhere`; a user `snap:` wins (`.immediately`, `.afterFinishAccelerating`).
  - Long content is free; fling into the edge spring; release past `E`; `bounces = false`.
  - `snapHeader(to:)` for every target; the `.headerFollows` position mapping; `scrollTo` not snapped.
- `HeaderFittingScrollLiftTests`
  - Seam sampler (the `HeaderFittingContentTests` drawn-frame sampler: header bottom vs content top per display frame,
    ≤ 0.5 pt) through `o′ = L` for `.preserve .headerFollows` and `.stretch .headerFollows`.
  - The same in `withAnimation { snapHeader(to: .collapsed) }` and `withAnimation { scroll(to:) }` across the kink.
  - `obscuredDelta`; `ZTronHeaderGeometry.lift`/`stretch`.
- `HeaderFittingScrollChangeTests`
  - Rows ± while collapsed, animated and unanimated, `.headerFollows` with `L` growing and shrinking.
  - Long → fitting at the bottom; `fittingContent:` and `collapse:` switches; option toggles both ways, animated and
    unanimated.
  - Rotation and resize (anchors `.top`/`.lead`/`.progress`/`.collapsed`); keyboard; pinch; D90 zero first viewport.
  - Skeptic: the drawn content offset on every slow-path frame of a rotation, and of an animated keyboard, while
    collapsed over fitting content. That is `ContentTransform.resolved` → `ResizeMath.resolve`, sampled per display frame.
    It must stay at `E − base` (± the resize's own interpolation), never at the content's end; the seam must stay
    ≤ 0.5 pt. The old clamp fails this test.
  - `keepProgress` while collapsed: `collapse:` `.compress ↔ .slideBehind` and a `min` change under `.headerFollows`.
- `HeaderFittingScrollRefreshTests`
  - `signedPull` top and bottom; refresh from collapsed; drag up out of a hold.
  - `endRefreshing()` while collapsed: the header stays collapsed and the drawn frames do not move, under `.topAligned`
    (the offset is kept) and under `.headerFollows` (the offset moves to `E_new`, `L` grows by `a·H`). Both the
    `.swiftUI` and the `.uikit` reset paths.
  - Load-more past `E`; reach-edge unchanged.
- `HeaderFittingScrollGeometryTests`
  - `contentSize`, `contentInsets`, `minimum/maximumContentOffset`.
  - Indicator thumb (`IndicatorMath`) and `ChromeLeaf.overshoot` at `E`.
  - `.initialOffset .bottom` starts expanded; `ZTronScrollPosition.scrollTo(edge: .bottom)` goes to `E`; the backdrop
    tail's drawn height (0 at rest, Q8 b); a value geometry's min/max are the content's bounds.
  - `snapHeader(to: .height(R))` at rest under `.headerFollows` does not move.
- `HeaderFittingScrollArbitrationTests`: `PanEnvironment` bounce resolution (`.automatic`/`.always`/`.basedOnSize`/
  `bounces = false`, with and without a refresher), and nested `canFollow` both directions.
- Counters in every suite: `content.body` 0 and `header.builder` 0 across drag, collapse, rubber band, snap, fling, refresh
  from collapsed and rows while collapsed.
- Regression runs of the touched suites: `HeaderFittingContentTests`, `HeaderFittingResizeTests`, `HeaderStateTests`,
  `HeaderSlideBehindTests`, `HeaderStretchContentTests`, `HeaderResizeTests`, `HeaderKeyboardTests`,
  `ScalingHeaderAPITests`, `ScalingHeaderHostedTests`.

**Demo UI** (Short content page): new file `Demo/ZTronScrollViewDemoUITests/ShortCollapseUITests.swift`, run with
`scripts/test-demo-ui.sh <dest> -only-testing:ZTronScrollViewDemoUITests/ShortCollapseUITests`.

| Test | Configurations | Assertion |
|---|---|---|
| T1 drag up 300 pt, hold 0.3 s, release | compress × {top, pinned, follows} × {preserve, stretch}; slide 0.5 × {top, follows}; slide 1 × {top, follows} × {preserve, stretch}; plus compress follows stretch `.keepTextSize` (the stretch cells above are `.keepTextMagnified`) (13) | progress 1 after a 2 s settle and still 1 after 3 s more; height 64 (compress) / covered (slide) |
| T2 drag up 0.3·E, release | same 13 | progress 0; lift = L (follows preserve) / stretch = L (follows stretch) |
| T3 drag up 0.7·E, release | compress top, compress follows, slide 1 top | collapsed |
| T4 fling up | compress top; slide 0.5 follows stretch | collapsed, no residual overshoot after 1.5 s |
| T5 from collapsed, drag down 400 pt | compress follows preserve; compress top stretch | expanded; the refresher triggers and ends; back at rest (stretch 0 or L) |
| T6 from collapsed, drag down 0.2·E | compress top | stays collapsed |
| T7 regression `.bounce`, drag up 300 | compress top, compress follows | back to rest (today) |
| T8 "Add" (animated) while collapsed until overflow | compress follows | still collapsed; seam ≤ 0.5 pt (probe vs `HeaderRow(0)`) |
| T9 long → "Remove" to fitting while at the bottom | compress top | stays collapsed |
| T10 rotate landscape and back while collapsed | compress top; slide 1 follows | stays collapsed; S7 centre within 0.5 pt |
| T11 counters over T1 | compress follows stretch `.keepTextSize` | `content.body` 0, `header.builder` 0 |
| T12 `-ZTronShortSnap after`, release with velocity mid-travel | compress top | rests at the nearest position after the decay |
| T13 `-ZTronShortBounce basedOnSize` | bounce vs collapse | no drag / collapses |
| T14 accessibility collapsed | compress top, min 64 and min 0 | in the tree at 64 pt / absent and not hittable (PA4) |
| T15 zoomable, pinch 2× then drag up | compress follows | collapses; seam ≤ 0.5 pt |
| T16 cost | section 5 | ≤ native |
| T17 backdrop tail | slide 0.5 top, 1 row, `-ZTronShortBackdrop 1` | collapsed: no header pixel below the content (pixel probe on the readout's frame); at rest: no backdrop pixel below the content (Q8 b) |
| T18 partial fit | compress top, rows so that 0 < N < 176 | collapses fully; release mid → nearest end |
| T19 `endRefreshing()` while collapsed (skeptic) | compress follows preserve, refresher | the header is still collapsed after the hold ends; the seam stays ≤ 0.5 pt through the hold's retraction |
| T20 `scrollTo(edge: .bottom)` on fitting content (skeptic) | compress top | collapsed (Q7 b) |

- Lanes: 17.5, 18.x, 26.x, 27.0, plus 27.0 `--forced` (the 15–16 path) and 17.5 `--uikit`.
- Use private `simctl clone`s with staggered starts, and never `simctl shutdown all`.
- Hold the ONE machine-wide lane: `mkdir "$(git rev-parse --git-common-dir)/ztron-ui-lane.lock"`.
- Read totals, not only failures.
- Real 15.0/16.0 (M1 lane, pending): T1, T2, T5, T10 and T14 as a checklist.
- Optional G0 (Q11): a UIKit `UITableViewController` with 3 rows and `prefersLargeTitles`, on 17.5 and 27.0, for the docs only.

**Seam lab** (`SeamLabUITests` + `scripts/seam/analyze.py`, 27.0, 17.5 and forced), with `-ZTronSeamFittingScroll collapse`
and short rows. All rows: seam ≤ 0.5 pt, lateral ≤ 0.5 pt, per-frame steps ≤ the curve's, no one-frame jump.
- `seam.snap` (clock path) collapsed ↔ expanded: compress / slideBehind:1 / slideBehind:0.5 × top / follows / pinned ×
  preserve / stretch.
- `seam.scroll` with `-ZTronSeamScrollBand` across `o′ = L` (follows preserve, the kink, risk R1).
- `rowsto` while collapsed (follows, `L` growing and shrinking).
- `testRotate` while collapsed.
- `-ZTronSeamHold 1` + drag up out of the hold, and the hold's end while collapsed.

---------------------------------------------------------------------------------------------------------------------------

## 7. Open questions for the user (each with the recommended answer)

1. **Q1 Travel under `.headerFollows`.** Recommended: `L + band`. The lift is consumed first (a `.preserve` header rises with
   the content, a `.stretch` header shrinks back to `R`), so "collapsed" is the same picture in every case and as over long
   content. Alternative: ONLY the band, as the request was worded. The `.preserve` header then collapses floating `L` below
   the top, and a `.stretch` header stops at `min + L`. (A and B agree.) Skeptic: the orchestrator's scope is binding and
   says "ONLY the band", so the recommendation needs the user's explicit yes before build step 4.
2. **Q2 Geometry reporting.** Recommended: honest `contentSize`/`contentInsets` plus new
   `ZTronScrollGeometry.minimumContentOffset`/`maximumContentOffset` (B). Alternatives: honest with no accessor (A); the travel
   folded into `contentInsets.bottom` (the UIKit idiom, but a phantom inset that disagrees with `adjustedContentInset` and
   the D75 slack); a grown `contentSize` (contradicts S8 "measured").
3. **Q3 Ship `rest: .anywhere`?** Recommended: yes. The struct shape is needed anyway so that `.collapse(rest:)` can exist
   without a source break, and `.anywhere` is UIScrollView parity with the grown range. Alternative: only `.nearestEnd`
   (the `Rest` enum still ships with one case).
4. **Q4 Content that overflows by less than the travel (`0 < N < E`).** Recommended: the option applies there too, which
   keeps it continuous at `N = 0` (otherwise 1 pt of overflow lets the header collapse only 1 pt). The nearest-end snap
   then also removes mid-travel rests there, under the opt-in only.
5. **Q5 Scroll indicator during the collapse.** Recommended: shown over the grown range (UIScrollView parity). Alternative:
   hidden while the content itself fits.
6. **Q6 `.basedOnSize` with `.collapse`.** Recommended: it bounces, because the grown range is scrollable (as a UIScrollView
   with a grown inset). Alternative: rigid, with hard stops and no `.stretch` pull.
7. **Q7 Content-based consumers.** Recommended: `onZTronScrollReachEdge(.bottom)` keeps firing at rest on fitting content,
   and `defaultScrollAnchor(.bottom, for: .initialOffset/.sizeChanges)` start or keep the header expanded. Alternative: fire
   only when collapsed, and anchor to the grown end.
   (b) Skeptic: `ZTronScrollPosition.scrollTo(edge: .bottom)` reads the bounds (PositionDriver.swift:145-149), and the
   draft did not say what it does. Recommended: the grown end, so collapsed. It is a motion command, clamped into the
   motion range like `scroll(to:)`, and from collapsed a content-based end would scroll the header OPEN ("to the bottom"
   moving the content down). This differs from the `.initialOffset` anchor, which describes placement.
8. **Q8 `.slideBehind(parallax: k < 1)` over content shorter than `(1 − k)R`.**
   - (b), recommended (skeptic): a set `backdrop:` reveals a tail below the content exactly as far as the header lies below
     the content's bottom edge. It draws nothing at rest, so the look at rest is unchanged. It costs one hot leaf with one
     render-time effect, only in this configuration.
   - (a), the draft's: a cold tail of height `E`. It paints a backdrop-coloured band of height `E` below short content at
     REST, a look change wherever the backdrop differs from what is behind the scroll view.
   - (c): accept the header showing below the content.
   - With no backdrop the header shows there in every option (documented).
9. **Q9 VoiceOver.** Recommended: no new actions (native parity, PA1–PA5 aim at tree parity) until S6's scroll actions exist;
   then page forward goes to `E` and page back to rest. Alternative: named "Collapse header"/"Expand header" actions.
10. **Q10 Name.** Recommended: `fittingScroll: ZTronHeaderFittingScroll`, next to `fittingContent:`. Alternatives:
    `collapsesFittingContent:` (reads as a Bool) or `fittingDrag:` (covers drags only, not commands or keyboard).
11. **Q11 Native gate G0** (about 20 min in the UI lane: UIKit large title over 3 rows on 17.5 and 27.0). Recommended: run it
    once during the UI step, for the docs only. It decides nothing in the design.
12. **Q12 D100.** Recommended: confirm at merge, re-checking main, every branch's `Orchestration.md` and `git log --all`.

---------------------------------------------------------------------------------------------------------------------------

## 8. Which design each choice came from

- **From A:**
  - The range primitive `AxisReach` (origin, length, freeShare), derived per call from the committed metrics. B's stored
    `rangeFloor` + Bool was not taken: it adds a second write path that can go stale across resize snapshots, and its Bool
    is correct only while the content alignment equals `liftY`.
  - The required `reach:` argument with the bounds / padding / content site classification (B had the same idea; A's site
    list is the complete one).
  - The `.preserve .headerFollows` mapping through the existing `.stretch` lift carriers. B's flag "in the existing effects"
    still needs `L` inside the frame chain, which only the carriers deliver.
  - The anchor mapping on content-size changes. B's "the offset is kept" re-opens a collapsed `.headerFollows` header when
    `L` grows.
  - The `.lead` resize anchor and no settle after a resize. B's settle would move app-placed positions.
  - `hold.bottom` in the end, so a load-more hold extends it.
  - The `.slideBehind` backdrop tail; B did not cover the case.
  - The cost breakdown per event, tick and frame.
- **From B:**
  - The struct API with `rest:`. A's enum cannot gain `.collapse(rest:)` without breaking source.
  - The `minimumContentOffset`/`maximumContentOffset` accessor (Q2).
  - Content-based `.initialOffset`/`.sizeChanges` anchors, the D90 zero-viewport guard and the indicator site
    (`IndicatorMath`), which A missed.
  - The accessibility rules, the sheet risk (D87/D94/D46), the UI test matrix T1–T16, and the T16 cost method against a
    native large-title list.
- **Both:** `.bounce` as the default and today's behaviour, `L + band` under `.headerFollows` (Q1), `.basedOnSize` bounces
  (Q6), content-based reach-edge, `canFollow` from the bounds, and rubber band and physics unchanged.

## 9. Risks carried into the build

- R1: the kink at `o′ = L` under a transaction-driven scroll relies on D62's per-frame re-derivation, on both paths. It is
  measured in the seam lab before step 4 ships.
- R2: the crisp-engine switch at `o′ = L` (open item 60, C2) can cause a hitch mid-drag. T16 covers it.
- R3: the native end formula underestimates the end by up to `E − N` while collapsed. Mitigated by the docs and Q2.
- R4: two ranges, the grown one for motion and the content's for reach-edge and anchors. The required `reach:` argument makes
  the compiler list every site, but the compiler does not classify them. The draft put `ContentTransform.resolved` among the
  padding-only sites, although its slow path (`ResizeMath.resolve`) clamps the drawn offset. Each site needs a test that
  reads its result while collapsed over fitting content.
- R5: opt-in behaviour changes: load more needs the collapse first, and a nested outer waits for the collapse.
- R6: sheets. The D87 proxy UIScrollView (unmerged) must mirror the grown range, and D94's push gate must agree with it. On
  pure-SwiftUI 18.x the sheet may share the drag (D46).
- R7: open item 46 (rotation of a stretching `.headerFollows` header) and items 49–52 now also apply to `.preserve
  .headerFollows` under `.collapse`.
- R8: when D71 merges, the reach's `free(s)` must stay the content's own slack function (it is, by construction), or `E` and
  the drawn `L` diverge during a hold. Until D71 merges, holds narrow the slack, which has two effects:
  - A hold's start or end moves `E` by `a·H`; the anchor mapping in step 6 covers it.
  - `RefreshMath.signedPull` evaluates `free(s)` with the hold-free insets, so during a top hold its bottom pull starts
    `a·hold.top` past the drawn `E`. It is a rare cross-edge case, and the `HeaderFittingScrollRefreshTests` record it.
- R10 (skeptic): the inert-on-long-content claim covers the range, not the cost. `.preserve .headerFollows .collapse`
  turns on the carriers and the per-frame frame-modifier body whatever `N` is. T16's long-content row decides whether a
  gate is needed.
- R9: the 15–16 look is unverified on real runtimes until the M1 lane exists; `--forced` stands in.

---------------------------------------------------------------------------------------------------------------------------

## Skeptic changes (2026-11-10, checked against 4e47af8 and every ref)

Confirmed, with no change:
- `headerOffset` is unclamped and `covered` is clamped (HeaderMath.swift:519-528, 348-350).
- `alignmentPadding` (AxisGeometry.swift:104-108) and `.basedOnSize → isScrollable || alwaysBounce` (Bounce.swift:42-48).
- `env.boundsY` comes from `makeZoomGeometry` (PanCoordinator.swift:141-156).
- The snap is `.immediately` only (HeaderSnap.swift:16-22), runs after the target behavior (ReleasePipeline.swift:93), and
  `nearestSnap` works in the open band only (HeaderMath.swift:480-487).
- `lifted`/`relifted` are `.stretch`-only (HeaderMath.swift:155-179), and so is `HeaderStretchLift.applies`
  (HeaderLift.swift:244-247).
- `keptOffset` clamps (ZTronScrollState.swift:619-628) and `resizeOffsetY` keeps the progress (HeaderMath.swift:674-680).
- `signedPull` uses hold-free bounds (RefreshEngine.swift:411-425); the backdrop is the content's `.background`
  (ZTronScrollView.swift:145-149).
- `ChromeLeaf.overshoot` and `IndicatorMath` are hand-built.
- The geometry `==` excludes `header`, and the hub's frozen copy is built from the full snapshot (ObserverHub.swift:311).
- The range formula in `y`; `E` per mode (`.compress` `R − min`, `.slideBehind` `R`, `+ L` under `.headerFollows`).
- Continuity at `N = 0`; inert ranges for `N ≥ E`; `.bounce` bounds bit for bit (reach nil).
- Every SPEC anchor line (186, 266, 416, 420, 523, 527, 529, 556, 718, 719, 854, 897, 1148, 1216, 1318).

D-number D100, re-derived independently:
- The highest in `git log --all` is D99.
- `Orchestration.md` per ref: the maximum is D99 (`claude/m8-2-7-chrome-763730`).
- Working copies: the maximum is D99.
- No `D1xx` appears in any ref's `*.md`. In the side-session notes it appears only in this folder.

Changes:
1. Notation: `aci` includes `R` and the holds; `N` is spelled out without the holds; `slack` includes the holds (until
   D71). The `o′` range is `[−hold.top, max(N, E) + hold.bottom]`; the draft dropped `+ hold.bottom`.
2. Removed the unmeasured native claim ("`.bounce` matches the native large title") from the SPEC text and section 0. It is
   now marked "expected, not measured (G0)".
3. **Defect, a seam break.** `ResizeMath.resolve` (ResizeMath.swift:289-291) clamps the drawn offset with its own content
   geometry, and it is `ContentTransform.resolved`'s slow path: every frame of a rotation, keyboard or inset animation,
   and `setContentSize` while a resize is open. The draft classed it as padding-only, which would draw the content at its
   own end while the header stays collapsed. It now takes the presented snapshot's reach. The settle clamp
   (ZTronScrollState.swift:458) also takes the reach. The other padding sites are listed. The "49 sites" claim is
   corrected: there are 10 direct `ResizeMath.geometry` calls, the `makeZoomGeometry` funnel and the hand-built sites.
   A hosted per-frame test was added.
4. **Defect.** `endRefreshing()` while collapsed "moves nothing because `E − base` excludes the hold" is false under
   `.headerFollows`: the hold leaving the slack grows `L` by `a·H`, and the header would re-open by `a·H`. The hold's inset
   path (`closeHold`, `.swiftUI` and `.uikit`) now maps through the collapsed anchor. The table row is corrected, and a
   hosted test and UI test T19 were added.
5. **Defect.** `snapHeader(to: .height(R))` mapped to `o′ = L` under `.headerFollows`, scrolling a resting view by `L`.
   `.height` now maps through the progress, and `h ≥ R` is expanded.
6. `HeaderMath.keepProgress` (the `collapse:` / `min` change and the header-change inset paths) is added to step 6; the draft
   listed `collapse:` (`keepProgress`) without changing it.
7. The scroll indicator's extent is `V + max(N, E)` (plus the holds), not `V + E − max(N, 0)`.
8. The `.slideBehind` backdrop tail: the cold tail of height `E` paints a backdrop band below short content at REST, a
   look change. Q8 now offers (b), a tail revealed by the collapse (recommended: nothing changes at rest), alongside the
   draft's (a) and (c). The SPEC text, step 7, the cost section, T16 and T17 (at-rest assertion) are updated.
9. Cost: under `.preserve .headerFollows .collapse` the carriers and `HeaderFrameModifier`'s per-frame body
   (HeaderFrameModifier.swift:104-115) are keyed by the configuration, not by `N`, so long content pays them where the
   option is "inert". This is stated in the SPEC text, the decision line, the cost argument, T16 (a long-content row against
   `.bounce`) and R10.
10. `ZTronScrollPosition.scrollTo(edge: .bottom)` reads the bounds (PositionDriver.swift:145-149) and was undefined. It
    goes to the grown end, as Q7(b), and T20 was added. A pinch that ends mid-travel rests where it ends (the release rule
    only).
11. `HeaderMetrics` has no `fitting` field, so the storage line is corrected. The min/max accessors read the metrics and
    the zoom (two channels, not one), and a value geometry returns the content's bounds.
12. The refresh trigger "at `E + trigger` of finger travel" is corrected to the displayed (rubber-banded) pull. The 1:1 drag
    row now allows the pan's start slop.
13. Must-cover: T1 gains `.keepTextSize` for the `.stretch .headerFollows` cell (its other `.stretch` cells are
    `.keepTextMagnified`).
14. Q1 is flagged as departing from the orchestrator's binding "ONLY the band" wording, and blocks build step 4.
15. R4 notes that the compiler lists the sites but does not classify them. R8 notes that `signedPull`'s hold-free
    `free(s)` shifts a bottom pull by `a·hold.top` during a top hold (until D71).

## User decision (2026-11-10)

The user: "Accept all twelve". Every recommended answer in section 7 is adopted:
- Q1: travel = L + band under `.headerFollows` (lift consumed first). This supersedes the orchestrator's "ONLY the band" wording.
- Q2: honest `contentSize` / `contentInsets`, plus new `ZTronScrollGeometry.minimumContentOffset` / `maximumContentOffset`.
- Q3: `rest: .anywhere` ships.
- Q4: the option also applies when the content overflows by less than the travel.
- Q5: the indicator is shown over the grown range.
- Q6: `.basedOnSize` bounces.
- Q7: reach-edge and the `defaultScrollAnchor` anchors use the content's own end; (b) `scrollTo(edge: .bottom)` goes to the grown (collapsed) end.
- Q8: option (b), a backdrop tail revealed by the collapse.
- Q9: no new VoiceOver actions.
- Q10: the name `fittingScroll: ZTronHeaderFittingScroll`.
- Q11: run G0 once during the UI step, for the docs only.
- Q12: confirm D100 at merge.

The draft is approved for building, including its SPEC text after the skeptic's changes. Build on the folded tip, after the d76-tip-fold workflow (wf_aa0b0b94-668).
