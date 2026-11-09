import SwiftUI

// Sticky and parallax items (SPEC S6 helpers, design M8-chrome §6). The item's frame in the content's own coordinate space
// (`ztronScroll.content`, before the scroll / zoom transform) is read cold by a background `GeometryReader` and changes only
// on layout; the offset reaches a small host as `TransformHost` reads it (Observation of the target on 17+, the target and
// metrics channels on 15–16), and an animatable `GeometryEffect` translates the item. The effect animates the offset with
// the same transaction as the content's own transform, so the item never lags the content. Scrolling re-evaluates the host
// only, never the item's body; hit-testing follows the drawn item. A `GeometryReader` inside the item reports the drawn frame,
// as one inside a native pinned header does.

enum StickyParallaxMath {
    /// The top (leading) of the visible rect in unscaled content units: offset plus the adjusted inset, over the zoom.
    static func visibleMin(offset: CGFloat, inset: CGFloat, zoom: CGFloat) -> CGFloat {
        zoom > 0 && zoom.isFinite ? (offset + inset) / zoom : offset + inset
    }

    /// Sticky: `max(0, visibleMin − frameMin + inset)`, kept so the item never leaves the content (`≤ contentEnd − frameMax`).
    static func sticky(visibleMin v: CGFloat, frameMin: CGFloat, frameMax: CGFloat, inset: CGFloat, contentEnd: CGFloat) -> CGFloat {
        min(max(0, v - frameMin + inset), max(0, contentEnd - frameMax))
    }

    /// Sticky at the trailing edge (`.bottom` / `.trailing`): `min(0, visibleMax − frameMax − inset)`, never before the content's
    /// start (`≥ −frameMin`).
    static func stickyEnd(visibleMax v: CGFloat, frameMin: CGFloat, frameMax: CGFloat, inset: CGFloat) -> CGFloat {
        max(min(0, v - frameMax - inset), -frameMin)
    }

    /// Parallax: `(visibleMin − frameMin)·(1 − rate)`; rate 1 moves with the content, 0 stays fixed on screen.
    static func parallax(visibleMin v: CGFloat, frameMin: CGFloat, rate: CGFloat) -> CGFloat {
        (v - frameMin) * (1 - rate)
    }
}

extension View {
    /// Pins this item to the `edge` of the visible area of the enclosing `ZTronScrollView` (plus `inset` points) once it
    /// scrolls past it, as a pinned section header; it never moves past the end of the content. Draws above its later
    /// siblings (`zIndex(1)`). Outside a `ZTronScrollView` the item is unchanged.
    public func ztronScrollSticky(edge: Edge = .top, inset: CGFloat = 0) -> some View {
        modifier(ScrollFollowModifier(kind: .sticky(edge: edge, inset: inset))).zIndex(1)
    }

    /// Moves this item at `rate` times the content's speed along `axis` (1 = with the content, 0 = fixed on screen, 0.5 =
    /// half speed). Outside a `ZTronScrollView` the item is unchanged.
    public func ztronScrollParallax(_ rate: CGFloat, axis: Axis = .vertical) -> some View {
        modifier(ScrollFollowModifier(kind: .parallax(rate: rate, axis: axis)))
    }
}

enum ScrollFollowKind: Equatable {
    case sticky(edge: Edge, inset: CGFloat)
    case parallax(rate: CGFloat, axis: Axis)

    var isVertical: Bool {
        switch self {
        case let .sticky(edge, _): return edge == .top || edge == .bottom
        case let .parallax(_, axis): return axis == .vertical
        }
    }
}

struct ScrollFollowModifier: ViewModifier {
    let kind: ScrollFollowKind
    @Environment(\.ztronScrollState) private var state
    @State private var frame: CGRect?

    func body(content: Content) -> some View {
        // The reader sits outside the effect: a `GeometryReader` inside it sees the translation (one pass late), which
        // would feed back into the frame (measured, 27.0). Readers inside the item do see it, as inside a native pinned header.
        content
            .modifier(ScrollFollowHost(state: state, kind: kind, frame: frame))
            .background(ContentFrameReader { frame = $0 })
    }
}

