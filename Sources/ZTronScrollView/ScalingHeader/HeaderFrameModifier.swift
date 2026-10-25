import SwiftUI

/// The header's hot leaf (design M8b §2.3, the `TransformHost` pattern of D10): its OWN body reads the target offset and
/// the metrics and frames its `content` placeholder at the live height. SwiftUI does not re-evaluate the placeholder (the
/// user's header) when this body re-runs; it lays it out again at the new proposal, a layout pass over the header subtree
/// only. It wakes on `.target` (presentation writes never wake it), so under a transaction (`withAnimation { scrollTo }`,
/// an inset change) it runs once inside the transaction and SwiftUI interpolates the animatable frame in lockstep with
/// the content's `GeometryEffect`; finger and clock motion write the target every frame, so it then runs per frame.
///
/// Seam spike A: the header's geometry comes from LAYOUT. Its top edge is placed by SwiftUI (the overlay sits after the
/// container's `.ignoresSafeArea`, so it starts at the safe-area top: no state), and its height is
/// `(1 − p) · R(W) + p · min + stretch` with `W` the proposed width and `R(W)` computed in the same layout pass as the
/// container size (16+: `HeaderFrameLayout`; 15 / forced: iOS 13 layout modifiers), `p` and the stretch from the state.
/// An app-driven animated resize then interpolates the header with the content; the unanimated commit changes nothing in
/// the header while the progress is kept.
struct HeaderFrameModifier: ViewModifier {
    let state: ZTronScrollState
    let size: ZTronHeaderSize
    let fade: ZTronHeaderFade?
    @StateObject private var relay = ChannelRelay()
    @StateObject private var reporter = HeaderNaturalReporter()

    func body(content: Content) -> some View {
        if let storage = state.storage as? ChannelStorage {
            relay.subscribe(to: [.target, .metrics], of: storage)
        }
        #if DEBUG
        ZTronRenderCounters.increment("header.frame")
        #endif
        let reporter = reporter
        let _ = reporter.attach(state)
        let storage = state.storage
        let metrics = storage.metrics
        // The zoom matters only without the vertical axis (D15); a vertical view never wakes on it.
        let zoom = metrics.header?.vertical == false ? storage.targetZoom : 1
        let live = Self.liveInput(size: size, metrics: metrics, target: storage.targetOffset, zoom: zoom)
        let h = live.stateHeight
        let visible = h > 0.5
        return Group {
            if state.usesLayoutProtocol, #available(iOS 16, *) {
                HeaderFrameLayout(live: live, reporter: reporter) { content }
            } else {
                content.modifier(HeaderFallbackFrame(live: live, state: state))
            }
        }
        .overlay(HeaderFade(fade: fade))
        .clipped()
        .allowsHitTesting(visible)
        .accessibilityHidden(!visible)
    }

    /// The state's half of the live frame. Bit-stability is the point (seam spike A): the animated layout pass of an
    /// app-driven resize lays the header out with the values of the last render, then the unanimated commit re-renders
    /// this leaf; any change in the layout's result there — even an ulp — re-sets the header's frame WITHOUT animation
    /// (the whole in-flight width / height change jumps to its end). So:
    /// - while a resize is open, the progress and stretch are the resize intent's anchor (captured from the same target
    ///   offset by the same expression as below), not re-derived from the realised target (ulps apart);
    /// - no pixel snap of the offset here (the intent is captured unsnapped): at rest the header's edge and the content's
    ///   snapped top can differ by a sub-pixel amount instead.
    static func liveInput(size: ZTronHeaderSize, metrics m: ScrollMetrics, target: CGPoint, zoom: CGFloat) -> HeaderLiveInput {
        guard let header = m.header else { return HeaderLiveInput(size: size, metrics: nil) }
        var p: CGFloat = 0, stretch: CGFloat = 0
        if header.vertical, m.resize.isOpen, let anchor = m.resize.intent?.header {
            switch anchor {
            case let .top(x): stretch = header.behavior == .stretch ? max(0, -x) : 0
            case let .progress(q): p = q
            case .collapsed: p = header.band > 0 ? 1 : 0
            }
        } else {
            let g = HeaderMath.geometry(o: HeaderMath.headerOffset(offset: target, zoom: zoom, metrics: m), m: header)
            p = g.progress
            stretch = g.stretch
        }
        let h = max(0, header.resting - p * header.band + stretch)
        return HeaderLiveInput(size: size, metrics: header, progress: p, stretch: stretch, stateHeight: h)
    }
}

/// 16+: the header's frame `(W, h(W))` with `W` the proposed width (`HeaderMath.liveHeight`); the header content is proposed
/// the live frame (sticky overlays) and placed at its top. `.fit` measures the ideal height at `W` here (it replaces the
/// pass-through `HeaderLayout`) and records it synchronously, so the viewport commit of the same update adopts it.
@available(iOS 16, *)
struct HeaderFrameLayout: Layout {
    let live: HeaderLiveInput
    let reporter: HeaderNaturalReporter

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = width(proposal)
        return CGSize(width: w, height: height(at: w, subviews))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: CGPoint(x: bounds.midX, y: bounds.minY), anchor: .top,
                              proposal: ProposedViewSize(width: bounds.width, height: bounds.height))
    }

    private func width(_ p: ProposedViewSize) -> CGFloat {
        if let w = p.width, w.isFinite { return max(0, w) }
        return live.metrics?.width ?? 0
    }

    private func height(at w: CGFloat, _ subviews: Subviews) -> CGFloat {
        var natural: CGFloat?
        if live.size?.isFit == true, w > 0, let first = subviews.first {
            let n = first.sizeThatFits(ProposedViewSize(width: w, height: nil)).height
            natural = n
            MainActor.assumeIsolated { reporter.measured(n, width: w) }
        }
        return HeaderMath.liveHeight(width: w, natural: natural, live)
    }
}

