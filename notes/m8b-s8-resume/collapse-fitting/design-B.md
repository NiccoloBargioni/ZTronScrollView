# Collapsing the header over content that fits (`fittingScroll:`): design B, parity- and API-first

Designer B, 2026-11-10. Base `claude/cool-stonebraker-0015c9` at 4e47af8 (read only). No code, no measurements were run
(see section 1.4 for why, and gate G0 for the optional check). Proposed D-number: **D100** (the highest number on main, in every
branch's `Orchestration.md` and in `git log --all` is D99; another designer working in parallel may claim the same number, so
it is assigned at merge).

The requirement (user, 2026-11-09): "E se scorro verso l'alto vorrei avere la possibilità di far collassare l'header invece di
ricevere un bounce" ("When I scroll up, I'd like the option to collapse the header instead of getting a bounce"). Scope as the
orchestrator clarified it: content that fits (`c + R <= V`), opt in, the default unchanged; the range grows only by the
mode's band; a release snaps to the nearer end and stays there.

Notation: `R` resting height, `min`, `band` (`.compress`: `R - min`; `.slideBehind`: `R`), `A = aci.top - hold`
(`HeaderMath.base`), `o' = o.y + A`, `L` the D75 lift (`slack * a`, only for `.headerFollows`), `s` zoom, `V` viewport
height. `N = c*s + aci.top + aci.bottom - V` is the content's own scroll range (it is `<= 0` when the content fits).

---------------------------------------------------------------------------------------------------------------------------

## 0. Summary