/// The item's frame in `ztronScroll.content` (unscaled layout coordinates), on appear and on every layout change.
private struct ContentFrameReader: View {
    let sink: (CGRect) -> Void
    var body: some View {
        GeometryReader { g in
            let f = g.frame(in: .named("ztronScroll.content"))
            Color.clear.onAppear { sink(f) }.onChangeCompat(of: f) { sink($0) }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Reads the target offset / zoom and the metrics (tracked; the channels on 15–16) and feeds the effect.
private struct ScrollFollowHost: ViewModifier {
    let state: ZTronScrollState?
    let kind: ScrollFollowKind
    let frame: CGRect?
    @StateObject private var relay = ChannelRelay()

    func body(content: Content) -> some View {
        var input = ScrollFollowEffect.Input()
        if let state, let frame {
            if let storage = state.storage as? ChannelStorage { relay.subscribe(to: [.target, .metrics], of: storage) }
            #if DEBUG
            ZTronRenderCounters.increment("scrollFollow.host.body")
            #endif
            let m = state.storage.metrics
            let i = m.adjustedContentInset, v = kind.isVertical
            input = ScrollFollowEffect.Input(active: true, frame: frame, inset: v ? i.top : i.leading,
                                             insetEnd: v ? i.bottom : i.trailing,
                                             viewport: v ? m.viewportSize.height : m.viewportSize.width,
                                             contentEnd: kind.isVertical ? m.contentSize.height : m.contentSize.width,
                                             zoom: state.storage.targetZoom)
            return content.modifier(ScrollFollowEffect(offset: state.storage.targetOffset, kind: kind, input: input))
        }
        return content.modifier(ScrollFollowEffect(offset: .zero, kind: kind, input: input))
    }
}

struct ScrollFollowEffect: GeometryEffect {
    struct Input: Equatable {
        var active = false
        var frame: CGRect = .zero
        var inset: CGFloat = 0
        /// The adjusted inset at the far edge and the viewport length along the axis (for `.bottom` / `.trailing`).
        var insetEnd: CGFloat = 0
        var viewport: CGFloat = 0
        var contentEnd: CGFloat = 0
        var zoom: CGFloat = 1
    }

    var offset: CGPoint
    let kind: ScrollFollowKind
    let input: Input

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(offset.x, offset.y) }
        set { offset = CGPoint(x: newValue.first, y: newValue.second) }
    }

    func translation() -> CGSize {
        guard input.active else { return .zero }
        let vertical = kind.isVertical
        let v = StickyParallaxMath.visibleMin(offset: vertical ? offset.y : offset.x, inset: input.inset, zoom: input.zoom)
        let lo = vertical ? input.frame.minY : input.frame.minX
        let hi = vertical ? input.frame.maxY : input.frame.maxX
        let t: CGFloat
        switch kind {
        case let .sticky(edge, inset) where edge == .bottom || edge == .trailing:
            let o = vertical ? offset.y : offset.x
            let vMax = StickyParallaxMath.visibleMin(offset: o + input.viewport, inset: -input.insetEnd, zoom: input.zoom)
            t = StickyParallaxMath.stickyEnd(visibleMax: vMax, frameMin: lo, frameMax: hi, inset: inset)
        case let .sticky(_, inset):
            t = StickyParallaxMath.sticky(visibleMin: v, frameMin: lo, frameMax: hi, inset: inset, contentEnd: input.contentEnd)
        case let .parallax(rate, _):
            t = StickyParallaxMath.parallax(visibleMin: v, frameMin: lo, rate: rate)
        }
        return vertical ? CGSize(width: 0, height: t) : CGSize(width: t, height: 0)
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let t = translation()
        return ProjectionTransform(CGAffineTransform(translationX: t.width, y: t.height))
    }
}
