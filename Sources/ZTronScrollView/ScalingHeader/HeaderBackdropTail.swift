import SwiftUI
import ZTronScrollPhysics

/// D100 Q8 (b): the content's `.slideBehind(…, backdrop:)` color, plus a tail of it below the content's frame revealed by
/// the collapse. Under `.slideBehind(parallax: k < 1)` with `fittingScroll: .collapse` a collapsed header spans
/// `[top0 − k·R, top0 + (1 − k)·R]`: content shorter than its lower part would leave the header showing below it. The tail
/// covers exactly the part of the header below the content's bottom edge, so at rest (and whenever the content covers the
/// header's bottom) it draws nothing and the look is unchanged. The structure never changes: the tail leaf is a sibling of
/// nothing in the content (an overlay of the backdrop, inside the content's `.background`), present in every
/// configuration that can draw it (a vertical `.slideBehind(k < 1)` header with a backdrop, any `fittingScroll:`, so an
/// option change never inserts or removes it); no content body runs because of it.
struct ContentBackdrop: View {
    let state: ZTronScrollState
    let color: Color?
    /// The configuration can show a tail: a vertical `.slideBehind(k < 1)` header with a backdrop (the leaf is hot only
    /// while `HeaderBackdropTail.applies`).
    let tails: Bool

    var body: some View {
        (color ?? Color.clear).overlay(alignment: .top) {
            if tails, let color { HeaderBackdropTailLeaf(state: state, color: color) }
        }
    }
}

/// The tail's leaf: reads what `TransformHost` reads (the target offset, the zoom, the metrics, the phase) and snaps the
/// offset at rest as it does, so the tail's animatable inputs take the content's writes (a transaction-driven scroll
/// interpolates both in the same transaction). Cold (`.metrics` only, no offset read) while the tail cannot draw:
/// `fittingScroll: .bounce` with no `.collapse → .bounce` change still drawn (`HeaderMetrics.keepsLiftConsumed`).
struct HeaderBackdropTailLeaf: View {
    let state: ZTronScrollState
    let color: Color
    @Environment(\.displayScale) private var displayScale
    @StateObject private var relay = ChannelRelay()

    var body: some View {
        let storage = state.storage
        let m = storage.metrics
        let model = HeaderBackdropTail.Model(metrics: m)
        if let channels = storage as? ChannelStorage {
            relay.subscribe(to: model.active ? [.target, .metrics, .phase] : [.metrics], of: channels)
        }
        // Inactive: the rest's inputs (`o′ = 0`, a cover of 0), so a tail that turns on inside an animation interpolates
        // from rest, not from zeros.
        var inputs = HeaderBackdropTail.Inputs(metrics: m, offsetY: -HeaderMath.base(m), zoom: 1)
        if model.active {
            let zoom = storage.targetZoom
            var y = storage.targetOffset.y
            if storage.phase == .idle, !m.resize.isOpen { y = ContentGeometry.snap(y, scale: displayScale) }
            inputs = HeaderBackdropTail.Inputs(metrics: m, offsetY: y, zoom: zoom)
            #if DEBUG
            ZTronRenderCounters.increment("header.backdropTail")
            #endif
        }
        return HeaderBackdropTail(inputs: inputs, model: model, color: color)
    }
}

