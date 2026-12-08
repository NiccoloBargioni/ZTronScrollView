import SwiftUI
import Testing
import ScrollArbitration
import ZTronScrollPhysics
@testable import ZTronScrollView

/// D100 (`withScalingHeader(…, fittingScroll:)`, SPEC S10 "Collapsing over content that fits") on the state, without
/// hosting: the range (draft §4.1, the hosted plan's `HeaderFittingScrollRangeTests`), the release and the snap
/// (`…ReleaseTests`), changes (`…ChangeTests`), refresh holds (`…RefreshTests`), reporting (`…GeometryTests`) and the pan
/// environment (`…ArbitrationTests`).
///
/// A 402 × 874 vertical view, 62 pt safe top, 34 pt safe bottom, `.fixed(min: 64, max: 240)`: `aci.top = 302`,
/// `base = 302`, the region below the resting header 538 pt. `.defaultScrollAnchor(.center, for: .alignment)`, so under
/// `.headerFollows` the lift is `L = 0.5 · max(0, 538 − c·s)`; 150 pt of content: `L = 194`. Bands: `.compress` 176,
/// `.slideBehind` 240.
@MainActor
@Suite(.serialized)
struct HeaderFittingScrollStateTests {
    final class Clock { var t: TimeInterval = 100 }

    struct Config: CustomStringConvertible, Sendable {
        var collapse: ZTronHeaderCollapseBehavior = .compress
        var fitting: ZTronHeaderFittingContent = .topAligned
        var behavior: ZTronHeaderScalingBehavior = .preserve
        var fittingScroll: ZTronHeaderFittingScroll = .collapse
        var snap: ZTronHeaderSnap = .disabled
        var size: ZTronHeaderSize = .fixed(min: 64, max: 240)
        var description: String { "\(collapse.kind) \(fitting) \(behavior) \(fittingScroll.kind)" }
    }

    static let collapses: [ZTronHeaderCollapseBehavior] = [.compress, .slideBehind(parallax: 1), .slideBehind(parallax: 0.4)]
    static let fittings: [ZTronHeaderFittingContent] = [.topAligned, .headerPinned, .headerFollows]
    static let behaviors: [ZTronHeaderScalingBehavior] = [.preserve, .stretch]

    func make(_ path: OSPath, _ c: Config = Config(), content: CGFloat = 150,
              axes: Axis.Set = .vertical) -> (ZTronScrollState, Clock) {
        let clock = Clock()
        let s = makeState(path)
        s.scrollAxes = axes
        s.now = { clock.t }
        s.alignmentAnchor = .center
        s.setMetrics(ScrollMetrics(viewportSize: CGSize(width: 402, height: 874), contentSize: CGSize(width: 402, height: content),
                                   safeAreaInsets: EdgeInsets(top: 62, leading: 0, bottom: 34, trailing: 0), displayScale: 3))
        s.track(offset: CGPoint(x: 0, y: -s.adjustedContentInset.top), zoom: 1)
        s.headerSpec = HeaderSizing(size: c.size, behavior: c.behavior, collapse: c.collapse, snap: c.snap,
                                    fitting: c.fitting, fittingScroll: c.fittingScroll)
        s.headerSpecChanged()
        return (s, clock)
    }

    func oPrime(_ s: ZTronScrollState) -> CGFloat {
        let p = s.peek
        return HeaderMath.headerOffset(offset: p.presentationOffset, zoom: p.presentationZoom, metrics: p.metrics)
    }

    func scrollTo(oPrime x: CGFloat, _ s: ZTronScrollState) {
        s.track(offset: CGPoint(x: 0, y: x - HeaderMath.base(s.peek.metrics)), zoom: s.peek.presentationZoom)
    }

    func boundsY(_ s: ZTronScrollState, zoom: CGFloat? = nil) -> AxisBounds {
        s.makeZoomGeometry().y.bounds(at: zoom ?? s.peek.presentationZoom)
    }

    /// The end of the range in `o′`.
    func endO(_ s: ZTronScrollState, zoom: CGFloat? = nil) -> CGFloat { boundsY(s, zoom: zoom).max + HeaderMath.base(s.peek.metrics) }

    func band(_ c: ZTronHeaderCollapseBehavior) -> CGFloat { c.kind.isSlideBehind ? 240 : 176 }

    func lift(_ f: ZTronHeaderFittingContent, content: CGFloat, zoom: CGFloat = 1, slackLoss: CGFloat = 0) -> CGFloat {
        f == .headerFollows ? 0.5 * max(0, 538 - slackLoss - content * zoom) : 0
    }

    func settle(_ s: ZTronScrollState, _ clock: Clock, frames: Int = 900) {
        var n = 0
        while s.isClockRunning, n < frames {
            clock.t += 1.0 / 60
            s.step(to: Date(timeIntervalSinceReferenceDate: clock.t))
            n += 1
        }
    }

    final class Recorder: ZTronScrollViewDelegate {
        var targets: [CGFloat] = []
        func scrollViewWillEndDragging(_ state: ZTronScrollState, withVelocity velocity: CGPoint,
                                       targetContentOffset: inout CGPoint) { targets.append(targetContentOffset.y) }
    }

