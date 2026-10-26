import SwiftUI

/// A lazy view over a scroll state's storage (SPEC S11, design §8), in SwiftUI's `ScrollGeometry` terms (PARITY-s2, measured
/// against a native `ScrollView` on 18.6, 26.5 and 27.0): `adjustedContentInset` (the safe area the view adjusts for, the
/// developer inset, which is SwiftUI's `contentMargins(for: .scrollContent)`) is a content inset and not part of
/// `containerSize`; content that fits on a scrolling axis is placed by a content inset on its leading edge (the alignment
/// of `defaultScrollAnchor(_:for: .alignment)`, or the centering of a zoomable view), so `contentOffset` is `-contentInsets`
/// at rest. On an axis that does not scroll SwiftUI sizes its view to the content instead; ours keeps drawing the padding
/// there and reports no inset for it (`visibleRect` still maps the drawn content). Offsets, insets, `bounds` and `containerSize` are in scroll (scaled) space; `contentSize` and `visibleRect` in the
/// unscaled content space, so under zoom SwiftUI's scrollable space is `contentSize × zoomScale + contentInsets`.
/// The getters are tracked on 17+ (they record their channels on 15-16): `zoomScale` and `phase` read one storage value,
/// the others the offset and / or zoom and the metrics. A geometry made by `peekGeometry()` reads without tracking.
/// `==` compares every value (tracked reads).
@MainActor
public struct ZTronScrollGeometry: Equatable {
    let storage: any StateStorage
    let isTracked: Bool
    /// Where content that fits sits (the state's `contentAlignment`); `nil` for a geometry made from values, whose reads
    /// return what was given.
    let alignment: UnitPoint?
    /// The scrolling axes: the alignment padding is a content inset only on these.
    let scrollAxes: Axis.Set
    /// SwiftUI's own `visibleRect` for a geometry made from a native one (SwiftUI's memberwise init cannot carry it).
    let nativeVisibleRect: CGRect?

    init(storage: any StateStorage, isTracked: Bool = true, alignment: UnitPoint?, scrollAxes: Axis.Set = [.horizontal, .vertical],
         nativeVisibleRect: CGRect? = nil) {
        self.storage = storage
        self.isTracked = isTracked
        self.alignment = alignment
        self.scrollAxes = scrollAxes
        self.nativeVisibleRect = nativeVisibleRect
    }

    /// The offset of the content's origin from the top-leading corner of the container, in scaled points: `-contentInsets`
    /// at the top-leading edge. UIKit's `contentOffset` (`ZTronScrollState.contentOffset`) less the alignment padding of
    /// content that fits.
    public var contentOffset: CGPoint {
        let o = presentationOffset, p = insetPadding
        return CGPoint(x: o.x - p.x, y: o.y - p.y)
    }
    /// Presentation zoom scale.
    public var zoomScale: CGFloat { isTracked ? storage.presentationZoom : storage.snapshot().presentationZoom }
    /// Interaction phase (`ZTronScrollPhaseReader` derives from this; not part of `==`).
    public var phase: ZTronScrollPhase { isTracked ? storage.phase : storage.snapshot().phase }
    /// Content size at scale 1 (measured below the transform).
    public var contentSize: CGSize { metrics.contentSize }
    /// `adjustedContentInset` (developer inset + the safe area on the adjusted edges + a refresh hold) + the alignment
    /// padding of content that fits on the top / leading edge (SwiftUI's: a bottom anchor on 88 pt of content in a 150 pt
    /// container reports `top: 62`).
    public var contentInsets: EdgeInsets {
        var i = metrics.adjustedContentInset
        guard alignment != nil else { return i }
        let p = insetPadding
        i.top += p.y
        i.leading += p.x
        return i
    }
    /// The viewport less `adjustedContentInset` (SwiftUI's: a 50 pt `safeAreaInset` or `contentMargins` on a 150 pt pane
    /// reports 100; the alignment padding of content that fits stays inside). The viewport is UIKit's
    /// `ZTronScrollState.visibleSize`.
    public var containerSize: CGSize {
        let m = metrics
        guard alignment != nil else { return m.viewportSize }
        let i = m.adjustedContentInset
        return CGSize(width: max(0, m.viewportSize.width - i.leading - i.trailing),
                      height: max(0, m.viewportSize.height - i.top - i.bottom))
    }
    /// The visible region in unscaled content coordinates: the whole viewport, the parts under the insets included.
    /// SwiftUI reports `contentOffset` + `containerSize + contentInsets`, for content that fits taller than the viewport by
    /// the alignment inset (a native defect: 212 pt for a 150 pt view, PARITY-s2); ours is the viewport. A geometry made
    /// from values spans `containerSize` (SwiftUI's memberwise `ScrollGeometry` does the same); one made from a native
    /// geometry carries SwiftUI's rect.
    public var visibleRect: CGRect {
        if let r = nativeVisibleRect { return r }
        let o = drawnOrigin, s = max(zoomScale, .leastNonzeroMagnitude)
        let v = alignment == nil ? containerSize : metrics.viewportSize
        return CGRect(x: o.x / s, y: o.y / s, width: v.width / s, height: v.height / s)
    }

