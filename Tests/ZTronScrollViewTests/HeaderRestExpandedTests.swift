import SwiftUI
import Testing
import ZTronScrollPhysics
@testable import ZTronScrollView

/// D108: `fittingScroll: .collapse(rest: .expanded)` on the state through the pan coordinator (a finger's events, not the
/// solver alone): the travel is in the range while a finger holds the content, and at the lift the release springs
/// back to the content's own end. Same fixture as `HeaderFittingScrollStateTests` (`E = 176` for `.compress`).
@MainActor
@Suite(.serialized)
struct HeaderRestExpandedTests {
    let h = HeaderFittingScrollStateTests()
    static let expanded = ZTronHeaderFittingScroll.collapse(rest: .expanded)

    struct Rig {
        let s: ZTronScrollState
        let clock: HeaderFittingScrollStateTests.Clock
        let pan: PanCoordinator
        var t: TimeInterval { clock.t }
    }

    func rig(_ path: OSPath, _ c: HeaderFittingScrollStateTests.Config? = nil, content: CGFloat = 150) -> Rig {
        var cfg = c ?? HeaderFittingScrollStateTests.Config()
        if c == nil { cfg.fittingScroll = Self.expanded }
        let (s, clock) = h.make(path, cfg, content: content)
        let pan = withOSPath(path) { PanCoordinator(state: s, axes: .vertical) }
        return Rig(s: s, clock: clock, pan: pan)
    }

    let start = CGPoint(x: 200, y: 600)

    func down(_ r: Rig) { r.pan.handle(.touchDown(location: start, time: r.t, touchCount: 1)) }

    /// Moves the finger up by `d` points in `steps` frames (translation grows).
    func drag(_ r: Rig, up d: CGFloat, steps: Int = 6, over dt: TimeInterval = 0.3) {
        for i in 1...steps {
            r.clock.t += dt / Double(steps)
            r.pan.handle(.dragChanged(translation: CGSize(width: 0, height: -d * CGFloat(i) / CGFloat(steps)),
                                      startLocation: start, time: r.t))
        }
    }

    func lift(_ r: Rig, up d: CGFloat) {
        r.pan.handle(.dragEnded(translation: CGSize(width: 0, height: -d), time: r.t, fallbackVelocity: nil))
        r.pan.handle(.touchesEnded(time: r.t))
    }

    /// The per-frame `o′` of a settle.
    func frames(_ r: Rig, max n: Int = 900) -> [CGFloat] {
        var out: [CGFloat] = []
        var i = 0
        while r.s.isClockRunning, i < n {
            r.clock.t += 1.0 / 60
            r.s.step(to: Date(timeIntervalSinceReferenceDate: r.clock.t))
            out.append(h.oPrime(r.s))
            i += 1
        }
        return out
    }

    @Test(arguments: OSPath.allCases) func theTravelIsInTheRangeWhileHeldAndOnlyThen(path: OSPath) {
        let r = rig(path)
        #expect(!r.s.fingerHolds)
        #expect(abs(h.endO(r.s)) < 1e-9, "at rest the range is the content's own")
        down(r)
        #expect(r.s.fingerHolds)
        #expect(abs(h.endO(r.s) - 176) < 1e-9, "held: E = band")
        drag(r, up: 100)
        let o = h.oPrime(r.s)
        #expect(o > 60 && o <= 100, "1:1 through the travel (hysteresis aside): \(o)")
        drag(r, up: 400)
        #expect(h.oPrime(r.s) > 176, "past E: the rubber band")
        #expect(h.oPrime(r.s) < 176 + 874, "the S6 band is bounded by the viewport")
        lift(r, up: 400)
        #expect(!r.s.fingerHolds)
        #expect(abs(h.endO(r.s)) < 1e-9, "lifted: the range is the content's own again")
    }

