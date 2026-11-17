import SwiftUI
import Testing
import UIKit
import ZTronScrollPhysics
@testable import ZTronScrollView

/// D100 (`withScalingHeader(…, fittingScroll: .collapse)`, SPEC S10 "Collapsing over content that fits"), hosted: the
/// drawn frames (`HeaderFittingContentTests`' rig: the header marker's bottom and the first row's top every display
/// frame, a 5-row 300 pt content that fits, `.defaultScrollAnchor(.center, for: .alignment)`, `.fixed(min: 64, max: 240)`).
///
/// - S4: a full collapse and back (drag, release, rubber band, snap) never re-runs the content's body or the header's
///   builder.
/// - The lift kink `o′ = L` under `.headerFollows` (`.preserve` rises first, `.stretch` grows back first): the seam stays
///   ≤ 0.5 pt in the clock's snap and in a SwiftUI-animated `scroll(to:)`.
/// - Skeptic 3: the slow path (an app-animated width change, an animated bottom inset) keeps the collapsed picture.
/// - Skeptic 4: `endRefreshing()` while collapsed moves no drawn frame (`.swiftUI` and `.uikit` resets).
/// - Rows while collapsed, an animated `.collapse → .bounce` switch, the backdrop tail (Q8 b).
@MainActor
@Suite(.serialized)
struct HeaderFittingScrollHostedTests {
    typealias F = HeaderFittingContentTests
    let f = F()
    static let backdropMarker = (r: 0.29, g: 0.71, b: 0.53)

    enum Cell: String, CaseIterable, Sendable { case compressTop, compressFollows, followsStretch, slideTop }

    func setup(_ c: Cell) -> (ZTronHeaderFittingContent, F.Setup) {
        var s = F.Setup()
        s.fittingScroll = .collapse
        switch c {
        case .compressTop: return (.topAligned, s)
        case .compressFollows: return (.headerFollows, s)
        case .followsStretch:
            s.behavior = .stretch
            s.stretchContent = .keepTextMagnified
            return (.headerFollows, s)
        case .slideTop:
            s.collapse = .slideBehind
            return (.topAligned, s)
        }
    }

    func collapsing() -> F.Setup {
        var s = F.Setup()
        s.fittingScroll = .collapse
        return s
    }

    func oPrime(_ s: ZTronScrollState) -> CGFloat {
        let p = s.peek
        return HeaderMath.headerOffset(offset: p.presentationOffset, zoom: p.presentationZoom, metrics: p.metrics)
    }

    /// The travel's end `E = L + band` (`o′`).
    func end(_ s: ZTronScrollState) -> CGFloat {
        HeaderMath.travel(s.peek.metrics, zoom: s.peek.presentationZoom)?.end ?? .nan
    }

    func liftShare(_ s: ZTronScrollState) -> CGFloat {
        HeaderMath.travel(s.peek.metrics, zoom: s.peek.presentationZoom)?.lift ?? .nan
    }

    func offsetY(_ s: ZTronScrollState, oPrime x: CGFloat) -> CGFloat { x - HeaderMath.base(s.peek.metrics) }

    func progress(_ s: ZTronScrollState) -> CGFloat { s.headerGeometry?.progress ?? -1 }

    func collapsed(_ s: ZTronScrollState) -> Bool { abs(progress(s) - 1) < 1e-6 && abs(oPrime(s) - end(s)) < 0.5 }

    func seamsWithin(_ xs: [F.Sampler.S], _ limit: CGFloat = 0.5) -> Bool {
        let sm = f.seams(xs)
        return !sm.isEmpty && sm.allSatisfy { abs($0) <= limit }
    }

