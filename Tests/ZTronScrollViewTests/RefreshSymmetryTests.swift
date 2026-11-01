import SwiftUI
import Testing
import ZTronScrollPhysics
@testable import ZTronScrollView

/// User request (2026-11-01): a refresher on the bottom edge behaves as the mirror of the top one (no new API; `.loadMore`'s
/// 44 pt of padding is intended and stays out of these runs, which use the same configuration on both edges). Every scenario
/// runs on one edge and records each frame in that edge's own coordinates (pull outward, indicator intervals measured from
/// the edge into the viewport); the test compares the runs of opposite edges frame by frame.
@MainActor
@Suite(.serialized)
struct RefreshSymmetryTests {
    struct Frame: Equatable, CustomStringConvertible {
        var pull: CGFloat, hold: CGFloat, progress: CGFloat
        /// How far the drawn content's near edge moved away from the edge since rest (`x_v = s·x_c + pad − o`).
        var moved: CGFloat
        var mode: ZTronRefreshState.Mode, phase: String, look: String, mounted: Bool
        /// The indicator's frame and clip along the pull axis, from the edge into the viewport (`.default` and `.system`).
        var frame: [CGFloat], clip: [CGFloat], system: [CGFloat], opacity: Double
        var description: String {
            func r(_ v: CGFloat) -> String { String(format: "%.2f", v) }
            return "pull=\(r(pull)) hold=\(r(hold)) moved=\(r(moved)) p=\(r(progress)) \(mode) \(phase) look=\(look) mounted=\(mounted) "
                + "frame=\(frame.map(r)) clip=\(clip.map(r)) sys=\(system.map(r)) op=\(opacity)"
        }
        func matches(_ o: Frame) -> Bool {
            func close(_ a: [CGFloat], _ b: [CGFloat]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) < 1e-3 } }
            return abs(pull - o.pull) < 1e-3 && abs(hold - o.hold) < 1e-3 && abs(moved - o.moved) < 1e-3
                && abs(progress - o.progress) < 1e-6
                && mode == o.mode && phase == o.phase && look == o.look && mounted == o.mounted
                && close(frame, o.frame) && close(clip, o.clip) && close(system, o.system) && abs(opacity - o.opacity) < 1e-6
        }
    }

    struct Setup {
        var content: CGFloat = 3000
        var overlay = false
        var config = ZTronRefreshConfiguration()
        /// Zoom enabled at its minimum scale: content that fits is centred.
        var centred = false
    }

    private static func vertical(_ e: Edge) -> Bool { e == .top || e == .bottom }
    /// +1 when the finger pulls `e` by moving in the positive direction (top, leading), −1 otherwise.
    private static func sign(_ e: Edge) -> CGFloat { e == .top || e == .leading ? 1 : -1 }

    private func rig(_ path: OSPath, _ edge: Edge, _ s: Setup) -> RefreshRig {
        let v = Self.vertical(edge)
        let r = RefreshRig(path, configs: [edge: s.config], axes: v ? .vertical : .horizontal,
                           content: v ? CGSize(width: 390, height: s.content) : CGSize(width: s.content, height: 800),
                           overlay: s.overlay)
        if s.centred { r.state.zoomLimits = ZoomLimits(min: .absolute(1), max: .absolute(4)) }
        // Rest at the pulled edge: the end edges start scrolled to the end.
        if edge == .bottom { r.state.setContentOffset(CGPoint(x: r.offset.x, y: r.boundsY.max), animated: false) }
        if edge == .trailing { r.state.setContentOffset(CGPoint(x: r.boundsX.max, y: r.offset.y), animated: false) }
        return r
    }

    /// One frame in `edge`'s coordinates.
    private func frame(_ r: RefreshRig, _ edge: Edge, _ s: Setup) -> Frame {
        let st = r.refreshState(edge), snap = r.state.peek, m = snap.metrics
        let v = Self.vertical(edge)
        let pull = RefreshMath.signedPull(edge: edge, offset: snap.presentationOffset, zoom: snap.presentationZoom, metrics: m,
                                          alignment: r.state.contentAlignment)
        let (base, overlay) = RefreshIndicatorMath.base(edge: edge, metrics: m, overlay: s.overlay)
        let retract = r.refresh.retractions[edge]
        func along(_ style: ZTronRefreshStyle) -> (frame: [CGFloat], clip: [CGFloat], opacity: Double) {
            guard let p = RefreshIndicatorMath.placement(
                edge: edge, style: style, overlay: overlay, refreshing: st.mode == .refreshing || (retract == .spinner && !overlay),
                dragPosition: st.dragPosition, pull: pull, length: s.config.indicatorHeight, viewport: m.viewportSize, base: base)
            else { return ([], [], 0) }
            let length = v ? m.viewportSize.height : m.viewportSize.width
            func interval(_ rect: CGRect) -> [CGFloat] {
                let (a, b) = v ? (rect.minY, rect.maxY) : (rect.minX, rect.maxX)
                return Self.sign(edge) > 0 ? [a, b] : [length - b, length - a]
            }
            return (interval(p.frame), interval(p.clip), p.opacity)
        }
        let d = along(.default), sys = along(.system)
        let h = r.hold
        let hold: CGFloat
        switch edge {
        case .top: hold = h.top
        case .bottom: hold = h.bottom
        case .leading: hold = h.leading
        case .trailing: hold = h.trailing
        }
        // The drawn content's near edge, from the edge into the viewport, now and at rest (the bounds without the hold).
        let z = snap.presentationZoom, o = snap.presentationOffset
        let g = r.state.makeZoomGeometry(m)
        let g0 = ResizeMath.geometry(viewport: m.viewportSize, content: m.contentSize,
                                     insets: ResizeMath.plus(m.adjustedContentInset, EdgeInsets(), minus: m.refreshHold),
                                     alignment: r.state.contentAlignment)
        let ax = v ? g.y : g.x, ax0 = v ? g0.y : g0.x, at = v ? o.y : o.x
        let moved: CGFloat
        if Self.sign(edge) > 0 {
            moved = (ax.alignmentPadding(at: z) - at) - (ax0.alignmentPadding(at: z) - ax0.bounds(at: z).min)
        } else {
            let end = ax.alignmentPadding(at: z) - at + ax.contentLength(at: z)
            let end0 = ax0.alignmentPadding(at: z) - ax0.bounds(at: z).max + ax0.contentLength(at: z)
            moved = end0 - end
        }
        var phase = "\(r.engine(edge).phase)"
        if let i = phase.firstIndex(of: "(") { phase = String(phase[..<i]) }   // times differ by nothing, but keep it readable
        return Frame(pull: pull, hold: hold, progress: st.dragPosition, moved: moved, mode: st.mode, phase: phase,
                     look: retract.map { "\($0)" } ?? "-",
                     mounted: st.mode != .notRefreshing || st.dragPosition > 0 || retract != nil,
                     frame: d.frame, clip: d.clip, system: sys.frame, opacity: sys.opacity)
    }

    /// The finger's translation toward the pull of `edge` (positive = pulls it).
    private func drag(_ r: RefreshRig, _ edge: Edge, _ t: CGFloat) {
        let x = Self.sign(edge) * t
        r.drag(Self.vertical(edge) ? CGSize(width: 0, height: x) : CGSize(width: x, height: 0))
    }

    /// Frames until the edge and the clock are at rest (or `max`).
    private func run(_ r: RefreshRig, _ edge: Edge, _ s: Setup, max: Int = 600, into out: inout [Frame]) {
        var n = 0
        while (r.state.isClockRunning || r.engine(edge).isActive), n < max {
            r.tick()
            out.append(frame(r, edge, s))
            n += 1
            if !r.state.isClockRunning, case .refreshing = r.engine(edge).phase { break }
        }
    }

    // MARK: Scenarios (one edge each)

    private func belowTrigger(_ path: OSPath, _ edge: Edge, _ s: Setup) -> [Frame] {
        let r = rig(path, edge, s)
        var out: [Frame] = []
        r.touchDown()
        for t in stride(from: 20.0, through: 120.0, by: 20) { drag(r, edge, t); out.append(frame(r, edge, s)) }
        r.lift(); out.append(frame(r, edge, s))
        run(r, edge, s, into: &out)
        return out
    }

    /// Releases the rig's action until it has returned. Its task reaches the gate on the cooperative pool, which a loaded
    /// host can delay past `pumpTasks`; a release before that is a no-op and the edge would go on refreshing.
    private func finishAction(_ r: RefreshRig) async {
        let before = r.gate.finished
        for _ in 0..<500 where r.gate.finished == before {
            await r.completeAction()
            if r.gate.finished == before { try? await Task.sleep(nanoseconds: 2_000_000) }
        }
    }

    private func pastTrigger(_ path: OSPath, _ edge: Edge, _ s: Setup, returnUnderFinger: Bool) async -> [Frame] {
        let r = rig(path, edge, s)
        var out: [Frame] = []
        r.touchDown()
        for t in stride(from: 20.0, through: 360.0, by: 20) { drag(r, edge, t); out.append(frame(r, edge, s)) }
        await r.pumpTasks()
        if returnUnderFinger { await finishAction(r); r.wait(0.7); out.append(frame(r, edge, s)) }
        r.lift(); out.append(frame(r, edge, s))
        run(r, edge, s, into: &out)
        await r.pumpTasks()
        if !returnUnderFinger { await finishAction(r); out.append(frame(r, edge, s)) }
        r.wait(0.6); r.fireWakes(); await r.pumpTasks(); out.append(frame(r, edge, s))
        run(r, edge, s, into: &out)
        r.fireWakes(); run(r, edge, s, into: &out)
        out.append(frame(r, edge, s))
        return out
    }

    private func programmatic(_ path: OSPath, _ edge: Edge, _ s: Setup) async -> [Frame] {
        let r = rig(path, edge, s)
        var out: [Frame] = []
        r.state.beginRefreshing(edge: edge); out.append(frame(r, edge, s))
        run(r, edge, s, into: &out)
        r.wait(1.0); out.append(frame(r, edge, s))
        r.state.endRefreshing(edge: edge); out.append(frame(r, edge, s))
        r.wait(0.6); r.fireWakes(); await r.pumpTasks(); out.append(frame(r, edge, s))
        run(r, edge, s, into: &out)
        out.append(frame(r, edge, s))
        return out
    }

    /// DBG-s10 mirrored: a drag away from the edge released at rest, then a pull past it in a second touch; and a fling
    /// away from the edge caught while it decelerates, then the pull.
    private func afterAScroll(_ path: OSPath, _ edge: Edge, _ s: Setup, fling: Bool) -> [Frame] {
        let r = rig(path, edge, s)
        var out: [Frame] = []
        r.touchDown()
        for t in stride(from: -30.0, through: -240.0, by: -30) { drag(r, edge, t) }
        if fling {
            let x = Self.sign(edge) * -240
            r.pan.handle(.dragEnded(translation: Self.vertical(edge) ? CGSize(width: 0, height: x) : CGSize(width: x, height: 0),
                                    time: r.now, fallbackVelocity: nil))
            r.pan.handle(.touchesEnded(time: r.now))
            r.tick(4)
        } else {
            r.lift(); r.settle()
        }
        r.touchDown()
        for t in stride(from: 30.0, through: 600.0, by: 30) { drag(r, edge, t); out.append(frame(r, edge, s)) }
        return out
    }

    private func zoomed(_ path: OSPath, _ edge: Edge, _ s: Setup) -> [Frame] {
        let r = rig(path, edge, s)
        var out: [Frame] = []
        r.state.zoomLimits = ZoomLimits(min: .absolute(1), max: .absolute(4))
        r.state.setZoomScale(2, animated: false)
        let b = (x: r.boundsX, y: r.boundsY)
        let at: CGPoint
        switch edge {
        case .top: at = CGPoint(x: r.offset.x, y: b.y.min)
        case .bottom: at = CGPoint(x: r.offset.x, y: b.y.max)
        case .leading: at = CGPoint(x: b.x.min, y: r.offset.y)
        case .trailing: at = CGPoint(x: b.x.max, y: r.offset.y)
        }
        r.state.setContentOffset(at, animated: false)
        r.touchDown()
        for t in stride(from: 20.0, through: 300.0, by: 40) { drag(r, edge, t); out.append(frame(r, edge, s)) }
        r.lift(); out.append(frame(r, edge, s))
        run(r, edge, s, into: &out)
        return out
    }

    // MARK: Comparison

    private func expectMirrored(_ a: [Frame], _ b: [Frame], _ tag: String, _ ea: Edge, _ eb: Edge) {
        #expect(a.count == b.count, "\(tag): \(ea) ran \(a.count) frames, \(eb) \(b.count)")
        if let i = (0..<min(a.count, b.count)).first(where: { !a[$0].matches(b[$0]) }) {
            Issue.record("\(tag): first difference at frame \(i)\n  \(ea): \(a[i])\n  \(eb): \(b[i])")
            print("SYMMETRY \(tag) \(ea):\n" + a.map(\.description).joined(separator: "\n"))
            print("SYMMETRY \(tag) \(eb):\n" + b.map(\.description).joined(separator: "\n"))
        }
    }

    private static let shortContent = Setup(content: 300)
    private static let centred = Setup(content: 300, centred: true)
    private static let overlay = Setup(overlay: true)
    private static let system = Setup(config: ZTronRefreshConfiguration(triggerMode: .onRelease))
    private static let pairs: [(Edge, Edge)] = [(.top, .bottom), (.leading, .trailing)]

    @Test(arguments: OSPath.allCases, [0, 1]) func aPullLetGoBelowTheTrigger(path: OSPath, pair: Int) {
        let (a, b) = Self.pairs[pair]
        for (name, s) in [("long", Setup()), ("short", Self.shortContent), ("centred", Self.centred), ("overlay", Self.overlay)] {
            expectMirrored(belowTrigger(path, a, s), belowTrigger(path, b, s), "below \(name)", a, b)
        }
    }

    @Test(arguments: OSPath.allCases, [0, 1]) func aRefreshFromAPull(path: OSPath, pair: Int) async {
        let (a, b) = Self.pairs[pair]
        for (name, s) in [("long", Setup()), ("short", Self.shortContent), ("centred", Self.centred), ("overlay", Self.overlay),
                          ("onRelease", Self.system)] {
            for under in [false, true] {
                let ta = await pastTrigger(path, a, s, returnUnderFinger: under)
                let tb = await pastTrigger(path, b, s, returnUnderFinger: under)
                expectMirrored(ta, tb, "refresh \(name) \(under ? "returns under the finger" : "lift first")", a, b)
            }
        }
    }

    @Test(arguments: OSPath.allCases, [0, 1]) func beginAndEndRefreshing(path: OSPath, pair: Int) async {
        let (a, b) = Self.pairs[pair]
        for (name, s) in [("long", Setup()), ("short", Self.shortContent), ("centred", Self.centred), ("overlay", Self.overlay)] {
            let ta = await programmatic(path, a, s), tb = await programmatic(path, b, s)
            expectMirrored(ta, tb, "begin/end \(name)", a, b)
        }
    }

    @Test(arguments: OSPath.allCases, [0, 1]) func aPullAfterAScrollAwayFromTheEdge(path: OSPath, pair: Int) {
        let (a, b) = Self.pairs[pair]
        for fling in [false, true] {
            expectMirrored(afterAScroll(path, a, Setup(), fling: fling), afterAScroll(path, b, Setup(), fling: fling),
                           fling ? "caught fling" : "two touches", a, b)
        }
    }

    @Test(arguments: OSPath.allCases, [0, 1]) func nothingPullsWhileZoomed(path: OSPath, pair: Int) {
        let (a, b) = Self.pairs[pair]
        let ta = zoomed(path, a, Setup()), tb = zoomed(path, b, Setup())
        expectMirrored(ta, tb, "zoomed", a, b)
        #expect(ta.allSatisfy { !$0.mounted && $0.hold == 0 }, "zoomed: \(a) never pulls")
    }

    // MARK: Content shorter than the viewport (DBG-s12)

    /// How far the drawn content moved away from `edge` (`x_v = s·x_c + pad − o`) between rest and a programmatic refresh
    /// held at rest, plus the frame there.
    private func heldShift(_ path: OSPath, _ edge: Edge, _ s: Setup, zoomable: Bool) async -> (shift: CGFloat, frame: Frame) {
        let r = rig(path, edge, s)
        if zoomable { r.state.zoomLimits = ZoomLimits(min: .absolute(1), max: .absolute(4)) }
        func drawn() -> CGFloat {
            let snap = r.state.peek, g = r.state.makeZoomGeometry(snap.metrics), z = snap.presentationZoom
            return Self.vertical(edge) ? g.y.alignmentPadding(at: z) - snap.presentationOffset.y
                                       : g.x.alignmentPadding(at: z) - snap.presentationOffset.x
        }
        let rest = drawn()
        r.state.beginRefreshing(edge: edge)
        var out: [Frame] = []
        run(r, edge, s, into: &out)
        r.settle()
        return (Self.sign(edge) * (drawn() - rest), frame(r, edge, s))
    }

    /// The hold moves short content away from a pulled end edge by the hold, as it does at the start edge (before the fix
    /// the end bounds collapsed to rest: the release sprang back to rest and `beginRefreshing` revealed nothing).
    @Test(arguments: OSPath.allCases, [0, 1]) func aHoldMovesShortContentByTheHoldAtBothEdges(path: OSPath, pair: Int) async {
        let (a, b) = Self.pairs[pair]
        let ha = await heldShift(path, a, Self.shortContent, zoomable: false)
        let hb = await heldShift(path, b, Self.shortContent, zoomable: false)
        #expect(abs(ha.shift - 60) < 1e-3, "\(a): moved \(ha.shift)")
        #expect(abs(hb.shift - 60) < 1e-3, "\(b): moved \(hb.shift)")
        #expect(ha.frame.matches(hb.frame), "\(a): \(ha.frame)\n\(b): \(hb.frame)")
        #expect(hb.frame.mounted && hb.frame.pull > 59.9 && hb.frame.frame.count == 2, "\(b): \(hb.frame)")
    }

    /// Centred alignment (zoom enabled, at the minimum scale): the hold moves the drawn content by the hold at both edges,
    /// as SwiftUI's centred `ScrollView` does at the top (measured on 27.0: 60 pt for its 60 pt refresh inset). Before,
    /// the hold narrowed the free space the content is centred in: 30 pt at the start edge, 90 pt at the end (DBG-s12).
    @Test(arguments: OSPath.allCases, [0, 1]) func aHoldOnCentredShortContent(path: OSPath, pair: Int) async {
        let (a, b) = Self.pairs[pair]
        let ha = await heldShift(path, a, Self.shortContent, zoomable: true)
        let hb = await heldShift(path, b, Self.shortContent, zoomable: true)
        #expect(ha.frame.matches(hb.frame), "\(a): \(ha.frame)\n\(b): \(hb.frame)")
        #expect(abs(ha.shift - 60) < 1e-3 && abs(hb.shift - 60) < 1e-3, "\(a) \(ha.shift), \(b) \(hb.shift)")
    }

    /// While the hold's inset animates (SwiftUI-animated reveal or reset), the drawn frame keeps the held offset at the end
    /// edge of short content as at the start edge (`ResizeMath.resolve`; the centre rule alone clamps it to rest).
    @Test func aHeldShortEdgeIsDrawnWhileItsInsetAnimates() {
        let v = CGSize(width: 390, height: 800), c = CGSize(width: 390, height: 300)
        func drawn(_ offset: CGPoint, animated: EdgeInsets, committed: EdgeInsets, hold: EdgeInsets) -> CGPoint {
            var k = ResizeCommit()
            k.current = .init(viewport: v, contentSize: c, insets: committed, hold: hold)
            k.previous = k.current
            return ResizeMath.resolve(size: v, offset: offset, scale: 1, insetsAnimated: animated, commit: k,
                                      limits: ZoomLimits(), alignment: .topLeading, paging: []).offset
        }
        for t in [0.25, 0.5, 0.75] as [CGFloat] {
            let h = 60 * t
            // Reset: the hold is already gone from the committed metrics, the inset and the offset animate back.
            #expect(abs(drawn(CGPoint(x: 0, y: -h), animated: EdgeInsets(top: h, leading: 0, bottom: 0, trailing: 0),
                              committed: EdgeInsets(), hold: EdgeInsets()).y + h) < 1e-3)
            #expect(abs(drawn(CGPoint(x: 0, y: h), animated: EdgeInsets(top: 0, leading: 0, bottom: h, trailing: 0),
                              committed: EdgeInsets(), hold: EdgeInsets()).y - h) < 1e-3)
            #expect(abs(drawn(CGPoint(x: h, y: 0), animated: EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: h),
                              committed: EdgeInsets(), hold: EdgeInsets()).x - h) < 1e-3)
            // Reveal: the hold is committed, the inset and the offset animate toward it.
            let held = EdgeInsets(top: 0, leading: 0, bottom: 60, trailing: 0)
            #expect(abs(drawn(CGPoint(x: 0, y: h), animated: EdgeInsets(top: 0, leading: 0, bottom: h, trailing: 0),
                              committed: held, hold: held).y - h) < 1e-3)
        }
    }
}
