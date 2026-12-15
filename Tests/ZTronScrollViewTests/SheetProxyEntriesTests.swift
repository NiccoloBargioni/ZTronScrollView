import Foundation
import SwiftUI
import Testing
import ScrollArbitration
import ZTronScrollPhysics
@testable import ZTronScrollView

// S3 step 4 (docs/design/SHEET-parity.md §14.2): `PanCoordinator`'s proxy entries (`proxyBegin`, `proxyDidScroll`,
// `proxyWillEnd`, `proxyCancel`) through real states, delegates and coordinators. Value types only, so the suite runs on the host.

@MainActor
@Suite(.serialized)
struct SheetProxyEntriesTests {
    final class Clock { var t: TimeInterval = 100 }

    @MainActor struct Rig {
        let state: ZTronScrollState
        let coord: PanCoordinator
        let delegate: ReleaseDelegate
        let clock: Clock
        var offset: CGPoint { state.peek.presentationOffset }
        func tick(_ n: Int = 1) {
            for _ in 0..<n {
                clock.t += 1.0 / 60
                state.step(to: Date(timeIntervalSinceReferenceDate: clock.t))
            }
        }
    }

    static let start = CGPoint(x: 100, y: 200)
    static let tracking = SheetProxyPhase(isTracking: true)

    /// 200 x 400 viewport on 2000 x 4000 content (the pinch suite's shape), zoom 1...3.
    func make(offset: CGPoint = CGPoint(x: 500, y: 1000), limits: ClosedRange<CGFloat> = 1...3, axes: Axis.Set = [.horizontal, .vertical])
        -> Rig {
        let s = makeState(.preferred)
        let d = ReleaseDelegate()
        s.delegate = d
        let clock = Clock()
        s.now = { clock.t }
        s.zoomLimits = ZoomLimits(min: .absolute(limits.lowerBound), max: .absolute(limits.upperBound))
        s.setMetrics(ScrollMetrics(viewportSize: CGSize(width: 200, height: 400), contentSize: CGSize(width: 2000, height: 4000),
                                   displayScale: 2))
        s.track(offset: offset, zoom: 1)
        d.log.removeAll()
        let c = withOSPath(.preferred) { PanCoordinator(state: s, axes: axes) }
        c.pinch.centroidSource = .spatial
        return Rig(state: s, coord: c, delegate: d, clock: clock)
    }

    /// The log with consecutive repeats collapsed (`didScroll` is coalesced differently by the two paths).
    func order(_ log: [String]) -> [String] {
        log.reduce(into: [String]()) { if $1 != $0.last { $0.append($1) } }
    }

    @discardableResult
    func begin(_ r: Rig, previous: SheetProxyPhase = SheetProxyPhase(), direction: CGSize = CGSize(width: 0, height: -12)) -> Bool {
        r.coord.proxyBegin(previous: previous, current: Self.tracking, location: Self.start, direction: direction, touchCount: 1)
    }

    /// A drag of the proxy up by `dy` in three samples, then `willEnd`.
    func drag(_ r: Rig, to y: CGFloat, velocity: CGPoint = CGPoint(x: 0, y: 1.5), pan: CGVector = CGVector(dx: 0, dy: -1500),
              sheetMoved: Bool = false, room: SheetHeaderRoom? = nil, end: Bool = true) {
        let from = r.offset
        for i in 1...3 {
            r.coord.proxyDidScroll(offset: CGPoint(x: from.x, y: from.y + (y - from.y) * CGFloat(i) / 3), room: room)
            r.clock.t += 0.016
        }
        if end {
            r.coord.proxyWillEnd(uikitVelocity: velocity, panVelocity: pan, offset: CGPoint(x: from.x, y: y), sheetMoved: sheetMoved,
                                 room: room)
        }
    }

    // MARK: Delegate order and the release