    /// A finger drag to `o′ = x` over `frames` display frames, a short hold, a release without velocity (the gesture
    /// scripts of `ContentOverlayTests`: a second coordinator gives the release its environment).
    func drag(_ r: F.Rig, path: OSPath, to x: CGFloat, frames: Int = 30) {
        let s = r.state
        let from = s.peek.presentationOffset
        let target = offsetY(s, oPrime: x)
        s.beginTracking(); s.beginDragging()
        for i in 1...frames {
            s.writeDragOffset(CGPoint(x: from.x, y: from.y + (target - from.y) * CGFloat(i) / CGFloat(frames)))
            pump(1.0 / 60)
        }
        pump(0.15)
        let c = withOSPath(path) { PanCoordinator(state: s, axes: .vertical) }
        s.endDrag(ReleaseRequest(origin: CGPoint(x: from.x, y: target), dragStart: from, liftTime: s.now(),
                                 fallbackVelocity: .zero),
                  tracker: PointVelocityTracker(), env: c.peekEnvironment(), settings: ReleaseSettings())
    }

    // MARK: S4

    /// A drag to 0.7 E and its release (to the collapsed end), a rubber band past E, and the clock's snap back: no content
    /// body run, no header builder run, the seam held (not for `.slideBehind`, whose header the content covers).
    @Test(arguments: OSPath.allCases, Cell.allCases)
    func aFullCollapseAndBackNeverReRunsABody(path: OSPath, cell: Cell) async {
        let (fitting, setup) = self.setup(cell)
        let r = f.host(path, fitting, setup: setup)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(cell)"
        let e = end(s)
        #expect(e > 150, "\(tag): a travel (E \(e))")
        await f.drainMainQueue()
        ZTronRenderCounters.reset()
        let bodies = r.bodies.content
        let t0 = CACurrentMediaTime()
        drag(r, path: path, to: 0.7 * e)
        pump(1.5)
        #expect(collapsed(s), "\(tag): released at 0.7 E rests collapsed (o′ \(oPrime(s)), E \(e), p \(progress(s)))")
        // The rubber band past E: the header stays at its minimum while the content runs on under it (a seam by design,
        // as a UIScrollView's header past its content's end); excluded from the seam check.
        let tBand = CACurrentMediaTime()
        drag(r, path: path, to: e + 60, frames: 20)
        pump(1.5)
        let tBandEnd = CACurrentMediaTime()
        #expect(collapsed(s), "\(tag): the rubber band past E springs back to E (o′ \(oPrime(s)))")
        drag(r, path: path, to: 0.2 * e, frames: 20)
        pump(1.5)
        #expect(abs(oPrime(s)) < 0.5, "\(tag): released at 0.2 E rests expanded (o′ \(oPrime(s)))")
        s.snapHeader(to: .collapsed)
        pump(1.5)
        #expect(collapsed(s), "\(tag): snapHeader(.collapsed) (o′ \(oPrime(s)))")
        s.snapHeader(to: .expanded)
        pump(1.5)
        #expect(abs(oPrime(s)) < 0.5, "\(tag): snapHeader(.expanded) (o′ \(oPrime(s)))")
        // The first two frames of the first drag: a header / content step that overflowing `.bounce` content shows too on
        // the preferred path (`controlTheFirstDragOnOverflowingBounceContentKeepsTheSeam`, not D100's).
        let xs = Array(r.sampler.since(t0).dropFirst(2)).filter { $0.t < tBand || $0.t > tBandEnd }
        let both = xs.filter { $0.content != nil && $0.header != nil }
        if let worst = both.max(by: { abs($0.content! - $0.header!) < abs($1.content! - $1.header!) }) {
            let i = xs.firstIndex { $0.t == worst.t } ?? 0
            print(String(format: "D100 S4 %@ worst seam frame %d at t+%.3f (band %.3f...%.3f): ", tag, i, worst.t - t0,
                         tBand - t0, tBandEnd - t0)
                  + xs[max(0, i - 3)..<min(xs.count, i + 4)].map { String(format: "%.1f/%.1f", $0.content ?? -1, $0.header ?? -1) }.joined(separator: " "))
        }
        print("D100 S4 \(tag): bodies \(r.bodies.content - bodies), builder \(ZTronRenderCounters.value("header.builder")); \(f.seamText(f.seams(xs)))")
        #expect(r.bodies.content == bodies, "\(tag): the content body re-ran \(r.bodies.content - bodies) times (S4)")
        #expect(ZTronRenderCounters.value("header.builder") == 0,
                "\(tag): the header builder ran \(ZTronRenderCounters.value("header.builder")) times")
        if cell != .slideTop { #expect(seamsWithin(xs), "\(tag): \(f.seamText(f.seams(xs)))") }
    }