    /// Releases at `oPrime` with an upward finger speed `speed` (pt/s, content offset growing), as `HeaderStateTests`.
    func release(_ s: ZTronScrollState, at x: CGFloat, speed: CGFloat, path: OSPath) -> AxisMotion {
        scrollTo(oPrime: x, s)
        let origin = s.contentOffset
        s.beginTracking(); s.beginDragging()
        var tracker = PointVelocityTracker()
        let lift = s.now()
        for i in 0...8 { tracker.add(CGPoint(x: 0, y: -speed * CGFloat(Double(i) * 0.015)), at: lift - 0.12 + Double(i) * 0.015) }
        let pan = withOSPath(path) { PanCoordinator(state: s, axes: .vertical) }
        let (_, my) = s.endDrag(ReleaseRequest(origin: origin, dragStart: origin, liftTime: lift, fallbackVelocity: nil),
                                tracker: tracker, env: pan.peekEnvironment(), settings: ReleaseSettings())
        return my
    }

    // MARK: §4.1 the range (`HeaderFittingScrollRangeTests`)

    @Test(arguments: OSPath.allCases) func theTravelForEveryCell(path: OSPath) {
        for collapse in Self.collapses {
            for fitting in Self.fittings {
                for behavior in Self.behaviors {
                    let c = Config(collapse: collapse, fitting: fitting, behavior: behavior)
                    let (s, _) = make(path, c)
                    for zoom in [CGFloat(1), 2] {
                        let e = band(collapse) + lift(fitting, content: 150, zoom: zoom)
                        let b = boundsY(s, zoom: zoom)
                        #expect(b.min == -302, "\(c) z\(zoom): min unchanged")
                        #expect(abs(endO(s, zoom: zoom) - e) < 1e-9, "\(c) z\(zoom): E = band + L = \(e), got \(endO(s, zoom: zoom))")
                        let t = HeaderMath.travel(s.peek.metrics, zoom: zoom)
                        #expect(t?.binds == true && abs((t?.end ?? 0) - e) < 1e-9, "\(c) z\(zoom): travel \(String(describing: t))")
                    }
                    // `.bounce` adds nothing: the content's bounds bit for bit.
                    var bc = c
                    bc.fittingScroll = .bounce
                    let (sb, _) = make(path, bc)
                    #expect(boundsY(sb) == AxisBounds(min: -302, max: -302), "\(bc)")
                    #expect(HeaderMath.reach(sb.peek.metrics) == nil)
                    #expect(boundsY(sb) == sb.makeZoomGeometry(reach: false).y.bounds(at: 1))
                }
            }
        }
    }

    @Test(arguments: OSPath.allCases) func theHoldsMoveTheEnds(path: OSPath) {
        for fitting in [ZTronHeaderFittingContent.topAligned, .headerFollows] {
            let (s, _) = make(path, Config(fitting: fitting))
            s.setRefreshHold(EdgeInsets(top: 0, leading: 0, bottom: 60, trailing: 0), followsOffset: false)
            // A bottom hold: the end grows by the hold; holds narrow the slack until D71 (`L` loses `a · H`).
            let eb = 176 + lift(fitting, content: 150, slackLoss: 60) + 60
            #expect(abs(endO(s) - eb) < 1e-9, "\(fitting) bottom hold: \(endO(s)) vs \(eb)")
            s.setRefreshHold(EdgeInsets(top: 60, leading: 0, bottom: 0, trailing: 0), followsOffset: false)
            #expect(boundsY(s).min == -362, "\(fitting): a top hold moves min")
            let et = 176 + lift(fitting, content: 150, slackLoss: 60)
            #expect(abs(endO(s) - et) < 1e-9, "\(fitting) top hold: o′ end \(endO(s)) vs \(et) (base excludes the hold)")
        }
    }

    @Test(arguments: OSPath.allCases) func partialFitAndLongContent(path: OSPath) {
        // 600 pt: N = 62 < 176, L = 0: the end is the band.
        let (p, _) = make(path, content: 600)
        #expect(abs(endO(p) - 176) < 1e-9 && HeaderMath.travel(p.peek.metrics, zoom: 1)?.binds == true)
        // Under `.headerFollows` too (no slack: L = 0).
        let (pf, _) = make(path, Config(fitting: .headerFollows), content: 600)
        #expect(abs(endO(pf) - 176) < 1e-9)
        // 1000 pt: N = 462 ≥ E: identical to `.bounce`, bit for bit.
        let (l, _) = make(path, content: 1000)
        var bc = Config()
        bc.fittingScroll = .bounce
        let (lb, _) = make(path, bc, content: 1000)
        #expect(boundsY(l) == boundsY(lb) && HeaderMath.travel(l.peek.metrics, zoom: 1)?.binds == false)
    }