    /// The proxy's drag speaks the delegate in the SwiftUI path's order: willBeginDragging, didScroll, willEndDragging,
    /// didEndDragging, willBeginDecelerating.
    @Test func theDelegateOrderMatchesTheSwiftUIPath() {
        let a = make()
        let c = a.coord
        c.handle(.touchDown(location: Self.start, time: a.clock.t, touchCount: 1))
        for i in 1...3 {
            a.clock.t += 0.016
            let tr = CGSize(width: 0, height: -20 * CGFloat(i))
            c.handle(.dragChanged(translation: tr, startLocation: Self.start, time: a.clock.t))
        }
        a.clock.t += 0.016
        c.handle(.dragEnded(translation: CGSize(width: 0, height: -60), time: a.clock.t, fallbackVelocity: CGVector(dx: 0, dy: -1500)))
        c.handle(.touchesEnded(time: a.clock.t))

        let b = make()
        #expect(begin(b))
        drag(b, to: 1060)
        let expected = ["willBeginDragging", "didScroll", "willEndDragging", "didEndDragging(true)", "willBeginDecelerating"]
        #expect(order(a.delegate.log) == expected, "\(a.delegate.log)")
        #expect(order(b.delegate.log) == expected, "\(b.delegate.log)")
        #expect(b.state.isDecelerating && !b.state.isTracking)
        #expect(b.delegate.seenVelocity.map { $0.y > 0.5 } == true, "UIKit's velocity, content direction")
    }

    /// A drag that moves nothing leaves the content interactive: no `willBeginDragging` until the first real movement.
    @Test func willBeginDraggingWaitsForTheFirstMovement() {
        let r = make()
        begin(r)
        r.coord.proxyDidScroll(offset: r.offset, room: nil)
        #expect(r.delegate.log.isEmpty && r.state.isTracking)
        r.coord.proxyDidScroll(offset: CGPoint(x: 500, y: 1010), room: nil)
        #expect(order(r.delegate.log).first == "willBeginDragging")
        #expect(r.offset.y == 1010)
        r.coord.proxyCancel()
    }

    @Test func aSheetThatMovedGivesNoFling() {
        let r = make()
        begin(r)
        drag(r, to: 1060, sheetMoved: true)
        #expect(!r.delegate.log.contains("willBeginDecelerating") && r.delegate.log.contains("didEndDragging(false)"))
        #expect(r.delegate.seenVelocity == .zero)
        #expect(!r.state.isTracking && !r.coord.isSequenceActive)
    }

    /// The spring-back seed is the pan's velocity: a release past the bottom edge springs from it, not from the delegate's.
    @Test func theSeedEqualsThePansVelocity() {
        func released(seed: CGVector, uikit: CGPoint = .zero, viaProxy: Bool = true) -> CGFloat {
            let r = make(offset: CGPoint(x: 500, y: 3650))
            if viaProxy {
                begin(r)
                r.coord.proxyDidScroll(offset: CGPoint(x: 500, y: 3650), room: nil)
                r.coord.proxyWillEnd(uikitVelocity: uikit, panVelocity: seed, offset: CGPoint(x: 500, y: 3650), sheetMoved: false,
                                     room: nil)
            } else {
                let p = CGPoint(x: 500, y: 3650)
                var request = ReleaseRequest(origin: p, dragStart: p, liftTime: r.clock.t, zeroVelocity: false)
                request.springBackVelocity = seed
                r.state.beginTracking(); r.state.beginDragging()
                r.state.endDrag(request, tracker: PointVelocityTracker(),
                                env: r.coord.peekEnvironment(), settings: ReleaseSettings())
            }
            r.tick(4)
            return r.offset.y
        }
        let seeded = released(seed: CGVector(dx: 0, dy: -900))
        #expect(seeded == released(seed: CGVector(dx: 0, dy: -900), viaProxy: false))
        #expect(seeded != released(seed: .zero))
        #expect(seeded == released(seed: CGVector(dx: 0, dy: -900), uikit: .zero))
    }

    /// With a header's room the proxy's offset goes through the band's inverse: the release starts from our banded offset.
    @Test func theRoomBandsTheOrigin() {
        let r = make(offset: CGPoint(x: 500, y: 0))
        let room = SheetHeaderRoom(edge: 0, viewport: 400)
        begin(r)
        r.coord.proxyDidScroll(offset: CGPoint(x: 500, y: -50), room: room)
        #expect(r.offset.y == room.ours(fromProxy: -50) && r.offset.y < 0 && r.offset.y > -50)
        r.coord.proxyWillEnd(uikitVelocity: .zero, panVelocity: .zero, offset: CGPoint(x: 500, y: -50), sheetMoved: false, room: room)
        #expect(r.delegate.log.contains("didEndDragging(true)") || r.delegate.log.contains("didEndDragging(false)"))
        r.tick(120)
        #expect(abs(r.offset.y) < 0.5, "springs back to the edge from the banded origin")
    }