    /// Control (no D100): the same first drag on overflowing `.bounce` content (10 rows), the header on the content's top.
    @Test(arguments: OSPath.allCases)
    func controlTheFirstDragOnOverflowingBounceContentKeepsTheSeam(path: OSPath) async {
        let r = f.host(path, .topAligned, rows: 10)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state
        await f.drainMainQueue()
        let t0 = CACurrentMediaTime()
        drag(r, path: path, to: 120)
        pump(1.0)
        drag(r, path: path, to: 0, frames: 20)
        pump(1.0)
        let xs = r.sampler.since(t0)
        print("D100 control \(path): first frames " + xs.prefix(4).map { String(format: "%.1f/%.1f", $0.content ?? -1, $0.header ?? -1) }.joined(separator: " ")
              + "; \(f.seamText(f.seams(xs))); o′ \(oPrime(s))")
        if path == .preferred {
            withKnownIssue("pre-existing (not D100): the first frame of the first drag after hosting draws the header one frame ahead of the content on the preferred path", isIntermittent: true) {
                #expect(seamsWithin(xs), "\(path): \(f.seamText(f.seams(xs)))")
            }
        } else {
            #expect(seamsWithin(xs), "\(path): \(f.seamText(f.seams(xs)))")
        }
    }

    // MARK: The lift kink

    enum Lift: String, CaseIterable, Sendable { case preserve, magnified, textSize }

    /// Through `o′ = L` under `.headerFollows`, both ways, on the clock (`snapHeader`) and in SwiftUI's curve
    /// (`withAnimation { scroll(to:) }`): the content moves by E on a smooth curve and the header's bottom edge stays on it.
    @Test(arguments: OSPath.allCases, Lift.allCases)
    func theSeamHoldsThroughTheLiftKinkInEveryAnimation(path: OSPath, lift: Lift) async {
        var setup = collapsing()
        if lift != .preserve {
            setup.behavior = .stretch
            setup.stretchContent = lift == .magnified ? .keepTextMagnified : .keepTextSize
        }
        let r = f.host(path, .headerFollows, setup: setup)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(lift)"
        let e = end(s), l = liftShare(s)
        #expect(l > 50, "\(tag): a lift share (L \(l))")
        let steps: [(String, () -> Void, CGFloat)] = [
            ("clock collapse", { s.snapHeader(to: .collapsed) }, e),
            ("swiftUI expand", { withAnimation(.easeInOut(duration: 0.6)) {
                s.scroll(to: CGPoint(x: s.contentOffset.x, y: self.offsetY(s, oPrime: 0))) } }, 0),
            ("swiftUI collapse", { withAnimation(.easeInOut(duration: 0.6)) {
                s.scroll(to: CGPoint(x: s.contentOffset.x, y: self.offsetY(s, oPrime: e))) } }, e),
            ("clock expand", { s.snapHeader(to: .expanded) }, 0),
        ]
        for (name, run, target) in steps {
            await f.drainMainQueue()
            let t0 = CACurrentMediaTime()
            r.sampler.tick(nil)
            run()
            pump(1.2)
            let xs = r.sampler.since(t0), c = F.motion(f.contentTops(xs))
            print("D100 kink \(tag) \(name): content \(c); \(f.seamText(f.seams(xs)))")
            #expect(abs(oPrime(s) - target) < 0.5, "\(tag) \(name): o′ \(oPrime(s)) vs \(target)")
            #expect(abs(c.total - e) < 1 && c.movesIn500 >= 15 && c.maxStepFraction <= 0.25, "\(tag) \(name): content \(c)")
            #expect(seamsWithin(xs), "\(tag) \(name): \(f.seamText(f.seams(xs)))")
        }
    }

    // MARK: Skeptic 3: the slow path

