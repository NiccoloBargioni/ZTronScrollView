import Foundation
import SwiftUI
import Testing
import ZTronScrollPhysics
import ScrollArbitration
@testable import ZTronScrollView

/// Nested ZTronScrollView arbitration (docs/design/NESTED-arbitration.md §1 table, §3, resolutions R1–R7): an outer
/// coordinator (container role, its internal `NestedScrollArbiter`) and an inner coordinator (participant) driven by
/// the same scripted touch, on both OS paths.
@MainActor
@Suite(.serialized)
struct NestedArbitrationTests {
    final class Clock { var t: TimeInterval = 100 }

    @MainActor struct Side {
        let state: ZTronScrollState
        let coord: PanCoordinator
        let delegate: ZoomDelegate
        var offset: CGPoint { state.peek.presentationOffset }
        var zoom: CGFloat { state.peek.presentationZoom }
        var dragged: Bool { delegate.log.contains("willBeginDragging") }
        /// Effects other than the question itself: a loser must have none for the whole sequence.
        var movementEffects: [PanEffect] {
            coord.effectsLog.filter { if case .askOwner = $0 { return false } else { return true } }
        }
        func clearLogs() { delegate.log.removeAll(); coord.effectsLog.removeAll() }
    }

    @MainActor struct Rig {
        let outer: Side
        let inner: Side
        let clock: Clock
        var arbiter: NestedScrollArbiter { outer.coord.nestedArbiter }
        var now: TimeInterval {
            get { clock.t }
            nonmutating set { clock.t = newValue }
        }
        func tick() {
            now += 1.0 / 60
            outer.state.step(to: Date(timeIntervalSinceReferenceDate: now))
            inner.state.step(to: Date(timeIntervalSinceReferenceDate: now))
        }
        /// Log entries of a sequence (not registration bookkeeping).
        var sequenceEntries: Int {
            arbiter.log.filter {
                switch $0 {
                case .register, .update, .unregister: return false
                default: return true
                }
            }.count
        }
        var decisions: Int {
            arbiter.log.filter {
                if case let .owner(_, _, _, _, _, _, _, _, decided, _) = $0 { return decided }
                return false
            }.count
        }
        func clearLogs() { outer.clearLogs(); inner.clearLogs() }
    }

    enum Order { case innerFirst, outerFirst }

    let viewport = CGSize(width: 100, height: 200)

    func makeSide(_ path: OSPath, axes: Axis.Set, content: CGSize, offset: CGPoint, zoom: CGFloat = 1,
                  limits: ClosedRange<CGFloat> = 1...1, paging: Bool = false, clock: Clock) -> Side {
        let s = makeState(path)
        let d = ZoomDelegate()
        s.delegate = d
        s.now = { clock.t }
        s.isPagingEnabled = paging
        s.zoomLimits = ZoomLimits(min: .absolute(limits.lowerBound), max: .absolute(limits.upperBound))
        s.setMetrics(ScrollMetrics(viewportSize: viewport, contentSize: content, displayScale: 2))
        s.track(offset: offset, zoom: zoom)
        d.log.removeAll()
        let c = withOSPath(path) { PanCoordinator(state: s, axes: axes) }
        c.pinch.centroidSource = .spatial
        return Side(state: s, coord: c, delegate: d)
    }

    /// Outer: horizontal pager, three 100 pt pages. Inner: two-axis zoomer (1…4) registered as page 0 in the outer's
    /// content space. Inner content 100x200 fits the viewport at zoom 1; at zoom 2 it pans in x 0…100, y 0…200.
    func make(_ path: OSPath, policy: ZTronNestedScrollPolicy = .automatic, outerAxes: Axis.Set = .horizontal,
              outerContent: CGSize = CGSize(width: 300, height: 200), outerOffset: CGPoint = .zero,
              outerZoom: CGFloat = 1, outerLimits: ClosedRange<CGFloat> = 1...1, outerPaging: Bool = true,
              innerAxes: Axis.Set = [.horizontal, .vertical], innerContent: CGSize = CGSize(width: 100, height: 200),
              innerOffset: CGPoint = .zero, innerZoom: CGFloat = 1, innerLimits: ClosedRange<CGFloat> = 1...4,
              innerFrame: CGRect = CGRect(x: 0, y: 0, width: 100, height: 200)) -> Rig {
        let clock = Clock()
        let outer = makeSide(path, axes: outerAxes, content: outerContent, offset: outerOffset, zoom: outerZoom,
                             limits: outerLimits, paging: outerPaging, clock: clock)
        let inner = makeSide(path, axes: innerAxes, content: innerContent, offset: innerOffset, zoom: innerZoom,
                             limits: innerLimits, clock: clock)
        inner.coord.setArbiter(outer.coord.nestedArbiter, policy: policy)
        inner.coord.participant?.register(frame: innerFrame)
        let r = Rig(outer: outer, inner: inner, clock: clock)
        r.clearLogs()
        return r
    }

    func deliver(_ r: Rig, _ event: PanEvent, order: Order) {
        switch order {
        case .innerFirst: r.inner.coord.handle(event); r.outer.coord.handle(event)
        case .outerFirst: r.outer.coord.handle(event); r.inner.coord.handle(event)
        }
    }

    let start = CGPoint(x: 50, y: 100)

    /// One touch seen by both views: down, recognition sample, a second sample, lift.
    func swipe(_ r: Rig, dx: CGFloat, dy: CGFloat, order: Order = .innerFirst, end: Bool = true) {
        deliver(r, .touchDown(location: start, time: r.now, touchCount: 1), order: order)
        r.now += 0.02
        deliver(r, .dragChanged(translation: CGSize(width: dx, height: dy), startLocation: start, time: r.now), order: order)
        r.now += 0.016
        deliver(r, .dragChanged(translation: CGSize(width: dx * 1.5, height: dy * 1.5), startLocation: start, time: r.now),
                order: order)
        r.tick()
        if end { lift(r, dx: dx * 1.5, dy: dy * 1.5, order: order) }
    }

    func lift(_ r: Rig, dx: CGFloat, dy: CGFloat, order: Order = .innerFirst) {
        r.now += 0.016
        deliver(r, .dragEnded(translation: CGSize(width: dx, height: dy), time: r.now, fallbackVelocity: nil), order: order)
        deliver(r, .touchesEnded(time: r.now), order: order)
    }

    /// Eight accelerating samples then a lift: the side that follows decelerates afterwards.
    func fling(_ r: Rig, dx: CGFloat, dy: CGFloat, order: Order = .innerFirst) {
        deliver(r, .touchDown(location: start, time: r.now, touchCount: 1), order: order)
        for i in 1...8 {
            r.now += 0.015
            deliver(r, .dragChanged(translation: CGSize(width: dx * CGFloat(i), height: dy * CGFloat(i)),
                                    startLocation: start, time: r.now), order: order)
            r.outer.state.step(to: Date(timeIntervalSinceReferenceDate: r.now))
            r.inner.state.step(to: Date(timeIntervalSinceReferenceDate: r.now))
        }
        lift(r, dx: dx * 8, dy: dy * 8, order: order)
    }