    /// `visibleRect` without the adjusted insets (unscaled content coordinates): the area SwiftUI's
    /// `onScrollTargetVisibilityChange` and `onScrollVisibilityChange` measure against (PARITY-s1 / s2: under a 50 pt top
    /// inset they leave out the rows behind it).
    var unobscuredRect: CGRect {
        let o = drawnOrigin, s = max(zoomScale, .leastNonzeroMagnitude), m = metrics
        let v = m.viewportSize, i = m.adjustedContentInset
        return CGRect(x: (o.x + i.leading) / s, y: (o.y + i.top) / s,
                      width: max(0, v.width - i.leading - i.trailing) / s, height: max(0, v.height - i.top - i.bottom) / s)
    }

    private var presentationOffset: CGPoint { isTracked ? storage.presentationOffset : storage.snapshot().presentationOffset }
    private var metrics: ScrollMetrics { isTracked ? storage.metrics : storage.snapshot().metrics }

    /// The viewport's top-leading corner in scaled content coordinates: UIKit's offset less the whole alignment padding.
    private var drawnOrigin: CGPoint {
        let o = presentationOffset, p = alignmentPadding
        return CGPoint(x: o.x - p.x, y: o.y - p.y)
    }

    /// The alignment padding SwiftUI reports as an inset: on the scrolling axes.
    private var insetPadding: CGPoint {
        let p = alignmentPadding
        return CGPoint(x: scrollAxes.contains(.horizontal) ? p.x : 0, y: scrollAxes.contains(.vertical) ? p.y : 0)
    }

    /// Where content that fits is drawn past the leading insets (`ZoomGeometry` padding at the presentation zoom); zero for
    /// a value geometry.
    private var alignmentPadding: CGPoint {
        guard let a = alignment else { return .zero }
        let m = metrics
        let g = ResizeMath.geometry(viewport: m.viewportSize, content: m.contentSize, insets: m.adjustedContentInset, alignment: a)
        let z = zoomScale
        return CGPoint(x: g.x.alignmentPadding(at: z), y: g.y.alignmentPadding(at: z))
    }

    public nonisolated static func == (l: Self, r: Self) -> Bool {
        MainActor.assumeIsolated { l.isEqual(to: r) }
    }

    private func isEqual(to r: Self) -> Bool {
        let l = self
        return l.contentOffset == r.contentOffset && l.zoomScale == r.zoomScale && l.contentSize == r.contentSize
            && l.contentInsets == r.contentInsets && l.containerSize == r.containerSize
    }
}

// MARK: Value geometry (M7)