    enum Slow: String, CaseIterable, Sendable { case width, inset }
    enum SlowCase: String, CaseIterable, Sendable {
        case topWidth, topInset, followsWidth, followsInset
        var fitting: ZTronHeaderFittingContent { self == .topWidth || self == .topInset ? .topAligned : .headerFollows }
        var slow: Slow { self == .topWidth || self == .followsWidth ? .width : .inset }
    }

    /// Collapsed over fitting content, an app-animated width change (a resize) and an animated bottom inset: the drawn
    /// content and header do not move on any frame (the resolve clamps into the motion range, never to the content's end)
    /// and the header is still collapsed after each.
    @Test(arguments: OSPath.allCases, SlowCase.allCases)
    func theSlowPathKeepsTheCollapsedPicture(path: OSPath, kind: SlowCase) async {
        let fitting = kind.fitting, slow = kind.slow
        var setup = collapsing()
        let width = F.WidthBox(), inset = F.InsetBox()
        if slow == .width { setup.width = width } else { setup.inset = inset }
        let r = f.host(path, fitting, setup: setup)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(fitting) \(slow)"
        s.snapHeader(to: .collapsed, animated: false)
        pump(0.4)
        #expect(collapsed(s), "\(tag): collapsed (o′ \(oPrime(s)), E \(end(s)))")
        for on in [true, false] {
            await f.drainMainQueue()
            let t0 = CACurrentMediaTime()
            r.sampler.tick(nil)
            withAnimation(.easeInOut(duration: 0.6)) {
                if slow == .width { width.narrow = on } else { inset.height = on ? 150 : 0 }
            }
            pump(1.1)
            let xs = r.sampler.since(t0)
            let c = F.motion(f.contentTops(xs)), h = F.motion(f.headerBottoms(xs))
            print("D100 slow \(tag) \(on ? "on" : "off"): content \(c); header \(h); \(f.seamText(f.seams(xs)))")
            #expect(c.range < 0.5 && h.range < 0.5, "\(tag) \(on ? "on" : "off"): content \(c); header \(h)")
            #expect(seamsWithin(xs), "\(tag) \(on ? "on" : "off"): \(f.seamText(f.seams(xs)))")
            #expect(collapsed(s), "\(tag) \(on ? "on" : "off"): still collapsed (o′ \(oPrime(s)), E \(end(s)))")
        }
    }

    // MARK: Skeptic 4: endRefreshing while collapsed

    enum Reset: String, CaseIterable, Sendable { case swiftUI, uikit }
    enum ResetCase: String, CaseIterable, Sendable {
        case topSwiftUI, topUIKit, followsSwiftUI, followsUIKit
        var fitting: ZTronHeaderFittingContent { self == .topSwiftUI || self == .topUIKit ? .topAligned : .headerFollows }
        var reset: Reset { self == .topSwiftUI || self == .followsSwiftUI ? .swiftUI : .uikit }
    }

    /// A refresh hold, the header collapsed during it, then `endRefreshing()`: the hold retracts above the viewport, so no
    /// drawn frame moves, the header stays collapsed (`.topAligned`: the offset is kept; `.headerFollows`: it moves to
    /// `E_new` as `L` grows), with either reset path, and no content body runs.
    @Test(arguments: OSPath.allCases, ResetCase.allCases)
    func endRefreshingWhileCollapsedMovesNothing(path: OSPath, kind: ResetCase) async {
        let fitting = kind.fitting, reset = kind.reset
        var setup = collapsing()
        setup.refresh = ZTronRefreshConfiguration(resetAnimation: reset == .uikit ? .uikit : .swiftUI(.easeOut(duration: 0.3)))
        let r = f.host(path, fitting, hold: true, setup: setup)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(fitting) \(reset)"
        s.beginRefreshing()
        pump(1.2)
        s.snapHeader(to: .collapsed, animated: false)
        pump(0.4)
        #expect(collapsed(s), "\(tag): collapsed while held (o′ \(oPrime(s)), E \(end(s)))")
        let heldEnd = end(s)
        await f.drainMainQueue()
        let bodies = r.bodies.content
        let t0 = CACurrentMediaTime()
        r.sampler.tick(nil)
        s.endRefreshing()
        pump(1.2)
        let xs = r.sampler.since(t0)
        let c = F.motion(f.contentTops(xs)), h = F.motion(f.headerBottoms(xs))
        print("D100 endRefreshing \(tag): E \(heldEnd) -> \(end(s)); content \(c); header \(h); \(f.seamText(f.seams(xs)))")
        #expect(c.range < 0.5 && h.range < 0.5, "\(tag): content \(c); header \(h)")
        #expect(seamsWithin(xs), "\(tag): \(f.seamText(f.seams(xs)))")
        #expect(collapsed(s), "\(tag): still collapsed (o′ \(oPrime(s)), E \(end(s)))")
        #expect(r.bodies.content == bodies, "\(tag): the content body re-ran")
    }

