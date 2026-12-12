import SwiftUI
import ZTronScrollPhysics

/// The header's `.immediately` snap (design M8b §2.4, Q3): composed AFTER the scroll view's own target behavior in the
/// release pipeline (`endDrag`'s compose hook), before `willEndDragging`. It works on the projected rest the behavior
/// proposed (velocity-aware): a landing inside the open band `(0, band)` moves to the nearest snap position; any other
/// landing is left alone (a paging behavior whose page is longer than the band keeps its page). Offset space: the hook
/// runs where the pipeline is already back from SwiftUI's target space.
@MainActor
struct HeaderSnapBehavior {
    let header: HeaderMetrics
    let positions: [CGFloat]
    let metrics: ScrollMetrics
    /// D100: the travel's lift share `L` (`HeaderMath.travel`), 0 without `fittingScroll: .collapse`.
    let lift: CGFloat
    /// D113: the implicit `.expanded` settle over long content decides as UIKit's large title does: a release slower than
    /// ``gateVelocity`` has no deceleration, so the nearer end is judged at the lift's own offset, not at a projected rest
    /// (G0c: a 36 pt/s lift 20 pt into the 52 pt range returns expanded, though its projection would pass the middle).
    /// `false` for every explicit `snap:` and for `.nearestEnd` / short content (unchanged: projected, as `.immediately`).
    let gated: Bool

    /// `nil` unless the view has a header with `.immediately` snapping, or (D100) `snap: .disabled` with
    /// `fittingScroll: .collapse(rest: .nearestEnd)` while the travel binds (the content's own range is shorter than it), or
    /// (`.expanded`, D108 / D113) over any content that overflows (over content that fits the range has no travel at the lift; over long content the header's own band is the
    /// open range): then the positions are the two ends, `[0, 1]`, with `.immediately` semantics.
    init?(state: ZTronScrollState) {
        let s = state.peek
        let m = s.metrics
        guard let spec = state.headerSpec, let header = m.header else { return nil }
        let travel = HeaderMath.travel(m, zoom: s.presentationZoom)
        switch spec.snap.mode {
        case .immediately:
            positions = spec.snap.positions
        case .disabled:
            // D113: `.expanded` snaps over long content too (UIKit's large title settles at the nearer end), so it does not
            // need the travel to bind; `.nearestEnd` and `.anywhere` leave long content where it is released.
            guard let rest = header.fittingScroll.rest,
                  rest == .expanded || (rest == .nearestEnd && travel?.binds == true)
            else { return nil }
            positions = [0, 1]
        case .afterFinishAccelerating:
            return nil
        }
        self.header = header
        self.metrics = m
        self.lift = travel?.lift ?? 0
        self.gated = spec.snap.mode == .disabled && header.fittingScroll.rest == .expanded && travel?.binds != true
    }

    /// UIKit's release gate (pt/s): below it a lift starts no deceleration (docs/design G0b, BTN-s2).
    static let gateVelocity: CGFloat = 250

    /// The snapped landing for the proposed landing `y` (content offset), clamped to `bounds`; `nil` = unchanged.
    /// D113: a gated release below the gate that leaves the finger INSIDE the open band is judged at the lift and settles
    /// from rest (the plain spring, as a UIKit snap without momentum); a velocity-less retargeted decay would creep for
    /// seconds (G0c: 22 pt in 2.1 s). A slow lift outside the band keeps the projected rest (its decay may still end inside
    /// the band, where the snap takes it to the nearer end: G0c `slowDown20FromCollapsed`).
    func judgedAtTheLift(origin: CGFloat, velocity: CGFloat) -> Bool {
        guard gated, abs(velocity) < Self.gateVelocity else { return false }
        let o = origin + HeaderMath.base(metrics)
        return o > 0 && o < lift + header.band
    }

    /// `origin` is the offset at the lift and `velocity` the release's (pt/s); both only matter for the gated settle.
    func retarget(_ y: CGFloat, bounds: AxisBounds, origin: CGFloat? = nil, velocity: CGFloat = 0) -> CGFloat? {
        let base = HeaderMath.base(metrics)
        let judged = origin.flatMap { judgedAtTheLift(origin: $0, velocity: velocity) ? $0 : nil } ?? y
        guard header.vertical,
              let snapped = HeaderMath.nearestSnap(to: judged + base, positions: positions, m: header, lift: lift)
        else { return nil }
        let landing = bounds.clamped(snapped - base)
        return abs(landing - y) > 1e-9 ? landing : nil
    }
}

