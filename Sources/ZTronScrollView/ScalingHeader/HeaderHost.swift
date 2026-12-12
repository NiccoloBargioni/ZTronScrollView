import SwiftUI
import ZTronScrollPhysics

/// The container's header hook (design M8b §2.2): drawn in an overlay of the viewport attached after its
/// `.ignoresSafeArea` (SwiftUI places the header slot's top edge at the safe-area top in the same layout pass as the
/// container), above the content and below the refresh indicators and the scroll indicators; a `.slideBehind` header
/// (D68) in the container's `.background`, laid out the same way, behind the content. Cold: its body runs on
/// install, on a parent rebuild (a new builder closure is always applied, R7) and never because of scrolling,
/// refreshing, collapse, stretch, a resize or another container evaluation (an environment change, a rotation): its
/// inputs are two pointers (`HeaderSpecBox`, the state), identical until the next `withScalingHeader` call (D43).
struct HeaderHost: View {
    let header: HeaderSpecBox
    let state: ZTronScrollState

    var body: some View {
        #if DEBUG
        ZTronRenderCounters.increment("header.builder")
        #endif
        // The ONLY place the user's builder runs. The erased type is fixed at the call site, so the header keeps its
        // identity and `@State` across every update; the modifiers below never change structure (a `size` change keeps it).
        let spec = header.spec
        let built = spec.builder(ZTronHeaderProxy(state: state))
        let state = state, fit = spec.size.isFit
        // The header stack, built here (cold) and framed by the hot leaf: the content fills the live frame (top-aligned;
        // proposed no height, its ideal height: `.fit` measures through it), the background below it fills the same frame
        // (an ambient copy is the same builder result, a second instance). The fade is the leaf's (D70: crossfaded per
        // frame from its live input).
        return built
            // `.fit`: the animated transaction of an update that reaches the header's content (its own animated change),
            // so a re-measurement adopts the new resting height in it. Reads only; never per frame on the clock (its
            // transactions do not animate).
            .transaction { t in
                guard fit, t.animation != nil, !t.disablesAnimations, Thread.isMainThread else { return }
                let t = t
                MainActor.assumeIsolated { state.noteHeaderContentTransaction(t) }
            }
            .modifier(HeaderMeasure(state: state, active: fit))
            .modifier(HeaderInteractionGate(state: state))
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .top)
            .background(HeaderBackgroundView(background: spec.background, copy: built))
            .modifier(HeaderSlotReader(state: state, size: spec.size, overflow: spec.overflow, fade: spec.fade,
                                       stretchContent: spec.stretchContent))
            .modifier(HeaderHitGate(state: state))       // above the layer group: no header redraw on a phase edge
            .accessibilityElement(children: .contain)
            .accessibilitySortPriority(1)                // "precedes the content": announced before it
    }
}

/// A header slot of the container: the header when one is installed in this slot's collapse mode, nothing otherwise. The
/// container always attaches both (D68: `behind: true` in its `.background`, for `.slideBehind`, drawn behind the
/// content; `behind: false` in its overlay, for `.compress`, above it), so its structure never changes; a run-time switch
/// of `collapse:` between the two modes moves the header to the other slot: a new header instance (its builder runs once,
/// its `@State` starts over; the content's identity is untouched). Cold: decided from the spec, never from the state.
struct HeaderOverlay: View {
    /// `ScrollViewConfig.headerBox`: with the state, two pointers, then the slot flag (no inner padding, D43).
    let header: HeaderSpecBox?
    let state: ZTronScrollState
    var behind = false

    var body: some View {
        if let header, header.spec.collapse.kind.isSlideBehind == behind {
            HeaderHost(header: header, state: state)
        }
    }
}

