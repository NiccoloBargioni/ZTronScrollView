import SwiftUI

/// A lazy view over a scroll state's storage (SPEC S11, design §8). Each getter reads exactly one storage property
/// (tracked on 17+, records the channel on 15-16), except `visibleRect`, which reads offset, zoom and metrics.
/// A geometry made by `peekGeometry()` reads without tracking. `==` compares every value (tracked reads).
@MainActor
public struct ZTronScrollGeometry: Equatable {
    let storage: any StateStorage
    let isTracked: Bool

    init(storage: any StateStorage, isTracked: Bool = true) {
        self.storage = storage
        self.isTracked = isTracked
    }

    /// Presentation offset in scaled viewport points (UIKit `contentOffset`).
    public var contentOffset: CGPoint { isTracked ? storage.presentationOffset : storage.snapshot().presentationOffset }
    /// Presentation zoom scale.
    public var zoomScale: CGFloat { isTracked ? storage.presentationZoom : storage.snapshot().presentationZoom }
    /// Interaction phase (`ZTronScrollPhaseReader` derives from this; not part of `==`).
    public var phase: ZTronScrollPhase { isTracked ? storage.phase : storage.snapshot().phase }
    /// Content size at scale 1 (measured below the transform).
    public var contentSize: CGSize { metrics.contentSize }
    /// `adjustedContentInset`: developer inset + the safe area on the adjusted edges.
    public var contentInsets: EdgeInsets { metrics.adjustedContentInset }
    /// Viewport size.
    public var containerSize: CGSize { metrics.viewportSize }
    /// The visible region in unscaled content coordinates.
    public var visibleRect: CGRect {
        let o = contentOffset, s = max(zoomScale, .leastNonzeroMagnitude), c = containerSize
        return CGRect(x: o.x / s, y: o.y / s, width: c.width / s, height: c.height / s)
    }

    private var metrics: ScrollMetrics { isTracked ? storage.metrics : storage.snapshot().metrics }

    /// The scaling header's live geometry (SPEC S10), `nil` without a header. Reads the presentation offset and the metrics
    /// (and the zoom on a view without the vertical axis), so a reader of it wakes on those only. While a resize is open the
    /// presentation is the drawn offset of an interpolated geometry but the metrics are already the new ones: the target
    /// (where the resize lands, what the header's frame shows) is read instead, so a reader never sees a spurious pull.
    public var header: ZTronHeaderGeometry? {
        let m = metrics
        guard m.header != nil else { return nil }
        let offset = m.resize.isOpen ? (isTracked ? storage.targetOffset : storage.snapshot().targetOffset) : contentOffset
        let zoom = m.header?.vertical == true ? 1 : zoomScale
        var g = HeaderMath.geometry(offset: offset, zoom: zoom, metrics: m)
        // D75: the `.headerFollows` lift (reads the zoom only on a view that lifts: a pinch changes the slack). A
        // `.stretch` header grows by it instead (top edge at rest, the geometry at `o′ − L`: M8b-s8 s10).
        if m.alignment.liftY != 0, let header = m.header {
            let l = HeaderMath.lift(zoom: zoomScale, metrics: m)
            if header.behavior == .stretch, l > 0 {
                g = HeaderMath.geometry(o: HeaderMath.headerOffset(offset: offset, zoom: zoom, metrics: m) - l, m: header)
            } else if l > 0, HeaderStretchLift.consumesLift(header) {
                // D100 `.preserve` + `fittingScroll: .collapse`: the lift is consumed first; `lift` is the drawn one.
                let o = HeaderMath.headerOffset(offset: offset, zoom: zoom, metrics: m)
                let d = Swift.min(Swift.max(o, 0), l)
                g = HeaderMath.geometry(o: o - d, m: header)
                g?.lift = l - d
            } else {
                g?.lift = l
            }
        }
        return g
    }

    /// D100: the lowest content offset the gestures and commands use, `(−aci.leading, −aci.top)` (UIKit's
    /// `−adjustedContentInset`). Reads the metrics and the zoom; not part of `==`.
    public var minimumContentOffset: CGPoint {
        let b = HeaderMath.motionGeometry(metrics).bounds(at: zoomScale)
        return CGPoint(x: b.x.min, y: b.y.min)
    }

    /// D100: the highest content offset the gestures and commands use: the content's end (UIKit's `contentSize +
    /// adjustedContentInset − bounds`, never below the minimum), raised on the vertical axis to a scaling header's collapse
    /// travel with `fittingScroll: .collapse` over content shorter than it (`contentSize` and `contentInsets` stay
    /// honest, so the native formula underestimates the end there). A value geometry (no header) returns the content's
    /// end. Reads the metrics and the zoom; not part of `==`.
    public var maximumContentOffset: CGPoint {
        let b = HeaderMath.motionGeometry(metrics).bounds(at: zoomScale)
        return CGPoint(x: b.x.max, y: b.y.max)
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
    /// A geometry made from values (tests, bridges, the hub's frozen per-delivery copy). Every read returns what was given.
    public init(contentOffset: CGPoint, contentSize: CGSize, contentInsets: EdgeInsets = EdgeInsets(), containerSize: CGSize,
                zoomScale: CGFloat = 1) {
        var snapshot = StorageSnapshot()
        snapshot.presentationOffset = contentOffset
        snapshot.targetOffset = contentOffset
        snapshot.presentationZoom = zoomScale
        snapshot.targetZoom = zoomScale
        snapshot.metrics.contentSize = contentSize
        snapshot.metrics.adjustedContentInset = contentInsets
        snapshot.metrics.viewportSize = containerSize
        self.init(snapshot: snapshot)
    }

    /// A frozen copy of `snapshot`: later writes to the state never change it.
    init(snapshot: StorageSnapshot) {
        self.init(storage: SnapshotStorage(snapshot), isTracked: false)
    }

    /// The viewport in scaled space: `contentOffset` and `containerSize` (native `ScrollGeometry.bounds`). Under zoom it
    /// differs from `visibleRect`, which is in unscaled content space.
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
    func republishTarget() {}
    func beginBatch() {}
    func endBatch() {}
}