    /// `beginRefreshing()` while collapsed (d100-ui, found by the seam lab's held refresh started collapsed): the hold
    /// enters the slack away from the edge (no reveal), so under `.headerFollows` `L` shrinks by `a · hold` while the
    /// offset was kept: the content was drawn `a · hold` (30 pt) under the collapsed header for the whole hold, then
    /// stepped back at its end. No drawn frame may move through the begin, and the header stays collapsed; then
    /// `endRefreshing()` moves nothing either.
    @Test(arguments: OSPath.allCases, ResetCase.allCases)
    func beginRefreshingWhileCollapsedMovesNothing(path: OSPath, kind: ResetCase) async {
        let fitting = kind.fitting, reset = kind.reset
        var setup = collapsing()
        setup.refresh = ZTronRefreshConfiguration(resetAnimation: reset == .uikit ? .uikit : .swiftUI(.easeOut(duration: 0.3)))
        let r = f.host(path, fitting, hold: true, setup: setup)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(fitting) \(reset)"
        s.snapHeader(to: .collapsed, animated: false)
        pump(0.4)
        #expect(collapsed(s), "\(tag): collapsed (o′ \(oPrime(s)), E \(end(s)))")
        await f.drainMainQueue()
        let bodies = r.bodies.content
        for begin in [true, false] {
            let e0 = end(s)
            let t0 = CACurrentMediaTime()
            r.sampler.tick(nil)
            if begin { s.beginRefreshing() } else { s.endRefreshing() }
            pump(1.2)
            let xs = r.sampler.since(t0)
            let c = F.motion(f.contentTops(xs)), h = F.motion(f.headerBottoms(xs))
            let step = begin ? "begin" : "end"
            print("D100 beginRefreshing \(tag) \(step): E \(e0) -> \(end(s)); content \(c); header \(h); \(f.seamText(f.seams(xs)))")
            #expect(c.range < 0.5 && h.range < 0.5, "\(tag) \(step): content \(c); header \(h)")
            #expect(seamsWithin(xs), "\(tag) \(step): \(f.seamText(f.seams(xs)))")
            #expect(collapsed(s), "\(tag) \(step): still collapsed (o′ \(oPrime(s)), E \(end(s)))")
        }
        #expect(r.bodies.content == bodies, "\(tag): the content body re-ran")
    }

    /// Control (no D100 travel): a `.uikit` hold begun and reset at rest under `.headerFollows` with `.bounce` moves the
    /// content alignment padding by `a · hold` (`L`). Review R12: the offset kept its value through the bounds' write, so
    /// the content and a `.followContent` header (riding on it) stepped 30 pt in one frame, then the clock took them back
    /// 60 pt. The offset now takes the padding's change in that write (the drawn picture does not move) and only the
    /// clock's curve moves them, both ways. `.openGap`: the content alone (the header rests at `L`, which the clock does
    /// not animate: open item, printed).
    @Test(arguments: OSPath.allCases, [ZTronHeaderPullBehavior.followContent, .openGap])
    func controlAUIKitHoldResetAtRestKeepsTheFollowingSeam(path: OSPath, pull: ZTronHeaderPullBehavior) async {
        var setup = F.Setup()
        setup.pull = pull
        setup.refresh = ZTronRefreshConfiguration(resetAnimation: .uikit)
        let r = f.host(path, .headerFollows, hold: true, setup: setup)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(pull)"
        await f.drainMainQueue()
        let t0 = CACurrentMediaTime()
        r.sampler.tick(nil)
        s.beginRefreshing()
        pump(1.2)
        await f.drainMainQueue()
        let t1 = CACurrentMediaTime()
        r.sampler.tick(nil)
        s.endRefreshing()
        pump(1.2)
        let phases = [("begin", r.sampler.since(t0).filter { $0.t < t1 }), ("end", r.sampler.since(t1))]
        for (name, xs) in phases {
            let c = F.motion(f.contentTops(xs)), h = F.motion(f.headerBottoms(xs))
            print("D100 control uikit hold \(tag) \(name): content \(c); header \(h); \(f.seamText(f.seams(xs)))")
            #expect(c.total > 20 && c.maxStepFraction <= 0.25 && c.range < c.total + 0.5, "\(tag) \(name): content \(c)")
            guard pull == .followContent else { continue }
            #expect(h.total > 20 && h.maxStepFraction <= 0.25 && h.range < h.total + 0.5, "\(tag) \(name): header \(h)")
            #expect(seamsWithin(xs), "\(tag) \(name): \(f.seamText(f.seams(xs)))")
        }
    }