/// The tail itself: a rect of the backdrop's color from the content's top down to the header's drawn bottom (content
/// space), its height a render-time function of its inputs (`animatableData`). The content covers the part above its own
/// bottom edge, so what shows is exactly the header's part below the content, whatever height the content is DRAWN at
/// (an animated row change moves the content's frame on its curve: the rect never reads the content's size).
nonisolated struct HeaderBackdropTail: View, Animatable {
    /// The cold facts of the tail (from the committed header).
    struct Model: Equatable {
        var parallax: CGFloat = 0
        var band: CGFloat = 0
        var active = false

        init() {}

        @MainActor init(metrics m: ScrollMetrics) {
            guard let h = m.header, HeaderBackdropTail.applies(h), let k = h.collapse.parallax else { return }
            parallax = k
            band = h.band
            active = true
        }

        /// How far below the content's top the header's drawn bottom is (viewport points, ≥ 0): the header's bottom is
        /// `top0 + R + (L − clamp(o′, 0, L)) − k·c` (it rises with the content through the lift, then slides by `k·c`,
        /// `c = clamp(o″, 0, band)`, `o″ = o′ − clamp(o′, 0, L)`), the content's top `top0 + R + ci.top + pad − o′`
        /// (`pad` = `L` under `.headerFollows`), so `o′ − k·c + (L − clamp(o′, 0, L)) − ci.top − pad` (review R4: `o′`,
        /// not `o″`, or the lift is subtracted twice).
        func cover(_ v: Inputs) -> CGFloat {
            guard active, v.y.isFinite else { return 0 }
            let o = v.y + v.base
            let consumed = Swift.min(Swift.max(o, 0), v.lift)
            let c = Swift.min(Swift.max(o - consumed, 0), band)
            let t = o - parallax * c + (v.lift - consumed) - v.top
            return t.isFinite ? Swift.max(0, t) : 0
        }

        /// The part of the header below the content's bottom edge for content `contentHeight` (viewport points) tall: what
        /// the tail shows.
        func shown(_ v: Inputs, contentHeight: CGFloat) -> CGFloat { Swift.max(0, cover(v) - contentHeight) }
    }

    /// The tail's inputs, interpolated by SwiftUI in the transaction of their change as the content's own are (the
    /// offset and the zoom as `ContentTransform`'s, the base and the content's top inside its insets as the insets and
    /// the alignment padding `ContentShapeShift` draws, the lift as the header's carriers): review R6, read from the
    /// committed metrics they stepped at once while the content and the header moved on the change's curve.
    struct Inputs: VectorArithmetic {
        /// The content offset (y).
        var y: CGFloat = 0
        /// `HeaderMath.base`: `o′ = y + base`.
        var base: CGFloat = 0
        /// The content's top below the inset edge: `ci.top + pad`.
        var top: CGFloat = 0
        /// The lift `L` the header consumes first (`HeaderStretchLift.consumesLift`), 0 otherwise.
        var lift: CGFloat = 0
        /// The content's zoom.
        var scale: CGFloat = 1

        init() {}

        init(y: CGFloat, base: CGFloat, top: CGFloat, lift: CGFloat, scale: CGFloat) {
            self.y = y; self.base = base; self.top = top; self.lift = lift; self.scale = scale
        }

        @MainActor init(metrics m: ScrollMetrics, offsetY: CGFloat, zoom: CGFloat) {
            let s = zoom.isFinite && zoom > 0 ? zoom : 1
            let lift = m.header.map { HeaderStretchLift.consumesLift($0) } == true ? HeaderMath.lift(zoom: s, metrics: m) : 0
            self.init(y: offsetY, base: HeaderMath.base(m),
                      top: m.contentInset.top + HeaderMath.reachAxis(m).alignmentPadding(at: s), lift: lift, scale: s)
        }

        static var zero: Inputs { Inputs(y: 0, base: 0, top: 0, lift: 0, scale: 0) }
        static func + (l: Inputs, r: Inputs) -> Inputs {
            Inputs(y: l.y + r.y, base: l.base + r.base, top: l.top + r.top, lift: l.lift + r.lift, scale: l.scale + r.scale)
        }
        static func - (l: Inputs, r: Inputs) -> Inputs {
            Inputs(y: l.y - r.y, base: l.base - r.base, top: l.top - r.top, lift: l.lift - r.lift, scale: l.scale - r.scale)
        }
        mutating func scale(by rhs: Double) {
            let k = CGFloat(rhs)
            y *= k; base *= k; top *= k; lift *= k; scale *= k
        }
        var magnitudeSquared: Double {
            Double(y * y + base * base + top * top + lift * lift + scale * scale)
        }
    }

    var inputs: Inputs
    let model: Model
    let color: Color

    var animatableData: Inputs {
        get { inputs }
        set { inputs = newValue }
    }

    /// A vertical `.slideBehind(k < 1)` header with `fittingScroll: .collapse`, or one whose `.collapse → .bounce` change
    /// is still drawn (`keepsLiftConsumed`: the header opens on the change's curve; the tail follows it to rest). The
    /// backdrop is checked by the caller.
    static func applies(_ h: HeaderMetrics) -> Bool {
        guard h.vertical, h.fittingScroll.collapses || h.keepsLiftConsumed, let k = h.collapse.parallax else { return false }
        return k < 1
    }

    @MainActor var body: some View {
        let s = inputs.scale > 0 && inputs.scale.isFinite ? inputs.scale : 1
        // Top-aligned in the backdrop's overlay: from the content's top down to the header's bottom.
        color
            .frame(height: model.cover(inputs) / s)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
