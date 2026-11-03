# M9 · Virtualizing lazy containers (design)

Scope: SPEC S8 "Lazy containers" (l.346–349 at cc4be69), S4 (l.97–120), S10 "The live header height counts as part of the top
inset" (l.610–611). Builds on M2 §4–5/§7 (layout host, transform, viewport observation, readers), M5 §6 (`.sizeChanges`, resize
intent) and M6 §2 (`TargetRegistry`, `ztronScrollID`, `scrollTo`, `ZTronScrollPosition`). Names per CLAUDE.md. No UIKit, no reflection.
**Refreshed 2026-11-01** against D17–D73: §2–§6 carry the changed formulas and types in place, marked (A1)…(A13); the reasons and the
decisions they follow are in "Amendments (2026-11)" at the end, with the new open questions, risks R1–R8 and the re-checked builder split.

## 1. Principle

A lazy container is an ordinary content view whose **body depends only on cold, bucketed state**: the materialization window
(`LazyWindow`, Equatable) and a layout `version`. Offset/zoom never reach its body (S4-3). Per scroll frame the only work is the
window probe's transform (two binary searches) and, with pinned views, one `GeometryEffect` evaluation per materialized pinned view
(A5: no body runs, the pin interpolates in the content's own transaction). Geometry is a model
(`LazyLayoutModel`, reference type, never observed) that holds one length per *line* (row of lanes) for all N items — estimate
or measured — so the container's size is defined for every item at every time and only changes at flushes (§4).

## 2. Types and signatures

```swift
// Lazy/ZTronLazyStacks.swift — public surface. Same parameter lists as SwiftUI (ViewBuilder form) + data-driven forms.
public struct ZTronLazyVStack<Content: View>: View {
    public init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = .init(),
                @ViewBuilder content: () -> Content)                                   // 18+: subviews path (§3); 15–17: eager LazyVStack (documented)
    public init<Data: RandomAccessCollection, ID: Hashable, Row: View>(_ data: Data, id: KeyPath<Data.Element, ID>,
                alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = .init(),
                @ViewBuilder row: @escaping (Data.Element) -> Row) where Content == ZTronLazyRows<Data, ID, Row>   // virtualizes on 15+
    public init<Data, Row>(_ data: Data, …) where Data.Element: Identifiable                                          // id: \.id
    public init<S: RandomAccessCollection, SID: Hashable, R: RandomAccessCollection, RID: Hashable, Header: View, Footer: View, Row: View>(
                sections: S, id: KeyPath<S.Element, SID>, rows: KeyPath<S.Element, R>, rowID: KeyPath<R.Element, RID>,
                alignment:…, spacing:…, pinnedViews:…, @ViewBuilder header: @escaping (S.Element) -> Header,
                @ViewBuilder footer: @escaping (S.Element) -> Footer = { _ in EmptyView() }, @ViewBuilder row: @escaping (R.Element) -> Row)
                where Content == ZTronLazySections<S, SID, R, RID, Header, Footer, Row>
}
public struct ZTronLazyHStack<Content: View>: View   // same inits, VerticalAlignment, axis .horizontal
public struct ZTronLazyVGrid<Content: View>: View {  // + columns: [GridItem]; ZTronLazyHGrid: rows: [GridItem]
    public init(columns: [GridItem], alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = .init(), @ViewBuilder content: () -> Content)
    // + the three data-driven forms above with `columns:` first
}
extension View { public func ztronLazyConfiguration(_ c: ZTronLazyConfiguration) -> some View }   // environment
public struct ZTronLazyConfiguration: Equatable, Sendable {
    public var estimatedLength: CGFloat?   // nil → 44 pt until first measurements, then running mean of measured lines
    public var overscan: CGFloat = 1.0     // × window unit u (A2: the whole viewport length / zoom band, never the unobscured length), each side
    public var bucket: CGFloat = 0.5       // × u; window edges snap to bucket multiples
    public var maxRetargets: Int = 4       // scrollTo refinement bound (§6)
}

// Lazy/LazyLayoutModel.swift — internal, one per container, reference type, not observed
struct LazyWindow: Equatable { var firstBucket: Int; var lastBucket: Int; var crossLength: CGFloat /* lane-resolving dim, snapped */ }   // 8-byte fields: no padding (D43)
struct LazyLine: Equatable { var kind: Kind /* .items(section, firstItem, count) | .header(section) | .footer(section) */; var length: CGFloat; var isMeasured: Bool }
@MainActor final class LazyLayoutModel: LazyFrameProvider {
    let axis: Axis; var lanes = 1; var spacing: CGFloat; var laneSpacing: CGFloat; var laneLengths: [CGFloat]   // GridItem resolution (same rules as LazyVGrid)
    private(set) var lines: [LazyLine]; private(set) var positions: [CGFloat]  // prefix sums incl. spacing; positions.count == lines.count + 1; total = positions.last
    var measured: [CrossKey: [AnyHashable: CGFloat]]     // (A7) by snapped cross length (2-entry LRU), then by id (rows: AnyHashable(ID) of the data's ID type;
                                                         // headers/footers: private `LazyEdgeKey(section, role)`, never accepted by a position binding, A9)
    var pending: [(line: Int, length: CGFloat)]          // reported this pass, committed at flush
    var anchorLine: Int; var lastRect: CGRect            // first line intersecting the unobscured top at the last flush; last probe rect
    var origin: CGPoint                                  // container frame origin in the content space (cold observer, mandatory since D44, A10)
    var retained: Set<AnyHashable>                       // (A13) ids kept materialized outside the window (a lifted reorder row)
    func rebuild(count: Int, sections: [(items: Int, hasHeader: Bool, hasFooter: Bool)], ids: (Int) -> AnyHashable, estimate: CGFloat)
    func window(visible: CGRect, viewportLength: CGFloat, zoom: CGFloat, config: ZTronLazyConfiguration) -> LazyWindow
                                                         // (A2) visible = whole visibleRect (content units); u = viewportLength / 2^⌊log₂ zoom⌋; §4
    func lines(in w: LazyWindow, config:) -> Range<Int>                                  // binary search on positions, clamped; ∪ retained
    func report(line: Int, length: CGFloat)                                              // `!=`-guarded vs committed; appends to pending; schedules flush (§4)
    @discardableResult func flush(into state: ZTronScrollState?) -> Bool                 // §4 (A4 offset rules); returns true when positions changed
    func frame(ofLine i: Int) -> CGRect; func line(at p: CGFloat) -> Int
    // LazyFrameProvider
    func frame(of id: AnyHashable) -> (rect: CGRect, isEstimate: Bool)?; func frames(in rect: CGRect) -> [(id: AnyHashable, rect: CGRect)]
    func nearest(to p: CGPoint) -> (id: AnyHashable, rect: CGRect)?; var isTargetLayout: Bool
    func contentPoint(of anchor: LazyAnchor) -> CGFloat?; func anchor(at p: CGFloat) -> LazyAnchor?   // (A7) resize anchor: (id, unit within the line)
}

// Lazy/VirtualLayout.swift (16+) and Lazy/LazyFallbackLayout.swift (15 / forced) — PLACEMENT ONLY (A6), read `model.positions`
@available(iOS 16, *) struct VirtualLayout: Layout {   // sizeThatFits: cross = proposal (nil → max measured lane width, monotone per data identity), main = model.total
    let model: LazyLayoutModel; let first: Int           // placeSubviews: subview k → line first+k (lane via LayoutValueKey), place(at: lane origin + positions[line],
}                                                        //   anchor: alignment → UnitPoint, proposal: (laneWidth, nil)); NEVER subviews[k].sizeThatFits / dimensions(in:) (D45)
struct LazyFallbackLayout<Rows: View>: View {            // ZStack(alignment: .topLeading) { rows.offset(main: positions[line]) }.frame(main: model.total)
}
// Lazy/LazyRowMeasure.swift (A6) — per-row cold size observer on every OS: 16+ background leaf with `onGeometryChange(for: CGSize.self)` (D9's
// (newValue) overload), 15 / forced a background GeometryReader writing to the model directly (no preference: D30). → model.report (one frame after layout).

// Lazy/PinnedLayer.swift (A5) — no per-frame leaf: each materialized pinned header/footer is built in the container body (cold) and wrapped in
struct PinHost: ViewModifier { /* TransformHost pattern: reads the `.target` channel in ITS body, content is a placeholder (header body never runs) */ }
struct PinEffect: GeometryEffect { /* animatableData = ContentTransform's TransformVector; cold: natural, push limit, HeaderMetrics; §5 */ }

// State additions (State/ZTronScrollState.swift) and registry additions (Targets/TargetRegistry.swift)
extension ZTronScrollState {
    func shiftTarget(byContent delta: CGFloat, axis: Axis)   // (A8) unscaled δ; target += s_target·δ, presentation += s_presentation·δ, unanimated; clock motion
                                             // re-seeded, pan baseline / pinch anchor shifted through `onTargetShifted`; NO resizeGeneration bump (never read);
                                             // fires didScroll (resolution Q4); never called while a resize is open or in the D19 settle window (A4 rule 1)
    var onTargetShifted: ((CGPoint) -> Void)?              // PanCoordinator: drag baseline += Δ; pinch content anchor += δ (A8)
    var lazyExpectedGrowth: (axis: Axis, length: CGFloat)? // (A4) the next matching setContentSize is pre-anchored (clamp only)
    var pendingLazyTarget: (id: AnyHashable, anchor: UnitPoint, animation: ZTronScrollAnimation?, retargets: Int)?   // anchor frozen at first resolution (A9)
    func lazyFrameDidChange(_ id: AnyHashable)   // from registry after a flush → retarget §6
}
// Render/CenterGeometry.swift: ResizeIntent gains `lazy: LazyResizeAnchor?` (provider, axis, LazyAnchor) — A7 (Fable, D16)
protocol LazyFrameProvider: AnyObject { /* above */ }
extension TargetRegistry { func addProvider(_ p: LazyFrameProvider); func removeProvider(_ p: LazyFrameProvider)
    // frame(of:) -> CGRect? keeps its signature: explicit frames[id] ?? providers.frame(of:) (origin added, estimates included), so
    // PositionDriver.perform no longer parks lazy ids as pending; func isEstimate(_ id:) -> Bool for the refine loop (A9).
    // nearestTarget / nearestAligned / alignedOffsets / PositionDriver.reportedView merge explicit frames with providers.frames(in: queried range)
    // — so view-aligned targets and the D53 write-back exist for unmaterialized lines too (estimates). }
```

## 3. Data flow

```
visibleRect (hot, WHOLE viewport, A2) + viewport length + zoom band  ──► LazyWindowProbe (ReaderProbe, M2 §8) ──► model.window(visible:…)
     (insets, holds and the header never enter the window; the unobscured rect is used only for anchorLine and pins)  │ Equatable LazyWindow
container @State window ◄──────────────────────────────────────────────────────────────────────────────────────┘ (writes only on change)
container body (window, version, data, config)  →  rows = ForEach(data[lines(in: window)], id:) { row(el).background(LazyRowMeasure) }
     16+: VirtualLayout(model, first)  { rows }    15: LazyFallbackLayout(model) { rows }                      ← placement only, from model.positions
     + pinned views (cold, each .modifier(PinHost)) + content-origin observer (cold) + registry.addProvider(model) on appear
LazyRowMeasure → model.report → flush (next run-loop turn, batched) → offset rule (A4) + version += 1 → body → layout → M2 content measurement
     → setContentSize (pre-anchored by lazyExpectedGrowth: clamp only)
```
The probe reads `presentation`, which during a SwiftUI transaction is fed from the drawn offset (`probe.pending` → probeTick), so the window
trails the drawn content by ≤ 1 frame; an animated `scrollTo` also materializes the destination window until it completes (A9).
- **Subviews enumeration.** Data-driven inits enumerate `data` by index (RandomAccessCollection, O(1)); sections flatten to
  `lines` once per `rebuild` (on data identity/count change). The ViewBuilder init on 18+ uses `ForEach(sections: content)` /
  `Group(subviews:)`: lines come from `SectionConfiguration` (header/content/footer subviews), ids from `subview.id`, pinned flags from
  `containerValues`; the container places only `subviews[lines(in: window)]`, so only those bodies run. On 15–17 the ViewBuilder init
  renders SwiftUI's `LazyVStack` eagerly (DEBUG counter `lazy.eagerFallback = 1`, documented in the parity matrix).
- **Why rows don't re-run on a flush**: the container body re-runs and `ForEach` re-invokes `row(el)`, but SwiftUI skips a row's body when
  its view value is unchanged. Rows that capture closures in stored properties re-run on flushes (not per frame); documented, with
  `.equatable()` on the generic `Row` as the fix (never an `EquatableView` inside `AnyView`, which does not gate: D41/D42). Entering/leaving
  rows run once (enter). This is the M9 tier row: *materialized row body: window change only*. (A6) Nothing the library adds measures a
  row through its `Layout` (D45: a measuring `Layout` re-ran content bodies on 17.5), rows are built in the container body, never in a
  per-frame leaf (D42), and row counts are measured as D43 requires (one row type per case, fresh processes, native `LazyVStack` in a
  native `ScrollView` as the baseline over 4 runs).
- **Lane resolution** (grids): `GridItem` fixed/flexible/adaptive resolved exactly like `LazyVGrid` from `crossLength`; 16+ in
  `sizeThatFits` from the proposal, 15 from a background `GeometryReader` → `@State crossLength` (changes on rotation only). Line
  length = max over its lane items (each item reports through its own `LazyRowMeasure`).
- **ViewBuilder ids (A12)**: on 18+ `Subview.id` is opaque (ForEach identity only) and `.id(_:)` is not observable, so that path's scroll
  ids come from a container value written by `ztronScrollID` (18+), read from `subview.containerValues` without running the row body.

## 4. Formulas (per main axis; `p` = model.positions, `L` = line length, `sp` = spacing)

- `p_0 = 0`, `p_{i+1} = p_i + L_i + sp` (last without `sp`), `total = p_N`. Positions are always **top-anchored**; the model never
  stores a residual. Window (A2): `u = V_main / s_q` with `V_main` the whole viewport length on the main axis and `s_q = 2^⌊log₂ s⌋`
  (so `u ≥` the visible content length and changes only on a resize or when the zoom crosses a power of two), `bucketLen = bucket·u`,
  `first = ⌊(top − overscan·u)/bucketLen⌋`, `last = ⌈(bottom + overscan·u)/bucketLen⌉` (M9-s1: shipped as
  `last = first + 1 + ⌈(span + 2·overscan·u)/bucketLen⌉`, one change per bucket, §11 "Measured") with `top`/`bottom` the edges of the whole
  `visibleRect` (content units, origin subtracted), `lines = [line(at: first·bucketLen), line(at: last·bucketLen)]` ∩ `0..<N` ∪ `retained`.
  With `bucket = 0.5`, `overscan = 1` the body runs ≈ 2× per viewport scrolled, and never because a header collapses or stretches, a
  refresh pulls or holds, the keyboard moves or a pinch stays inside one zoom octave.
- **Flush** (one update per run-loop turn, `Task { @MainActor }` when the clock is idle, else at the next tick before `probeTick`):
  commit `pending` into `L`; `estimate := mean(measured[current cross])` applied to all unmeasured lines; `a = anchorLine` (recomputed
  from `lastRect` *before* commit: first line with `p_i + L_i > unobscuredTop`, `unobscuredTop = visibleRect.minY + (I.top + Δh)/s`, A1);
  `δ = Σ_{i<a} (L_i^new − L_i^old)` (unscaled); rebuild prefix sums; `version += 1`; then the **offset rule** (A4), first match wins:
  1. a resize is open or the D19 settle window runs → no shift; the resize intent owns the anchor (A7);
  2. the content fits the unobscured length before or after the flush on the main axis → no shift; `setContentSize`'s alignment rule
     places it (D45 / D63 / D71 padding: whatever they decide);
  3. idle, `positionDriver.initialAnchorHeld` and an `.initialOffset` anchor `a₀` → offset′ = `anchored(a₀, bounds′)` on every OS
     (estimate corrections are not content growth; D55 (a) stays iOS 27-only for real growth; Q5);
  4. idle and the axis sits at its `.sizeChanges` anchored position (±0.5) → offset′ = `anchored(a_sc, bounds′)` (`setContentSize` rule 2);
  5. otherwise `shiftTarget(byContent: δ)` (also while dragging, decelerating or pinching: A8).
  `bounds′` uses `contentSize + Δtotal` on the main axis; the flush stores `lazyExpectedGrowth = Δtotal`, and the next `setContentSize`
  whose main-axis change matches it (±0.5) only clamps (its rules 1–3 already ran here); a mismatch (other content changed in the same
  turn) runs the normal rules. Rule 5 keeps the anchor line's screen position (no jump); lines below it extend the content — UIKit's
  self-sizing behaviour.
- **Same-frame guarantee.** Placement always uses *committed* `L`; a freshly measured row whose real size ≠ committed slot overlaps/gaps
  its neighbour for 1 frame on every OS (A6: rows report after layout; see R3). Entering rows sit at the window edge ≥ `overscan·u`
  outside the viewport, so the slot error is off-screen unless `Σ corrections > overscan·u` or the content moves > `overscan·u` per frame.
- **Data edits** (count/identity change): `rebuild` keeps `measured` by id, re-derives `L`, no `δ` (SwiftUI/UIKit parity: offset
  unchanged when rows are inserted above); the content-size change goes through `setContentSize`'s rules (D55). `anchorLine` is
  re-derived from `lastRect` after rebuild.
- **Cross-size change** (rotation, Split View) (A7): `measured` is keyed by the snapped cross length (2-entry LRU); a line's length is
  `measured[current][id] ?? measured[other][id] ?? estimate`, the mean uses `current` only (falls back to `other`'s while empty), so a
  rotation back restores the exact lengths. Since D17 the resize keeps the normalized centre of the whole content and a target's reflow no
  longer re-anchors it; the lazy model therefore hands the intent a `LazyAnchor` (line id + unit within the line) captured from the drawn
  centre (D18), and the state re-derives the intent's normalized centre on that axis from the provider whenever its version changes while
  the commit is open or in the settle window. The flush itself never shifts then (rule 1): one mechanism, no double correction.
- **Zoom**: everything is in unscaled content units; zooming out enlarges `visibleRect` → bigger window, and `u` doubles per octave.
  Pinned views scale with content (no counter-scaling; documented).

## 5. Pinned headers/footers (SPEC S8 l.348, S10 l.610)

All section headers/footers listed in `pinnedViews` are owned by `PinnedLayer`, never by the row layout: the model reserves their lines
(slot = measured header length), the layer draws each *materialized* header once (one instance → its `@State` is preserved; no duplicate)
at `y = min(max(natural, pinTop), nextHeaderNatural − L_header)`, footers mirrored at `y = max(min(natural, pinBottom), prevFooterNatural + L_prev)`:
```
pinTop    = visibleRect.minY + (I.top + Δh) / s          Δh = HeaderMath.obscuredDelta(offset:zoom:metrics:) = h + translation − R   (A1)
pinBottom = visibleRect.maxY − I.bottom / s − L_footer   I = adjustedContentInset: safe area + developer inset + refresh holds + resting R (D27, M8b-3)
```
`R` is in `I.top` since M8b-3 (D51: M9 reads `obscuredDelta`, never `metrics.headerObscured`). `Δh` is negative while the header
collapses (−(R − min) collapsed), 0 at rest and under a `.preserve` `.openGap` pull (D65: the header stays still, the gap opens below
it), `g` under a `.followContent` (D61) or `.stretch` pull; with D59 `.uncapped` `I.top + Δh` can exceed the viewport (nothing pins
until the content scrolls up). A top hold pins headers below the refresh indicator and an end hold (D71) footers above the load-more
indicator, as `UICollectionView` pins at `adjustedContentInset`; footers pin above the keyboard (D64 keeps it in `I.bottom`).
**Mechanism (A5).** The pinned views are built in the container body (cold) and each is wrapped in `PinHost`, a `ViewModifier` that reads
the `.target` channel in its own body like `TransformHost` (its content is a placeholder: the header body never runs; D42) and applies
`PinEffect`, a `GeometryEffect` whose `animatableData` is ContentTransform's `TransformVector` (offset, scale, insets) and whose cold
inputs are `natural`, the push limit and the `HeaderMetrics`; `effectValue` evaluates `Δh` from its own animated offset (pure) and the
presented resize geometry exactly as ContentTransform does. So a pin moves in the content's own transaction: `withAnimation` scrolls, the
D39 retraction (whose state jumps), the hold's inset animation and a D62 rotation draw pin and content in lockstep. Counters
`lazy.pinHostBody` (tier of `transform.host`), `lazy.pinnedBodies` (must stay 0), `lazy.pinSeam` (DEBUG: frames where a pinned view is
> 0.5 pt from the pin line computed from `probe.pending`). The layer is the container's overlay (`alignment: .topLeading`, hit-testable
above rows), inside the transform so it needs no chrome slot. With `pinnedViews == []` headers/footers are ordinary lines and the layer is
absent.

## 6. `scrollTo`, `ztronScrollID`, target layout, behaviors

- The model registers as a `LazyFrameProvider` (no per-row registry registration; rows only report their size, A6): `registry.frame(of: id)` resolves every id in the
  container, materialized or not, as `(rect, isEstimate)`; explicit `ztronScrollID` frames win. Rows get no automatic `.id` — `ForEach` ids
  already give identity; a developer `ztronScrollID` on a row still registers normally.
- `scrollTo(id, anchor, animation)` with `isEstimate == true` → state animates to the estimated rect (M5/M6 path) and stores
  `pendingLazyTarget`. Each flush that changes that id's frame calls `registry.lazyFrameDidChange(id)` → `state.lazyFrameDidChange`:
  `.uikit` → clock retargets the running curve to the new destination (same remaining duration); `.swiftUI(a)` → re-write the target in
  `withAnimation(a)`; `nil` → unanimated write. Done when `isEstimate == false` and one flush passes without change, or after
  `maxRetargets`. (A9) The anchor is resolved once and frozen in `pendingLazyTarget` (a nil anchor = D55 (c)'s per-OS rule: top on 15–17,
  least scroll on 18+, decided at the first resolution), so a correction cannot flip a least-scroll target between top and bottom. The
  destination is solved by the state's `scrollTo(id:)`, which evaluates the header at the target (`HeaderMath.solveTarget`, SPEC S10) on
  the unobscured rect (`I.top + Δh`). Retargets are programmatic: no D53 write-back. An animated `scrollTo` keeps the destination window
  materialized (window ∪ destination window) until its motion completes, so the landing frame is never blank. `ZTronScrollPosition(id:)`
  follows the same path: `PositionDriver.perform` resolves lazy ids through `registry.frame(of:)` (estimates included) instead of parking
  them as pending; pending stays for "no layout yet" and for ViewBuilder rows without a `ztronScrollID` container value (A12).
- `ztronScrollTargetLayout` on the container sets `model.isTargetLayout`; `alignedOffsets` / `nearestAligned` merge provider frames for
  the queried range, so `.viewAligned` lands on unmaterialized estimated lines. (A9) The landing id of a release decided on an estimate is
  stored as `pendingLazyTarget` (anchor = the behavior's), so flushes during the flight retarget it like a `scrollTo`; a correction after
  landing (one retarget, ≤ 1 pt visible) remains the fallback. `.paging` is viewport-based and unaffected.
- (A8) `shiftTarget` while dragging: `onTargetShifted(Δ)` → `PanCoordinator` shifts the drag baseline by Δ (no tracker reset: the release
  velocity of D49 rev 2 is finger-based) and the pinch session its content anchor by δ; the D31 UIKit observer (15–16), the D34/D37 armed
  observer (18–27) and the D60 opt-in UIKit pan all feed `PanCoordinator`, so one place covers them. While decelerating: each axis's
  `AxisMotion` is re-seeded from `sample(at: now)` as `(position + Δ, velocity)` against `bounds′` (the decay is memoryless and its edge
  hand-off is recomputed for the new bounds; a spring's state is (x, v)), an `.animation` motion shifts origin and destination by Δ:
  the physics package is untouched (D16: Fable reviews the re-seed).

## 7. Edge cases

Empty data → `total = 0`, no probe writes. Window beyond `N` after deletions → clamped. `estimatedLength` set and > measured mean → the
first flush shrinks everything below the anchor (no jump). Variable-height rows above the viewport when scrolling *up* fast: corrections
batched per flush, `δ` can be several hundred pt — still invisible (same update). Two containers in one scroll view → two providers,
`nearestTarget` picks the closest across both. Container after sibling views (D44's implicit stack: `ZTronScrollView { Banner(); ZTronLazyVStack… }`)
or nested in a non-scrolling parent → `origin ≠ 0`, handled by the cold origin observer (A10). `pinnedViews` with zero-height header →
not pinned (matches SwiftUI). Row with `.id()` changed by the developer → treated as leave + enter. Programmatic `offset` writes while a
flush is pending → flush applies its rule on top (order-independent). Two-axis scroll view (cross proposal nil) → cross = max measured
lane width, monotone per data identity (A10). Content overlays (D41) are laid out against the content size, estimates included: a
`.relative` anchor moves at flushes (document; anchor to a row with `ztronScrollID` instead). A focused text field in a row that
leaves the window ends editing (Q6). Short content (fits): no shifts, the state's alignment rule places it (A4 rule 2).

## 8. Render-tier proof and budget

DEBUG counters (M2 harness): `lazy.containerBody`, `lazy.layoutPasses`, `lazy.rowBodies` (sum over rows), `lazy.rowsEntered`, `lazy.windowChanges`,
`lazy.flushes`, `lazy.shiftPt` (Σ|δ|), `lazy.pinHostBody`, `lazy.pinnedBodies`, `lazy.pinSeam`, `lazy.jumpFrames` (frames where the anchor row's
viewport-space position changed by > 1 pt more than the presentation offset did), `lazy.materialized` (gauge), `lazy.preAnchored` (A4 token hits).
Invariants: steady scroll frame → `containerBody 0`, `rowBodies 0`, `transform.effect 1`, `pinHostBody` ≤ `transform.host`, `pinnedBodies 0`;
header collapse / stretch / refresh pull / keyboard / pinch inside one octave with no scroll → `windowChanges 0` (A2); per window change →
`containerBody 1`, `rowBodies == rowsEntered` (D43 methodology, native baseline); per flush → `rowBodies 0`, `jumpFrames 0`; any frame →
`pinSeam 0`. Budget (iPhone 12-class, 44-pt rows, 10k items,
Release): steady frame main-thread ≤ 0.5 ms; window-change update ≤ 4 ms (≈ 10 rows entering); flush ≤ 1 ms incl. the O(N) prefix
rebuild (10k adds; switch to a Fenwick tree only if profiling demands it); memory ≤ 2 MB for 10k lines. Measured with `os_signpost` in DEBUG.

## 9. Tests

Unit (Swift Testing, `Tests/ZTronScrollViewTests/Lazy*Tests.swift`, state tests over `OSPath.allCases`):
1. Model: prefix sums, `line(at:)`, window bucketing (edges snap; same rect → equal window; scroll by < bucketLen → equal); `u` per zoom
   octave; insets / `Δh` / holds never change the window (A2); cross-key LRU round trip restores exact lengths (A7).
2. Flush offset rules (A4), each rule red/green: resize open and settle window → no shift; fitted before/after → alignment rule;
   bottom `.initialOffset` held → stays at the bottom through corrections on every `OSPath`; at a bottom `.sizeChanges` anchor → stays;
   corrections above/below/at the anchor; at top (`offset == min`) → δ = 0; data insert above → no shift; estimate re-mean;
   `lazyExpectedGrowth` consumed by a matching `setContentSize` (offset unchanged but clamped), not by a mismatching one.
3. Sections/grids: lane resolution vs `LazyVGrid` rules (fixed/flexible/adaptive at 3 widths); line length = max of lanes; header/footer lines.
4. `shiftTarget` (A8): target and presentation shift by `s·δ` at their own zooms; didScroll fires once; never while a resize is open or
   in the settle window; drag baseline shifted (offset continuous, release velocity unchanged); pinch content anchor shifted; a re-seeded
   decay equals the unshifted trajectory + Δ to 1e-9 and hands off at `bounds′`; an `.animation` keeps its remaining duration.
5. Provider ↔ registry: `frame(of:)` estimate vs explicit precedence; `isEstimate`; `alignedOffsets` / `nearestAligned` merged; nearest across
   two providers; D53 write-back over provider frames with an id-typed binding (header keys never reported); D56 variant via `nearest(to:)`.
6. `scrollTo` unmaterialized: estimated jump → materialize → retarget ≤ `maxRetargets` → final anchor within 0.5 pt (uikit, swiftUI, nil
   animation), frozen anchor (least scroll never flips), header collapsed/expanded at the target; `ZTronScrollPosition(id:)` same.
7. Render harness (both paths): 200 rows, scroll one viewport → counters per §8; flush → `rowBodies 0`; rows keep `@State` across window
   shifts; one row type per case in fresh processes (D43) next to a native `LazyVStack` baseline.
8. Pins (A1, A5): `PinEffect` y at rest / collapsed / `.openGap` / `.followContent` / `.stretch` pull / top hold / end hold / keyboard /
   `.uncapped`, push by the next header; pins interpolate with the content under `withAnimation` (no `pinSeam`).
9. Resize anchor (A7, Fable): rotation keeps the centre line and its unit within 0.5 pt after re-measure; portrait → landscape → portrait
   returns exactly; D51 header progress kept; collapsed header → centre below it kept.
Demo UI (`LazyScreen`, launch `-ZTronScreen lazy`, variants `list10k`, `grid`, `sections`; `LazyUITests`) on 27.0 and 17.5, preferred and
`-ZTronForceAllFallbacks`: a. 10k variable-height rows with pinned headers: fling 5 viewports → `jumpFrames 0`, `rowBodies == rowsEntered`,
`materialized ≤ 3 × visible`; b. scroll up from the bottom (corrections above) → `jumpFrames 0`; c. `scrollTo` row 9 000 → row label at
anchor ±1 pt; d. grid adaptive, rotate → same center cell (M5 assertion), counters 0 during rotation except `layoutPasses`; e. pinned
header pushes at section boundary with the scaling header collapsed / expanded / pulled in both D65 modes and during a refresh hold
(pin line = `I.top + Δh`); f. ViewBuilder form on 18+ (subviews path, rows tagged `ztronScrollID`) same assertions as a; on 17.5
`eagerFallback 1`; g. animated `scrollTo` row 9 000 with pinned headers → `pinSeam 0`, no blank landing frame; h. bottom-anchored chat
(`defaultScrollAnchor(.bottom)`) opens and stays at the bottom while estimates correct (17.5 and 27.0). UI runs take the machine-wide
`ztron-ui-lane.lock` (user, 2026-11-01) and private simulator clones.

## 10. Builder sessions and file ownership

Re-checked 2026-11-01 against main cc4be69 + `claude/integ-wave-1-60dda2` (A-split). `Sources/ZTronScrollView/Lazy/` does not exist
yet; M6 is complete. Paths below are under `Sources/ZTronScrollView/` unless they start with `Demo/`, `Tests/` or `docs/`.
- **(a1) model + layout — Opus builder (SPEC O4)**, NEW files only, can start now (no merge dependency): `Lazy/LazyLayoutModel.swift`,
  `Lazy/LazyWindowProbe.swift`, `Lazy/VirtualLayout.swift`, `Lazy/LazyFallbackLayout.swift`, `Lazy/LazyRowMeasure.swift`,
  `Lazy/ZTronLazyStacks.swift` (data-driven inits, V/H, grids), `Lazy/ZTronLazyConfiguration.swift`; `Tests/ZTronScrollViewTests/LazyModelTests.swift`,
  `LazyLayoutTests.swift`; tests 1, 3, 7. It defines `LazyFrameProvider` and a `LazyFlushSink` protocol (offset rules, provider
  registration) with a test double; the state and the registry conform in (a2), so (a1) edits no existing file. Exit:
  `scripts/test.sh -only-testing:ZTronScrollViewTests/LazyModelTests -only-testing:ZTronScrollViewTests/LazyLayoutTests` green on 27.0 and 17.5.
- **(a2) state integration — Opus builder; the A7 resize anchor and the A8 clock re-seed by Fable (D16)**, after the merges that edit the
  same files: `cool-stonebraker` (M8b-3: `ZTronScrollState`, `PositionDriver`, `ContentTransform`), `dbg-refresh-reversal` (D71:
  `ZTronScrollState`, `ContentTransform`), `unruffled-hopper` (D67: `PanCoordinator`, `PanSession`, `PinchSession`), `unruffled-tesla`
  (D44/D45: `ZTronScrollState`) and, if accepted, `laughing-archimedes` (D56: `ZTronScrollState`, `PositionDriver`); also after
  `keen-lichterman` U2/U3 (D60: `PanCoordinator`, `PanSession`) or strictly before it, never in parallel. Owns `State/ZTronScrollState.swift`
  (`shiftTarget`, offset rules, `lazyExpectedGrowth` in `setContentSize`, `ClockMotion` re-seed, `onTargetShifted`), `State/ScrollStateTypes.swift`,
  `Gesture/PanCoordinator.swift` + `Gesture/PanSession.swift` (baseline shift), `Gesture/PinchSession.swift` (anchor shift),
  `Render/CenterGeometry.swift` (`ResizeIntent.lazy`), `Targets/TargetRegistry.swift` (providers, `isEstimate`), `Position/PositionDriver.swift`
  (provider merge in `perform` / `reportedView`); tests 2, 4, 5, 9; full `ZTronScrollViewTests` on 27.0 + 17.5 (state tests over `OSPath.allCases`).
- **(b) pinned + scrollTo + subviews** (after (a2)): `Lazy/PinnedLayer.swift` (`PinHost`, `PinEffect`; reads `Render/ContentTransform.swift`'s
  `TransformVector` and `ScalingHeader/HeaderMath.swift` without editing them — a needed change goes to their owners), `Lazy/SubviewsSource.swift`
  (18+ ViewBuilder path, 15–17 eager), `Modifiers/ZTronScrollID.swift` (18+ container value, A12), `pendingLazyTarget` / retarget / destination
  window in `State/ZTronScrollState.swift` (sequential after (a2)); tests 6, 8.
- **(c) demo + UI tests** (after (b)): `Demo/ZTronScrollViewDemo/LazyScreen.swift` + its case in `DemoApp.swift`,
  `Demo/ZTronScrollViewDemoUITests/LazyUITests.swift` (a–h), counters, `docs/parity-matrix.md` rows (new rows below + the four rows that
  say "M9" / "lazy … R2" today: `ScrollViewReader`, `scrollTargetLayout`, `scrollPosition(id:)`, inset consumers of the header). UI runs
  under the `ztron-ui-lane.lock`. Nobody touches `Packages/ZTronScrollPhysics`, `ScrollArbitration`, `Gesture/PanGestureAdapter.swift`
  (the `GestureAttach` hot spot), `ScalingHeader/*`, `Refresh/*`.
- Parity-matrix rows: `LazyVStack/HStack/VGrid/HGrid` (eager in our scroll view → `ZTronLazy…` virtualizes; ViewBuilder form eager on
  15–17, ids via `ztronScrollID`); `pinnedViews` (single instance, pushed by next header, pin line `I.top + Δh`: holds, header modes,
  keyboard); `scrollTo` to unmaterialized id (estimate + refine; SwiftUI: exact only if laid out); `scrollTargetLayout` inside lazy
  (estimated targets, landing retargeted in flight); zoom (pinned views scale); custom alignment guides in rows (not honoured, Q7).

## 11. Device risks (check first, in this order)

Updated 2026-11-01 (R2–R5 rewritten, R8 new); the rest as before.
- R1 18+ `Group(subviews:)`/`ForEach(sections:)` over 10k `ForEach` children: cost of resolving the collection per container body
  (should be view values only, no bodies), now including the `ztronScrollID` container value per subview (A12). If > 2 ms, the
  ViewBuilder form documents a 2k-item ceiling and recommends the data-driven inits.
- R2 (A6) Placement-only `VirtualLayout` + one `onGeometryChange` leaf per row: the ~30 geometry actions per window change must cost
  < 1 ms and must not re-run row bodies; compare `rowBodies` with a native `LazyVStack` in a native `ScrollView` over 4 runs on 17.5 and
  27.0, one row type per case in fresh processes (D43, memory "content wrappers re-run bodies"). Check first: it decides A6.
- R3 Measurement is one frame after layout on every OS (A6): entering rows show a slot error only if a fling moves more than `overscan·u`
  per frame or corrections exceed it; verify `jumpFrames 0` in UI tests a and b at the fastest fling of the calibrated physics.
- R4 (A8) `shiftTarget` while the content moves: decay re-seed equals the unshifted trajectory + Δ; the drag baseline and pinch anchor
  shift on every pan source (D31 observer 15–16, D34/D37 armed observer 18–27, D60 pan); on the 15–16 relay path the shift must not wake
  the transform host out of phase (D10 `.target` channel) and `probe.pending` must equal the shifted presentation on the next tick; a
  catch (touch-down during the decay) stops at the shifted presentation.
- R5 (A5) `PinEffect` must interpolate in lockstep with ContentTransform (`pinSeam 0`) under `withAnimation` scrolls, the D39 retraction,
  the hold's inset animation and a D62 rotation (presented geometry, `geometryGroup` under a header); `TransformVector` must carry what
  `Δh` and `I.top` need (D71 animates the hold beside the insets: confirm on the merged `ContentTransform`); hit-testing of pinned
  headers moved by a `GeometryEffect` over rows; cost with 3+ materialized pinned views while zoomed.
- R6 Fallback `.offset` placement on 15: hit-testing and `ztronContent` frames of offset rows must match the Layout path (M3/M4 UI tests);
  the GeometryReader measurement and origin observer must not leak to an outer scroll view (D30).
- R7 Memory/time of `rebuild` with 10k sections × 10 rows (100k lines): O(N) prefix rebuild per flush — measure; Fenwick fallback.
- R8 (A7) The lazy resize anchor against D18 (capture from the drawn frame), D19 (settle window: the first flush after `closeResize()`
  usually lands in it), D51 (header term on y), D62 (unclamped resize progress, spring overshoot) and the S7 assertion "same centre cell"
  in UI test d; if the intent hook cannot keep the centre line within 0.5 pt, fall back to re-measuring before the commit closes.

### Measured in M9-s1 (2026-11-03)
- **R2 passed; A6 stands, with the observer applied directly to the row.** Harness: `LazyR2Measurements` in
  `Tests/ZTronScrollViewTests/LazyLayoutTests.swift`. Runs: 4 per OS on 27.0 and 17.5, fresh processes, one row type per case. Raw
  numbers: the session notes `m9-s1-r2/r2-raw-2026-11-03.txt`.
  - Row bodies, three window changes: 0 re-runs in every variant, equal to native (`rowBodies` = rows entered). The variants: placement
    only, with a background size leaf, with the `onGeometryChange` modifier applied directly to the row, with `dimensions(in:)` guide
    reads, with the frame route, and the forced fallback. At rest: 0 transforms, 0 actions, 0 bodies, 0 window changes.
  - Cost per window change (half-viewport steps through 4000 rows, median of each run, minus the placement-only variant):
    - direct `onGeometryChange` modifier: about 0 ms (27.0 −0.3 / −0.3 / +0.05 / +0.8; 17.5 −0.15 / −0.25 / +0.76 / −0.77, host noise);
    - background-leaf observer: about +1 ms on 27.0 (+1.4 / +0.3 / +1.1 / +1.1), so the size observer is the modifier
      (`LazyRowMeasure`), not a leaf;
    - the ~30 action closures: 12–35 µs in all.
  - Native `LazyVStack` steps cost 5.6–5.9 ms against our 7.1–8.2 ms on 27.0; on 17.5 they cost 2.4–6.1 ms against our 3.8–11.9 ms,
    under load 9–37. That gap is the window rebuild, not the measurement. R7 and the (b) UI tests own it.
- **§4 window formula, refined.** `last = first + 1 + ⌈(span + 2·overscan·u)/bucketLen⌉` (span = the visible length). Snapping both edges
  separately changed the window twice per bucket; this changes it once (`LazyModelTests`: 10 changes over 4004 pt at `bucketLen` 422).
- **Q7 measured (D82): native lazy containers ignore explicit alignment guides.** Same result on 17.5 and 27.0. Raw numbers: the notes
  `m9-s1-r2/q7-guides-2026-11-03.txt`.
  - `LazyVStack`, `LazyHStack` and `LazyVGrid` (lane alignment) place each child by its alignment's default: leading 0, centre
    (lane − w)/2, trailing lane − w.
  - They ignore a row's `.alignmentGuide` for the stack's alignment (`VStack`, `ZStack` and frames honour it), and they ignore a
    `Text`'s baselines too: `LazyHStack(alignment: .firstTextBaseline)` puts `Text`s of different fonts at the bottom, their default.
  - A custom `AlignmentID` uses its `defaultValue` on the child and on the lane; an explicit row value for that ID is ignored.
  - What we ship: every row goes through `LazyDefaultGuide`, which resets the guide to its default before the frame, on both paths
    (`LazyAlignmentUnit`: leading/top 0, centre 0.5, trailing/bottom/baselines 1). It costs no measurement: R2's guide-read and
    frame variants re-ran nothing.
  - Tests: `alignmentGuidesInRowsAreIgnoredLikeLazyVStack`, `…InCellsAreIgnoredLikeLazyVGrid` and
    `textBaselinesAreIgnoredLikeLazyHStack`, on both paths.
  - Open item 36: a custom `AlignmentID` whose rows set an explicit value for that same ID. Ours honours the explicit value;
    native uses `defaultValue`.
    - Public route on 16+: in `VirtualLayout`, `dimensions(in:)` of the row (R2: no re-run) gives the default when
      `d[explicit: id] == nil`; otherwise a `Color.clear` probe subview proposed the row's size gives `defaultValue` exactly.
    - On iOS 15 no public route is known yet.

## Open questions
- Q1 ViewBuilder init on 15–17 = eager `LazyVStack` (no virtualization) — accept, or drop the ViewBuilder form below 18?
- Q2 Pinned layer in content space (per-frame leaf) vs an M8 chrome slot (updates only at section boundaries) — content space for M9, chrome later?
- Q3 Pinned views scale with zoom (no counter-scaling) — accept as documented parity gap?
- Q4 `shiftTarget` emits no `didScroll` (nothing moves on screen) but `contentOffset` changes — fire `didChangeContentSize`-style delegate instead?

## Orchestrator resolutions (2026-10-18)
- Q1 Ship both: the data-driven inits (`ZTronLazyVStack(data, id:) { … }` etc.) virtualize on every OS; the ViewBuilder
  form virtualizes on 18+ (subviews API) and falls back to eager below — documented in the parity matrix, with a DEBUG
  hint pointing 15–17 users to the data-driven init.
- Q2 Accepted for M9 (content-space `PinnedLayer`, indicator tier); revisit the chrome slot only if the counters show
  a cost.
- Q3 Accepted as a documented gap (native lazy stacks never zoom; zooming a lazy stack is our extension).
- Q4 Fire `didScroll` (S11: "for every offset change", coalesced at most once per frame) even though nothing moves.
- Sequencing: M9 (a) starts after M6 session 1 is committed. (Superseded 2026-11-01 by the split (a1) (a2) (b) (c), §10.)

## Amendments (2026-11)

Refresh of 2026-11-01 (architect, design only) against everything decided since 2026-10-18. Read at main cc4be69, integration wave 1
(`claude/integ-wave-1-60dda2`: D34/D37, D46, D49 rev 2, D53–D55, D72, D73) and the unmerged branches named below with `git show`.
No D-number is taken here: these are design rules for M9, settled by the orchestrator's resolution of this section. Next free numbers
from main + `git log --all`: D74 (D67 is DBG-s11's, D68–D70 reserved by M8b-3, D71 DBG-s12's, D72/D73 INTEG-s1's; SHEET-s3's
"D47" still needs one).

- **A1 Pin line and unobscured top** (item 1; follows M8b-3, D51, D59, D61, D62, D64, D65; D63 pending). `R` moved into
  `adjustedContentInset.top` with M8b-3, so the old `pinTop = visibleRect.minY + (I.top + h)/s` counted the header twice.
  Now `I.top + Δh` with `Δh = HeaderMath.obscuredDelta` (§5), the term the indicators already use (`ScrollIndicators.swift`, branch
  `cool-stonebraker`). D62 makes the state's `HeaderMetrics` bit-stable with the header drawn by layout, so `Δh` from the state is
  exact; D64 keeps the keyboard out of `R` and in `I.bottom`; D65's `.openGap` gives `Δh = 0` under a pull; D59 `.uncapped` can push
  the unobscured top below the screen. D63 (top alignment under a header) only changes `contentAlignment`, which M9 never reads (A4
  rule 2): independent of its outcome. Changed: §4 flush anchor, §5.
- **A2 Window from the whole viewport, unit per zoom octave** (items 1, 2; found in review). The 10-18 window used the unobscured
  length as bucket unit: it changes every frame of a header collapse/stretch, a refresh pull and the hold's animation, and every
  frame of a pinch, so the window (and the container body) would have changed every frame (S4 violation); with D59 `.uncapped` the
  unobscured length is ≤ 0 (1-pt buckets). And content under the obscured region is visible: D61's `.ambientBlur` / `.frostedGlass`
  header backgrounds and translucent bars (native lazy stacks materialize under bars). Now the window covers `visibleRect` ± `overscan·u`,
  `u = V_main / 2^⌊log₂ s⌋`; the unobscured rect is used only for `anchorLine` and pins. Changed: §2 config and `window(…)`, §3, §4.
- **A3 Refresh holds** (item 2; follows D27, D35/D39, D67, D71). Holds are part of `I` on their edge (D27), so pins sit below a top
  indicator and above an end one (D71 end holds lengthen the range even for short content: covered by rule 2); D67's 1:1-then-band
  pull keeps the offset below `min`, where the anchor is line 0 (δ = 0); the window ignores holds (A2); the D39 retraction jumps the
  state while SwiftUI animates the content, hence the pin is a render-time effect (A5). No formula of its own beyond A1/A2.
- **A4 Flush offset rules and pre-anchored size change** (items 3, 4, 6; found in review: D17, D19, D48, D55, `setContentSize`).
  The 10-18 flush always called `shiftTarget(δ)` and then let `setContentSize` apply its own rules to the same change: at a bottom
  `.sizeChanges` anchor or with a held `.initialOffset` (D55 (a), 27+) the two would correct twice, and the D19 settle window
  re-realises the resize intent on idle content-size changes. Now five ordered rules (§4) and `lazyExpectedGrowth`, which makes the
  matching `setContentSize` clamp only. Rule 3 keeps a held initial anchor through estimate corrections on every OS (Q5). D48 (pending):
  a flush inside the first-layout turn is rule 3 again, re-evaluated by D48's `placeInitialOffset`; without D48 rule 3 alone covers it.
- **A5 Pinned views as render-time effects** (items 1, 2, 7; follows D10, D39, D42, D43, D62; Q2 resolution kept). The 10-18
  `PinnedLayer` was a per-frame leaf reading the hot `visibleRect` and re-invoking the header closures every frame: D42 measured that
  user views rebuilt inside a per-frame leaf re-run every frame on 27.0 preferred when they hold `@State` / object `@Binding`, and the
  memory note on SwiftUI-animated resets shows that a state sample cannot follow what SwiftUI animates (D39). Now `PinHost` +
  `PinEffect` (§2, §5): header bodies never run, the pin interpolates in the content's transaction. Changed: §1, §2, §5, §8.
- **A6 Placement-only layout, per-row measurement** (item 7; follows D45 and the memory notes on content-wrapper re-runs and
  first-seen types, D43). D45 measured that a `Layout` calling `subviews.first?.sizeThatFits` re-ran content bodies on 17.5 (2 of 4
  runs, 0 without the call): the 10-18 `VirtualLayout` measured every row that way. Now it only places (`place(at:anchor:proposal:)`
  with the stack alignment as anchor); every OS measures through `LazyRowMeasure` (one mechanism; 16+ `onGeometryChange`, 15 a
  GeometryReader writing to the model, no preference: D30). Cost: custom alignment guides are not honoured (Q7) and the slot error of
  an entering row lasts one frame everywhere (R3). Changed: §2, §3, §4, R2, R3.
- **A7 Resize anchor for lazy content** (S7, items 1/4; follows D17, D18, D19, D51, D62; found in review). The 10-18 text relied on
  "M5 §6 reflow: `nearestTarget` → `targetFrameDidChange` owns the anchor"; since D17 the resize keeps the normalized centre of the whole
  content and `targetFrameDidChange` no longer re-anchors (`ZTronScrollState.targetFrameDidChange`). For lazy content the normalized
  centre drifts by the non-uniform re-measure and re-mean after a cross-size change (thousands of lines at a new estimate), so the
  visible row would change. Now `ResizeIntent.lazy` (line id + unit) re-derives the intent's normalized centre on the provider's axis
  whenever the provider changes during the commit or the settle window, the flush never shifts then, and `measured` keeps two cross
  lengths so a rotation back is exact. ResizeMath and the D51 header term are unchanged. Fable builds and tests it (D16). Changed: §2, §4, R8.
- **A8 `shiftTarget` mechanics** (item 3; follows D20/D23/D25/D29, D31, D34/D37, D49 rev 2, D60). `resizeGeneration` is written by the
  resize commit but read nowhere (the "M5 (b) PanCoordinator resize rebase" never landed, Orchestration next-step 4), so the 10-18 rebase
  had no receiver. Now `onTargetShifted` (the `onZoomBounceSettled` pattern) shifts the drag baseline (no tracker reset: D49 rev 2's
  gate reads finger samples) and the pinch content anchor; the clock re-seeds `AxisMotion` from `sample(at:)` (closed-form, memoryless
  decay; edge hand-off recomputed against the new bounds). D34/D37 move 18–27 to the armed observer: catch and touch-down semantics
  change, the shift does not (all sources feed `PanCoordinator`). Units fixed: `δ` unscaled, offsets shift by `s·δ` (D58). Q4's
  resolution (fire `didScroll`) kept. Changed: §2, §6, test 4, R4.
- **A9 Positions and targets** (item 6; follows D27, D32, D53, D54, D55, M6 targets, `PositionDriver`). `registry.frame(of:)` keeps
  `CGRect?` and resolves estimates, so `PositionDriver.perform` stops parking lazy ids as pending; the D53 write-back merges provider
  frames, the id type filter works because rows register `AnyHashable(ID)` and edge keys are private; if D56 lands ("nearest among
  all the binding's views, on screen or not") the provider's `nearest(to:)` answers it in O(log N) (both outcomes designed). The refine
  loop freezes its anchor (D55 (c)), solves the header at the target (S10), writes nothing back (D53), and an animated `scrollTo` keeps
  the destination window. `.viewAligned` (D27 target space, D32 velocity units unchanged) retargets an estimated landing in flight.
  Changed: §2, §3, §6.
- **A10 Content wrapping** (item 4; follows D30, D41, D44, D45). The container is one child of `ImplicitScrollStack`: siblings before
  it make `origin ≠ 0`, so the cold origin observer is mandatory; D45 proposes the container's length on the non-scrolling axis, so
  `VirtualLayout` fills it like native `LazyVStack`, and a two-axis view (nil proposal) takes the max measured lane width, monotone.
  D45's per-OS alignment of small two-axis content is the state's (rule 2). D41 overlays measure the estimated content size (§7).
- **A11 Geometry semantics** (item 5; D56 pending, D58). M9 reads presentation / target / zoom / `ScrollMetrics` / `HeaderMath`, never
  the public `ZTronScrollGeometry`, so D56 does not change it. Depends on D56 only: the write-back variant (A9) and the demo's
  assertions, which use DEBUG counters and `visibleRect` (unchanged by D56), not `containerSize` / `contentInsets`. D58: M9's units
  are unscaled `contentSize` / `visibleRect` space.
- **A12 ViewBuilder-path ids** (found in review; parity row "ids are not observable"). `Subview.id` is opaque, so 18+ ids come from a
  `ztronScrollID` container value; rows without one are not lazy targets (they register explicitly when materialized, as today).
- **A13 Accessibility, swipe and reorder** (item 8; M8 §5, M8-6, S8 "Containers (27+)"; notes, no design). VoiceOver reaches
  materialized rows only; `accessibilityScrollAction` pages one viewport and materializes the next window; "Page i of n" uses the
  estimated total (n can change at a flush); focus moving into the overscan does not scroll (the M8 gap). Reorder must take its target
  index from `model.line(at:)` (M8 §7's `rows[0].minY + k·rowHeight` assumes equal, materialized rows), keep the lifted row in
  `model.retained` and treat `move` as a data edit (no δ); edge auto-scroll just moves the window. A swiped-open row closes when it
  leaves the window (its `@State` goes); `ztronSwipeActionsContainer` closes rows on scroll anyway. Native 27 containers: M8 Q4.
- **Checked, no M9 change**: D36 / D46 / D47 / SHEET-s3 (sheet and native-nesting gesture topology), D40 (`.gesture` from 26: child
  gestures in rows win, as natively), D72 (content gate shield: rows are ordinary content; see Q6), D73 (arbitration registration:
  nested scroll views in rows register and unregister with the window), D50 / ScrollArbitration (frozen, untouched).

### Open questions (2026-11), each with a recommended answer
- Q5 Keep a held `.initialOffset` anchor (e.g. `defaultScrollAnchor(.bottom)` for a chat) through estimate corrections on every OS
  (A4 rule 3), although D55 (a) re-applies it on content growth on iOS 27+ only? **Recommended: yes.** Native lazy stacks measure
  in-pass, so a bottom-anchored list opens at the bottom on 17/18 too; our first frame uses estimates, and without the rule a chat
  would open off the bottom below 27. Real data growth keeps D55 (a).
- Q6 A focused text field in a row that scrolls out of the window loses focus when the row is removed. **Recommended: measure a
  native `LazyVStack` in session (c) first, document meanwhile;** if native keeps the field, freeze window shrinking while D72's
  `TextEditingMonitor` reports editing (union of old and new window, capped at 4 viewports).
- Q7 Custom alignment guides inside rows are not honoured (A6 places with the stack alignment as anchor). **Recommended: accept as a
  documented gap** for M9; lift it on 18+ only if R2's measurement shows `dimensions(in:)` re-runs no row bodies there.
- Pending elsewhere, not blocking M9: D48 (A4 works with or without it), D56 (A9/A11 cover both), D63 (A1/A4 independent).

## Orchestrator resolutions (2026-11-03)
They apply the user's standing rules: behavioural parity with native is mission-critical, and no gap is accepted as a known limit
(D74, D77).
- Q5: yes. A held `.initialOffset` anchor survives estimate corrections on every OS (A4 rule 3). Real data growth keeps D55 (a).
- Q6: native decides. Session (c) measures a native `LazyVStack` first. If native keeps a focused field in a row that leaves the
  window, matching it is required, not optional: freeze window shrinking while D72's `TextEditingMonitor` reports editing, with the
  union of old and new window capped at 4 viewports. Until then the design calls this an open gap, not a limit.
- Q7: not accepted as a documented gap. Rows must honour custom alignment guides on every OS, as a native lazy stack does.
  - Build A6 so that a row's alignment offset can come from the row: a hook in the placement, even if (a1) first ships the
    stack-alignment default.
  - Use the R2 setup to measure what reading the guides costs (`dimensions(in:)` on 16+, plus the iOS 15 fallback).
  - If reading the guides re-runs row bodies on some OS, write the measured options in the handoff. Try a scoped public route
    first. For private API, follow the D77 rule: build the public route and document the private one.
- Q1 is re-opened by the same rules. The 2026-10-18 resolution made the ViewBuilder form eager on 15–17, which changes `onAppear`
  timing, so `onAppear`-driven pagination behaves differently from native. It is outside (a1)'s scope. The M9-s1 handoff notes what
  a 15–17 route would take, public first (`_VariadicView` is private API, D77 rule), so the user can decide before (b).