extension ZTronScrollGeometry {
    /// A geometry made from values (tests, the native bridge). Every read returns what was given; `visibleRect` and `bounds`
    /// span `containerSize` from `contentOffset`, as SwiftUI's memberwise `ScrollGeometry` computes them.
    public init(contentOffset: CGPoint, contentSize: CGSize, contentInsets: EdgeInsets = EdgeInsets(), containerSize: CGSize,
                zoomScale: CGFloat = 1) {
        self.init(snapshot: Self.snapshot(contentOffset: contentOffset, contentSize: contentSize, contentInsets: contentInsets,
                                          containerSize: containerSize, zoomScale: zoomScale), alignment: nil)
    }

    static func snapshot(contentOffset: CGPoint, contentSize: CGSize, contentInsets: EdgeInsets, containerSize: CGSize,
                         zoomScale: CGFloat) -> StorageSnapshot {
        var snapshot = StorageSnapshot()
        snapshot.presentationOffset = contentOffset
        snapshot.targetOffset = contentOffset
        snapshot.presentationZoom = zoomScale
        snapshot.targetZoom = zoomScale
        snapshot.metrics.contentSize = contentSize
        snapshot.metrics.adjustedContentInset = contentInsets
        snapshot.metrics.viewportSize = containerSize
        return snapshot
    }

    /// A frozen copy of `snapshot`: later writes to the state never change it. `alignment` is the state's
    /// `contentAlignment` (a live geometry), `nil` for one made from values.
    init(snapshot: StorageSnapshot, alignment: UnitPoint?, scrollAxes: Axis.Set = [.horizontal, .vertical],
         nativeVisibleRect: CGRect? = nil) {
        self.init(storage: SnapshotStorage(snapshot), isTracked: false, alignment: alignment, scrollAxes: scrollAxes,
                  nativeVisibleRect: nativeVisibleRect)
    }

    /// `contentOffset` and `containerSize`, in scaled space (SwiftUI's `ScrollGeometry.bounds`: under a 50 pt top inset at
    /// rest it spans -50...50, the container's size from the offset). Under zoom it differs from `visibleRect`, which is
    /// in unscaled content space.
    public var bounds: CGRect { CGRect(origin: contentOffset, size: containerSize) }
}

/// A `StateStorage` that only holds a snapshot: the backing of a value geometry. Writes mutate its private copy.
@MainActor
final class SnapshotStorage: StateStorage {
    private var v: StorageSnapshot
    init(_ snapshot: StorageSnapshot) { v = snapshot }

    var targetOffset: CGPoint { get { v.targetOffset } set { v.targetOffset = newValue } }
    var targetZoom: CGFloat { get { v.targetZoom } set { v.targetZoom = newValue } }
    var presentationOffset: CGPoint { get { v.presentationOffset } set { v.presentationOffset = newValue } }
    var presentationZoom: CGFloat { get { v.presentationZoom } set { v.presentationZoom = newValue } }
    var metrics: ScrollMetrics { get { v.metrics } set { v.metrics = newValue } }
    var phase: ZTronScrollPhase { get { v.phase } set { v.phase = newValue } }
    var isScrollAnimating: Bool { get { v.isScrollAnimating } set { v.isScrollAnimating = newValue } }
    var isZoomAnimating: Bool { get { v.isZoomAnimating } set { v.isZoomAnimating = newValue } }
    var isClockRunning: Bool { get { v.isClockRunning } set { v.isClockRunning = newValue } }
    var isTracking: Bool { get { v.isTracking } set { v.isTracking = newValue } }
    var isDragging: Bool { get { v.isDragging } set { v.isDragging = newValue } }
    var isDecelerating: Bool { get { v.isDecelerating } set { v.isDecelerating = newValue } }
    var isZooming: Bool { get { v.isZooming } set { v.isZooming = newValue } }
    var isZoomBouncing: Bool { get { v.isZoomBouncing } set { v.isZoomBouncing = newValue } }
    func snapshot() -> StorageSnapshot { v }
    func beginBatch() {}
    func endBatch() {}
}