    @Test(arguments: OSPath.allCases) func theBounceHeaderGeometryIsUnchanged(path: OSPath) {
        // `.bounce` bit for bit: the header geometry at 10 rubber-banded offsets equals today's (no reach anywhere).
        for fitting in Self.fittings {
            for behavior in Self.behaviors {
                var c = Config(fitting: fitting, behavior: behavior)
                c.fittingScroll = .bounce
                let (s, _) = make(path, c)
                for i in 0..<10 {
                    let x = CGFloat(i) * 23 - 40
                    scrollTo(oPrime: x, s)
                    let m = s.peek.metrics
                    let l = HeaderMath.lift(zoom: 1, metrics: m)
                    var g = HeaderMath.geometry(offset: s.peek.presentationOffset, zoom: 1, metrics: m)
                    if behavior == .stretch, l > 0 { g = HeaderMath.geometry(o: x - l, m: m.header!) } else if l != 0 { g?.lift = l }
                    #expect(s.geometry.header == g, "\(c) at \(x)")
                }
            }
        }
    }

    @Test(arguments: OSPath.allCases) func inertWithoutABandABannerOrAViewport(path: OSPath) {
        // `min ≥ R`: no band.
        var fixed = Config()
        fixed.size = .fixed(min: 240, max: 240)
        let (f, _) = make(path, fixed)
        #expect(HeaderMath.reach(f.peek.metrics) == nil && boundsY(f).max == boundsY(f).min)
        // A banner (no vertical axis).
        let (b, _) = make(path, Config(), axes: .horizontal)
        #expect(HeaderMath.reach(b.peek.metrics) == nil)
        // A zero viewport (D90).
        var m = ScrollMetrics()
        m.header = HeaderMetrics(min: 64, resting: 240, behavior: .preserve, fittingScroll: .collapse, width: 0)
        #expect(HeaderMath.reach(m) == nil)
        m.viewportSize = CGSize(width: 402, height: 874)
        #expect(HeaderMath.reach(m) != nil)
    }

    // MARK: §4.2 the release (`HeaderFittingScrollReleaseTests`)

    @Test(arguments: OSPath.allCases) func aReleaseInsideTheTravelGoesToTheNearerEnd(path: OSPath) {
        for fitting in [ZTronHeaderFittingContent.topAligned, .headerFollows] {
            let (s, clock) = make(path, Config(fitting: fitting))
            let d = Recorder()
            s.delegate = d
            let e = 176 + lift(fitting, content: 150)
            let base = HeaderMath.base(s.peek.metrics)
            let near = release(s, at: e * 0.3, speed: 0, path: path)
            #expect(abs(near.endPosition + base) < 1e-6, "\(fitting): below E/2 back to rest (\(near.endPosition + base))")
            #expect(d.targets.last.map { abs($0 + base) < 1e-6 } == true, "\(fitting): willEndDragging sees it")
            settle(s, clock)
            #expect(abs(oPrime(s)) < 0.5)
            let far = release(s, at: e * 0.7, speed: 0, path: path)
            #expect(abs(far.endPosition + base - e) < 1e-6, "\(fitting): past E/2 collapsed (\(far.endPosition + base))")
            settle(s, clock)
            clock.t += 3
            #expect(abs(oPrime(s) - e) < 0.5 && !s.isClockRunning, "\(fitting): still collapsed after the settle")
            #expect(s.headerGeometry?.progress == 1)
            // Velocity-aware: a slow flick up from 0.3 E lands past E/2.
            s.interrupt()
            let flick = release(s, at: e * 0.3, speed: 400, path: path)
            #expect(abs(flick.endPosition + base - e) < 1e-6, "\(fitting): the projected rest decides")
        }
    }

    @Test(arguments: OSPath.allCases) func aFlingAndAReleasePastTheEnd(path: OSPath) {
        let (s, clock) = make(path)
        let base = HeaderMath.base(s.peek.metrics)
        let fling = release(s, at: 10, speed: 3000, path: path)
        #expect(fling.willDecelerate && abs(fling.endPosition + base - 176) < 1e-6, "a fling lands at E")
        settle(s, clock)
        #expect(abs(oPrime(s) - 176) < 0.5)
        let past = release(s, at: 230, speed: 0, path: path)
        #expect(past.willDecelerate, "past E: the spring back")
        settle(s, clock)
        #expect(abs(oPrime(s) - 176) < 0.5)
    }

    @Test(arguments: OSPath.allCases) func restAnywhereAndLongContentRestWhereReleased(path: OSPath) {
        let (a, clock) = make(path, Config(fittingScroll: .collapse(rest: .anywhere)))
        _ = release(a, at: 60, speed: 0, path: path)
        settle(a, clock)
        #expect(abs(oPrime(a) - 60) < 0.5, "`.anywhere` rests where it lands")
        let (l, lc) = make(path, content: 3000)
        _ = release(l, at: 60, speed: 0, path: path)
        settle(l, lc)
        #expect(abs(oPrime(l) - 60) < 0.5, "long content is free (the travel does not bind)")
    }

