import SwiftUI
import ZTronScrollPhysics

/// D100 Q8 (b): the content's `.slideBehind(…, backdrop:)` color, plus a tail of it below the content's frame revealed by
/// the collapse. Under `.slideBehind(parallax: k < 1)` with `fittingScroll: .collapse` a collapsed header spans
/// `[top0 − k·R, top0 + (1 − k)·R]`: content shorter than its lower part would leave the header showing below it. The tail
/// covers exactly the part of the header below the content's bottom edge, so at rest (and whenever the content covers the
/// header's bottom) it draws nothing and the look is unchanged. The structure never changes: the tail leaf is a sibling of
/// nothing in the content (an overlay of the backdrop, inside the content's `.background`), present only in the one
/// configuration that can draw it; no content body runs because of it.
struct ContentBackdrop: View {
    let state: ZTronScrollState
    let color: Color?
    /// The configuration can show a tail (`HeaderBackdropTail.applies`): a vertical `.slideBehind(k < 1)` header with
    /// `fittingScroll: .collapse` and a backdrop.
    let tails: Bool

    var body: some View {
        (color ?? Color.clear).overlay(alignment: .bottom) {
            if tails, let color { HeaderBackdropTailLeaf(state: state, color: color) }
        }
    }
}

/// The tail's hot leaf: reads what `TransformHost` reads (the target offset, the zoom, the metrics, the phase) and snaps
/// the offset at rest as it does, so the tail's animatable offset takes the content's writes (a transaction-driven
/// scroll interpolates both in the same transaction).
struct HeaderBackdropTailLeaf: View {
    let state: ZTronScrollState
    let color: Color
    @Environment(\.displayScale) private var displayScale
    @StateObject private var relay = ChannelRelay()

    var body: some View {
        let storage = state.storage
        if let channels = storage as? ChannelStorage { relay.subscribe(to: [.target, .metrics, .phase], of: channels) }
        let m = storage.metrics
        let zoom = storage.targetZoom
        var y = storage.targetOffset.y
        if storage.phase == .idle, !m.resize.isOpen { y = ContentGeometry.snap(y, scale: displayScale) }
        #if DEBUG
        ZTronRenderCounters.increment("header.backdropTail")
        #endif
        return HeaderBackdropTail(offsetY: y, model: HeaderBackdropTail.Model(metrics: m, zoom: zoom), color: color)
    }
}

/// The tail itself: a rect of the backdrop's color hanging below the content's frame (content space), its height a
/// render-time function of the offset (`animatableData`).
nonisolated struct HeaderBackdropTail: View, Animatable {
    /// The cold facts of the tail (from the committed metrics and the zoom).
    struct Model: Equatable {
        var base: CGFloat = 0
        var parallax: CGFloat = 0
        var band: CGFloat = 0
        var lift: CGFloat = 0
        var contentTop: CGFloat = 0
        var contentHeight: CGFloat = 0
        var scale: CGFloat = 1
        var active = false

        init() {}

        @MainActor init(metrics m: ScrollMetrics, zoom: CGFloat) {
            guard let h = m.header, HeaderBackdropTail.applies(h), let k = h.collapse.parallax else { return }
            let s = zoom.isFinite && zoom > 0 ? zoom : 1
            let y = HeaderMath.reachAxis(m)
            base = HeaderMath.base(m)
            parallax = k
            band = h.band
            lift = HeaderStretchLift.consumesLift(h) ? HeaderMath.lift(zoom: s, metrics: m) : 0
            contentTop = m.contentInset.top + y.alignmentPadding(at: s)
            contentHeight = m.contentSize.height * s
            scale = s
            active = true
        }

        /// The tail's height in viewport points at content offset `y`: the part of the header below the content's
        /// bottom edge. The header's bottom is `top0 + R + (L − clamp(o′, 0, L)) − k·c` (it rises with the content through
        /// the lift, then slides by `k·c`, `c = clamp(o″, 0, band)`, `o″ = o′ − clamp(o′, 0, L)`), the content's bottom
        /// `top0 + R + ci.top + pad − o′ + h_c` (`pad` = `L` under `.headerFollows`), so the tail is
        /// `max(0, o′ − k·c + (L − clamp(o′, 0, L)) − ci.top − pad − h_c)`: under `.headerFollows` collapsed
        /// `(1 − k)·band − ci.top − h_c`, as under `.topAligned` (`(1 − k)·c − ci.top − h_c` inside the band).
        func height(at y: CGFloat) -> CGFloat {
            guard active, y.isFinite else { return 0 }
            let o = y + base
            let consumed = Swift.min(Swift.max(o, 0), lift)
            let c = Swift.min(Swift.max(o - consumed, 0), band)
            let t = o - parallax * c + (lift - consumed) - contentTop - contentHeight
            return t.isFinite ? Swift.max(0, t) : 0
        }
    }

    var offsetY: CGFloat
    let model: Model
    let color: Color

    var animatableData: CGFloat {
        get { offsetY }
        set { offsetY = newValue }
    }

    /// A vertical `.slideBehind(k < 1)` header with `fittingScroll: .collapse` (the backdrop is checked by the caller).
    static func applies(_ h: HeaderMetrics) -> Bool {
        guard h.vertical, h.fittingScroll.collapses, let k = h.collapse.parallax else { return false }
        return k < 1
    }

    @MainActor var body: some View {
        let h = model.height(at: offsetY) / model.scale
        // Bottom-aligned in the backdrop's overlay, then moved down by its height: it hangs below the content's frame.
        color
            .frame(height: h)
            .offset(y: h)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