    func expectLoser(_ s: Side, offset: CGPoint, zoom: CGFloat = 1, _ comment: Comment? = nil) {
        #expect(s.movementEffects.isEmpty, comment)
        #expect(s.delegate.log.isEmpty, comment)
        #expect(s.offset == offset && s.zoom == zoom, comment)
        #expect(!s.state.isTracking && !s.state.isDragging && !s.state.isDecelerating, comment)
    }

    // MARK: §1 table under .automatic (= .innerWhileScrollable)

    @Test(arguments: OSPath.allCases, [Order.innerFirst, .outerFirst]) func zoom1FitsHorizontalPages(path: OSPath, order: Order) {
        let r = make(path)
        swipe(r, dx: -40, dy: 0, order: order)
        #expect(r.outer.dragged && r.outer.offset.x > 0)
        expectLoser(r.inner, offset: .zero)
        #expect(r.decisions == 1 && r.arbiter.currentOwner == nil && !r.arbiter.isSequenceActive)
    }

    @Test(arguments: OSPath.allCases, [Order.innerFirst, .outerFirst]) func zoom1TallVerticalScrollsInner(path: OSPath, order: Order) {
        let r = make(path, innerContent: CGSize(width: 100, height: 600), innerOffset: CGPoint(x: 0, y: 200))
        swipe(r, dx: 0, dy: -40, order: order)                                   // rule 1
        #expect(r.inner.dragged && r.inner.offset.y > 200)
        expectLoser(r.outer, offset: .zero)
        #expect(r.decisions == 1)
    }

    @Test(arguments: OSPath.allCases, [Order.innerFirst, .outerFirst]) func zoomedMidPansInner(path: OSPath, order: Order) {
        let r = make(path, innerOffset: CGPoint(x: 50, y: 100), innerZoom: 2)
        swipe(r, dx: -40, dy: 0, order: order)                                   // rule 5
        #expect(r.inner.dragged && r.inner.offset.x > 50)
        expectLoser(r.outer, offset: .zero)
        #expect(r.decisions == 1)
    }

    @Test(arguments: OSPath.allCases, [Order.innerFirst, .outerFirst]) func zoomedAtEdgePagesUnderAutomatic(path: OSPath, order: Order) {
        let r = make(path, innerOffset: CGPoint(x: 100, y: 100), innerZoom: 2)   // x at its max: cannot follow left
        swipe(r, dx: -40, dy: 0, order: order)                                   // rule 5 fails -> 6
        #expect(r.outer.dragged && r.outer.offset.x > 0)
        expectLoser(r.inner, offset: CGPoint(x: 100, y: 100), zoom: 2)
        #expect(r.decisions == 1)
    }

    @Test(arguments: OSPath.allCases) func twoFingersNeverPage(path: OSPath) {
        let r = make(path)
        // A two-finger touch-down is a pinch: the outer's pan ignores the sequence and never asks.
        deliver(r, .touchDown(location: start, time: r.now, touchCount: 2), order: .outerFirst)
        #expect(r.outer.movementEffects.isEmpty)
        // Rule 2 for a container asking first: the inner zooms, so two fingers are its (the M3 placeholder said no).
        #expect(r.inner.coord.participant!.isZoomEnabled)
        #expect(r.arbiter.containerOwner(ofDragFrom: start, translation: CGSize(width: 40, height: 0), touchCount: 2) == .participant)
        deliver(r, .touchesEnded(time: r.now), order: .outerFirst)
        #expect(!r.arbiter.isSequenceActive)
        let fixed = make(path, innerLimits: 1...1)
        #expect(!fixed.inner.coord.participant!.isZoomEnabled)
        #expect(fixed.arbiter.containerOwner(ofDragFrom: start, translation: CGSize(width: 40, height: 0), touchCount: 2) == .container)
    }

    @Test(arguments: OSPath.allCases, [Order.innerFirst, .outerFirst]) func innerDeceleratingKeepsTheCatch(path: OSPath, order: Order) {
        // Tall content fits horizontally: a horizontal swipe would page, but the inner is flinging (rule 3).
        let r = make(path, innerContent: CGSize(width: 100, height: 600), innerOffset: CGPoint(x: 0, y: 200))
        fling(r, dx: 0, dy: -15, order: order)
        #expect(r.inner.state.isDecelerating)
        r.clearLogs()
        r.now += 0.1
        let y0 = r.inner.offset.y
        swipe(r, dx: -40, dy: 0, order: order)
        #expect(r.inner.coord.effectsLog.contains(.catchMotion) && r.inner.coord.effectsLog.contains(.beginDragging))
        #expect(r.inner.offset.y >= y0)
        expectLoser(r.outer, offset: .zero)
        #expect(r.decisions == 1)
    }

    @Test(arguments: OSPath.allCases, [Order.innerFirst, .outerFirst]) func outerSettlingKeepsTheSwipe(path: OSPath, order: Order) {
        // The inner is zoomed mid (it could follow), but the outer is still settling a page (rule 4).
        let r = make(path, innerOffset: CGPoint(x: 50, y: 100), innerZoom: 2)
        fling(r, dx: -15, dy: 0, order: order)                                   // zoom 2 mid: the inner takes this one
        #expect(r.inner.state.isDecelerating || r.inner.state.phase == .animating)
        // Park the inner, then fling the outer itself: at zoom 1 the content fits, so the outer pages.
        r.inner.state.stopScrollingAndZooming()
        r.inner.state.track(offset: .zero, zoom: 1)
        r.now += 0.5
        fling(r, dx: -15, dy: 0, order: order)
        #expect(r.outer.state.isDecelerating || r.outer.state.phase == .animating, "outer settles \(r.outer.state.phase)")
        r.inner.state.track(offset: CGPoint(x: 50, y: 100), zoom: 2)
        r.clearLogs()
        r.now += 0.05
        let x0 = r.outer.offset.x
        swipe(r, dx: -40, dy: 0, order: order)
        #expect(r.outer.coord.effectsLog.contains(.catchMotion) && r.outer.dragged)
        #expect(r.outer.offset.x >= x0)
        expectLoser(r.inner, offset: CGPoint(x: 50, y: 100), zoom: 2)
        #expect(r.decisions == 1)
    }

    // MARK: §1 table under .innerWhenZoomed

    @Test(arguments: OSPath.allCases, [Order.innerFirst, .outerFirst]) func innerWhenZoomedTable(path: OSPath, order: Order) {
        // zoom 1, fits, horizontal -> outer pages.
        var r = make(path, policy: .innerWhenZoomed)
        swipe(r, dx: -40, dy: 0, order: order)
        #expect(r.outer.dragged && r.outer.offset.x > 0)
        expectLoser(r.inner, offset: .zero)
        #expect(r.decisions == 1)
        // zoom 1, tall content, vertical -> inner (rule 1 is the arbiter's, not the policy's).
        r = make(path, policy: .innerWhenZoomed, innerContent: CGSize(width: 100, height: 600), innerOffset: CGPoint(x: 0, y: 200))
        swipe(r, dx: 0, dy: -40, order: order)
        #expect(r.inner.dragged && r.inner.offset.y > 200)
        expectLoser(r.outer, offset: .zero)
        // zoom 2 mid, horizontal -> inner pans.
        r = make(path, policy: .innerWhenZoomed, innerOffset: CGPoint(x: 50, y: 100), innerZoom: 2)
        swipe(r, dx: -40, dy: 0, order: order)
        #expect(r.inner.dragged && r.inner.offset.x > 50)
        expectLoser(r.outer, offset: .zero)
        // zoom 2 AT the edge, horizontal -> inner rubber-bands, the outer stays (the user's literal rule, R2).
        r = make(path, policy: .innerWhenZoomed, innerOffset: CGPoint(x: 100, y: 100), innerZoom: 2)
        swipe(r, dx: -40, dy: 0, order: order, end: false)
        #expect(r.inner.dragged && r.inner.offset.x > 100, "rubber band \(r.inner.offset)")
        expectLoser(r.outer, offset: .zero)
        #expect(r.decisions == 1)
        lift(r, dx: -60, dy: 0, order: order)
        // Settled a hair above the minimum counts as not zoomed.
        r = make(path, policy: .innerWhenZoomed, innerOffset: .zero, innerZoom: 1.0005)
        swipe(r, dx: -40, dy: 0, order: order)
        #expect(r.outer.dragged)
        #expect(r.inner.movementEffects.isEmpty)
    }