    @Test(arguments: OSPath.allCases) func aUserSnapWinsWithTheLiftMapping(path: OSPath) {
        let l: CGFloat = 194
        var c = Config(fitting: .headerFollows)
        c.snap = .immediately(at: [0, 0.5, 1])
        let (s, _) = make(path, c)
        let base = HeaderMath.base(s.peek.metrics)
        let mid = release(s, at: l + 80, speed: 0, path: path)
        #expect(abs(mid.endPosition + base - (l + 88)) < 1e-6, "p > 0 at L + p · band: \(mid.endPosition + base)")
        s.interrupt()
        let low = release(s, at: 60, speed: 0, path: path)
        #expect(abs(low.endPosition + base) < 1e-6, "position 0 at o′ = 0")
        var a = Config(fitting: .headerFollows)
        a.snap = .afterFinishAccelerating(at: [0, 1])
        let (t, clock) = make(path, a)
        _ = release(t, at: l + 120, speed: 0, path: path)
        settle(t, clock)
        #expect(abs(oPrime(t) - (l + 176)) < 0.5, "`.afterFinishAccelerating` settles at E after the rest")
    }

    @Test(arguments: OSPath.allCases) func withoutBounceAFlingStopsHardAtTheEnd(path: OSPath) {
        let (s, clock) = make(path)
        s.bounces = false
        _ = release(s, at: 10, speed: 3000, path: path)
        var maxO: CGFloat = 0
        for _ in 0..<300 where s.isClockRunning {
            clock.t += 1.0 / 60
            s.step(to: Date(timeIntervalSinceReferenceDate: clock.t))
            maxO = max(maxO, oPrime(s))
        }
        #expect(maxO <= 176 + 1e-6 && abs(oPrime(s) - 176) < 0.5, "hard stop at E: max \(maxO)")
    }

    // MARK: Commands

    @Test(arguments: OSPath.allCases) func snapHeaderReachesEveryTarget(path: OSPath) {
        let l: CGFloat = 194
        let (s, _) = make(path, Config(fitting: .headerFollows))
        s.snapHeader(to: .height(240), animated: false)
        #expect(oPrime(s) == 0, ".height(R) at rest does not move (skeptic 5)")
        s.snapHeader(to: .progress(0), animated: false)
        #expect(oPrime(s) == 0)
        s.snapHeader(to: .collapsed, animated: false)
        #expect(abs(oPrime(s) - (l + 176)) < 1e-9 && s.headerGeometry?.progress == 1)
        s.snapHeader(to: .progress(0.5), animated: false)
        #expect(abs(oPrime(s) - (l + 88)) < 1e-9)
        s.snapHeader(to: .height(100), animated: false)
        #expect(abs(oPrime(s) - (l + 140)) < 1e-9, ".height(100) → L + 140: \(oPrime(s))")
        s.snapHeader(to: .expanded, animated: false)
        #expect(oPrime(s) == 0)
        // `.topAligned`: no lift.
        let (t, _) = make(path)
        t.snapHeader(to: .collapsed, animated: false)
        #expect(oPrime(t) == 176)
    }

    @Test(arguments: OSPath.allCases) func scrollToTheBottomEdgeGoesToTheCollapsedEnd(path: OSPath) {
        let (s, _) = make(path)
        s.positionDriver.receive(ZTronScrollPosition(edge: .bottom))
        #expect(abs(oPrime(s) - 176) < 1e-9, "Q7 (b): the motion range's end (collapsed): \(oPrime(s))")
        s.positionDriver.receive(ZTronScrollPosition(edge: .top))
        #expect(oPrime(s) == 0)
        // `setContentOffset` is never snapped (nor clamped, as UIKit's).
        s.setContentOffset(CGPoint(x: 0, y: 100 - 302), animated: false)
        #expect(oPrime(s) == 100)
        s.setContentOffset(CGPoint(x: 0, y: 176 - 302), animated: false)
        #expect(oPrime(s) == 176)
    }

    @Test(arguments: OSPath.allCases) func theInitialOffsetAnchorUsesTheContentsEnd(path: OSPath) {
        let s = makeState(path)
        s.alignmentAnchor = .center
        s.initialOffsetAnchor = .bottom
        s.setMetrics(ScrollMetrics(viewportSize: CGSize(width: 402, height: 874), contentSize: .zero,
                                   safeAreaInsets: EdgeInsets(top: 62, leading: 0, bottom: 34, trailing: 0), displayScale: 3))
        s.headerSpec = HeaderSizing(size: .fixed(min: 64, max: 240), behavior: .preserve, snap: .disabled,
                                    fittingScroll: .collapse)
        s.headerSpecChanged()
        s.setContentSize(CGSize(width: 402, height: 150))
        #expect(oPrime(s) == 0, "Q7: a `.bottom` start on fitting content is expanded (\(oPrime(s)))")
    }

    @Test(arguments: OSPath.allCases) func reachEdgeFiresAtRestOnFittingContent(path: OSPath) {
        let (s, _) = make(path)
        var fired = 0
        let w = ReachEdgeWatcher(edge: .bottom) { fired += 1 }
        s.addReachEdgeWatcher(w)
        #expect(fired == 1, "Q7: the content's own bottom edge is reached at rest")
        scrollTo(oPrime: 176, s)
        s.evaluateReachEdges()
        #expect(fired == 1, "collapsing does not fire again (still at the content's edge)")
    }