    // MARK: Changes while collapsed

    /// Rows removed and added (animated) while collapsed over content that still fits: under `.headerFollows` `L` grows
    /// and shrinks with the slack and the offset follows it (`keepTravel`), so the drawn picture does not move.
    @Test(arguments: OSPath.allCases, [ZTronHeaderFittingContent.topAligned, .headerFollows])
    func rowsWhileCollapsedKeepTheCollapsedPicture(path: OSPath, fitting: ZTronHeaderFittingContent) async {
        let r = f.host(path, fitting, setup: collapsing())
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state
        s.snapHeader(to: .collapsed, animated: false)
        pump(0.4)
        for to in [3, 7, 5] {
            let tag = "\(path) \(fitting) → \(to) rows"
            await f.drainMainQueue()
            let t0 = CACurrentMediaTime()
            r.sampler.tick(nil)
            withAnimation(.easeInOut(duration: 0.5)) { r.rows.n = to }
            pump(0.9)
            let xs = r.sampler.since(t0)
            let c = F.motion(f.contentTops(xs)), h = F.motion(f.headerBottoms(xs))
            print("D100 rows \(tag): content \(c); header \(h); \(f.seamText(f.seams(xs)))")
            #expect(c.range < 0.5 && h.range < 0.5, "\(tag): content \(c); header \(h)")
            #expect(seamsWithin(xs), "\(tag): \(f.seamText(f.seams(xs)))")
            #expect(collapsed(s), "\(tag): still collapsed (o′ \(oPrime(s)), E \(end(s)))")
        }
    }

    /// `.collapse → .bounce` (animated) while collapsed opens the header on the change's curve; `.bounce → .collapse`
    /// moves nothing.
    @Test(arguments: OSPath.allCases, [ZTronHeaderFittingContent.topAligned, .headerFollows])
    func anAnimatedBounceSwitchWhileCollapsedOpensOnTheCurve(path: OSPath, fitting: ZTronHeaderFittingContent) async {
        let r = f.host(path, fitting, setup: collapsing())
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(fitting)"
        s.snapHeader(to: .collapsed, animated: false)
        pump(0.4)
        let e = end(s)
        await f.drainMainQueue()
        var t0 = CACurrentMediaTime()
        r.sampler.tick(nil)
        withAnimation(.easeInOut(duration: 0.6)) { r.option.fittingScroll = .bounce }
        pump(1.1)
        var xs = r.sampler.since(t0)
        let c = F.motion(f.contentTops(xs))
        print("D100 option \(tag) collapse → bounce: content \(c); \(f.seamText(f.seams(xs)))")
        #expect(abs(oPrime(s)) < 0.5 && abs(progress(s)) < 1e-6, "\(tag): opened (o′ \(oPrime(s)))")
        #expect(abs(c.total - e) < 1 && c.movesIn500 >= 15 && c.maxStepFraction <= 0.25, "\(tag): content \(c)")
        #expect(seamsWithin(xs), "\(tag): \(f.seamText(f.seams(xs)))")
        // The chain kept consuming the lift through the animation (`keepsLiftConsumed`); the next intervention at rest
        // ends it without a drawn change.
        r.sampler.tick(nil)
        let before = r.sampler.samples.last
        s.setContentOffset(s.contentOffset, animated: false)
        pump(0.2)
        #expect(s.peek.metrics.header?.keepsLiftConsumed == false, "\(tag): released at rest")
        #expect(abs((r.sampler.samples.last?.header ?? 0) - (before?.header ?? 0)) < 0.5, "\(tag): the release draws nothing")
        await f.drainMainQueue()
        t0 = CACurrentMediaTime()
        r.sampler.tick(nil)
        withAnimation(.easeInOut(duration: 0.6)) { r.option.fittingScroll = .collapse }
        pump(0.8)
        xs = r.sampler.since(t0)
        let back = F.motion(f.contentTops(xs))
        #expect(back.range < 0.5 && abs(oPrime(s)) < 0.5, "\(tag) bounce → collapse moves nothing: \(back)")
    }