    // MARK: Catch

    @Test func aCatchIsCountedOnceAndItsVelocityCarried() {
        let r = make()
        let t = r.clock.t
        r.state.beginDeceleration(x: .rest(position: 500), y: .spring(CriticalSpring(origin: 1000, target: 1300), start: t), at: t)
        r.tick(3)
        #expect(r.coord.peekEnvironment().isMovingWithoutFinger)
        #expect(begin(r))
        let caught = r.state.lastInterruptedVelocity
        #expect(caught.dy != 0 && r.state.catchLocksContent && !r.state.isDecelerating && r.state.isTracking)
        // A second begin (its first sequence never ended) with the proxy already tracking is no catch: `interrupt()` would have
        // zeroed the velocity of a state that no longer moves.
        #expect(begin(r, previous: Self.tracking))
        #expect(r.state.lastInterruptedVelocity == caught)
        drag(r, to: r.offset.y + 40)
        #expect(!r.state.catchLocksContent)
    }

    @Test func aNonCatchBeginDoesNotInterrupt() {
        let r = make()
        let t = r.clock.t
        r.state.beginDeceleration(x: .rest(position: 500), y: .spring(CriticalSpring(origin: 1000, target: 1300), start: t), at: t)
        r.tick(3)
        // The proxy was already tracking before this call: the catch belonged to an earlier call.
        #expect(begin(r, previous: Self.tracking))
        #expect(r.state.lastInterruptedVelocity == .zero && r.state.isDecelerating)
        r.coord.proxyCancel()
    }

    @Test func aCaughtTouchThatNeverDraggedSettlesWithoutDragCallbacks() {
        let r = make()
        let t = r.clock.t
        r.state.beginDeceleration(x: .rest(position: 500), y: .spring(CriticalSpring(origin: 1000, target: 1300), start: t), at: t)
        r.tick(3)
        r.delegate.log.removeAll()
        begin(r)
        r.coord.proxyCancel()
        r.tick(120)
        #expect(!r.delegate.log.contains("willBeginDragging") && !r.delegate.log.contains("willEndDragging"), "\(r.delegate.log)")
        #expect(!r.state.isTracking && !r.coord.isSequenceActive && !r.state.catchLocksContent)
    }

    // MARK: Cancel

    @Test func aCancelReleasesWithoutVelocityFromWhereTheDragStands() {
        let r = make()
        begin(r)
        drag(r, to: 1100, end: false)
        r.coord.proxyCancel()
        #expect(r.delegate.seenVelocity == .zero && r.delegate.log.contains("didEndDragging(false)"))
        #expect(r.offset.y == 1100 && !r.state.isTracking && !r.coord.isSequenceActive)
        r.coord.proxyCancel()   // nothing in flight
        r.coord.proxyWillEnd(uikitVelocity: .zero, panVelocity: .zero, offset: .zero, sheetMoved: false, room: nil)
        r.coord.proxyDidScroll(offset: .zero, room: nil)
        #expect(r.offset.y == 1100)
    }

    @Test func cancelIfActiveAndTheSheetYieldCloseTheProxySequence() {
        let r = make()
        begin(r); drag(r, to: 1100, end: false)
        #expect(r.coord.isSequenceActive)
        r.coord.cancelIfActive()
        #expect(!r.coord.isSequenceActive && !r.state.isTracking)
        begin(r); drag(r, to: 1150, end: false)
        r.coord.yieldsToSheet = true
        r.coord.cancelForSheetYield()
        #expect(!r.coord.isSequenceActive && !r.state.isTracking && !r.state.catchLocksContent)
        #expect(!begin(r), "yielding to the sheet takes no part")
        #expect(r.state.isTracking == false)
    }

    // MARK: The normal path's rules