    // MARK: Changes (`HeaderFittingScrollChangeTests`)

    @Test(arguments: OSPath.allCases) func rowsWhileCollapsedKeepItCollapsed(path: OSPath) {
        let (s, _) = make(path, Config(fitting: .headerFollows))
        s.snapHeader(to: .collapsed, animated: false)
        // Rows removed: `L` grows (150 → 100: L 194 → 219), the header stays collapsed (anchor `.collapsed`).
        s.setContentSize(CGSize(width: 402, height: 100))
        #expect(abs(oPrime(s) - (219 + 176)) < 1e-9 && s.headerGeometry?.progress == 1, "removed: \(oPrime(s))")
        // Rows added up to overflow: still collapsed.
        for h in [CGFloat(300), 600, 1200] {
            s.setContentSize(CGSize(width: 402, height: h))
            #expect(s.headerGeometry?.progress == 1, "\(h): \(oPrime(s))")
        }
        // Long → fitting at the bottom: stays collapsed.
        let (t, _) = make(path, content: 2000)
        t.setContentOffset(CGPoint(x: 0, y: 5000), animated: false)
        t.setContentSize(CGSize(width: 402, height: 150))
        #expect(abs(oPrime(t) - 176) < 1e-9 && t.headerGeometry?.progress == 1, "long → fitting: \(oPrime(t))")
    }

    @Test(arguments: OSPath.allCases) func aContentChangeKeepsTheBandProgressAndTheLiftShare(path: OSPath) {
        let (s, _) = make(path, Config(fitting: .headerFollows))
        scrollTo(oPrime: 194 + 88, s)                     // band progress 0.5
        s.setContentSize(CGSize(width: 402, height: 100)) // L 194 → 219
        #expect(abs(oPrime(s) - (219 + 88)) < 1e-9 && abs((s.headerGeometry?.progress ?? 0) - 0.5) < 1e-9)
        scrollTo(oPrime: 219 * 0.5, s)                    // dead zone, share 0.5
        s.setContentSize(CGSize(width: 402, height: 150))
        #expect(abs(oPrime(s) - 97) < 1e-9, "the lift share: \(oPrime(s))")
    }

    @Test(arguments: OSPath.allCases) func optionChanges(path: OSPath) {
        let (s, _) = make(path)
        s.snapHeader(to: .collapsed, animated: false)
        // `.collapse → .bounce` while collapsed opens the header (unanimated: one write).
        s.headerSpec?.fittingScroll = .bounce
        s.headerSpecChanged()
        #expect(oPrime(s) == 0 && s.headerGeometry?.progress == 0)
        // `.bounce → .collapse` moves nothing.
        s.headerSpec?.fittingScroll = .collapse
        s.headerSpecChanged()
        #expect(oPrime(s) == 0)
        // A `collapse:` switch while collapsed stays collapsed (`keepProgress` with the travel).
        s.snapHeader(to: .collapsed, animated: false)
        s.headerSpec?.collapse = .slideBehind
        s.headerSpecChanged()
        #expect(abs(oPrime(s) - 240) < 1e-9 && s.headerGeometry?.progress == 1, "compress → slideBehind: \(oPrime(s))")
        // `fittingContent:` switch while collapsed: still collapsed (the lift share appears).
        s.headerSpec?.fitting = .headerFollows
        s.headerSpecChanged()
        #expect(s.headerGeometry?.progress == 1, "fittingContent change: \(oPrime(s))")
    }

    @Test(arguments: OSPath.allCases) func aMinChangeUnderHeaderFollowsKeepsTheProgress(path: OSPath) {
        let (s, _) = make(path, Config(fitting: .headerFollows))
        scrollTo(oPrime: 194 + 88, s)
        s.headerSpec?.size = .fixed(min: 40, max: 240)  // band 176 → 200
        s.headerSpecChanged()
        #expect(abs(oPrime(s) - (194 + 100)) < 1e-9, "progress 0.5 kept after the lift: \(oPrime(s))")
    }

    @Test(arguments: OSPath.allCases) func theKeyboardWhileCollapsed(path: OSPath) {
        let (s, _) = make(path, Config(fitting: .headerFollows))
        s.snapHeader(to: .collapsed, animated: false)
        // A 300 pt bottom inset (the keyboard's share of the safe area): `L` shrinks, R and min stay.
        s.setViewport(ViewportMetrics(size: CGSize(width: 402, height: 874),
                                      safeArea: EdgeInsets(top: 62, leading: 0, bottom: 334, trailing: 0)))
        #expect(s.headerGeometry?.progress == 1 && s.peek.metrics.header?.resting == 240, "\(oPrime(s))")
        #expect(abs(oPrime(s) - endO(s)) < 1e-6, "clamped to the new end")
    }