    // MARK: Q8 (b): the backdrop tail

    /// `.slideBehind(parallax: 0.5, backdrop:)` over one row: at rest the backdrop ends at the content's bottom (no tail);
    /// on every frame of the collapse and collapsed, it reaches the header's drawn bottom (no header pixel below the
    /// content); expanded again, no tail. Under `.headerFollows` the header first rises with the content through the lift
    /// `L` (the content's alignment padding): the tail is the same once collapsed (d100-review R4: the lift was subtracted
    /// twice, the tail was `L` short and never drawn, 60 pt of header below the content).
    @Test(arguments: OSPath.allCases, [ZTronHeaderFittingContent.topAligned, .headerFollows])
    func theBackdropTailCoversTheHeaderBelowShortContent(path: OSPath, fitting: ZTronHeaderFittingContent) async {
        var setup = collapsing()
        setup.collapse = .slideBehind(parallax: 0.5, backdrop: F.color(Self.backdropMarker))
        let r = f.host(path, fitting, rows: 1, setup: setup)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, w = r.window, path = "\(path) \(fitting)"
        func backdropBottom() -> CGFloat { F.frames(of: Self.backdropMarker, in: w).map(\.maxY).max() ?? -1 }
        func contentBottom() -> CGFloat { F.frames(of: F.contentMarker, in: w).first?.maxY ?? -1 }
        func headerBottom() -> CGFloat {
            F.frames(of: F.headerMarker, in: w, clipped: true).filter { !$0.isNull && $0.height > 0.5 }.map(\.maxY).max() ?? -1
        }
        #expect(abs(backdropBottom() - contentBottom()) < 0.5, "\(path) rest: backdrop \(backdropBottom()), content \(contentBottom())")
        await f.drainMainQueue()
        s.snapHeader(to: .collapsed)
        var uncovered = 0, frames = 0, worst: CGFloat = 0
        for _ in 0..<80 {
            pump(1.0 / 60)
            let hb = headerBottom(), bb = backdropBottom(), cb = contentBottom()
            guard hb > 0, cb > 0 else { continue }
            frames += 1
            if hb > max(bb, cb) + 0.5 { uncovered += 1; worst = max(worst, hb - max(bb, cb)) }
        }
        print(String(format: "D100 tail %@: %d frames, %d uncovered (worst %.2f); collapsed backdrop %.1f header %.1f content %.1f",
                     "\(path)", frames, uncovered, worst, backdropBottom(), headerBottom(), contentBottom()))
        #expect(collapsed(s), "\(path): collapsed (o′ \(oPrime(s)), E \(end(s)))")
        #expect(frames > 20 && uncovered == 0, "\(path): header below the content on \(uncovered) frames (worst \(worst))")
        #expect(backdropBottom() > contentBottom() + 10, "\(path): a tail when collapsed")
        s.snapHeader(to: .expanded)
        pump(1.5)
        #expect(abs(backdropBottom() - contentBottom()) < 0.5, "\(path) expanded: backdrop \(backdropBottom()), content \(contentBottom())")
    }