extension ZTronScrollState {
    /// The scaling header's live geometry: hot (tracked on 17+, like `contentOffset`), `nil` without a header. Read it in
    /// leaves only (a reader, a chrome leaf), never in a body that builds content.
    public var headerGeometry: ZTronHeaderGeometry? { geometry.header }

    /// Moves the content so the header shows `target` (`.progress` / `.height` clamped to the range; collapse is limited by
    /// the content's bounds, except with `fittingScroll: .collapse`, whose range reaches the travel's end). Called before the first layout, it is applied unanimated at the first layout (replaces the
    /// reference's `initialSnapPosition`); dropped when the header is removed first. Animated on the clock (`.uikit`).
    public func snapHeader(to target: ZTronHeaderSnapTarget, animated: Bool = true) {
        let s = peek
        guard let header = s.metrics.header, s.metrics.viewportSize.height > 0, s.metrics.contentSize.height > 0 else {
            pendingHeaderSnap = target
            return
        }
        pendingHeaderSnap = nil
        // D100: the travel's lift share (the dead zone before the band), 0 without `fittingScroll: .collapse`.
        let lift = HeaderMath.travel(s.metrics, zoom: s.presentationZoom)?.lift ?? 0
        var o = HeaderMath.offset(for: target, m: header, lift: lift)
        if o <= 0 {
            // An expanded target (`.expanded`, `.progress(0)`, `.height(R)`): at or above rest the header is already
            // expanded (the rest of a refresh hold at `o′ = −hold`), so a resting view does not move (review d16: the
            // target `o′ = 0` scrolled the content up by the hold and closed the refresh indicator's gap). From inside the
            // band (or while moving) the content goes to its top rest, the hold's gap included.
            let current = HeaderMath.headerOffset(offset: s.presentationOffset, zoom: s.presentationZoom, metrics: s.metrics)
            if current <= 0, s.phase == .idle { return }
            o = min(o, -s.metrics.refreshHold.top)
        }
        let y = o - HeaderMath.base(s.metrics)
        let clamped = makeZoomGeometry(s.metrics).y.bounds(at: s.presentationZoom).clamped(y)
        setContentOffset(CGPoint(x: s.presentationOffset.x, y: clamped), animated: animated)
    }

    /// The visible header height at `o′` (`HeaderMath.visibleHeight`, 0 without a header): what the inset consumers count
    /// onto the unobscured top (indicators, `scrollTo`, the refresh base, the resize capture).
    func headerHeight(at oPrime: CGFloat) -> CGFloat {
        peek.metrics.header.map { HeaderMath.visibleHeight(o: oPrime, m: $0) } ?? 0
    }

    /// A `snapHeader(to:)` queued before the layout runs once the header, the viewport and the content are known.
    func applyPendingHeaderSnap() {
        guard let target = pendingHeaderSnap else { return }
        let m = peek.metrics
        guard m.header != nil, m.viewportSize.height > 0, m.contentSize.height > 0 else { return }
        snapHeader(to: target, animated: false)
    }

    /// `.afterFinishAccelerating`: user motion came to rest (a deceleration ended, or a release that did not decelerate)
    /// inside the band, away from every position: animate to the nearest one on the clock.
    func settleHeaderSnap() {
        guard let spec = headerSpec, spec.snap.mode == .afterFinishAccelerating else { return }
        let s = peek
        guard let header = s.metrics.header, header.vertical, s.phase == .idle, !s.isTracking else { return }
        let x = HeaderMath.headerOffset(offset: s.presentationOffset, zoom: s.presentationZoom, metrics: s.metrics)
        let lift = HeaderMath.travel(s.metrics, zoom: s.presentationZoom)?.lift ?? 0   // D100
        guard let target = HeaderMath.nearestSnap(to: x, positions: spec.snap.positions, m: header, lift: lift),
              abs(target - x) > 0.5 else { return }
        let y = makeZoomGeometry(s.metrics).y.bounds(at: s.presentationZoom).clamped(target - HeaderMath.base(s.metrics))
        setContentOffset(CGPoint(x: s.presentationOffset.x, y: y), animated: true)
    }
}