    @Test(arguments: OSPath.allCases) func aPinchMovesTheTravel(path: OSPath) {
        let (s, _) = make(path, Config(fitting: .headerFollows))
        // E(s) = band + liftY · free(s).
        #expect(abs(endO(s, zoom: 2) - (176 + 0.5 * (538 - 300))) < 1e-9)
        #expect(abs(endO(s, zoom: 4) - 176) < 1e-9, "no slack at 4x (600 pt): E = band")
    }

    // MARK: Refresh (`HeaderFittingScrollRefreshTests`)

    @Test(arguments: OSPath.allCases) func endRefreshingWhileCollapsedKeepsItCollapsed(path: OSPath) {
        for fitting in [ZTronHeaderFittingContent.topAligned, .headerFollows] {
            let (s, _) = make(path, Config(fitting: fitting))
            s.setRefreshHold(EdgeInsets(top: 60, leading: 0, bottom: 0, trailing: 0), followsOffset: false)
            s.snapHeader(to: .collapsed, animated: false)
            let before = oPrime(s)
            #expect(s.headerGeometry?.progress == 1)
            // The hold ends while collapsed (the `.swiftUI` / unanimated path: the inset rule follows the offset).
            s.setRefreshHold(EdgeInsets(), followsOffset: true)
            #expect(s.headerGeometry?.progress == 1, "\(fitting): still collapsed")
            if fitting == .topAligned {
                #expect(oPrime(s) == before, "the offset is kept (y_max does not depend on hold.top)")
            } else {
                #expect(abs(oPrime(s) - (before + 30)) < 1e-9, "E_new = E_old + a · H: \(oPrime(s)) vs \(before)")
            }
        }
    }

    @Test(arguments: OSPath.allCases) func aBottomPullStartsPastTheTravel(path: OSPath) {
        let (s, _) = make(path)
        let m = s.peek.metrics
        let base = HeaderMath.base(m)
        func pull(_ x: CGFloat) -> CGFloat {
            RefreshMath.signedPull(edge: .bottom, offset: CGPoint(x: 0, y: x - base), zoom: 1, metrics: m,
                                   alignment: s.contentAlignment)
        }
        #expect(pull(176) == 0 && pull(100) < 0 && pull(200) == 24, "the load-more pull is measured past E")
        let top = RefreshMath.signedPull(edge: .top, offset: CGPoint(x: 0, y: -40 - base), zoom: 1, metrics: m,
                                         alignment: s.contentAlignment)
        #expect(top == 40, "the top pull is unchanged")
    }

    // MARK: Reporting (`HeaderFittingScrollGeometryTests`)

    @Test(arguments: OSPath.allCases) func theGeometryIsHonestAndReportsTheRange(path: OSPath) {
        let (s, _) = make(path)
        let g = s.geometry
        #expect(g.contentSize == CGSize(width: 402, height: 150) && g.contentInsets.top == 302 && g.contentInsets.bottom == 34)
        #expect(g.minimumContentOffset == CGPoint(x: 0, y: -302))
        #expect(abs(g.maximumContentOffset.y - (176 - 302)) < 1e-9 && g.maximumContentOffset.x == 0)
        let value = ZTronScrollGeometry(contentOffset: .zero, contentSize: CGSize(width: 100, height: 1000),
                                        containerSize: CGSize(width: 100, height: 400))
        #expect(value.maximumContentOffset == CGPoint(x: 0, y: 600) && value.minimumContentOffset == .zero)
    }