/// On a view whose axes exclude `.vertical` the header is a banner stacked above the content (SPEC S10): the content's
/// height proposal is the viewport minus the resting height. A leaf on `.metrics` around the content placeholder (no
/// content body runs when it changes, only a layout pass); 0 on a vertical view or without a header, so it never changes
/// the content's structure. Inside the layout host: the content is proposed `V − R` and the padded box keeps `V`.
struct HeaderContentReserve: ViewModifier {
    let state: ZTronScrollState
    @StateObject private var relay = ChannelRelay()

    func body(content: Content) -> some View {
        if let storage = state.storage as? ChannelStorage { relay.subscribe(to: [.metrics], of: storage) }
        let header = state.storage.metrics.header
        return content.padding(.bottom, header.map { $0.vertical ? 0 : $0.resting } ?? 0)
    }
}

extension ZTronScrollState {
    /// The container's spec changed (install, removal, `size` / behavior / snap): re-resolve at the current width.
    func headerSpecChanged() {
        if headerSpec == nil { headerNatural = nil }
        alignmentChanged()   // D75: `fittingContent:` (and the header's install / removal) decide the content's alignment
        let m = peek.metrics
        let container = HeaderMath.containerHeight(viewport: m.viewportSize, safe: m.safeAreaInsets,
                                                   adjusted: contentInsetAdjustmentBehavior.edges(for: scrollAxes),
                                                   keyboard: m.keyboardExtension)
        var next = headerSpec.flatMap {
            $0.resolve(width: m.viewportSize.width, natural: headerNatural, vertical: scrollAxes.contains(.vertical),
                       containerHeight: container)
        }
        adoptLatches(&next, old: m.header)
        guard next != m.header else { return }
        let oldBounds = makeZoomGeometry(m).y.bounds(at: peek.presentationZoom)
        setHeaderMetrics(next)
        if next?.fittingScroll != m.header?.fittingScroll { fittingScrollChanged(oldBounds: oldBounds) }
    }

    /// Item 83 (a), M-A1: THE one place a changed `fittingScroll` gets its drawn-picture latches, for both adoption paths (this
    /// file's `headerSpecChanged` and the viewport commit's `resolvedHeader`). A viewport commit that adopts the new option in an
    /// animated resize used to skip it (the header chain stopped consuming the lift at once while the content followed the old
    /// range: 179 pt in the first frame, 176 more at the close); the latch keeps both on the old picture and
    /// `resumeLatchedSwitch` opens them together on the clock at the resize's close.
    func adoptLatches(_ next: inout HeaderMetrics?, old: HeaderMetrics?) {
        // D100: `.collapse → .bounce` away from rest keeps the chain consuming the lift until the drawn content rests.
        if let n = next, !n.fittingScroll.collapses, let old,
           old.keepsLiftConsumed || (old.fittingScroll.collapses && !old.keepsBounce), drawnHeaderOffset() > 0.5 {
            next?.keepsLiftConsumed = true
        }
        // D108: `.bounce → .collapse(…)` away from rest keeps `.bounce`'s picture and range until the drawn content rests.
        if let n = next, n.fittingScroll.collapses, let old, old.keepsBounce || (!old.fittingScroll.collapses && !old.keepsLiftConsumed),
           drawnHeaderOffset() > 0.5 {
            next?.keepsBounce = true
        }
    }

    /// D100: `o′` as drawn now (the open drawn-motion window's probe, else the presentation).
    func drawnHeaderOffset() -> CGFloat {
        let s = peek
        let o = drawnAway()?.offset ?? s.presentationOffset
        return HeaderMath.headerOffset(offset: o, zoom: s.presentationZoom, metrics: s.metrics)
    }

    /// D100: ends `HeaderMetrics.keepsLiftConsumed` once the drawn content is at or above rest (`o′ ≤ 0`: the chains agree
    /// there, so the cold change draws nothing new). From `beginIntervention()` (a finger, a command) and the header's
    /// next spec change.
    func releaseLiftLatch() {
        guard var h = peek.metrics.header, h.keepsLiftConsumed || h.keepsBounce, drawnHeaderOffset() <= 0.5 else { return }
        h.keepsLiftConsumed = false
        h.keepsBounce = false
        unanimated { setHeaderMetrics(h) }
    }