    // MARK: .inner / .outer / .independent / .custom

    @Test(arguments: OSPath.allCases) func innerPolicyNeverPages(path: OSPath) {
        let r = make(path, policy: .inner)                                       // zoom 1, fits: would page
        swipe(r, dx: -40, dy: 0)
        expectLoser(r.outer, offset: .zero)
        #expect(r.inner.coord.effectsLog.contains(.beginDragging))
        #expect(r.arbiter.log.contains {
            if case let .owner(_, _, _, _, _, _, _, _, decided, result) = $0 { return decided && result == .participant }
            return false
        })
    }

    @Test(arguments: OSPath.allCases) func outerPolicyNeverPans(path: OSPath) {
        let r = make(path, policy: .outer, innerOffset: CGPoint(x: 50, y: 100), innerZoom: 2)   // could follow
        swipe(r, dx: -40, dy: 0)
        #expect(r.outer.dragged && r.outer.offset.x > 0)
        expectLoser(r.inner, offset: CGPoint(x: 50, y: 100), zoom: 2)
        // Off-axis swipes and pinches stay inside (rules 1–2 are not the policy's).
        let v = make(path, policy: .outer, innerOffset: CGPoint(x: 50, y: 100), innerZoom: 2)
        swipe(v, dx: 0, dy: -40)
        #expect(v.inner.dragged)
        expectLoser(v.outer, offset: .zero)
    }

    @Test(arguments: OSPath.allCases) func independentIsTodaysBehaviour(path: OSPath) {
        let r = make(path, policy: .independent, innerOffset: CGPoint(x: 50, y: 100), innerZoom: 2)
        #expect(r.inner.coord.participant == nil && !r.arbiter.hasParticipants)
        #expect(!r.outer.coord.environment().isContainer && !r.inner.coord.environment().hasArbiter)
        swipe(r, dx: -40, dy: 0)
        #expect(r.outer.dragged && r.outer.offset.x > 0)
        #expect(r.inner.dragged && r.inner.offset.x > 50)
        #expect(r.arbiter.log.isEmpty)
        // Tracking begins at touch-down again, as without any arbiter.
        #expect(r.outer.coord.effectsLog.first == .beginTracking && r.inner.coord.effectsLog.first == .beginTracking)
    }

    /// Review finding (N-a polish): `.independent` opts out of the nested container only. Toward an external
    /// ScrollArbitration arbiter (a ZTronPages pager) the view still registers and answers like `.automatic`.
    @Test(arguments: OSPath.allCases) func independentStillJoinsAnExternalArbiter(path: OSPath) {
        let clock = Clock()
        let side = makeSide(path, axes: [.horizontal, .vertical], content: CGSize(width: 100, height: 200),
                            offset: .zero, limits: 1...4, clock: clock)
        let pager = ReferenceScrollArbiter(pagingAxis: .horizontal, coordinateSpaceName: "pager")
        side.coord.setArbiter(pager, policy: .independent)
        #expect(side.coord.participant != nil && side.coord.participant?.arbiter === pager)
        side.coord.participant?.register(frame: CGRect(x: 0, y: 0, width: 100, height: 200))
        #expect(pager.participant(at: CGPoint(x: 50, y: 100)) != nil && side.coord.environment().hasArbiter)
        // Zoom 1, fits: the pager takes the swipe; the view ignores the sequence.
        pager.beginSequence()
        side.coord.handle(.touchDown(location: start, time: clock.t, touchCount: 1))
        side.coord.handle(.dragChanged(translation: CGSize(width: -40, height: 0), startLocation: start, time: clock.t))
        #expect(pager.currentOwner == .container && !side.coord.effectsLog.contains(.beginDragging))
        side.coord.handle(.dragEnded(translation: CGSize(width: -40, height: 0), time: clock.t, fallbackVelocity: nil))
        side.coord.handle(.touchesEnded(time: clock.t))
        pager.endSequence()
        // Switching to the nested container with the same policy drops the participant (today's behaviour).
        let outer = makeSide(path, axes: .horizontal, content: CGSize(width: 300, height: 200), offset: .zero,
                             paging: true, clock: clock)
        side.coord.setArbiter(outer.coord.nestedArbiter, policy: .independent)
        #expect(side.coord.participant == nil && pager.participant(at: CGPoint(x: 50, y: 100)) == nil)
        #expect(!outer.coord.nestedArbiter.hasParticipants)
        // And back to the pager: registered again.
        side.coord.setArbiter(pager, policy: .independent)
        #expect(side.coord.participant?.arbiter === pager)
    }

    @Test(arguments: OSPath.allCases) func customSeesColdGeometryAndDecides(path: OSPath) {
        @MainActor final class Seen { var contexts: [(tracked: Bool, canFollow: Bool, direction: FingerDirection, min: CGFloat, zoom: CGFloat, offset: CGPoint)] = [] }
        let seen = Seen()
        let policy = ZTronNestedScrollPolicy.custom { ctx in
            seen.contexts.append((ctx.geometry.isTracked, ctx.canFollow, ctx.fingerDirection, ctx.minimumZoomScale,
                                  ctx.geometry.zoomScale, ctx.geometry.contentOffset))
            return .outer
        }
        let r = make(path, policy: policy, innerOffset: CGPoint(x: 50, y: 100), innerZoom: 2)   // could follow
        swipe(r, dx: -40, dy: 0)
        // The context's geometry is the non-tracked `peekGeometry()` (no SwiftUI view exists in this rig, so render
        // counters would be vacuous here; `isTracked == false` is what keeps a body from observing the read).
        #expect(seen.contexts.count == 1)
        if let c = seen.contexts.first {
            #expect(!c.tracked && c.canFollow && c.direction == .left && c.min == 1 && c.zoom == 2
                    && c.offset == CGPoint(x: 50, y: 100))
        }
        #expect(r.outer.dragged && r.outer.offset.x > 0)
        expectLoser(r.inner, offset: CGPoint(x: 50, y: 100), zoom: 2)
        // The other answer.
        let keep = make(path, policy: .custom { _ in .inner })
        swipe(keep, dx: -40, dy: 0)
        expectLoser(keep.outer, offset: .zero)
        #expect(keep.inner.coord.effectsLog.contains(.beginDragging))
    }

    // MARK: pinch while the outer owns the drag (M4 R5)

    @Test(arguments: OSPath.allCases) func pinchDuringOuterOwnedDrag(path: OSPath) {
        let r = make(path)                                                      // zoom 1, fits: the outer pages
        swipe(r, dx: -40, dy: 0, end: false)
        #expect(r.outer.dragged && r.inner.movementEffects.isEmpty)
        // Second finger: the outer's DragGesture dies (R1) -> its sequence releases; the inner pinches.
        let c = CGPoint(x: 50, y: 100)
        r.inner.coord.handlePinch(.fingerCountChanged(count: 2, remaining: c, time: r.now))
        r.outer.coord.cancelIfActive()
        r.inner.coord.handlePinch(.began(centroid: c, time: r.now))        // the magnify gesture begins (adapter)
        r.inner.coord.handlePinch(.changed(magnification: 1.5, centroid: c, time: r.now))
        r.tick()
        #expect(r.inner.zoom > 1.4, "inner zoom \(r.inner.zoom)")
        #expect(!r.outer.state.isDragging && r.outer.delegate.log.contains { $0.hasPrefix("didEndDragging") })
        #expect(!r.arbiter.isSequenceActive)
        r.inner.coord.handlePinch(.ended(time: r.now))
        r.inner.coord.handlePinch(.fingerCountChanged(count: 0, remaining: nil, time: r.now))
        deliver(r, .touchesEnded(time: r.now), order: .innerFirst)
        #expect(!r.inner.coord.isSequenceActive && !r.outer.coord.isSequenceActive)
        // The next swipe decides afresh.
        r.clearLogs()
        swipe(r, dx: -40, dy: 0)
        #expect(r.decisions == 1)
    }

    // MARK: item 131 (D120): rule 1 is UIKit's race between the two pans

    /// The first sample of a straight drag `degrees` above the horizontal, `length` pt long, to the left and up.
    func diagonal(_ degrees: Double, _ length: Double) -> (dx: CGFloat, dy: CGFloat) {
        let r = degrees * .pi / 180
        return (CGFloat(-length * cos(r)), CGFloat(-length * sin(r)))
    }

    /// Page 0 of the pager is a vertical list (tall, mid-content): it moves across the pager's axis only.
    func listInPager(_ path: OSPath) -> Rig {
        make(path, innerAxes: .vertical, innerContent: CGSize(width: 100, height: 600), innerOffset: CGPoint(x: 0, y: 200),
             innerLimits: 1...1)
    }

    /// The static off-axis tolerance (45°, 45° itself off-axis: UIKit's tie is the inner's).
    static let slow = 45 - NestedScrollArbiter.OffAxisRule.tieMargin

    /// Rule 1's tolerance in the sequence's deciding input.
    func decidedTolerance(_ r: Rig) -> Double? {
        for entry in r.arbiter.log {
            if case let .owner(_, _, _, _, _, _, _, input, true, _) = entry { return input?.directionTolerance }
        }
        return nil
    }

    /// A slow drag: ZTron decides on the first sample past its 10 pt, where neither component has reached UIKit's 10 pt
    /// hysteresis, so neither native pan has begun; the one that will is the one whose axis the drag is closer to. Below 45°
    /// the pager takes it (34° natively on four OSes: item 131), from 45° the list (45° itself: both cross in one sample,
    /// a tie, the list's natively on 17.5 / 18.5 / 27.0).
    @Test(arguments: OSPath.allCases, [Order.innerFirst, .outerFirst])
    func slowDiagonalGoesToTheAxisItIsCloserTo(path: OSPath, order: Order) {
        for (degrees, listTakes) in [(15.0, false), (30, false), (34, false), (44, false), (45, true), (46, true), (60, true)] {
            let r = listInPager(path)
            let d = diagonal(degrees, 11)
            swipe(r, dx: d.dx, dy: d.dy, order: order)
            if listTakes {
                #expect(r.inner.dragged && r.inner.offset.y > 200, "\(degrees)°")
                expectLoser(r.outer, offset: .zero, "\(degrees)°")
            } else {
                #expect(r.outer.dragged && r.outer.offset.x > 0, "\(degrees)°")
                expectLoser(r.inner, offset: CGPoint(x: 0, y: 200), "\(degrees)°")
            }
            #expect(decidedTolerance(r) == Self.slow && r.decisions == 1, "\(degrees)°")
        }
    }

    /// A fast drag: a first sample 10 pt or more across the pager's axis has begun the list's pan natively, alone or in a tie
    /// with the pager's, when the list's cone (this OS's `innerCone`) holds the drag; a tie goes to the inner (deeper)
    /// recognizer. Less than 10 pt across, the pager's pan began first.
    @Test(arguments: OSPath.allCases, [Order.innerFirst, .outerFirst])
    func fastFirstSampleAcrossTheHysteresisIsTheInnersInItsCone(path: OSPath, order: Order) {
        let tie = 90 - NestedScrollArbiter.OffAxisRule.innerCone(osMajor: ZTronDragPathSelector.osMajor)
        for degrees in [10.0, 14, 15, 20, 25, 29, 31, 34, 40, 60] {
            let r = listInPager(path)
            let d = diagonal(degrees, 40)                                        // 2500 pt/s at 60 Hz
            let across = abs(d.dy) >= 10
            let listTakes = across ? degrees > tie : degrees > 45
            swipe(r, dx: d.dx, dy: d.dy, order: order)
            if listTakes {
                #expect(r.inner.dragged && r.inner.offset.y > 200, "\(degrees)°")
                expectLoser(r.outer, offset: .zero, "\(degrees)°")
            } else {
                #expect(r.outer.dragged && r.outer.offset.x > 0, "\(degrees)°")
                expectLoser(r.inner, offset: CGPoint(x: 0, y: 200), "\(degrees)°")
            }
            #expect(decidedTolerance(r) == (across ? min(45, tie) : Self.slow), "\(degrees)°")
        }
    }

    /// A two-axis inner (a zoomed image) scrolls in every direction: no cone, a fast tie is its own at any angle, also at its
    /// edge along the pager's axis, where a slow drag closer to that axis pages (rule 5).
    @Test(arguments: OSPath.allCases, [Order.innerFirst, .outerFirst])
    func aTwoAxisInnerHasNoCone(path: OSPath, order: Order) {
        var r = make(path, innerOffset: CGPoint(x: 100, y: 100), innerZoom: 2)   // x at its max: cannot follow left
        var d = diagonal(20, 40)                                                   // first sample (37.6, 13.7): a tie
        swipe(r, dx: d.dx, dy: d.dy, order: order)
        #expect(r.inner.dragged && decidedTolerance(r) == 0)
        expectLoser(r.outer, offset: .zero)
        r = make(path, innerOffset: CGPoint(x: 100, y: 100), innerZoom: 2)
        d = diagonal(20, 11)                                                       // slow: closer to the pager's axis
        swipe(r, dx: d.dx, dy: d.dy, order: order)
        #expect(r.outer.dragged && r.outer.offset.x > 0 && decidedTolerance(r) == Self.slow)
        expectLoser(r.inner, offset: CGPoint(x: 100, y: 100), zoom: 2)
    }

    /// A view whose pan cannot begin across the outer's axis (a 1× zoomer whose content fits, `.automatic` bounces) never
    /// takes a swipe by rule 1: natively only the pager's pan can begin (a `UIScrollView` at its minimum zoom), so a steep
    /// diagonal pages, slow or fast. Rules 2–6 still run (rule 5: the zoomer cannot follow).
    @Test(arguments: OSPath.allCases, [Order.innerFirst, .outerFirst])
    func aViewThatCannotMoveAcrossNeverTakesRuleOne(path: OSPath, order: Order) {
        for (degrees, length) in [(34.0, 11.0), (60, 11), (34, 40), (60, 40)] {
            let r = make(path)
            #expect(!r.inner.coord.canMoveForArbitration(along: .vertical) && !r.inner.coord.canMoveForArbitration(along: .horizontal))
            let d = diagonal(degrees, length)
            swipe(r, dx: d.dx, dy: d.dy, order: order)
            #expect(r.outer.dragged && r.outer.offset.x > 0, "\(degrees)° \(length) pt")
            expectLoser(r.inner, offset: .zero, "\(degrees)° \(length) pt")
            #expect(decidedTolerance(r) == 90, "\(degrees)° \(length) pt")
        }
        // Zoomed, the same view moves across: a steep diagonal is its own again.
        let r = make(path, innerOffset: CGPoint(x: 50, y: 100), innerZoom: 2)
        #expect(r.inner.coord.canMoveForArbitration(along: .vertical))
        let d = diagonal(60, 11)
        swipe(r, dx: d.dx, dy: d.dy, order: order)
        #expect(r.inner.dragged)
        expectLoser(r.outer, offset: .zero)
    }

    /// The mirror: a horizontal carousel in a vertical outer. 34° off the outer's axis, slow, scrolls the outer; 50° the carousel.
    @Test(arguments: OSPath.allCases, [Order.innerFirst, .outerFirst])
    func carouselInAVerticalOuterIsTheMirror(path: OSPath, order: Order) {
        func rig() -> Rig {
            make(path, outerAxes: .vertical, outerContent: CGSize(width: 100, height: 600), outerOffset: CGPoint(x: 0, y: 200),
                 outerPaging: false, innerAxes: .horizontal, innerContent: CGSize(width: 300, height: 200),
                 innerOffset: CGPoint(x: 100, y: 0), innerLimits: 1...1, innerFrame: CGRect(x: 0, y: 200, width: 100, height: 200))
        }
        var r = rig()
        var d = diagonal(90 - 34, 11)
        swipe(r, dx: d.dx, dy: d.dy, order: order)
        #expect(r.outer.dragged && r.outer.offset.y > 200)
        expectLoser(r.inner, offset: CGPoint(x: 100, y: 0))
        r = rig()
        d = diagonal(90 - 50, 11)
        swipe(r, dx: d.dx, dy: d.dy, order: order)
        #expect(r.inner.dragged && r.inner.offset.x > 100)
        expectLoser(r.outer, offset: CGPoint(x: 0, y: 200))
        #expect(decidedTolerance(r) == Self.slow)
    }

    /// Same axis (a vertical list in a vertical outer): both pans begin on the same vertical travel, so the horizontal part of
    /// a diagonal never decides (rule 1 off: the list cannot move across): at the list's top a finger going down and sideways
    /// is the outer's, as a vertical one is (rule 5 fails), and mid-list it is the list's.
    @Test(arguments: OSPath.allCases, [Order.innerFirst, .outerFirst])
    func sameAxisDiagonalFollowsItsVerticalPart(path: OSPath, order: Order) {
        func rig(_ innerOffset: CGPoint) -> Rig {
            make(path, outerAxes: .vertical, outerContent: CGSize(width: 100, height: 600), outerOffset: CGPoint(x: 0, y: 200),
                 outerPaging: false, innerAxes: .vertical, innerContent: CGSize(width: 100, height: 600), innerOffset: innerOffset,
                 innerLimits: 1...1, innerFrame: CGRect(x: 0, y: 200, width: 100, height: 200))
        }
        var r = rig(.zero)
        swipe(r, dx: -34.6, dy: 20, order: order)                                // 60° off the vertical, down and left
        #expect(r.outer.dragged && r.outer.offset.y < 200)
        expectLoser(r.inner, offset: .zero)
        #expect(decidedTolerance(r) == 90)
        r = rig(CGPoint(x: 0, y: 200))
        swipe(r, dx: -34.6, dy: 20, order: order)
        #expect(r.inner.dragged && r.inner.offset.y < 200)
        expectLoser(r.outer, offset: CGPoint(x: 0, y: 200))
    }

    /// D60's UIKit pan asks with its direction, which can be a velocity: the angle alone decides (45°), never the sample test.
    @Test(arguments: OSPath.allCases) func aUIKitPanHeadingDecidesByTheAngleOnly(path: OSPath) {
        let r = listInPager(path)
        r.inner.coord.dragPath = .uikitPan
        let d = diagonal(34, 40)                                                 // the list's by the sample test
        swipe(r, dx: d.dx, dy: d.dy, order: .innerFirst)
        #expect(decidedTolerance(r) == Self.slow)
        #expect(r.outer.dragged)
        expectLoser(r.inner, offset: CGPoint(x: 0, y: 200))
    }

    /// The outer's own ask reads rule 1's capability from the participant the reference resolves the touch to: the latest
    /// registered on equal areas, a declined one passed over.
    @Test(arguments: OSPath.allCases) func theOutersAskReadsTheResolvedParticipant(path: OSPath) {
        let r = listInPager(path)                                                // the list, registered at (0, 0, 100, 200)
        let zoomer = makeSide(path, axes: [.horizontal, .vertical], content: CGSize(width: 100, height: 200), offset: .zero,
                              limits: 1...4, clock: r.clock)
        zoomer.coord.setArbiter(r.arbiter)
        zoomer.coord.participant?.register(frame: CGRect(x: 0, y: 0, width: 100, height: 200))
        let d = diagonal(60, 11)
        func outerSwipe(declining token: ScrollArbitrationToken? = nil) {
            r.outer.coord.handle(.touchDown(location: start, time: r.now, touchCount: 1))
            if let token { r.arbiter.participantDeclined(token) }
            r.now += 0.02
            r.outer.coord.handle(.dragChanged(translation: CGSize(width: d.dx, height: d.dy), startLocation: start, time: r.now))
        }
        // Equal areas: the zoomer, registered last, is resolved. It cannot move across: rule 1 is off and the outer drags.
        outerSwipe()
        #expect(decidedTolerance(r) == 90 && r.arbiter.currentOwner == .container && r.outer.dragged)
        r.outer.coord.handle(.dragEnded(translation: CGSize(width: d.dx, height: d.dy), time: r.now, fallbackVelocity: nil))
        r.outer.coord.handle(.touchesEnded(time: r.now))
        var settle = 0
        while r.outer.state.phase != .idle, settle < 600 { r.tick(); settle += 1 }
        #expect(!r.arbiter.isSequenceActive)
        // The zoomer declined this sequence: passed over, the list is resolved and takes the steep diagonal (45°).
        r.clearLogs()
        outerSwipe(declining: zoomer.coord.participant?.token)
        #expect(decidedTolerance(r) == Self.slow && r.arbiter.currentOwner == .participant && !r.outer.dragged)
        r.outer.coord.handle(.touchesEnded(time: r.now))
    }

    @Test func offAxisRuleTable() {
        typealias Rule = NestedScrollArbiter.OffAxisRule
        func t(_ w: CGFloat, _ h: CGFloat, _ axis: Axis, across: Bool = true, translation: Bool = true, cone: Double = 90) -> Double {
            Rule.tolerance(translation: CGSize(width: w, height: h), pagingAxis: axis, innerMovesAcross: across, isTranslation: translation,
                           innerCone: cone)
        }
        #expect(t(-9, -6, .horizontal) == Self.slow)                                     // slow: neither pan has begun
        #expect(t(-30, -10, .horizontal) == 0 && t(-30, 10, .horizontal) == 0)  // 10 pt across: the inner's (tie included)
        #expect(t(-30, -9.99, .horizontal) == Self.slow)
        #expect(t(-30, -10, .horizontal, translation: false) == Self.slow)            // not a translation: the angle alone
        #expect(t(10, -30, .vertical) == 0 && t(9.99, -30, .vertical) == Self.slow)
        #expect(t(-30, -30, .horizontal, across: false) == 90 && t(0, 0, .vertical, across: false) == 90)
        // The inner's cone bounds a tie: 90 - cone, never above the static boundary nor below 0.
        #expect(t(-30, -10, .horizontal, cone: 60) == 30 && t(-30, -10, .horizontal, cone: 85) == 5)
        #expect(t(-30, -10, .horizontal, cone: 40) == 45 && t(-30, -10, .horizontal, cone: 120) == 0)
        #expect(t(-9, -6, .horizontal, cone: 60) == Self.slow)
        #expect(Rule.hysteresis == 10 && Rule.boundary == 45)
        // The cone per OS (27+: 60°, earlier: none).
        #expect(Rule.innerCone(osMajor: 15) == 90 && Rule.innerCone(osMajor: 17) == 90 && Rule.innerCone(osMajor: 18) == 90)
        #expect(Rule.innerCone(osMajor: 26) == 90 && Rule.innerCone(osMajor: 27) == 60 && Rule.innerCone(osMajor: 28) == 60)
    }

    /// What rule 1 reads of an inner: scrolling enabled and the axis can move (scrollable, `.always` bounce, `alwaysBounce…`,
    /// a refresher, or the `.automatic` bounce of a declared axis on a view that cannot zoom), never the `.automatic` bounce
    /// of a zoomable view's fitting axis.
    @Test(arguments: OSPath.allCases) func canMoveForArbitrationReadsHowThePanWouldBegin(path: OSPath) {
        let r = make(path, innerContent: CGSize(width: 100, height: 600))      // zoomable, tall: scrolls vertically only
        #expect(r.inner.coord.canMoveForArbitration(along: .vertical) && !r.inner.coord.canMoveForArbitration(along: .horizontal))
        r.inner.state.alwaysBounceHorizontal = true
        #expect(r.inner.coord.canMoveForArbitration(along: .horizontal))
        r.inner.state.alwaysBounceHorizontal = false
        r.inner.coord.settings.bounceX = .always
        #expect(r.inner.coord.canMoveForArbitration(along: .horizontal))
        r.inner.state.isScrollEnabled = false
        #expect(!r.inner.coord.canMoveForArbitration(along: .vertical) && !r.inner.coord.canMoveForArbitration(along: .horizontal))
        // A view that cannot zoom bounces along its declared axes as SwiftUI's ScrollView does (`.automatic`), content fitting
        // or not; `.basedOnSize`, no bounces or an undeclared axis do not.
        let list = make(path, innerAxes: .vertical, innerContent: CGSize(width: 100, height: 100), innerLimits: 1...1)
        #expect(list.inner.coord.canMoveForArbitration(along: .vertical) && !list.inner.coord.canMoveForArbitration(along: .horizontal))
        list.inner.coord.settings.bounceY = .basedOnSize
        #expect(!list.inner.coord.canMoveForArbitration(along: .vertical))
        list.inner.coord.settings.bounceY = .automatic
        list.inner.state.bounces = false
        #expect(!list.inner.coord.canMoveForArbitration(along: .vertical))
    }

    /// A short list (its content fits) in a pager still takes a steep swipe and rubber-bands, as SwiftUI's own vertical
    /// `ScrollView` does there (it always bounces along its axis).
    @Test(arguments: OSPath.allCases, [Order.innerFirst, .outerFirst])
    func aShortListStillTakesASteepSwipe(path: OSPath, order: Order) {
        let r = make(path, innerAxes: .vertical, innerContent: CGSize(width: 100, height: 100), innerLimits: 1...1)
        let d = diagonal(60, 11)
        swipe(r, dx: d.dx, dy: d.dy, order: order, end: false)
        #expect(r.inner.dragged && r.inner.offset.y > 0, "rubber band \(r.inner.offset)")
        expectLoser(r.outer, offset: .zero)
        #expect(decidedTolerance(r) == Self.slow)
        lift(r, dx: d.dx * 1.5, dy: d.dy * 1.5, order: order)
    }

    // MARK: two-axis outer

    @Test(arguments: OSPath.allCases) func twoAxisOuterUsesTheDominantAxis(path: OSPath) {
        // Outer scrolls both ways (offset mid); inner is a vertical list (fits horizontally) under the touch at
        // content point (150, 300).
        func rig() -> Rig {
            make(path, outerAxes: [.horizontal, .vertical], outerContent: CGSize(width: 300, height: 600),
                 outerOffset: CGPoint(x: 100, y: 200), innerAxes: .vertical, innerContent: CGSize(width: 100, height: 400),
                 innerOffset: CGPoint(x: 0, y: 100), innerLimits: 1...1,
                 innerFrame: CGRect(x: 100, y: 200, width: 100, height: 200))
        }
        var r = rig()
        swipe(r, dx: -40, dy: 0)                                                 // horizontal: the list cannot follow
        #expect(r.outer.dragged && r.outer.offset.x > 100)
        expectLoser(r.inner, offset: CGPoint(x: 0, y: 100))
        r = rig()
        swipe(r, dx: 0, dy: -40)                                                 // vertical: the list follows
        #expect(r.inner.dragged && r.inner.offset.y > 100)
        expectLoser(r.outer, offset: CGPoint(x: 100, y: 200))
        r = rig()
        swipe(r, dx: 40, dy: 30)                                                 // 37° off horizontal: dominant axis, no rule 1
        #expect(r.outer.dragged)
        expectLoser(r.inner, offset: CGPoint(x: 0, y: 100))
        if case let .owner(_, _, _, _, _, _, _, input, true, _) = r.arbiter.log.first(where: {
            if case .owner = $0 { return true } else { return false }
        }) ?? .endSequence(id: nil, ended: false) {
            #expect(input?.pagingAxis == .horizontal && input?.directionTolerance == 90)
        }
        // The same diagonal on a single-axis outer is off-axis (rule 1): the inner's (its first sample is 30 pt across: the
        // inner's pan has begun natively, item 131).
        let single = make(path, innerContent: CGSize(width: 100, height: 600), innerOffset: CGPoint(x: 0, y: 200))
        swipe(single, dx: 40, dy: 30)
        #expect(single.inner.dragged)
        expectLoser(single.outer, offset: .zero)
    }

    // MARK: zoomable outer (D15 effective axes)

    /// Review finding (N-a polish): the paging axis is the outer's *effective* axis. A vertical outer zoomed to 2x
    /// exceeds the viewport horizontally, so a horizontal swipe on an inner that fits (zoom 1) must pan the outer:
    /// with the declared axes rule 1 would call it off-axis and hand it to an inner that cannot move.
    @Test(arguments: OSPath.allCases, [Order.innerFirst, .outerFirst])
    func zoomedOuterPagesOnItsEffectiveAxis(path: OSPath, order: Order) {
        // Outer 100x600 at zoom 2 (200x1200), offset (50, 300): both axes scrollable; its touch at local (50, 100)
        // is content point (50, 200), which is also where the inner (frame (0, 100, 100, 200)) places its own touch.
        func rig(outerZoom: CGFloat, outerOffset: CGPoint) -> Rig {
            make(path, outerAxes: .vertical, outerContent: CGSize(width: 100, height: 600), outerOffset: outerOffset,
                 outerZoom: outerZoom, outerLimits: 1...4, outerPaging: false,
                 innerFrame: CGRect(x: 0, y: 100, width: 100, height: 200))
        }
        var r = rig(outerZoom: 2, outerOffset: CGPoint(x: 50, y: 300))
        #expect(r.outer.coord.effectiveAxes == [.horizontal, .vertical] && r.outer.coord.axes == .vertical)
        swipe(r, dx: -40, dy: 0, order: order)
        #expect(r.outer.dragged && r.outer.offset.x > 50, "outer pans horizontally \(r.outer.offset)")
        expectLoser(r.inner, offset: .zero)
        #expect(r.decisions == 1)
        if case let .owner(_, _, _, _, _, _, _, input, true, _) = r.arbiter.log.first(where: {
            if case .owner = $0 { return true } else { return false }
        }) ?? .endSequence(id: nil, ended: false) {
            #expect(input?.pagingAxis == .horizontal && input?.directionTolerance == 90)
        }
        // A vertical swipe is the outer's as well (the inner fits), with the dominant axis.
        r = rig(outerZoom: 2, outerOffset: CGPoint(x: 50, y: 300))
        swipe(r, dx: 0, dy: -40, order: order)
        #expect(r.outer.dragged && r.outer.offset.y > 300)
        expectLoser(r.inner, offset: .zero)
        // At zoom 1 the outer fits horizontally: its only effective axis is vertical. The inner fits as well, so no pan can
        // begin along x (item 131, D120: rule 1 needs an inner that can move across the outer's axis; before, it took the
        // swipe and rubber-banded): rule 5 fails and the outer takes the swipe, following only its vertical axis, so nothing
        // moves, as natively nothing does around a zoomer at its minimum scale.
        r = rig(outerZoom: 1, outerOffset: CGPoint(x: 0, y: 100))                // touch at content point (50, 200)
        #expect(r.outer.coord.effectiveAxes == .vertical)
        swipe(r, dx: -40, dy: 0, order: order)
        expectLoser(r.inner, offset: .zero)
        #expect(r.outer.dragged && r.outer.offset == CGPoint(x: 0, y: 100) && r.decisions == 1)
        #expect(decidedTolerance(r) == 90)
    }

    // MARK: sequences

    @Test(arguments: OSPath.allCases) func sequenceBeginsAtTouchDownOrLazilyAndEnds(path: OSPath) {
        let r = make(path, innerOffset: CGPoint(x: 50, y: 100), innerZoom: 2)
        // Outer touch-down begins the sequence; both ends close it.
        r.outer.coord.handle(.touchDown(location: start, time: r.now, touchCount: 1))
        #expect(r.arbiter.isSequenceActive)
        r.outer.coord.handle(.touchesEnded(time: r.now))
        #expect(!r.arbiter.isSequenceActive)
        // A touch the outer never saw (≤ 17 gated observer, inner alone): the inner's ask begins it lazily and the
        // inner's end closes it, so the next touch decides afresh.
        r.inner.coord.handle(.touchDown(location: start, time: r.now, touchCount: 1))
        r.inner.coord.handle(.dragChanged(translation: CGSize(width: -40, height: 0), startLocation: start, time: r.now))
        #expect(r.arbiter.isSequenceActive && r.arbiter.currentOwner == .participant)
        r.inner.coord.handle(.dragEnded(translation: CGSize(width: -40, height: 0), time: r.now, fallbackVelocity: nil))
        r.inner.coord.handle(.touchesEnded(time: r.now))
        #expect(!r.arbiter.isSequenceActive)
        // Outer-begun sequence: the inner's end does not close it while the outer is still down.
        r.outer.coord.handle(.touchDown(location: start, time: r.now, touchCount: 1))
        r.inner.coord.handle(.touchDown(location: start, time: r.now, touchCount: 1))
        r.inner.coord.handle(.touchesEnded(time: r.now))
        #expect(r.arbiter.isSequenceActive)
        r.outer.coord.handle(.touchesEnded(time: r.now))
        #expect(!r.arbiter.isSequenceActive)
    }

    // MARK: three levels: pager (ReferenceScrollArbiter) -> outer -> inner

    /// The outer is at offset 100 and shows page 1, so the inner is registered at page 1's frame in the outer's
    /// content space (review finding: the rig used page 0's frame, which no touch could resolve). Both ask orders.
    @Test(arguments: OSPath.allCases, [Order.innerFirst, .outerFirst])
    func threeLevelChainTalksToTheNearestContainer(path: OSPath, order: Order) {
        func rig(innerZoom: CGFloat, innerOffset: CGPoint) -> (Rig, ReferenceScrollArbiter) {
            let r = make(path, outerOffset: CGPoint(x: 100, y: 0), innerOffset: innerOffset, innerZoom: innerZoom,
                         innerFrame: CGRect(x: 100, y: 0, width: 100, height: 200))
            let pager = ReferenceScrollArbiter(pagingAxis: .horizontal, coordinateSpaceName: "pager")
            r.outer.coord.setArbiter(pager)
            r.outer.coord.participant!.register(frame: CGRect(x: 0, y: 0, width: 100, height: 200))
            r.clearLogs()
            return (r, pager)
        }
        // The outer's touch at local (50, 100) is content point (150, 100): inside page 1.
        #expect(rig(innerZoom: 1, innerOffset: .zero).0.outer.coord.nestedStart(start) == CGPoint(x: 150, y: 100))
        // Inner at zoom 1: the outer can follow (pager -> .participant) and the inner cannot (nested -> .container).
        var (r, pager) = rig(innerZoom: 1, innerOffset: .zero)
        swipe(r, dx: -40, dy: 0, order: order)
        #expect(r.outer.dragged && r.outer.offset.x > 100)
        expectLoser(r.inner, offset: .zero)
        #expect(r.decisions == 1)
        #expect(pager.currentOwner == nil && pager.log.contains {
            if case let .owner(_, _, _, _, _, _, _, _, decided, result) = $0 { return decided && result == .participant }
            return false
        })
        // Inner zoomed mid: the inner takes it; the outer ignores; the pager was told the outer owns it (no paging).
        (r, pager) = rig(innerZoom: 2, innerOffset: CGPoint(x: 50, y: 100))
        swipe(r, dx: -40, dy: 0, order: order)
        #expect(r.inner.dragged && r.inner.offset.x > 50)
        expectLoser(r.outer, offset: CGPoint(x: 100, y: 0))
        #expect(r.decisions == 1)
    }

    // MARK: the outer's touch in its content space (the conversion N-b trusts)

    /// `PanCoordinator.nestedStart` = `ZoomSolver.contentPoint`: `(offset + local − pad(s)) / s`, with the outer's
    /// offset, zoom and alignment padding. Outer 100x100 at zoom 1.5 (150x150 in a 100x200 viewport: x scrolls
    /// 0…50, y is centered with 25 pt of padding), offset (20, 0): local (50, 100) is content point (46.67, 50).
    @Test(arguments: OSPath.allCases, [Order.innerFirst, .outerFirst])
    func outerTouchIsConvertedThroughOffsetZoomAndPadding(path: OSPath, order: Order) {
        func rig() -> Rig {
            make(path, outerContent: CGSize(width: 100, height: 100), outerOffset: CGPoint(x: 20, y: 0), outerZoom: 1.5,
                 outerLimits: 1...4, outerPaging: false, innerOffset: CGPoint(x: 50, y: 100), innerZoom: 2,
                 innerFrame: CGRect(x: 40, y: 40, width: 20, height: 20))
        }
        let r = rig()
        let p = r.outer.coord.nestedStart(start)
        #expect(abs(p.x - 140.0 / 3) < 1e-9 && abs(p.y - 50) < 1e-9, "\(p)")
        #expect(r.outer.coord.makeZoomGeometry().alignmentPadding(at: 1.5) == CGPoint(x: 0, y: 25))
        // Identity at zoom 1 without offset or padding (content overflowing both axes).
        let plain = make(path)
        #expect(plain.outer.coord.nestedStart(start) == start)
        // Under the converted point sits a zoomed inner that can follow: it pans, the outer ignores. The unconverted
        // local point (50, 100) lies outside its frame, so a naive conversion would page instead.
        swipe(r, dx: -40, dy: 0, order: order)
        #expect(r.inner.dragged && r.inner.offset.x > 50)
        expectLoser(r.outer, offset: CGPoint(x: 20, y: 0), zoom: 1.5)
        #expect(r.decisions == 1)
        if case let .owner(_, askedBy, s, _, _, _, resolved, _, _, _) = r.arbiter.log.first(where: {
            if case .owner(_, .container, _, _, _, _, _, _, _, _) = $0 { return true } else { return false }
        }) ?? .endSequence(id: nil, ended: false) {
            #expect(askedBy == .container && abs(s.x - 140.0 / 3) < 1e-9 && s.y == 50 && resolved != nil)
        }
        // A touch above the content's padded top edge (local (50, 20) → y = −3.3) is under no inner (such a touch
        // never reaches the inner's gesture, so only the outer sees it): the outer takes it without a participant.
        let edge = rig()
        let top = CGPoint(x: 50, y: 20)
        #expect(edge.outer.coord.nestedStart(top).y < 0)
        edge.outer.coord.handle(.touchDown(location: top, time: edge.now, touchCount: 1))
        edge.now += 0.02
        edge.outer.coord.handle(.dragChanged(translation: CGSize(width: -40, height: 0), startLocation: top, time: edge.now))
        #expect(edge.outer.dragged && edge.outer.offset.x > 20)
        expectLoser(edge.inner, offset: CGPoint(x: 50, y: 100), zoom: 2)
        #expect(edge.arbiter.log.contains {
            if case let .owner(_, .container, _, _, _, _, resolved, _, decided, result) = $0 {
                return resolved == nil && !decided && result == .container
            }
            return false
        })
        edge.outer.coord.handle(.dragEnded(translation: CGSize(width: -40, height: 0), time: edge.now, fallbackVelocity: nil))
        edge.outer.coord.handle(.touchesEnded(time: edge.now))
        #expect(!edge.arbiter.isSequenceActive)
    }

    // MARK: default behaviour of a standalone view and of the registration modifier inputs

    enum OuterDisabled: CaseIterable { case state, native, noAxis }

    /// Review finding (N-a): an outer that cannot take the swipe (`.ztronScrollDisabled`, SwiftUI `scrollDisabled`,
    /// no axis) is no container. Zoomed inner at its edge, which rule 6 would otherwise hand to the outer: the inner
    /// rubber-bands as when alone, tracks from touch-down, and the arbiter neither begins nor decides anything.
    @Test(arguments: OSPath.allCases, OuterDisabled.allCases)
    func disabledOuterNeverArbitrates(path: OSPath, how: OuterDisabled) {
        for order in [Order.innerFirst, .outerFirst] { disabledOuterNeverArbitrates(path, how, order) }
    }

    func disabledOuterNeverArbitrates(_ path: OSPath, _ how: OuterDisabled, _ order: Order) {
        let r = make(path, outerAxes: how == .noAxis ? [] : .horizontal, innerOffset: CGPoint(x: 100, y: 100), innerZoom: 2)
        switch how {
        case .state: r.outer.state.isScrollEnabled = false
        case .native: r.outer.coord.nativeScrollEnabled = false
        case .noAxis: break
        }
        #expect(r.arbiter.hasParticipants && !r.outer.coord.environment().isContainer && !r.outer.coord.canTakeSwipe)
        #expect(!r.arbiter.isArbitrating && !r.inner.coord.environment().hasArbiter)
        swipe(r, dx: -40, dy: 0, order: order, end: false)
        #expect(r.inner.dragged && r.inner.offset.x > 100, "rubber band past the edge, as without an outer")
        #expect(r.inner.coord.effectsLog.first == .beginTracking, "tracking from touch-down, no deferral")
        #expect(!r.inner.coord.effectsLog.contains { if case .askOwner = $0 { return true } else { return false } })
        expectLoser(r.outer, offset: .zero)
        #expect(r.sequenceEntries == 0 && !r.arbiter.isSequenceActive && r.decisions == 0)
        lift(r, dx: -60, dy: 0, order: order)
        #expect(!r.arbiter.isSequenceActive && r.sequenceEntries == 0)
        // Re-enabled, the same swipe pages again (the gate is read per touch).
        switch how {
        case .state: r.outer.state.isScrollEnabled = true
        case .native: r.outer.coord.nativeScrollEnabled = true
        case .noAxis: return
        }
        var settle = 0
        while r.inner.state.phase != .idle, settle < 600 { r.tick(); settle += 1 }
        r.clearLogs()
        swipe(r, dx: -40, dy: 0, order: order)
        #expect(r.outer.dragged && r.outer.offset.x > 0 && r.decisions == 1)
    }

    @Test(arguments: OSPath.allCases) func outerWithoutInnersBehavesAsToday(path: OSPath) {
        let clock = Clock()
        let outer = makeSide(path, axes: .horizontal, content: CGSize(width: 300, height: 200), offset: .zero,
                             paging: true, clock: clock)
        #expect(!outer.coord.environment().isContainer)
        outer.coord.handle(.touchDown(location: start, time: clock.t, touchCount: 1))
        #expect(outer.coord.effectsLog.first == .beginTracking && !outer.coord.nestedArbiter.isSequenceActive)
        outer.coord.handle(.dragChanged(translation: CGSize(width: -40, height: 0), startLocation: start, time: clock.t))
        #expect(!outer.coord.effectsLog.contains { if case .askOwner = $0 { return true } else { return false } })
        #expect(outer.coord.nestedArbiter.log.isEmpty)
    }
}