    @Test(arguments: OSPath.allCases) func theLiftIsConsumedFirstUnderPreserveHeaderFollows(path: OSPath) {
        let (s, _) = make(path, Config(fitting: .headerFollows))
        let l: CGFloat = 194
        for (x, lift, progress) in [(CGFloat(0), l, CGFloat(0)), (97, 97, 0), (l, 0, 0), (l + 88, 0, 0.5), (l + 176, 0, 1)] {
            scrollTo(oPrime: x, s)
            let g = s.headerGeometry
            #expect(abs((g?.lift ?? -1) - lift) < 1e-9 && abs((g?.progress ?? -1) - progress) < 1e-9,
                    "at \(x): lift \(String(describing: g?.lift)) progress \(String(describing: g?.progress))")
            // The unobscured top follows the drawn lift.
            let delta = HeaderMath.obscuredDelta(offset: s.peek.presentationOffset, zoom: 1, metrics: s.peek.metrics)
            let expected = lift - min(max(x - l, 0), 176)
            #expect(abs(delta - expected) < 1e-9, "obscuredDelta at \(x): \(delta) vs \(expected)")
        }
        // `.bounce` keeps the established look: the lift is never consumed.
        var c = Config(fitting: .headerFollows)
        c.fittingScroll = .bounce
        let (b, _) = make(path, c)
        scrollTo(oPrime: 60, b)
        #expect(b.headerGeometry?.lift == l && abs((b.headerGeometry?.progress ?? 0) - 60.0 / 176) < 1e-9)
    }

    @Test(arguments: OSPath.allCases) func theLiveInputRisesFirst(path: OSPath) {
        // The frame chain's input (both OS paths read it): the header rises with the content through [0, L].
        let (s, _) = make(path, Config(fitting: .headerFollows))
        let m = s.peek.metrics
        let l: CGFloat = 194
        for (x, t, p) in [(CGFloat(0), CGFloat(0), CGFloat(0)), (50, -50, 0), (l, -l, 0), (l + 88, -l, 0.5)] {
            scrollTo(oPrime: x, s)
            let live = withOSPath(path) {
                HeaderFrameModifier.liveInput(size: .fixed(min: 64, max: 240), overflow: .uncapped, metrics: m,
                                              edges: .all, target: s.peek.targetOffset, zoom: 1)
            }.lifted(l)
            #expect(abs(live.translation - t) < 1e-9 && abs(live.progress - p) < 1e-9 && live.stretch == 0,
                    "at \(x): translation \(live.translation) progress \(live.progress)")
            #expect(live.at(offset: x) == live, "re-derived per frame identically")
        }
    }

    @Test(arguments: OSPath.allCases) func theIndicatorAndTheOvershootUseTheGrownRange(path: OSPath) {
        let (s, _) = make(path)
        let m = s.peek.metrics
        let base = HeaderMath.base(m)
        // ChromeLeaf.overshoot: 0 inside the travel, past E only the excess.
        #expect(ChromeSample.overshoot(offset: CGPoint(x: 0, y: 100 - base), zoom: 1, metrics: m).y == 0)
        #expect(ChromeSample.overshoot(offset: CGPoint(x: 0, y: 200 - base), zoom: 1, metrics: m).y == 24)
        // The vertical thumb is shown over extent V + max − min = 874 + 176 (Q5); its shrink starts past E.
        let layout = IndicatorMath.layout(offset: CGPoint(x: 0, y: 88 - base), zoom: 1, metrics: m, trackInsets: EdgeInsets(),
                                          resolved: ResolvedIndicators(), axes: .vertical, zoomEnabled: false)
        let full = IndicatorMath.thumb(viewport: 874, content: 150, zoom: 1, inset: (302, 34), indInset: (0, 0),
                                       offset: 176 - base, otherVisible: false, maxOffset: 176 - base)
        let past = IndicatorMath.thumb(viewport: 874, content: 150, zoom: 1, inset: (302, 34), indInset: (0, 0),
                                       offset: 196 - base, otherVisible: false, maxOffset: 176 - base)
        #expect(layout.vertical != nil && full != nil && past != nil)
        if let thumb = layout.vertical, let full, let past {
            let track = 874 - 2 * IndicatorStyle.edgeGap
            #expect(abs(thumb.length - max(IndicatorStyle.minLength, 874 / (874 + 176) * track)) < 1e-6, "\(thumb)")
            #expect(past.length < full.length, "the rubber-band shrink starts past E")
        }
        // `.bounce`: no thumb on fitting content.
        var c = Config()
        c.fittingScroll = .bounce
        let (b, _) = make(path, c)
        let none = IndicatorMath.layout(offset: CGPoint(x: 0, y: -302), zoom: 1, metrics: b.peek.metrics,
                                        trackInsets: EdgeInsets(), resolved: ResolvedIndicators(), axes: .vertical,
                                        zoomEnabled: false)
        #expect(none.vertical == nil)
    }

    @Test func theBackdropTailIsZeroAtRestAndCoversTheHeaderBelowTheContent() {
        // `.slideBehind(0.5)`, 1 row of 50 pt (`ci.top` 0, `.topAligned`): collapsed (`c = 240`) the header's bottom is
        // (1 − 0.5) · 240 = 120 pt below the content's top; the tail is the part below the content's bottom: 120 − 50.
        var m = ScrollMetrics()
        m.viewportSize = CGSize(width: 402, height: 874)
        m.contentSize = CGSize(width: 402, height: 50)
        m.adjustedContentInset = EdgeInsets(top: 302, leading: 0, bottom: 34, trailing: 0)
        m.header = HeaderMetrics(min: 0, resting: 240, behavior: .preserve, collapse: .slideBehind(parallax: 0.5),
                                 fittingScroll: .collapse, width: 402)
        let model = HeaderBackdropTail.Model(metrics: m)
        func at(_ y: CGFloat) -> HeaderBackdropTail.Inputs { HeaderBackdropTail.Inputs(metrics: m, offsetY: y, zoom: 1) }
        #expect(model.active)
        #expect(model.cover(at(-302)) == 0 && model.shown(at(-302), contentHeight: 50) == 0, "rest: nothing drawn (Q8 b)")
        #expect(model.shown(at(-302 + 100), contentHeight: 50) == 0, "the content still covers the header's bottom (50 − 50)")
        #expect(abs(model.cover(at(-302 + 240)) - 120) < 1e-9, "collapsed: the header's bottom 120 pt below the content's top")
        #expect(abs(model.shown(at(-302 + 240), contentHeight: 50) - 70) < 1e-9)
        m.header?.fittingScroll = .bounce
        #expect(!HeaderBackdropTail.Model(metrics: m).active, "only with `.collapse`")
        m.header?.keepsLiftConsumed = true
        #expect(HeaderBackdropTail.Model(metrics: m).active, "or while a `.collapse → .bounce` change is still drawn")
    }

    // MARK: The pan environment (`HeaderFittingScrollArbitrationTests`)

    @Test(arguments: OSPath.allCases) func basedOnSizeBouncesWithTheTravel(path: OSPath) {
        for (scroll, expected) in [(ZTronHeaderFittingScroll.bounce, false), (.collapse, true)] {
            var c = Config()
            c.fittingScroll = scroll
            let (s, _) = make(path, c)
            let pan = withOSPath(path) { PanCoordinator(state: s, axes: .vertical) }
            pan.settings.bounceY = .basedOnSize
            let env = pan.peekEnvironment()
            #expect(env.bouncesY == expected && env.boundsY.isScrollable == expected, "\(scroll.kind)")
            pan.settings.bounceY = .automatic
            #expect(pan.peekEnvironment().bouncesY, "\(scroll.kind): `.automatic` bounces either way")
        }
    }

    @Test(arguments: OSPath.allCases) func theCollapseNeverWritesTheMetrics(path: OSPath) {
        // The release and the snap read only the metrics (S4 at the state level: no metrics publish per frame).
        let (s, clock) = make(path, Config(fitting: .headerFollows))
        let metrics = s.peek.metrics
        _ = release(s, at: 300, speed: 0, path: path)
        settle(s, clock)
        #expect(s.peek.metrics == metrics, "the collapse never writes the metrics")
    }

    // MARK: Targets inside the travel (review R7)

    /// `scrollTo(id:anchor:)` evaluates the header at the target with the readers' obscured height (`obscuredDelta`):
    /// under `.headerFollows` with `.collapse` the header rises with the content through the lift's dead zone before it
    /// compresses, and the probed unobscured top never moves the content's alignment padding. 400 pt of content: `L = 69`,
    /// `E = 245`; an item at y 300 (44 tall) centred: `o′ = 175` (the item's centre `693 − o′` meets the unobscured
    /// centre `(302 + δ + 840) / 2`, `δ = L − o′`), inside the band. Without the lift the solver collapsed fully (`o′ = E`,
    /// 70 pt off). `.topAligned` (no lift, `o′ = 106`) is the control.
    @Test(arguments: OSPath.allCases) func scrollToAnItemInsideTheTravelEvaluatesTheLiftAtTheTarget(path: OSPath) {
        for (fitting, expected) in [(ZTronHeaderFittingContent.headerFollows, CGFloat(175)), (.topAligned, 106)] {
            let (s, _) = make(path, Config(fitting: fitting), content: 400)
            s.targets.register("item", frame: CGRect(x: 0, y: 300, width: 402, height: 44))
            s.scrollTo(id: AnyHashable("item"), anchor: .center, animation: nil, ambient: false)
            let p = s.peek, o = oPrime(s)
            let delta = HeaderMath.obscuredDelta(offset: p.presentationOffset, zoom: 1, metrics: p.metrics)
            let pad = s.makeZoomGeometry().y.alignmentPadding(at: 1)
            let itemCentre = 322 + pad - p.presentationOffset.y
            let unobscuredCentre = (302 + delta + 874 - 34) / 2
            #expect(abs(o - expected) < 0.01, "\(fitting): o′ \(o), expected \(expected) (E \(endO(s)))")
            #expect(abs(itemCentre - unobscuredCentre) < 0.01,
                    "\(fitting): the item's centre \(itemCentre) is the unobscured centre \(unobscuredCentre) at the target")
        }
    }

    // MARK: Nested in a vertical outer (draft §4)

    /// The inner follows a swipe up until `o′ = E`, then its container takes over (it no longer follows); down, it
    /// follows until rest. With `.bounce` over content that fits it never follows: the outer at once.
    @Test(arguments: OSPath.allCases) func aNestedOuterTakesOverAtTheTravelsEnd(path: OSPath) {
        for fitting in [ZTronHeaderFittingContent.topAligned, .headerFollows] {
            for scroll in [ZTronHeaderFittingScroll.collapse, .bounce] {
                var c = Config(fitting: fitting)
                c.fittingScroll = scroll
                let (s, _) = make(path, c)
                let pan = withOSPath(path) { PanCoordinator(state: s, axes: .vertical) }
                pan.setArbiter(ReferenceScrollArbiter(pagingAxis: .horizontal))
                guard let inner = pan.participant else { Issue.record("no participant"); continue }
                let tag = "\(fitting) \(scroll.kind)", e = endO(s)
                if scroll == .bounce {
                    #expect(!inner.canFollow(.up) && !inner.canFollow(.down), "\(tag): the outer at once")
                    continue
                }
                #expect(inner.canFollow(.up) && !inner.canFollow(.down), "\(tag): at rest the inner follows up only")
                scrollTo(oPrime: e / 2, s)
                #expect(inner.canFollow(.up) && inner.canFollow(.down), "\(tag): inside the travel both ways")
                scrollTo(oPrime: e, s)
                #expect(!inner.canFollow(.up) && inner.canFollow(.down), "\(tag): at E the outer takes a swipe up")
            }
        }
    }
}