- **Native reference (section 1).** No native construction keeps a header collapsed over short content by default. A
  UIKit large title (`UITableView`, `alwaysBounceVertical = true`) and SwiftUI's `NavigationStack` large title over a short
  `ScrollView` / `List` both collapse only for the length of the rubber band. The title tracks the rubber-banded offset and
  comes back with the bounce. ZTron's `.bounce` today does the same: `HeaderMath.headerOffset` does not clamp `o'`, so the
  header compresses with the rubber band and comes back. **The default is therefore already the parity default.** The
  opt-in mirrors the idiom native developers use when they want the collapse to stay: they extend the range (UIKit
  `contentInset.bottom` or a footer, SwiftUI 17+ `.contentMargins(.bottom, x, for: .scrollContent)`) so the bar's
  snap-on-release (UIKit snaps the bar to large or inline through the target offset) has somewhere to land.
- **API (section 2).** A new parameter, `fittingScroll: ZTronHeaderFittingScroll = .bounce`, placed right after
  `fittingContent:`. It is source compatible because it is defaulted and its label is new. `ZTronHeaderFittingScroll`
  is a struct, following the repo's `ZTronHeaderCollapseBehavior` precedent:
  `.bounce` (default, today's behaviour bit for bit), `.collapse` (= `.collapse(rest: .nearestEnd)`) and
  `.collapse(rest: .anywhere)`. The `rest:` option exists because UIScrollView parity (`.anywhere`) and the user's request
  (`.nearestEnd`) are both legitimate: under the feedback rule a contested behaviour becomes an enum option with the
  recommended default.
- **Mechanism (section 5).** The extension is a **floor on the offset range's upper bound**, `maxY >= E - A`. `E` is the
  header's travel: `band`, or `L + band` under `.headerFollows` (open question Q1). The floor goes in the physics package
  (`AxisBounds`) and is cold metrics data (`ScrollMetrics.rangeFloor`), so every consumer of the bounds gets it: physics,
  clamp, rubber band, snap, commands, refresh pulls, nested `canFollow`, `.basedOnSize`. Nothing new is drawn. The only
  per-frame change is the `.preserve .headerFollows` header, which rises by the lift before it compresses. That is one
  `min`/`max` in an effect that already exists. The cost per frame is that of a long-content collapse.
- **Geometry (section 2.4).** `ZTronScrollGeometry.contentSize` stays the measured size and `contentInsets` stay the real
  insets, as in SwiftUI's own `ScrollGeometry`. A new `maximumContentOffset` / `minimumContentOffset` pair reports the range
  with the extension. Reach-edge, `defaultScrollAnchor(…, for: .initialOffset / .sizeChanges)` and the readers' derived
  "at the bottom" use the content's own range. Gestures, physics, clamps, commands, indicators and refresh pulls use the
  extended one. Open question Q2 gives the alternatives (the extension in `contentInsets.bottom`, the UIKit idiom, or a
  grown `contentSize`).

---------------------------------------------------------------------------------------------------------------------------

## 1. Native reference

### 1.1 UIKit large title (`UINavigationBar.prefersLargeTitles`, `navigationItem.largeTitleDisplayMode = .always`)

| | 17.5 | 18.x | 26.x | 27.0 |
|---|---|---|---|---|
| Short content, `alwaysBounceVertical = true` (UITableView / UICollectionView default), drag up | the large title shrinks with the rubber-banded offset (the bar tracks `contentOffset`; the rubber band is `f(x) = (1 - 1/(x*0.55/d + 1))*d`) | same | same, in the 26 look (the title moves with the content, Liquid Glass bar) | expected same |
| Release | the scroll view bounces back to its top; the title grows back to large; **it never stays collapsed** | same | same | expected same |
| Short content, `alwaysBounceVertical = false` (plain UIScrollView default) | no drag, no collapse | same | same | same |
| Long content, release with the bar between large and inline | the navigation controller moves the target content offset so the bar ends **large or inline** (snap to the nearer end, velocity-aware, in `willEndDragging`) | same | same | expected same |
| How apps make it stay collapsed | they extend the range: `contentInset.bottom += collapse distance` or a footer/spacer, so the target-offset snap can land inline | same | same | same |

Confidence: 17.5 and 18.x come from platform knowledge and the common "large title won't stay collapsed with few rows"
report. They were **not measured in this session**. For 26.x and 27.0 the short-content outcome follows from the same
UIScrollView range rules (an offset past `max` always springs back). The look of the title differs on 26+, but the
bounce-back does not.

### 1.2 SwiftUI's native ScrollView

| | 17.5 | 18.x | 26.x / 27.0 |
|---|---|---|---|
| `NavigationStack` + `.navigationTitle` (large) over a short `ScrollView` / `List`, `.automatic` bounce | transient collapse with the rubber band, back on release (the bar is UIKit's: 1.1) | same | same (26+ look) |
| `.scrollBounceBehavior(.basedOnSize)` (16.4+), short content | no drag, so the title never collapses | same | same |
| A header in `.safeAreaInset(edge: .top)` | never collapses (static inset) | same | same |
| A header as the content's first row | scrolls away 1:1 only within the range; short content cannot scroll it away (bounces back) | same | same |
| The native way to keep it collapsed | `.contentMargins(.bottom, x, for: .scrollContent)` (17+) extends the range; the large title then snaps inline and stays | same | same |

### 1.3 ZTron today (`.bounce`, read from the code)

`HeaderMath.headerOffset` returns `o.y + A` unclamped, and `covered = clamp(o', 0, band)`. During the rubber band past
`max = min`, the header compresses by the rubber-banded distance, then expands with the spring. This is the transient
collapse of 1.1 and 1.2, so **`.bounce` is already the parity default** and stays bit for bit.

### 1.4 Why nothing was measured

The default is fixed by the orchestrator, and it already equals the native behaviour above. The opt-in mirrors the native
range-extension idiom, whose behaviour follows from UIScrollView's range rules, which ZTron already matches (S6). No
measurement could change the API or the mechanism. Gate **G0** (optional, about 20 min, before build step 1, in the ONE UI
lane) confirms the 1.1 row "release" on 17.5 and 27.0 for the docs: a UIKit `UITableViewController` with 3 rows and
`prefersLargeTitles` in the demo's native lane. If a run shows the bar staying collapsed on some OS, `.collapse` becomes the
parity behaviour there, and the docs say so. The design does not change.

---------------------------------------------------------------------------------------------------------------------------

## 2. Public API

### 2.1 Type

```swift
/// What scrolling does when the content is too short to scroll the header away: the `fittingScroll:` parameter of
/// `withScalingHeader` (D100). "Too short" means the content's own range, `contentSize + insets − viewport`, is shorter than
/// the header's collapse travel: content that fits, and content that overflows by less than the travel.
/// A struct, like ``ZTronHeaderCollapseBehavior``, so both `.collapse` and `.collapse(rest:)` can be written.
public struct ZTronHeaderFittingScroll: Hashable, Sendable {
    /// Where a drag released inside the travel comes to rest (with `snap: .disabled`; any other `snap:` decides itself).
    public enum Rest: Hashable, Sendable {
        /// The recommended default: the nearer end, expanded or collapsed, velocity-aware (as `.immediately(at: [0, 1])`),
        /// only while the travel is longer than the content's own range. Longer content rests where it is released, as
        /// without `.collapse`.
        case nearestEnd
        /// Where it is released, as a UIScrollView whose range grew by the travel would rest.
        case anywhere
    }

    /// The default (today's behaviour, and the native one): the header's travel adds nothing to the range. A drag up on
    /// content that fits rubber-bands, the header compresses with the rubber band and comes back with the bounce.
    public static let bounce: Self
    /// `.collapse(rest: .nearestEnd)`.
    public static let collapse: Self
    /// The range is at least the header's collapse travel, so a drag up collapses the header (1:1, no rubber band) and
    /// it can stay collapsed: `.compress` collapses through `R − min`, `.slideBehind` through `R` (`min` ignored), and
    /// `fittingContent: .headerFollows` first consumes the lift `L` (the header rises with the content, or a `.stretch`
    /// header shrinks back to `R`). Past the travel it rubber-bands like any edge. A release rests per `rest`.
    public static func collapse(rest: Rest) -> Self
}
```

### 2.2 Placement and signature

`withScalingHeader(size:collapse:pull:snap:fade:background:overflow:fittingContent:fittingScroll:stretchContent:header:)`,
with `fittingScroll: ZTronHeaderFittingScroll = .bounce` right after `fittingContent:` (the two fitting knobs read together).
It is source compatible: the parameter is defaulted, a defaulted parameter may be skipped between labelled arguments, and
the existing `fittingContent:` → `stretchContent:` calls compile unchanged. The deprecated `scalingBehavior:` overload is
unchanged (it maps to `.bounce`). Add a parity-matrix row: "`fittingScroll:` (D100), ours; native equivalent:
`.contentMargins(.bottom, travel, for: .scrollContent)` plus the navigation bar's snap".

Name rationale: `fittingContent:` says where content that fits sits, and `fittingScroll:` says what scrolling does with it.
It covers every route, not only drags: VoiceOver, keyboard, `scroll(to:)`, `snapHeader`. Rejected names: `fittingCollapse:`
(a Bool in disguise, with no room for `rest:`), `shortContentCollapse:` (introduces a third vocabulary beside "fitting"),
and `alwaysCollapsible:` (reads as a Bool, and Bools become enums here under the feedback rule).

### 2.3 Doc comment (parameter list of `withScalingHeader`)

> - fittingScroll: what scrolling does when the content is too short to scroll the header away
>   (``ZTronHeaderFittingScroll``): `.bounce` (the default, as a native scroll view) rubber-bands, and the header follows
>   the rubber band and comes back; `.collapse` makes the range at least the header's collapse travel, so a drag up
>   collapses the header, a release rests at the nearer end (expanded or collapsed) and stays, and past the travel it
>   rubber-bands. `snap:` positions, when given, replace the nearer-end rest. Inert without the vertical axis (a banner) and
>   without a travel (`min >= R` under `.compress`). The content's size, insets and edges are unchanged: reach-edge
>   callbacks and `defaultScrollAnchor(_:for:)` see the content; ``ZTronScrollGeometry/maximumContentOffset`` includes the
>   travel. A change at run time animates in the transaction it is made in (`withAnimation`) and lands in one frame
>   otherwise. A collapsed header opens when `.collapse` is removed.

### 2.4 What `ZTronScrollGeometry` reports

| | `.bounce` (today) | `.collapse`, extension active (`N < E`) | `.collapse`, `N >= E` (long content) |
|---|---|---|---|
| `contentSize` | measured | **measured** (unchanged) | measured |
| `contentInsets` (= `adjustedContentInset`) | real | **real** (unchanged) | real |
| offset range y | `[-aci.top, max(-aci.top, c*s + aci.bottom - V)]` | `[-aci.top, E - A]` | as `.bounce` |
| `maximumContentOffset` (new) / `minimumContentOffset` (new) | the range above | the range above | the range above |
| `header.progress`, `height`, `lift`, `stretch` | today | the travel's position (`lift` and `stretch` fall to 0 while `L` is consumed) | today |

What a native user expects from "a UIScrollView whose contentSize grew by the band" is that offsets reach
`contentSize + insets.bottom − bounds.height` and no further. Under this recommendation that identity fails by up to `E − N`
while the header is collapsed. Code that computes "overscrolled at the bottom" from the native formula would see the
collapsed rest as an overscroll. The design accepts that and documents it, and gives the exact range through
`maximumContentOffset`, because both alternatives break things that are more common:
- Reporting the extension in `contentInsets.bottom` (the UIKit idiom) makes `contentInsets` disagree with
  `ZTronScrollState.adjustedContentInset` and with the slack that D75 aligns content by. A user who places an overlay by
  the bottom inset, or computes alignment from it, would see a phantom inset.
- Growing `contentSize` contradicts "measured below the transform" (S8), and breaks user logic like "content fits → hide
  the footer".
Open question Q2 asks the user to pick if the recommendation is contested.

### 2.5 Snap: forced or following `snap:`

- When `snap:` is not `.disabled`, it **always** decides (its positions and its mode), for short and long content alike,
  as today.
- `snap: .disabled` with `.collapse` (`rest: .nearestEnd`): while the extension is active (`N < E`), a release whose
  projected landing lies inside the open travel goes to the nearer end. It goes through the `.immediately` pipeline
  (`HeaderSnapBehavior` after the user's target behaviour, so `willEndDragging` sees it). With longer content the release
  is free, as without `.collapse`: long content does not change behaviour because of this option.
- `.collapse(rest: .anywhere)`: nothing is implied (UIScrollView parity with the grown range).
- Why not always force it: a developer's explicit `snap:` (for example `[0, 0.5, 1]`) must keep working. Why not leave
  short content free by default: over short content a drag can do only one thing, collapse the header, so a half state
  reads as a stuck header. The user asked for the nearer end.
- `.headerFollows` (travel `L + band`): position 0 is the rest `o' = 0` (lifted). A position `p > 0` is
  `o' = L + p*band` (progress counts the band only). The "risen, not compressed" point `o' = L` is not a rest position.
- `snapHeader(to:)` works over short content under `.collapse`. Today it is clamped to a no-op there ("collapse is limited
  by the content's bounds"). `.collapsed` → `o' = E`, `.progress(p)` → as above, `.height(h)` → `L + (R − clamp(h))`.
  App-placed positions are kept: the nearer-end rule applies only to releases and to the resize settle (section 3).

---------------------------------------------------------------------------------------------------------------------------

## 3. Behaviour table

### 3.1 Travel `E` (the range's floor is `maxY >= E − A`)

| `collapse:` | `.topAligned` | `.headerPinned` | `.headerFollows` `.preserve` | `.headerFollows` `.stretch` (both `stretchContent:`) |
|---|---|---|---|---|
| `.compress` | `R − min` | `R − min` (the gap `slack*a` below the header stays) | `L + R − min`: header and content rise together by `L` (the header leaves the lift), then it compresses | `L + R − min`: the header shrinks back from `R + L` to `R` (D75: geometry at `o' − L`), then it compresses |
| `.slideBehind(parallax: 1)` | `R`: the header moves with the content and leaves the screen | `R` | `L + R`: rise by `L`, then it moves up with the content | `L + R`: shrink back by `L`, then it slides |
| `.slideBehind(parallax: k)` | `R`: covered; the header moves up `k*c` | `R` | `L + R` | `L + R` |

`.stretch` without `.headerFollows` has no growth at rest, so its row is the `.preserve` one. Under `.headerFollows` the
`.stretch` path already maps `o' − L` (D75 s10), so only the range changes. The `.preserve .headerFollows` header rises by
`min(max(o', 0), L)` and its collapse input becomes `o' − min(max(o', 0), L)`. This applies **in `.collapse` only**, because
in `.bounce` it would change an established look (today it compresses while lifted). See Q1 for the alternative ("ONLY the
band", the orchestrator's wording): with it, the collapsed `.preserve` header floats `L` below the top, and a `.stretch`
header stops at `min + L`.

### 3.2 Interactions (every row of 3.1, `rest: .nearestEnd`, `snap: .disabled`, unless stated)

| Interaction | Result |
|---|---|
| Drag up from rest | 1:1 through `E` (no resistance), then the rubber band at the far end. The header follows section 3.1. The fade's collapse weight and `progress` follow the band. The content's bodies never run (S4). |
| Release near rest (landing `< E/2`, velocity-aware) | Back to rest on the clock's target-retarget path (the decay re-solved to land on it, or the spring). |
| Release near collapsed | To `E`. It **stays**: the rest is in range, and nothing pulls it back. |
| Fling up | The projected landing is past `E`. The decay crosses the far edge and hands off to the edge spring (a small overshoot, as at the bottom of long content), then rests at `E`. |
| Drag down from collapsed | Through the travel 1:1, then the pull past the top: `.preserve` opens the gap (`.openGap` / `.followContent`), `.stretch` grows. One continuous drag. Released inside the travel, it goes to the nearer end. |
| Fling down from collapsed | Expands, crosses the top edge, and gets the top-edge spring (a `.stretch` header grows briefly). The refresher rules for a crossing are S9's, unchanged. |
| Top refresher pull | Unchanged from rest. During a hold (`o' = −H`) a drag up first closes the hold's gap, then the travel (`maxY = E − A` is absolute, so it is `H + E` from `min`). The hold ending while collapsed moves nothing (`A` and the floor are unchanged). `beginRefreshing()` while collapsed changes only the mode (it is not at the top edge), as for long content. |
| Bottom load-more refresher (pull past the bottom) | Today a drag up on short content pulls load-more at once (`max = min`). Under `.collapse` it first collapses the header, then pulls past the travel's end. Documented. `onZTronScrollReachEdge(.bottom)` stays **content-based** (short content has always reached its end), so infinite loaders still fire for short first pages. |
| `snap: .immediately([0, 0.5, 1])` or `.afterFinishAccelerating` | Their positions and mode replace the nearer end (2.5). |
| `rest: .anywhere` | Rests where released, as a UIScrollView with the grown range. |
| `scroll(to:)`, `scrollTo(id, anchor:)`, `setContentOffset` | Clamped to the extended range: `scrollTo(row, anchor: .top)` may now collapse the header, as with long content. Positions inside the travel are kept (no forced snap after an app command). |
| `scrollToTop()` | To rest (expanded; the hold's gap included). |
| Keyboard scrolling (page down / end) | To `E` (collapsed). Page up / home goes to rest. |
| `defaultScrollAnchor(.bottom, for: .initialOffset)` | Starts **expanded**: initial placement and `.sizeChanges` use the content's own range (Q6). |
| Rotation / resize (S7) | `HeaderResizeAnchor` as today: `.collapsed` keeps the visible centre below the collapsed header and stays collapsed (if the content still fits, the new rest is the new floor, `E' − A'`; `R` may change with `.aspectRatio`, `.capped`, `.refit`). `.top` keeps `o' <= 0`. `.progress` keeps the progress; with `.nearestEnd`, an idle header inside the travel once the resize closes settles to the nearer end (`settleHeaderSnap` on close). |
| Content grows to overflow mid-collapse or while collapsed | `maxY = max(natural, floor)` is continuous, so the offset is kept: the header stays where it is, and the content can then scroll past it. No jump in any transaction. |
| Content shrinks from long (scrolled to the bottom) to fitting | The clamp lands on the new `maxY` (the floor), so the **header stays collapsed**. Today it reopens. This is a change only under the opt-in, and it is animated in the transaction (D75 adoption). |
| Pinch (zoomable variant) | The floor depends on the zoom only through `L` (`.headerFollows`), which `AxisGeometry` evaluates as `alignmentPadding(at: s)`. Zoomed content longer than viewport + travel uses its own range. |
| Option change `.collapse → .bounce` while collapsed | The floor goes, so the clamp is to rest: the header opens, on the change's curve under `withAnimation`, in one frame otherwise. `.bounce → .collapse`: nothing moves. |
| `fittingContent:` change while collapsed | The travel changes (`band` ↔ `L + band`), so the progress is kept (`keepProgress`): a collapsed header stays collapsed. |
| `.scrollBounceBehavior(.basedOnSize)` | The extension makes the axis scrollable (`AxisBounds.isScrollable`), so the drag collapses and rubber-bands past the travel, as a UIScrollView with the grown range does. `.bounce` with `.basedOnSize` is unchanged (no drag). |
| `bounces = false` | Collapses 1:1 and stops hard at both ends. |
| Nested (`canFollow`, rule 5) | The inner can follow upward until collapsed, then the outer takes over. With `.bounce` it is unchanged (the outer scrolls at once). This is the native behaviour of nested UIScrollViews with the grown range. |
| Banner (no vertical axis) / no travel (`min >= R` under `.compress`) / header unresolved | Inert. A DEBUG note is written once. |
| Sheet (D87 proxy path, D94, unmerged) | The proxy UIScrollView's contentSize must include the extension, so UIKit's sheet sees a scrollable view. D94's push gate applies once collapsed. On the pure SwiftUI 18.x path the sheet may share the drag (D46). This is risk R6. |

### 3.3 Accessibility

- The library has no VoiceOver scroll actions (`accessibilityScrollAction` is not in the code; S6 lists them as a
  requirement). When they land, they map as follows: page forward → `E` (collapsed), page back → rest, and the page
  announcement says "Header collapsed" / "Header expanded" (an announcement, not a new element).
- No new accessibility element or custom action is added: a native large title has none (PA1–PA5 aim for tree parity).
  Q7 asks whether named actions ("Collapse header" / "Expand header") on the header container are wanted.
- A collapsed `.compress` header with `min > 0` stays in the tree at its live frame. `min = 0` and a fully covered
  `.slideBehind` header are hidden, as today. PA4 (a hidden header's controls stay hittable in XCUI) applies here too: the
  test plan checks it on this page.

---------------------------------------------------------------------------------------------------------------------------

## 4. Contested behaviours and edge cases

| # | Behaviour | Options | Recommendation |
|---|---|---|---|
| C1 | Rest after a release inside the travel | `.nearestEnd` / `.anywhere` | **`rest:` option, default `.nearestEnd`** (the user's request; `.anywhere` is UIScrollView parity) |
| C2 | Travel under `.headerFollows` | `L + band` (rise, or un-stretch, first) / `band` only | `L + band` (Q1): "collapsed" is the same picture for every `fittingContent:` case and for long content |
| C3 | Geometry reporting | truthful + `maximumContentOffset` / extension in `contentInsets.bottom` / grown `contentSize` | truthful + accessor (Q2) |
| C4 | The extension when `0 < N < E` (content overflows by less than the travel) | applies (`max(natural, floor)`) / only when `N <= 0` | applies. The other option has a discontinuity at `N = 0`: 1 pt of overflow would let the header collapse only 1 pt. |
| C5 | Scroll indicator during the collapse | shown, as a UIScrollView with the grown range (thumb over `content + extension`) / hidden (today's short content) | shown (Q5) |
| C6 | `.initialOffset` / `.sizeChanges` `.bottom` anchors | content range / extended range | content range (Q6): a chat-like `.bottom` start must not start collapsed |
| C7 | VoiceOver custom actions | none / named actions | none (Q7) |
| C8 | `.preserve .headerFollows` in `.bounce` | keep "compress while lifted" / change it to rise-first | keep: changing it would alter an established look (feedback rule) |

Further edge cases (covered by tests): a `.fit` header re-measured while collapsed (`keepProgress`); a keyboard showing
while collapsed (`aci.bottom` grows, the floor is unchanged, the offset is kept; when it hides, the clamp is to the floor,
still collapsed; D64); a first viewport of zero (D90: the floor is computed only once `V > 0`, and the start edge is kept);
paging or `.viewAligned` targets (the header snap composes after them, as today); a `withAnimation { scroll(to:) }` that
crosses `o' = L` (the kink of the rise-first mapping; the per-frame re-derivation of D62 keeps the seam).

---------------------------------------------------------------------------------------------------------------------------

## 5. Mechanism (only enough to cost it; the build designer owns the details)

1. **Physics** (`Packages/ZTronScrollPhysics`, not ScrollArbitration, so the freeze does not apply).
   `AxisGeometry.upperFloor: CGFloat?` and `upperFloorAddsPadding: Bool` (`.headerFollows` consumes `L` =
   `alignmentPadding(at: s)`): `AxisBounds.max = max(lower, content*s + end − viewport, floor + (adds ? pad(s) : 0))`.
   `alignmentPadding` is unchanged (the D75 slack is untouched). Tests go in `scripts/test-physics.sh`.
2. **State.** `ScrollMetrics.rangeFloor: CGFloat?` (cold, `nil` for `.bounce`, a banner or no travel), written where the
   header's metrics, the insets or the hold change (`syncCommit`, `headerSpecChanged`), never per frame. It is carried in
   the resize snapshots: `HeaderResize` gains the floor and lerps it with `base` and `band`. `HeaderSpec` and
   `HeaderSizing` gain `fittingScroll`.
3. **One geometry builder.** `ResizeMath.geometry(…)` takes `floor:` as a **required** parameter, so the compiler finds
   every hand-built site: `makeZoomGeometry`, `RefreshMath.signedPull` (same absolute floor), `ChromeLeaf.overscroll`
   (indicator shrink), `PinchSession`, `TargetRegistry`, `PositionDriver`, `ResizeMath` and `ReachEdgeWatcher`. The last
   one passes `nil` explicitly: reach-edge is content-based.
4. **Header mapping.** For `.preserve .headerFollows` under `.collapse`, `HeaderLiveInput` gets a cold `consumesLift`
   flag. The drawn lift becomes `L − min(max(o', 0), L)` and the collapse input becomes `o' − min(max(o', 0), L)`. This is
   computed in the existing lift and header effects (`HeaderLiftBase` already animates the transform vector) on both
   slots, in 16+'s `HeaderSlotLayout` and in the 15 path's `HeaderFallbackFrame` / `HeaderTranslation` with the same
   function, so 15–16 looks the same. The top refresh indicator's lift follows.
5. **Snap.** `HeaderSnapBehavior.init` also exists for `.collapse(.nearestEnd)` + `snap: .disabled` while
   `N < E`, with positions `[0, 1]`. `HeaderMath.snapOffset` / `offset(for:)` / `nearestSnap` take the travel's lift share
   (`p > 0 ↦ L + p*band`). `settleHeaderSnap` also runs when a resize closes.
6. **Content-range consumers.** `.sizeChanges` / `.initialOffset` and the readers' derived edges use the content's own
   range, then clamp into the extended one (a collapsed header never opens because of them).
7. **Indicators.** `ScrollIndicators.exceeds` / `thumb` take the extended length (C5).
8. **Cost.** No new view, leaf, preference or publish. The bounds gain one `max` per evaluation (per pan event and per
   clock tick, as today). Per frame the work is a long-content collapse: the `.compress` header subtree's layout pass per
   frame, which the native bar does too. S4 holds: the floor is cold, and offsets are render-time transforms.

---------------------------------------------------------------------------------------------------------------------------

## 6. Tests

### 6.1 Unit (physics, host) — `scripts/test-physics.sh`
`AxisBoundsFloorTests`: the floor below, inside and above the natural max; NaN and ±∞; `addsPadding` with the scale;
`isScrollable`; `clamped`; `overscroll`; `nearestEdge`.

### 6.2 Hosted — `scripts/test.sh -only-testing:ZTronScrollViewTests/HeaderFittingScrollTests`
- The range per row of section 3.1 (compress, slide 1, slide 0.4) × (top, pinned, follows) × (preserve, stretch +
  both `stretchContent:`), at `zoom` 1 and 2, with and without a refresh hold.
- `.bounce` is bit for bit today's (bounds, rubber band, header geometry at 10 rubber-banded offsets).
- Release retarget: the nearer end, velocity-aware, `willEndDragging` sees it; `rest: .anywhere`; explicit `snap:` wins;
  long content is free.
- `snapHeader(to:)` with every target over short content; the `.headerFollows` position mapping.
- Clamp: a shrink from long-at-the-bottom to fitting stays collapsed; growth to overflow mid-travel keeps the offset; the
  option toggles (animated / unanimated; the D75 adoption path).
- Geometry: `contentSize` measured, `contentInsets` real, `maximumContentOffset`; reach-edge `.bottom` content-based;
  `.initialOffset .bottom` starts expanded.
- `canFollow` / `.basedOnSize` / `bounces = false` resolution (`PanEnvironment`).
- `RefreshMath.signedPull` top and bottom; the hold ending while collapsed moves nothing.
- Resize: `.collapsed` and `.progress` anchors (the settle to the nearer end); D90's zero first viewport.
- Seam: the drawn-frame sampler of `HeaderFittingContentTests` (header bottom vs content top per display frame) through
  `o' = L` for `.preserve .headerFollows`, and in a `withAnimation { snapHeader(to: .collapsed) }`.
- S4: `content.body` 0 and `header.builder` 0 over a full collapse and expand.

### 6.3 Demo UI ("Short content" page, `Demo/ZTronScrollViewDemo/ShortContentScreen.swift`), 4 OSes
Demo changes: a `short.scroll` picker ("Bounce" / "Collapse") and a `short.collapse` picker ("Compress" / "Slide" /
"Slide 1"). Launch arguments: `-ZTronShortScroll bounce|collapse`, `-ZTronShortCollapse compress|slide|slide1|slide<k>`,
`-ZTronShortRest nearest|anywhere`, `-ZTronShortSnap none|immediately|after|mid`,
`-ZTronShortBounce automatic|basedOnSize|never`, `-ZTronShortRefresher 0|1`.

A **fixed-size** readout leaf, `short.readout`, carries progress, height, lift, stretch and `o'` rounded, as its
accessibility value. It is a fixed size so its growth never resizes the viewport (memory note). `HeaderProbe`'s maxima are
reset per run. New file: `ShortCollapseUITests.swift`.

| Test | Configurations | Assertion |
|---|---|---|
| T1 drag up 300 pt, hold 0.3 s, release | 12: compress × {top, pinned, follows} × {preserve, stretch}; slide 0.5 × {top, follows}; slide 1 × {top, follows} × {preserve, stretch} | progress 1 after a 2 s settle, and still 1 after 3 more s; height = min (compress) / covered (slide) |
| T2 drag up 0.3·E, release | same 12 | back to progress 0, lift = L (follows) |
| T3 drag up 0.7·E, release | compress top / follows; slide 1 top | collapsed |
| T4 fling up (velocity 4000) | compress top; slide 0.5 follows stretch | collapsed, no residual overshoot |
| T5 from collapsed, drag down 400 pt | compress follows preserve; compress top stretch | expanded; the refresher triggers and ends; header back at rest (stretch 0) |
| T6 from collapsed, drag down 0.2·E | compress top | stays collapsed |
| T7 regression: `.bounce`, drag up 300 | compress top, follows | back to rest (today's behaviour) |
| T8 "Add" (animated) while collapsed until overflow | compress follows | still collapsed; seam ≤ 0.5 pt (probe vs `HeaderRow(0)` frame) |
| T9 long → "Remove" to fitting while scrolled to the bottom | compress top | stays collapsed |
| T10 rotate landscape and back while collapsed | compress top; slide 1 follows | stays collapsed; the first row's centre within 0.5 pt (S7) |
| T11 render counters over T1 | compress follows stretch `.keepTextSize` | `content.body` 0, `header.builder` 0 |
| T12 `-ZTronShortSnap after`, release with velocity mid-travel | compress top | rests at the nearest position after the deceleration |
| T13 `-ZTronShortBounce basedOnSize` | bounce vs collapse | no drag with bounce; collapses with collapse |
| T14 accessibility: collapsed with min 64 | compress top | header in the tree at its 64 pt frame; with min 0, absent and not hittable (PA4 check) |
| T15 zoomable (`short.zoomable`), pinch 2× then drag up | compress follows | collapses; header and content stay in place under the pinch |
| T16 cost: busy ms per frame over a 1 s collapse drag (signposts, release build) | compress top; follows stretch | ≤ the same drag on a native `NavigationStack` large-title `List` with 5 rows (its transient collapse) and ≤ ZTron's long-content collapse; median and P90 over 4 runs |

Lanes: 17.5, 18.x, 26.x, 27.0. Use private `simctl clone`s, staggered starts, the ONE machine-wide UI lane
(`mkdir "$(git rev-parse --git-common-dir)/ztron-ui-lane.lock"`), and `scripts/test-demo-ui.sh <dest>
-only-testing:ZTronScrollViewDemoUITests/ShortCollapseUITests`. Also run 27.0 with `--forced` (the 15–16 path) and 17.5
with `--uikit`. Read totals, not only failures. Real 15.0 / 16.0 (the M1 lane, pending): T1, T2, T5, T10, T14 as a
checklist.

---------------------------------------------------------------------------------------------------------------------------

## 7. Risks

- R1: the rise-first mapping (`.preserve .headerFollows`, `.collapse` only) adds a kink at `o' = L`. A transaction-driven
  scroll across it relies on D62's per-frame re-derivation, on both paths. Measure it in the seam lab before step 4 ships.
- R2: `.stretch .headerFollows` turns the D76 crisp engine off mid-drag at `o' = L` (it is on while `g + L > 0`). Open item
  60 (C2, an expensive first frame on engine switches) can show up as a hitch inside the drag. T16 must cover it.
- R3: the native offset formula (`contentSize + insets.bottom − container`) underestimates the max by up to `E − N` while
  collapsed. User overscroll logic can misfire. Mitigated by the docs and `maximumContentOffset`; Q2 is the alternative.
- R4: two ranges (extended for motion, content-based for anchors and reach-edge) are a new concept. Every hand-built
  geometry site must choose; the required `floor:` parameter makes the compiler find them all.
- R5: the bottom load-more pull now needs the collapse first, and nested outers lose upward drags until collapsed. Both
  are behaviour changes under the opt-in only, and both are documented.
- R6: sheets. The D87 proxy (unmerged) must mirror the extended contentSize, and D94's push gate must agree. On the pure
  SwiftUI 18.x path the sheet may share the drag (D46): the header could collapse while the sheet moves.
- R7: per-frame cost ≤ native. The comparison point is the native transient large-title collapse (T16). The `.compress`
  header's per-frame layout is today's long-content cost and still has to be measured against native there.
- R8: the 15/16 look is unverified on real runtimes (M1 lane pending); `--forced` on 27.0 is the proxy until then.

## 8. Open questions (for the orchestrator / user)

- Q1: under `.headerFollows`, is the travel `L + band` (recommended: "collapsed" is one picture everywhere) or "ONLY the
  band" as worded (the `.preserve` header then collapses floating `L` below the top, and `.stretch` stops at `min + L`)?
- Q2: geometry reporting: truthful sizes and insets + `maximumContentOffset` (recommended), the extension reported in
  `contentInsets.bottom` (the UIKit idiom), or a grown `contentSize`?
- Q3: ship `rest: .anywhere` (UIScrollView parity), or only `.nearestEnd`?
- Q4: does the extension also apply when the content overflows by less than the travel (`0 < N < E`; recommended yes,
  for continuity)?
- Q5: show the scroll indicator during the collapse (recommended: UIScrollView parity with the grown range)?
- Q6: do `.initialOffset` / `.sizeChanges` `.bottom` anchors ignore the extension (recommended), so a chat-like view starts
  expanded?
- Q7: named VoiceOver actions on the header (collapse / expand), or none (recommended, native parity) until S6's scroll
  actions exist?
- Q8: run gate G0 (about 20 min, UIKit large title over 3 rows, 17.5 + 27.0) to record the native reference in the docs?
- Q9: D100 is free on main, every branch and `git log --all` today. Re-check at merge, since the parallel design may claim
  it.