/// 15 / forced: the same height from iOS 13 layout modifiers (no Layout protocol), one fixed structure for every size:
/// - `.aspectRatio(r)` inside the band: the header content fills a box proposed by `.aspectRatio(r / (1 − p), .fit)` at
///   the proposed width, extended by `p · min + stretch` (a negative inner padding gives the content the full live height,
///   a positive outer one gives it to the frame), floored at `(1 − p) · min + …`.
/// - `.fit` at rest (`p = 0`, no stretch): the content at its ideal height (`fixedSize(vertical:)`): the live height IS
///   the ideal height there; reported (preference, same update) so the state commits the same `R`.
/// - otherwise (`.fixed`, `.fit` inside the band or stretched, collapsed, the banner): the state's height (a `.fixed` `R`
///   does not depend on the width; a `.fit` inside the band keeps today's commit-time step on an app-driven resize).
/// The final `fixedSize(vertical:)` frees the box from the overlay's height (a landscape 16:9 header is taller than it).
struct HeaderFallbackFrame: ViewModifier {
    let live: HeaderLiveInput
    let state: ZTronScrollState

    func body(content: Content) -> some View {
        let plan = HeaderFallbackPlan(live)
        let state = state
        return content
            .fixedSize(horizontal: false, vertical: plan.fitRest)
            .background(Group {
                // Only at rest (no per-frame reader while the header collapses).
                if plan.fitRest {
                    GeometryReader { g in Color.clear.preference(key: HeaderRestNaturalKey.self, value: g.size.height) }
                }
            })
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: plan.minHeight, maxHeight: plan.maxHeight, alignment: .top)
            .padding(.bottom, plan.innerPad)
            .aspectRatio(plan.ratio, contentMode: .fit)
            .padding(.bottom, plan.outerPad)
            .frame(minHeight: plan.floor, alignment: .top)
            .fixedSize(horizontal: false, vertical: true)
            .onPreferenceChange(HeaderRestNaturalKey.self) { h in
                guard let h else { return }
                MainActor.assumeIsolated { state.unanimated { state.setHeaderNatural(h) } }
            }
    }
}

/// The values `HeaderFallbackFrame` applies (pure, testable).
struct HeaderFallbackPlan: Equatable {
    var fitRest = false
    var minHeight: CGFloat?
    var maxHeight: CGFloat?
    /// Bottom padding inside the aspect box (negative: the content is proposed more than the box) and outside it.
    var innerPad: CGFloat = 0
    var outerPad: CGFloat = 0
    /// The aspect box's ratio. Outside the aspect case it must stay harmless: SwiftUI fits the ratio into the box it is
    /// placed in, so a ratio of 1 in a box of height 0 (a hidden header, or `.fit` before its first measurement) proposed
    /// the header content a width of 0 (measured: `.fit` then measured nothing). A huge ratio keeps the full width as long
    /// as the box is at least `W / ratio` tall, hence also the floor on the fixed height.
    static let neutralRatio: CGFloat = 1_000_000
    static let minimumHeight: CGFloat = 0.01
    var ratio: CGFloat = neutralRatio
    var floor: CGFloat = 0

    init(_ live: HeaderLiveInput) {
        let h = max(live.stateHeight, Self.minimumHeight)
        guard let m = live.metrics, live.layoutDriven, let size = live.size else {
            minHeight = h; maxHeight = h
            return
        }
        let p = min(max(live.progress, 0), 1)
        let c = p * m.band
        switch size {
        case let .aspectRatio(r, _) where r > 0 && r.isFinite && m.band > 0 && p < 1:
            // (1 − p) · W / r from the aspect box, + p · min + stretch around it.
            let extra = p * m.min + live.stretch
            minHeight = 0; maxHeight = .infinity
            innerPad = -extra; outerPad = extra
            ratio = r / (1 - p)
            floor = (1 - p) * m.min + extra
        case .fit where m.band > 0 && c < 0.5 && live.stretch < 0.5:
            // At rest (within the sub-point snap of the offset): the ideal height, trimmed by that sub-point remainder.
            fitRest = true
            outerPad = live.stretch - c
            floor = m.min
        default:
            minHeight = h; maxHeight = h
        }
    }
}

private struct HeaderRestNaturalKey: PreferenceKey {
    static let defaultValue: CGFloat? = nil
    static func reduce(value: inout CGFloat?, nextValue: () -> CGFloat?) { value = nextValue() ?? value }
}

/// The content's hit-testing gate (D11) for the header, in its own leaf on `.phase` (so the frame leaf never wakes on a
/// phase edge): no press while the content moves without a finger or while a drag is recognized; a drag that starts on
/// a header button scrolls.
struct HeaderInteractionGate: ViewModifier {
    let state: ZTronScrollState
    @StateObject private var relay = ChannelRelay()

    func body(content: Content) -> some View {
        if let storage = state.storage as? ChannelStorage { relay.subscribe(to: [.phase], of: storage) }
        let storage = state.storage
        let blocked = (storage.phase == .decelerating || storage.phase == .animating) && !storage.isTracking || storage.isDragging
        return content
            .allowsHitTesting(!blocked)
            .disabled(blocked)
    }
}

/// `fade:`: a gradient from clear (at `start · h`) to the color (at the bottom edge), laid out against the live frame:
/// it follows the frame by layout and reads nothing.
struct HeaderFade: View {
    let fade: ZTronHeaderFade?

    var body: some View {
        if let fade {
            LinearGradient(colors: [fade.color.opacity(0), fade.color],
                           startPoint: UnitPoint(x: 0.5, y: min(max(fade.start, 0), 1)), endPoint: .bottom)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}