    @Test(arguments: OSPath.allCases) func aReleaseInsideTheTravelAlwaysRestsExpanded(path: OSPath) {
        for up in [CGFloat(30), 100, 170] {
            let r = rig(path)
            down(r)
            drag(r, up: up + 10)
            let before = h.oPrime(r.s)
            r.clock.t += 0.3                      // held still: no velocity at the lift
            lift(r, up: up + 10)
            #expect(r.s.isClockRunning, "the spring back runs on the clock")
            let f = frames(r)
            #expect(abs((f.first ?? 0) - before) < before * 0.5 + 1, "no jump at the lift: \(before) -> \(f.first ?? -1)")
            for (a, b) in zip(f, f.dropFirst()) { #expect(b <= a + 0.01, "monotone back to rest (\(a) -> \(b))") }
            #expect(abs(h.oPrime(r.s)) < 0.5, "rests expanded (\(up)): \(h.oPrime(r.s))")
            #expect(r.s.headerGeometry?.progress == 0)
        }
    }

    @Test(arguments: OSPath.allCases) func aFlingUpAndAFullCollapseComeBack(path: OSPath) {
        let r = rig(path)
        down(r)
        drag(r, up: 400, steps: 5, over: 0.08)    // fast: the release has velocity
        lift(r, up: 400)
        _ = frames(r)
        #expect(abs(h.oPrime(r.s)) < 0.5)
        // a full collapse held still
        down(r)
        drag(r, up: 190)
        r.clock.t += 0.3
        #expect(h.oPrime(r.s) > 150)
        lift(r, up: 190)
        _ = frames(r)
        #expect(abs(h.oPrime(r.s)) < 0.5)
    }

    @Test(arguments: OSPath.allCases) func aTapAndACancelClearTheHold(path: OSPath) {
        let r = rig(path)
        down(r)
        r.pan.handle(.touchesEnded(time: r.t))
        #expect(!r.s.fingerHolds)
        down(r)
        drag(r, up: 100)
        r.pan.handle(.cancelled)
        #expect(!r.s.fingerHolds)
        _ = frames(r)
        #expect(abs(h.oPrime(r.s)) < 0.5, "a cancelled drag returns too")
    }

    @Test(arguments: OSPath.allCases) func aCatchOfTheSpringBackContinuesFromWhereItIsDrawn(path: OSPath) {
        let r = rig(path)
        down(r); drag(r, up: 150)
        r.clock.t += 0.3
        lift(r, up: 150)
        for _ in 0..<6 { r.clock.t += 1.0 / 60; r.s.step(to: Date(timeIntervalSinceReferenceDate: r.clock.t)) }
        let drawn = h.oPrime(r.s)
        #expect(drawn > 0.5 && drawn < 150)
        r.pan.handle(.touchDown(location: start, time: r.t, touchCount: 1))
        #expect(r.s.fingerHolds)
        #expect(abs(h.oPrime(r.s) - drawn) < 0.5, "the catch keeps the drawn position")
        r.pan.handle(.touchesEnded(time: r.t))
        _ = frames(r)
        #expect(abs(h.oPrime(r.s)) < 0.5)
    }

    @Test(arguments: OSPath.allCases) func snapHeaderClampsToRestOverFittingContent(path: OSPath) {
        let r = rig(path)
        r.s.snapHeader(to: .collapsed, animated: false)
        #expect(abs(h.oPrime(r.s)) < 0.5, "snapHeader cannot leave it collapsed: \(h.oPrime(r.s))")
        // `.collapse` can: the control of this row
        var c = HeaderFittingScrollStateTests.Config()
        c.fittingScroll = .collapse
        let q = rig(path, c)
        q.s.snapHeader(to: .collapsed, animated: false)
        #expect(abs(h.oPrime(q.s) - 176) < 0.5, "\(h.oPrime(q.s))")
        // while held, the travel is in the range: the same command reaches it
        let held = rig(path)
        down(held)
        held.s.snapHeader(to: .collapsed, animated: false)
        #expect(abs(h.oPrime(held.s) - 176) < 0.5, "held: \(h.oPrime(held.s))")
    }

    /// G0b: UIKit snaps the large title to its nearer end over content that overflows by less than the title's range
    /// (20 and 45 pt over 52, iOS 27 and 17.5): `.expanded` is `.nearestEnd` there.
    @Test(arguments: OSPath.allCases) func overflowByLessThanTheTravelSnapsToTheNearerEnd(path: OSPath) {
        let r = rig(path, content: 538 + 100)     // N = 100 < E = 176
        down(r); drag(r, up: 160)
        #expect(h.oPrime(r.s) > 100, "held: past N, inside E")
        r.clock.t += 0.3
        lift(r, up: 160)
        _ = frames(r)
        #expect(abs(h.oPrime(r.s) - 176) < 0.5, "past the middle: collapsed, as UIKit's title: \(h.oPrime(r.s))")
        down(r); drag(r, up: 40, steps: 6, over: 0.6)
        r.clock.t += 0.3
        lift(r, up: 40)
        _ = frames(r)
        #expect(abs(h.oPrime(r.s)) < 0.5 || abs(h.oPrime(r.s) - 176) < 0.5, "an end: \(h.oPrime(r.s))")
    }

    /// D113 (item 94, option B): over long content (the content's own range is at least the travel) a release inside the
    /// travel settles at the nearer end, as UIKit's large title (G0b: a slow lift 20 pt into a 52 pt range returns to expanded,
    /// 40 pt collapses). The fixture's band is 176 pt, so the middle is 88.
    @Test(arguments: OSPath.allCases, [10, 20, 40, 80, 100, 140, 170] as [CGFloat])
    func longContentSettlesAtTheNearerEndAtASlowRelease(path: OSPath, held: CGFloat) {
        let r = rig(path, content: 3000)
        down(r)
        #expect(HeaderMath.travel(r.s.peek.metrics, zoom: 1)?.binds == false)
        drag(r, up: held, steps: 12, over: 1.2)
        r.clock.t += 0.3
        let heldO = h.oPrime(r.s)               // the pan's slop leaves the header a little short of the finger's travel
        #expect(abs(heldO - held) < 0.1 * held + 1, "held at \(held): \(heldO)")
        lift(r, up: held)
        let fs = frames(r)
        let end = heldO < 88 ? CGFloat(0) : 176
        #expect(abs(h.oPrime(r.s) - end) < 0.5, "\(held): settles at \(end), not where released: \(h.oPrime(r.s))")
        #expect(!fs.isEmpty && fs.count < 120, "\(held): a short settle (\(fs.count) frames)")
        // No 60 Hz step of half the change or more, and no frame past the two ends.
        let from = heldO, change = abs(end - from)
        var prev = from
        for v in fs {
            #expect(abs(v - prev) <= max(0.5 * change, 1), "\(held): one-frame step \(v - prev)")
            #expect(v > -0.5 && v < 176.5, "\(held): inside the travel: \(v)")
            prev = v
        }
    }

    /// A flick whose deceleration would end beyond the travel scrolls on (the projected rest decides, as `.immediately`);
    /// one that would end inside it settles at an end; a flick down to the top rests expanded.
    @Test(arguments: OSPath.allCases) func longContentFlicksAreVelocityAware(path: OSPath) {
        // Fast flick up from the start: carries the header past its travel, the content scrolls on.
        var r = rig(path, content: 3000)
        down(r); drag(r, up: 120, steps: 6, over: 0.06)
        lift(r, up: 120)
        _ = frames(r)
        #expect(h.oPrime(r.s) > 300, "a flick up scrolls on: \(h.oPrime(r.s))")
        // A gentle flick that ends inside the travel: an end.
        r = rig(path, content: 3000)
        down(r); drag(r, up: 40, steps: 6, over: 0.4)
        lift(r, up: 40)
        _ = frames(r)
        let o = h.oPrime(r.s)
        #expect(abs(o) < 0.5 || abs(o - 176) < 0.5 || o > 176, "a gentle flick: an end or beyond: \(o)")
        // A flick down from inside the travel: rests expanded.
        r = rig(path, content: 3000)
        down(r); drag(r, up: 100, steps: 12, over: 1.0)
        r.clock.t += 0.3
        r.pan.handle(.dragChanged(translation: CGSize(width: 0, height: -60), startLocation: start, time: r.t + 0.03))
        r.clock.t += 0.03
        r.pan.handle(.dragChanged(translation: CGSize(width: 0, height: 20), startLocation: start, time: r.t + 0.03))
        r.clock.t += 0.03
        lift(r, up: -20)
        _ = frames(r)
        #expect(abs(h.oPrime(r.s)) < 0.5, "a flick down rests expanded: \(h.oPrime(r.s))")
    }

    /// UIKit's release gate (250 pt/s, G0c): below it nothing decelerates, so the nearer end is judged where the finger left
    /// (a 100 pt/s lift at 64 would project past the middle, 88, and collapse; it returns expanded), above it the projected
    /// rest decides (a 400 pt/s lift at the same place collapses or scrolls on).
    @Test(arguments: OSPath.allCases) func theGateJudgesASlowLiftWhereItLeavesNotWhereItWouldCoast(path: OSPath) {
        var r = rig(path, content: 3000)
        down(r); drag(r, up: 70, steps: 8, over: 0.7)
        let slow = h.oPrime(r.s)
        lift(r, up: 70)
        _ = frames(r)
        #expect(slow > 55 && slow < 80, "held at \(slow)")
        #expect(abs(h.oPrime(r.s)) < 0.5, "a ~100 pt/s lift at \(slow) returns expanded: \(h.oPrime(r.s))")
        r = rig(path, content: 3000)
        down(r); drag(r, up: 70, steps: 8, over: 0.14)
        lift(r, up: 70)
        _ = frames(r)
        #expect(h.oPrime(r.s) > 170, "a ~500 pt/s lift at the same place goes the other way: \(h.oPrime(r.s))")
    }

    /// A slow lift OUTSIDE the band (collapsed, 9 pt past its end) whose natural decay would end inside the band rests at the
    /// nearer end (G0c `slowDown20FromCollapsed`: UIKit 52 pt, the first build rested 4 pt inside the travel).
    @Test(arguments: OSPath.allCases) func aSlowLiftFromOutsideTheBandNeverRestsInsideIt(path: OSPath) {
        let r = rig(path, content: 3000)
        down(r); drag(r, up: 200, steps: 10, over: 0.5)
        r.clock.t += 0.3
        lift(r, up: 200)
        _ = frames(r)
        #expect(abs(h.oPrime(r.s) - 176) < 0.5 || h.oPrime(r.s) > 176, "collapsed: \(h.oPrime(r.s))")
        down(r)
        let from = h.oPrime(r.s)
        r.pan.handle(.dragChanged(translation: CGSize(width: 0, height: 4), startLocation: start, time: r.t + 0.01))
        for i in 1...3 {
            r.clock.t += 0.05
            r.pan.handle(.dragChanged(translation: CGSize(width: 0, height: 4 + 7 * CGFloat(i)), startLocation: start, time: r.t))
        }
        let o = h.oPrime(r.s)
        r.pan.handle(.dragEnded(translation: CGSize(width: 0, height: 25), time: r.t, fallbackVelocity: nil))
        r.pan.handle(.touchesEnded(time: r.t))
        _ = frames(r)
        let end = h.oPrime(r.s)
        #expect(from >= 176 && o < from, "released at \(o), from \(from)")
        #expect(abs(end) < 0.5 || abs(end - 176) < 0.5 || end > 176, "an end, never inside the travel: \(end) (released at \(o))")
    }

    /// Any other `snap:` decides: positions replace the nearer end, `.afterFinishAccelerating` keeps its own rule.
    @Test(arguments: OSPath.allCases) func anExplicitSnapOverridesTheSettleOverLongContent(path: OSPath) {
        var c = HeaderFittingScrollStateTests.Config()
        c.fittingScroll = Self.expanded
        c.snap = .immediately(at: [0, 0.25, 1])      // 0, 44, 176
        var r = rig(path, c, content: 3000)
        down(r); drag(r, up: 60, steps: 12, over: 1.2)
        r.clock.t += 0.3
        lift(r, up: 60)
        _ = frames(r)
        #expect(abs(h.oPrime(r.s) - 44) < 0.5, ".immediately(at:) decides (44, the nearest of 0 / 44 / 176): \(h.oPrime(r.s))")
        c.snap = .afterFinishAccelerating(at: [0, 1])
        r = rig(path, c, content: 3000)
        #expect(HeaderSnapBehavior(state: r.s) == nil, "the other modes do not get the `.disabled` settle")
        c.snap = .disabled
        r = rig(path, c, content: 3000)
        #expect(HeaderSnapBehavior(state: r.s) != nil, "`.disabled` does")
    }

    /// `.nearestEnd`, `.anywhere`, `.bounce` and no header rest where released over long content (D113 changes only `.expanded`).
    @Test(arguments: OSPath.allCases) func theOtherOptionsRestWhereReleasedOverLongContent(path: OSPath) {
        for fs in [ZTronHeaderFittingScroll.collapse, .collapse(rest: .anywhere), .bounce] {
            var c = HeaderFittingScrollStateTests.Config()
            c.fittingScroll = fs
            let r = rig(path, c, content: 3000)
            #expect(HeaderSnapBehavior(state: r.s) == nil, "\(fs.kind): no snap")
            down(r); drag(r, up: 60, steps: 12, over: 1.2)
            r.clock.t += 0.3
            let heldO = h.oPrime(r.s)
            lift(r, up: 60)
            _ = frames(r)
            #expect(abs(h.oPrime(r.s) - heldO) < 1, "\(fs.kind): rests where released: \(h.oPrime(r.s)) from \(heldO)")
        }
    }

    @Test(arguments: OSPath.allCases) func theOtherRestsAndBounceAreUnchanged(path: OSPath) {
        for fs in [ZTronHeaderFittingScroll.collapse, .collapse(rest: .anywhere), .bounce] {
            var c = HeaderFittingScrollStateTests.Config()
            c.fittingScroll = fs
            let r = rig(path, c)
            down(r)
            #expect(r.s.fingerHolds)
            let held = h.endO(r.s)
            lift(r, up: 0)
            #expect(!r.s.fingerHolds)
            #expect(abs(h.endO(r.s) - held) < 1e-9, "\(fs.kind): the lift does not change the range")
        }
    }

    @Test(arguments: OSPath.allCases) func aSwitchToExpandedWhileCollapsedOpensTheHeader(path: OSPath) {
        var c = HeaderFittingScrollStateTests.Config()
        c.fittingScroll = .collapse
        let r = rig(path, c)
        r.s.snapHeader(to: .collapsed, animated: false)
        #expect(abs(h.oPrime(r.s) - 176) < 0.5)
        r.s.headerSpec = HeaderSizing(size: c.size, behavior: c.behavior, collapse: c.collapse, snap: c.snap,
                                      fitting: c.fitting, fittingScroll: Self.expanded)
        r.s.headerSpecChanged()
        _ = frames(r)
        #expect(abs(h.oPrime(r.s)) < 0.5, "the travel left the range: back at rest")
    }

    func switchTo(_ r: Rig, _ c: HeaderFittingScrollStateTests.Config, _ fs: ZTronHeaderFittingScroll) {
        r.s.headerSpec = HeaderSizing(size: c.size, behavior: c.behavior, collapse: c.collapse, snap: c.snap,
                                      fitting: c.fitting, fittingScroll: fs)
        r.s.headerSpecChanged()
    }

    /// A switch to `.expanded` (or away from it) with the content away from rest moves no drawn pixel: while a finger holds
    /// it (the rubber band under `.bounce`), and during the spring-back after the lift.
    @Test(arguments: OSPath.allCases, [ZTronHeaderFittingContent.topAligned, .headerFollows])
    func aSwitchAwayFromRestDrawsTheSamePicture(path: OSPath, fitting: ZTronHeaderFittingContent) {
        for (from, to) in [(ZTronHeaderFittingScroll.bounce, Self.expanded), (Self.expanded, .bounce), (Self.expanded, .collapse),
                           (.collapse, Self.expanded), (.bounce, .collapse)] {
            var c = HeaderFittingScrollStateTests.Config()
            c.fitting = fitting
            c.fittingScroll = from
            let r = rig(path, c)
            down(r); drag(r, up: 120)
            let (o0, h0, p0) = (h.oPrime(r.s), r.s.headerGeometry?.height ?? -1, r.s.peek.presentationOffset.y)
            switchTo(r, c, to)
            #expect(abs(h.oPrime(r.s) - o0) < 0.01 && abs(r.s.peek.presentationOffset.y - p0) < 0.01,
                    "\(fitting) \(from.kind) → \(to.kind) held: the offset is untouched")
            #expect(abs((r.s.headerGeometry?.height ?? -1) - h0) < 0.5,
                    "\(fitting) \(from.kind) → \(to.kind) held: the header keeps its height \(h0) -> \(r.s.headerGeometry?.height ?? -1)")
            r.clock.t += 0.3
            lift(r, up: 120)
            for _ in 0..<5 { r.clock.t += 1.0 / 60; r.s.step(to: Date(timeIntervalSinceReferenceDate: r.clock.t)) }
            let (o1, h1) = (h.oPrime(r.s), r.s.headerGeometry?.height ?? -1)
            let hdr = r.s.peek.metrics.header
            switchTo(r, c, from)
            print("D108 switch \(fitting) \(from.kind) → \(to.kind): o0 \(o0) h0 \(h0); spring-back o1 \(o1) h1 \(h1) latch \(hdr?.keepsBounce ?? false) \(hdr?.keepsLiftConsumed ?? false); after back: o \(h.oPrime(r.s)) h \(r.s.headerGeometry?.height ?? -1) latch \(r.s.peek.metrics.header?.keepsBounce ?? false) \(r.s.peek.metrics.header?.keepsLiftConsumed ?? false)")
            #expect(abs(h.oPrime(r.s) - o1) < 0.01, "\(fitting) \(to.kind) → \(from.kind) released: the offset is untouched")
            #expect(abs((r.s.headerGeometry?.height ?? -1) - h1) < 0.5,
                    "\(fitting) \(to.kind) → \(from.kind) in the spring-back: the header keeps its height \(h1) -> \(r.s.headerGeometry?.height ?? -1)")
        }
    }

    /// A refresh hold (the `.uikit` hold above the content): the rest is `o′ = −hold`; a drag up from there collapses 1:1
    /// through the travel and the release springs back to the hold's rest, indicator shown again.
    @Test(arguments: OSPath.allCases, [ZTronHeaderFittingContent.topAligned, .headerFollows])
    func aRefreshHoldIsTheRestOfTheSpringBack(path: OSPath, fitting: ZTronHeaderFittingContent) {
        var c = HeaderFittingScrollStateTests.Config()
        c.fitting = fitting
        c.fittingScroll = Self.expanded
        let r = rig(path, c)
        r.s.setRefreshHold(EdgeInsets(top: 60, leading: 0, bottom: 0, trailing: 0), followsOffset: false)
        h.scrollTo(oPrime: -60, r.s)
        down(r)
        #expect(r.s.fingerHolds)
        drag(r, up: 150)
        #expect(h.oPrime(r.s) > 40, "collapsing from the hold's rest: \(h.oPrime(r.s))")
        r.clock.t += 0.3
        lift(r, up: 150)
        _ = frames(r)
        #expect(abs(h.oPrime(r.s) + 60) < 0.5, "back at the hold's rest: \(h.oPrime(r.s))")
        // the hold ends while the finger holds the header collapsed: the release springs to the new rest
        down(r)
        drag(r, up: 150)
        r.s.setRefreshHold(EdgeInsets(), followsOffset: true)
        r.clock.t += 0.3
        lift(r, up: 150)
        _ = frames(r)
        #expect(abs(h.oPrime(r.s)) < 0.5, "the new rest: \(h.oPrime(r.s))")
    }

    /// `pull: .stretch`: the same release.
    @Test(arguments: OSPath.allCases) func aStretchHeaderSpringsBackToo(path: OSPath) {
        var c = HeaderFittingScrollStateTests.Config()
        c.fitting = .headerFollows
        c.behavior = .stretch
        c.fittingScroll = Self.expanded
        let r = rig(path, c)
        down(r); drag(r, up: 200)
        r.clock.t += 0.3
        lift(r, up: 200)
        _ = frames(r)
        #expect(abs(h.oPrime(r.s)) < 0.5, "rests expanded: \(h.oPrime(r.s))")
        #expect(r.s.headerGeometry?.progress == 0)
    }

    /// An inert header (without a band) and a banner (no vertical axis): `.expanded` = `.bounce`.
    @Test(arguments: OSPath.allCases) func inertWithoutABandOrAnAxis(path: OSPath) {
        var c = HeaderFittingScrollStateTests.Config()
        c.fittingScroll = Self.expanded
        c.size = .fixed(min: 240, max: 240)
        let r = rig(path, c)
        down(r)
        #expect(HeaderMath.reach(r.s.peek.metrics) == nil, "no band: no travel")
        #expect(h.endO(r.s) == 0)
        lift(r, up: 0)
        let b = rig(path, nil)
        let (s, _) = h.make(path, HeaderFittingScrollStateTests.Config(fittingScroll: Self.expanded), axes: .horizontal)
        #expect(HeaderMath.reach(s.peek.metrics) == nil, "a banner: no travel")
        _ = b
    }
}