    /// D100: a `fittingScroll:` change (the header otherwise unchanged moves nothing in the inset rule): the offset is
    /// clamped into the new range, in the change's animation (`withAnimation`: a `.collapse → .bounce` change while
    /// collapsed opens the header on the curve; one frame without), as `alignmentChanged()` adopts its change. During a
    /// clock motion (a release's deceleration, `snapHeader`'s animation) the motion is retargeted into the new range
    /// (`retargetMotion`, review R2: it ended where it was planned, collapsed over content that fits under `.bounce`); a
    /// finger's drag clamps itself at its release.
    func fittingScrollChanged(oldBounds: AxisBounds? = nil) {
        let s = peek
        guard s.metrics.viewportSize.height > 0, !s.isTracking, !isResizeInFlight else { return }
        if hasClockMotion {
            retargetMotion(oldBounds: oldBounds)
            return
        }
        guard s.phase == .idle else { return }
        let y = makeZoomGeometry(s.metrics).y.bounds(at: s.presentationZoom).clamped(s.presentationOffset.y)
        guard y != s.presentationOffset.y else { return }
        let o = CGPoint(x: s.presentationOffset.x, y: y)
        if let a = positionDriver.animationInTurn {
            noteSwiftUIDrawnMotion()
            withAnimation(catchable(a)) { scroll(to: o) }
        } else {
            setContentOffset(o, animated: false)
            releaseLiftLatch()
        }
    }

    /// `.fit`: the header's measured ideal height at the viewport width (`HeaderMeasure`); a change is a discrete inset
    /// change, never per frame.
    func setHeaderNatural(_ height: CGFloat) {
        #if DEBUG
        ZTronRenderCounters.event(String(format: "nat %.1f open:%d", height, isResizeInFlight ? 1 : 0))
        #endif
        guard height.isFinite, abs(height - (headerNatural ?? -1)) > 0.5 else { return }
        headerNatural = height
        headerNaturalLive = nil   // an older layout record must not override this value
        headerMeasurements += 1
        #if DEBUG
        ZTronRenderCounters.increment("header.measure")
        #endif
        headerSpecChanged()
    }

    /// `.fit`: an animated transaction reached the header's content in this run-loop turn (see `headerContentTransaction`).
    func noteHeaderContentTransaction(_ t: Transaction) {
        headerContentTransaction = (t, headerTurn)
        guard !headerTurnAdvanceScheduled else { return }
        headerTurnAdvanceScheduled = true
        RunLoop.main.perform(inModes: [.common]) { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.headerTurnAdvanceScheduled = false
                self.headerTurn &+= 1
            }
        }
    }

    /// The animated transaction a measurement taken in run-loop turn `turn` belongs to (`nil`: none, adopt unanimated).
    /// The header's transaction reader can run before or after the layout that measures in the same update, so the
    /// adoption compares turns (a later turn's capture never applies to an older measurement, nor the reverse).
    func headerContentTransaction(forTurn turn: Int) -> Transaction? {
        guard let c = headerContentTransaction, c.turn == turn, !isResizeInFlight else { return nil }
        return c.transaction
    }

    /// Adopts a `.fit` measurement taken in run-loop turn `turn`: in the header content's animated transaction of that
    /// turn when there is one (the content's inset and the header's frame move with the content's own change), else
    /// unanimated (`unanimated: true`) or in the caller's transaction.
    func adoptHeaderNatural(_ height: CGFloat, measuredInTurn turn: Int, unanimated plain: Bool) {
        if let t = headerContentTransaction(forTurn: turn) {
            #if DEBUG
            ZTronRenderCounters.event(String(format: "nat-anim %.1f", height))
            #endif
            withTransaction(t) { setHeaderNatural(height) }
        } else if plain {
            unanimated { setHeaderNatural(height) }
        } else {
            setHeaderNatural(height)
        }
    }
}