    @Test func aControlClaimOrAPickerOrTwoTouchesTakeNoPart() {
        let r = make()
        r.coord.controlClaimed(under: Self.start)
        #expect(!begin(r))
        r.coord.controlClaimEnded()
        r.coord.pickersAbsorbDrags = true
        r.coord.touchSequenceBegan(onPicker: true)
        #expect(!begin(r, direction: CGSize(width: 0, height: -12)))
        #expect(!r.state.isTracking && !r.coord.isSequenceActive)
        #expect(!r.coord.proxyBegin(previous: SheetProxyPhase(), current: Self.tracking, location: Self.start, direction: .zero,
                                    touchCount: 2))
        r.state.isScrollEnabled = false
        #expect(!begin(r))
        r.state.isScrollEnabled = true
        #expect(begin(r))
        r.coord.proxyCancel()
    }

    /// A sequence the container took is ignored: nothing is written, nothing releases, the container's sequence ends.
    @Test func aSwipeTheContainerTookIsIgnored() {
        let reg = ArbitrationRegistrationTests()
        let h = reg.make(.preferred, follows: [.left])
        let c = h.outer.coord
        let before = h.outer.state.peek.presentationOffset
        // The inner follows a swipe to the left: the outer (container) gives it up.
        #expect(!c.proxyBegin(previous: SheetProxyPhase(), current: Self.tracking, location: reg.start,
                              direction: CGSize(width: -60, height: 0), touchCount: 1))
        #expect(c.isSequenceActive)
        c.proxyDidScroll(offset: CGPoint(x: 80, y: 0), room: nil)
        #expect(h.outer.state.peek.presentationOffset == before && !h.outer.state.isTracking)
        c.proxyWillEnd(uikitVelocity: CGPoint(x: 1, y: 0), panVelocity: .zero, offset: CGPoint(x: 80, y: 0), sheetMoved: false, room: nil)
        #expect(!c.isSequenceActive && h.outer.state.peek.presentationOffset == before && h.outer.delegate.log.isEmpty)
        // And a cancel of an ignored sequence.
        var ends = 0
        c.onProxySequenceEnd = { ends += 1 }
        #expect(!c.proxyBegin(previous: SheetProxyPhase(), current: Self.tracking, location: reg.start,
                              direction: CGSize(width: -60, height: 0), touchCount: 1))
        c.proxyCancel()
        #expect(!c.isSequenceActive && ends == 1, "the owner (the binding's sync) hears an ignored cancel")
        #expect(!c.proxyBegin(previous: SheetProxyPhase(), current: Self.tracking, location: reg.start,
                              direction: CGSize(width: -60, height: 0), touchCount: 1))
        c.proxyDidScroll(offset: CGPoint(x: 80, y: 0), room: nil)
        c.proxyWillEnd(uikitVelocity: .zero, panVelocity: .zero, offset: CGPoint(x: 80, y: 0), sheetMoved: false, room: nil)
        #expect(ends == 2, "and an ignored end")
        // A swipe the inner does not follow is the outer's.
        let g = reg.make(.preferred, follows: [])
        #expect(g.outer.coord.proxyBegin(previous: SheetProxyPhase(), current: Self.tracking, location: reg.start,
                                         direction: CGSize(width: -60, height: 0), touchCount: 1))
        g.outer.coord.proxyCancel()
    }

    // MARK: Review fixes (S3 steps 2-5)

    /// A catch at touch-down has no heading (zero translation): the catch stays, the owner ask waits for the first real movement
    /// and asks with its heading. Until then the participant reads the view as moving (`caughtUndecided`).
    @Test func aCatchAtTouchDownAsksTheOwnerAtTheFirstMovementWithItsHeading() {
        let arbitration = ArbitrationTests()
        let r = arbitration.make(.preferred, offset: CGPoint(x: 0, y: 300))
        r.coord.participant!.register(frame: CGRect(x: 0, y: 0, width: 100, height: 200))
        let t = r.state.now()
        r.state.beginDeceleration(x: .rest(position: 0), y: .spring(CriticalSpring(origin: 300, target: 500), start: t), at: t)
        let at = CGPoint(x: 50, y: 100)
        #expect(r.coord.proxyBegin(previous: SheetProxyPhase(), current: Self.tracking, location: at, direction: .zero, touchCount: 1))
        func asks() -> [CGSize] {
            r.arbiter.log.compactMap { if case let .owner(_, _, _, translation, _, _, _, _, decided, _) = $0, decided { return translation } else { return nil } }
        }
        #expect(r.coord.caughtUndecided && r.coord.participant!.isMovingWithoutFinger && !r.state.isDecelerating, "caught, not decided")
        #expect(asks().isEmpty, "no ask without a heading")
        let from = r.state.peek.presentationOffset
        r.coord.proxyDidScroll(offset: from, room: nil)
        #expect(asks().isEmpty && r.coord.caughtUndecided, "no movement yet")
        r.coord.proxyDidScroll(offset: CGPoint(x: from.x, y: from.y + 30), room: nil)
        #expect(asks() == [CGSize(width: 0, height: -30)], "the finger's heading, opposite to the content's: \(asks())")
        #expect(!r.coord.caughtUndecided && r.coord.participant!.isMovingWithoutFinger == false)
        r.coord.proxyDidScroll(offset: CGPoint(x: from.x, y: from.y + 60), room: nil)
        #expect(asks().count == 1, "asked once")
        r.coord.proxyCancel()
        #expect(!r.coord.isSequenceActive)

        // A catch that never moves is never asked, and its end clears the sticky flag.
        let t2 = r.state.now()
        r.state.beginDeceleration(x: .rest(position: 0), y: .spring(CriticalSpring(origin: 300, target: 500), start: t2), at: t2)
        #expect(r.coord.proxyBegin(previous: SheetProxyPhase(), current: Self.tracking, location: at, direction: .zero, touchCount: 1))
        #expect(r.coord.caughtUndecided)
        r.coord.proxyCancel()
        #expect(!r.coord.caughtUndecided && asks().count == 1)
    }

    /// The same deferral where the container takes the swipe: tracking ends, nothing is written and nothing releases.
    @Test func aDeferredAskTheContainerWinsEndsTheTrackingAndTheRefreshEnginesHearOfIt() {
        for resolvedAtEnd in [false, true] {
            let reg = ArbitrationRegistrationTests()
            let h = reg.make(.preferred, follows: [.left])
            let c = h.outer.coord
            let refresh = RefreshCoordinator(state: h.outer.state)
            refresh.setSpecs([.trailing: RefresherSpec(action: { _ in })])
            c.refresh = refresh
            let before = h.outer.state.peek.presentationOffset
            #expect(c.proxyBegin(previous: SheetProxyPhase(), current: Self.tracking, location: reg.start, direction: .zero, touchCount: 1))
            #expect(h.outer.state.isTracking)
            refresh.begin(.trailing, runAction: false)                  // waits for the finger
            #expect(refresh.engines[.trailing]?.phase == .idle)
            let moved = CGPoint(x: before.x + 80, y: before.y)
            if !resolvedAtEnd { c.proxyDidScroll(offset: moved, room: nil) }
            #expect(resolvedAtEnd ? h.outer.state.isTracking : !h.outer.state.isTracking, "the container's answer ends the tracking")
            c.proxyWillEnd(uikitVelocity: CGPoint(x: 1, y: 0), panVelocity: .zero, offset: moved, sheetMoved: false, room: nil)
            #expect(!c.isSequenceActive && !h.outer.state.isTracking && !h.outer.state.catchLocksContent && !c.caughtUndecided)
            #expect(h.outer.state.peek.presentationOffset == before && h.outer.delegate.log.isEmpty)
            #expect(refresh.engines[.trailing]?.phase != .idle, "the deferred begin ran at the sequence's end (resolvedAtEnd \(resolvedAtEnd))")
        }
    }

    /// A caught touch that settles without a release still ends the refresh engines' sequence; an ignored cancel does too.
    @Test func aSettleAndAnIgnoredCancelTellTheRefreshEngines() {
        let rig = RefreshRig(.preferred)
        let t = rig.now
        rig.state.beginDeceleration(x: .rest(position: 0), y: .spring(CriticalSpring(origin: -rig.aci.top, target: 200), start: t), at: t)
        rig.tick(3)
        #expect(rig.pan.proxyBegin(previous: SheetProxyPhase(), current: Self.tracking, location: Self.start, direction: .zero, touchCount: 1))
        rig.refresh.begin(.top, runAction: false)
        #expect(rig.engine().phase == .idle && rig.state.isTracking)
        rig.pan.proxyCancel()
        #expect(!rig.state.isTracking && rig.engine().phase != .idle, "the settle ended the sequence for the engines")

        let reg = ArbitrationRegistrationTests()
        let h = reg.make(.preferred, follows: [.left])
        let refresh = RefreshCoordinator(state: h.outer.state)
        refresh.setSpecs([.trailing: RefresherSpec(action: { _ in })])
        h.outer.coord.refresh = refresh
        #expect(!h.outer.coord.proxyBegin(previous: SheetProxyPhase(), current: Self.tracking, location: reg.start,
                                          direction: CGSize(width: -60, height: 0), touchCount: 1))
        h.outer.coord.proxyCancel()
        #expect(!h.outer.coord.isSequenceActive)
    }

    /// A control claim that lands after the proxy's drag began ends it like a cancelled touch (a caught motion settles); the
    /// proxy's later entries find nothing, and the claim's end lets the view take drags again.
    @Test func aControlClaimAfterTheBeginEndsTheProxySequence() {
        let r = make()
        begin(r)
        drag(r, to: 1100, end: false)
        r.coord.controlClaimed(under: Self.start)
        #expect(r.coord.declinedForControl && !r.coord.isSequenceActive && !r.state.isTracking)
        #expect(r.delegate.log.contains("didEndDragging(false)") && r.delegate.seenVelocity == .zero)
        let log = r.delegate.log, offset = r.offset
        r.coord.proxyDidScroll(offset: CGPoint(x: 500, y: 1300), room: nil)
        r.coord.proxyWillEnd(uikitVelocity: CGPoint(x: 0, y: 2), panVelocity: .zero, offset: CGPoint(x: 500, y: 1300), sheetMoved: false,
                             room: nil)
        #expect(r.delegate.log == log && r.offset == offset, "the claimed drag is the control's")
        #expect(!begin(r), "and so is a begin of the same claim")
        r.coord.controlClaimEnded()
        #expect(!r.coord.declinedForControl && begin(r))
        r.coord.proxyCancel()

        // A caught motion that never dragged settles.
        let c = make()
        let t = c.clock.t
        c.state.beginDeceleration(x: .rest(position: 500), y: .spring(CriticalSpring(origin: 1000, target: 1300), start: t), at: t)
        c.tick(3)
        c.delegate.log.removeAll()
        begin(c)
        c.coord.controlClaimed(under: Self.start)
        c.tick(120)
        #expect(!c.state.isTracking && !c.state.catchLocksContent && !c.coord.caughtUndecided && !c.delegate.log.contains("willBeginDragging"))
        c.coord.controlClaimEnded()
    }

    /// The claim's callback (it toggles the proxy pan, whose cancel can reach the delegate at once on 18 and earlier) runs after the
    /// sequence ended: a `willEndDragging` raised from inside it finds no sequence and releases nothing (S3 fix round).
    @Test func aSynchronousPanCancelFromTheClaimCallbackReleasesNothing() {
        let r = make()
        begin(r)
        drag(r, to: 1100, end: false)
        var activeInCallback: [Bool] = []
        var log: [String] = []
        r.coord.onControlClaim = { claimed in
            guard claimed else { return }
            activeInCallback.append(r.coord.isSequenceActive)
            log = r.delegate.log
            r.coord.proxyWillEnd(uikitVelocity: CGPoint(x: 0, y: 3), panVelocity: CGVector(dx: 0, dy: -3000),
                                 offset: CGPoint(x: 500, y: 1100), sheetMoved: false, room: nil)
        }
        r.coord.controlClaimed(under: Self.start)
        #expect(activeInCallback == [false])
        #expect(r.delegate.log == log, "the callback's end added no release: \(r.delegate.log)")
        #expect(r.delegate.seenVelocity == .zero, "the cancel's zero velocity, not the pan's")
        r.coord.controlClaimEnded()
    }

    // MARK: Pinch

    @Test func aPinchOwnedPanAndAZoomBounceStartNoRelease() {
        // A pinch in flight when the pan's release comes.
        let r = make()
        begin(r)
        drag(r, to: 1040, end: false)
        r.coord.handlePinch(.fingerCountChanged(count: 2, remaining: Self.start, time: r.clock.t))
        r.coord.handlePinch(.began(centroid: Self.start, time: r.clock.t))
        r.coord.handlePinch(.changed(magnification: 1.5, centroid: Self.start, time: r.clock.t))
        #expect(r.coord.isPinching)
        let at = r.offset
        r.coord.proxyDidScroll(offset: CGPoint(x: 0, y: 5000), room: nil)
        #expect(r.offset == at, "the pinch owns the offset")
        r.coord.proxyWillEnd(uikitVelocity: CGPoint(x: 0, y: 3), panVelocity: .zero, offset: CGPoint(x: 0, y: 5000), sheetMoved: false,
                             room: nil)
        #expect(!r.delegate.log.contains("willEndDragging") && !r.delegate.log.contains("willBeginDecelerating"), "\(r.delegate.log)")
        #expect(r.delegate.log.contains("didEndDragging(false)"))

        // The bounce after the pinch (scale past its limit).
        let b = make()
        begin(b)   // the pan's touch is down before the pinch (a touch-down during a bounce would catch it)
        b.coord.handlePinch(.fingerCountChanged(count: 2, remaining: Self.start, time: b.clock.t))
        b.coord.handlePinch(.began(centroid: Self.start, time: b.clock.t))
        b.coord.handlePinch(.changed(magnification: 3.6, centroid: Self.start, time: b.clock.t))
        b.coord.handlePinch(.ended(time: b.clock.t))
        #expect(b.state.isZoomBouncing && !b.coord.isPinching)
        b.coord.proxyDidScroll(offset: CGPoint(x: 0, y: 40), room: nil)
        b.coord.proxyWillEnd(uikitVelocity: CGPoint(x: 0, y: 3), panVelocity: .zero, offset: CGPoint(x: 0, y: 40), sheetMoved: false,
                             room: nil)
        #expect(!b.delegate.log.contains("willEndDragging"), "\(b.delegate.log)")

        // A cancel under a pinch likewise.
        let c = make()
        begin(c)
        c.coord.handlePinch(.fingerCountChanged(count: 2, remaining: Self.start, time: c.clock.t))
        c.coord.handlePinch(.began(centroid: Self.start, time: c.clock.t))
        c.coord.handlePinch(.changed(magnification: 1.4, centroid: Self.start, time: c.clock.t))
        c.coord.proxyCancel()
        #expect(!c.delegate.log.contains("willEndDragging") && !c.coord.isSequenceActive)
    }

    #if canImport(UIKit) && os(iOS)
    /// The shell's callbacks reach the entries through closures the owner sets (what step 6 does): a proxy drag moves our state
    /// and its release speaks the same delegate order as the SwiftUI path.
    @Test func theShellsCallbacksDriveTheEntries() {
        let r = make()
        let rig = SheetProxyViewTests.Rig()
        let shell = rig.shell, view = rig.proxy
        let env = r.coord.peekEnvironment()
        shell.sync(SheetMirrorInput(environment: env, isZoomEnabled: true, room: nil), ourOffset: r.offset, room: nil,
                   supportsPerAxisBounce: true)
        #expect(view.contentOffset == r.offset)
        shell.onBeginDragging = {
            r.coord.proxyBegin(previous: SheetProxyPhase(), current: SheetProxyPhase(isTracking: true, isDragging: true),
                               location: Self.start, direction: CGSize(width: 0, height: -12), touchCount: 1)
        }
        shell.onDidScroll = { r.coord.proxyDidScroll(offset: $0, room: nil) }
        shell.onWillEndDragging = { velocity, offset in
            r.coord.proxyWillEnd(uikitVelocity: velocity, panVelocity: CGVector(dx: 0, dy: -1500), offset: offset, sheetMoved: false,
                                 room: nil)
        }
        shell.scrollViewWillBeginDragging(view)
        shell.isAnimatingRefreshInset = true            // UIKit owns the offset (stands in for the finger)
        view.contentOffset = CGPoint(x: 500, y: 1030)
        view.contentOffset = CGPoint(x: 500, y: 1060)
        var target = CGPoint.zero
        shell.scrollViewWillEndDragging(view, withVelocity: CGPoint(x: 0, y: 1.5), targetContentOffset: &target)
        #expect(target == view.contentOffset, "R2: UIKit does not decelerate")
        #expect(order(r.delegate.log) == ["willBeginDragging", "didScroll", "willEndDragging", "didEndDragging(true)",
                                          "willBeginDecelerating"], "\(r.delegate.log)")
        #expect(r.offset.y == 1060)
        shell.teardown()
    }
    #endif
}