    enum TailChange: String, CaseIterable, Sendable { case bounceSwitch, rowsGrow, rowsShrink }

    /// Review R6: the tail through animated changes while collapsed (`.slideBehind(parallax: 0.5, backdrop:)`, 0.6 s): on
    /// every frame the header's drawn bottom is covered (by the content's drawn frame or the tail), and the backdrop never
    /// reaches below both the header's bottom and the content's (a tail over the empty viewport). From the committed
    /// metrics the tail stepped at once: it vanished in the first frame of an animated `.collapse → .bounce` while the
    /// header was still drawn collapsed (14 frames uncovered, 60 pt), and in an animated row change it took the new
    /// content height while the content's frame moved on the curve (1 → 2 rows: 28 frames uncovered, 60 pt; 2 → 1: the
    /// tail drawn 60 pt below the header's bottom, sliding back over 0.4 s).
    @Test(arguments: OSPath.allCases, TailChange.allCases)
    func theBackdropTailFollowsAnimatedChangesWhileCollapsed(path: OSPath, change: TailChange) async {
        for fitting in [ZTronHeaderFittingContent.topAligned, .headerFollows] {
            var setup = collapsing()
            setup.collapse = .slideBehind(parallax: 0.5, backdrop: F.color(Self.backdropMarker))
            let n0 = change == .rowsShrink ? 2 : 1, n1 = change == .rowsGrow ? 2 : 1
            let r = f.host(path, fitting, rows: n0, setup: setup)
            defer { r.sampler.stop(); unhost(r.window) }
            let s = r.state, w = r.window, tag = "\(path) \(fitting) \(change)"
            func backdropBottom() -> CGFloat { F.frames(of: Self.backdropMarker, in: w).map(\.maxY).max() ?? -1 }
            func headerBottom() -> CGFloat {
                F.frames(of: F.headerMarker, in: w, clipped: true).filter { !$0.isNull && $0.height > 0.5 }.map(\.maxY).max() ?? -1
            }
            s.snapHeader(to: .collapsed, animated: false)
            pump(0.5)
            #expect(collapsed(s), "\(tag): collapsed (o′ \(oPrime(s)), E \(end(s)))")
            await f.drainMainQueue()
            withAnimation(.easeInOut(duration: 0.6)) {
                switch change {
                case .bounceSwitch: r.option.fittingScroll = .bounce
                case .rowsGrow, .rowsShrink: r.rows.n = n1
                }
            }
            var uncovered = 0, over = 0, frames = 0, worstU: CGFloat = 0, worstO: CGFloat = 0
            var trace: [String] = []
            for i in 0..<70 {
                pump(1.0 / 60)
                let hb = headerBottom(), bb = backdropBottom()
                guard hb > 0, let top = F.frames(of: F.contentMarker, in: w).first?.minY else { continue }
                frames += 1
                let low = top + 60 * CGFloat(min(n0, n1)), high = top + 60 * CGFloat(max(n0, n1))
                if hb > max(bb, low) + 0.5 { uncovered += 1; worstU = max(worstU, hb - max(bb, low)) }
                if bb > max(hb, high) + 0.5 { over += 1; worstO = max(worstO, bb - max(hb, high)) }
                if i % 6 == 0 { trace.append(String(format: "%.0f/%.0f/%.0f", hb, bb, top)) }
            }
            print(String(format: "D100 tail change %@: %d frames, %d uncovered (worst %.2f), %d over (worst %.2f); o' %.1f; h/b/top ",
                         tag, frames, uncovered, worstU, over, worstO, oPrime(s)) + trace.joined(separator: " "))
            #expect(frames > 20 && uncovered == 0, "\(tag): the header below the content and the tail on \(uncovered) frames (worst \(worstU))")
            #expect(over == 0, "\(tag): the tail below the header's and the content's bottom on \(over) frames (worst \(worstO))")
            if change == .bounceSwitch {
                #expect(abs(oPrime(s)) < 0.5, "\(tag): opened (o′ \(oPrime(s)))")
            } else {
                #expect(collapsed(s), "\(tag): still collapsed (o′ \(oPrime(s)), E \(end(s)))")
            }
        }
    }
}
