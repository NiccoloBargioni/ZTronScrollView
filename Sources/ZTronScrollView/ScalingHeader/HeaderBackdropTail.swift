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
            var y = state.drawnTargetOffset.y
            if storage.phase == .idle, !m.resize.isOpen { y = ContentGeometry.snap(y, scale: displayScale) }
            inputs = HeaderBackdropTail.Inputs(metrics: m, offsetY: y, zoom: zoom)
            #if DEBUG
            ZTronRenderCounters.increment("header.backdropTail")
            #endif
        }
        // Item 71: the tail takes the catch pin as the content does (`ContentTransform`): 17.x keeps the rest of a SwiftUI
        // animation through the unanimated write of a catch or a stop, and the tail drew it while the content stayed pinned.
        return HeaderBackdropTail(inputs: inputs, model: model, color: color).pinned(model.active ? state.catchPinRef : nil)
    }
}

/// The tail itself: a rect of the backdrop's color from the content's top down to the header's drawn bottom (content
/// space), its height a render-time function of its inputs. The content covers the part above its own bottom edge, so what
/// shows is exactly the header's part below the content, whatever height the content is DRAWN at (an animated row change
/// moves the content's frame on its curve: the rect never reads the content's size).
///
/// Two animatable layers, split as the content's own are: this one the offset and the zoom (`ContentTransform`'s, written
/// in the offset's transaction), `HeaderBackdropTailRect` the base, the content's top and the lift (the insets, the shape's
/// padding and the header's carriers, written in the metrics' transaction). One vector for both blended them: SwiftUI
/// merges a second timing-curve animation of one value into the running one (it starts from the running one's drawn
/// trajectory), so an animated row change under `.headerFollows` (the metrics on the plain curve, the clamp on the
/// catchable one, two transactions) drew the lift at 1 − (1 − p)² while the content drew p: the tail 7.7 pt below the
/// header's bottom with rows added, 3.8 pt short with rows removed (review R6, both paths).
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

    /// The tail's inputs, each interpolated by SwiftUI in the transaction of its change as the content's own are (the
    /// offset and the zoom by this layer, the rest by `HeaderBackdropTailRect`): review R6, read from the committed metrics
    /// they stepped at once while the content and the header moved on the change's curve.
    struct Inputs: Equatable {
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
    }

    var inputs: Inputs
    let model: Model
    let color: Color
    /// Item 71: the catch pin and the model offset and zoom this tail was built with (`pinned(_:)`).
    var pin: CatchPin.Ref?
    var pinY: CGFloat = 0, pinScale: CGFloat = 1

    /// This tail with the pin of the last drawn catch (or stop); its host's target offset and zoom are the pin's model.
    func pinned(_ ref: CatchPin.Ref?) -> HeaderBackdropTail {
        guard let ref else { return self }
        var c = self
        c.pin = ref
        c.pinY = inputs.y
        c.pinScale = inputs.scale
        return c
    }

    /// The offset half: the offset and the zoom.
    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(inputs.y, inputs.scale) }
        set { inputs.y = newValue.first; inputs.scale = newValue.second }
    }

    /// A vertical `.slideBehind(k < 1)` header with `fittingScroll: .collapse`, or one whose `.collapse → .bounce` change
    /// is still drawn (`keepsLiftConsumed`: the header opens on the change's curve; the tail follows it to rest). The
    /// backdrop is checked by the caller.
    static func applies(_ h: HeaderMetrics) -> Bool {
        guard h.vertical, (h.fittingScroll.collapses && !h.keepsBounce) || h.keepsLiftConsumed, let k = h.collapse.parallax else { return false }
        return k < 1
    }

    @MainActor var body: some View {
        var v = inputs
        if let pin, pin.pins(.backdropTail, converged: abs(v.y - pinY) <= CatchPin.tolerance
                             && abs(v.scale - pinScale) <= CatchPin.zoomTolerance) {
            v.y = pinY
            v.scale = pinScale
        }
        return HeaderBackdropTailRect(base: v.base, top: v.top, lift: v.lift, y: v.y, scale: v.scale, model: model, color: color)
    }
}

/// `HeaderBackdropTail`'s metrics half: the base, the content's top and the lift animate here, the offset and the zoom
/// arrive drawn from the outer layer.
nonisolated struct HeaderBackdropTailRect: View, Animatable {
    var base: CGFloat
    var top: CGFloat
    var lift: CGFloat
    let y: CGFloat
    let scale: CGFloat
    let model: HeaderBackdropTail.Model
    let color: Color

    var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(base, AnimatablePair(top, lift)) }
        set { base = newValue.first; top = newValue.second.first; lift = newValue.second.second }
    }

    @MainActor var body: some View {
        let s = scale > 0 && scale.isFinite ? scale : 1
        let v = HeaderBackdropTail.Inputs(y: y, base: base, top: top, lift: lift, scale: s)
        // Top-aligned in the backdrop's overlay: from the content's top down to the header's bottom.
        color
            .frame(height: model.cover(v) / s)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
