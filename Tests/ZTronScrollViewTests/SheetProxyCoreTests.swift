import CoreGraphics
import Foundation
import SwiftUI
import Testing
import ZTronScrollPhysics
@testable import ZTronScrollView

/// The sheet proxy's pure rules (D87, D89; design SHEET-parity §5 items 2 and 5-9, §7 "Pure core"): geometry mirroring,
/// the idle sync, R2's release hand-off, the tree route's placement, the cancel rule and the touch-down mark.
@Suite struct SheetProxyCoreTests {
    // MARK: Mirroring (item 2)

    /// A vertical list: 390 × 700 viewport, 2000 pt of content, a 52 pt header inset and a 34 pt bottom inset.
    static var list: SheetMirrorInput {
        var i = SheetMirrorInput()
        i.viewport = CGSize(width: 390, height: 700)
        i.boundsX = AxisBounds(contentLength: 390, viewportLength: 390, insets: AxisInsets())
        i.boundsY = AxisBounds(contentLength: 2000, viewportLength: 700, insets: AxisInsets(start: 52, end: 34))
        i.scrollsHorizontally = false
        i.bouncesX = false
        return i
    }

    static func roundTrips(_ i: SheetMirrorInput, extraTop: CGFloat = 0) -> Bool {
        let b = SheetProxyMirror.bounds(of: SheetProxyMirror.geometry(i), extraTop: extraTop)
        let wantX = i.scrollsHorizontally ? i.boundsX : AxisBounds(min: 0, max: 0)
        let wantY = i.scrollsVertically ? i.boundsY : AxisBounds(min: 0, max: 0)
        return abs(b.x.min - wantX.min) < 1e-9 && abs(b.x.max - wantX.max) < 1e-9
            && abs(b.y.min - wantY.min) < 1e-9 && abs(b.y.max - wantY.max) < 1e-9
    }

    @Test func aListMirrorsItsBoundsInsetsAndBounces() {
        let g = SheetProxyMirror.geometry(Self.list)
        #expect(g.size == CGSize(width: 390, height: 700))
        #expect(g.contentInset.top == 52)
        #expect(g.contentSize.height == CGFloat(2034), "1334 pt of travel + the viewport")
        #expect(g.contentSize.width == 390, "an axis the view does not scroll is the viewport's length")
        #expect(g.contentInset.left == 0 && g.contentInset.right == 0 && g.contentInset.bottom == 0)
        #expect(g.bounces && g.bouncesVertically && g.alwaysBounceVertical)
        #expect(!g.bouncesHorizontally && !g.alwaysBounceHorizontal)
        #expect(g.isScrollEnabled && !g.isDirectionalLockEnabled)
        #expect(g.maximumTouches == nil)
        #expect(!SheetProxyMirror.needsPerAxisBounce(g), "the axis that does not bounce does not scroll either")
        #expect(Self.roundTrips(Self.list))
    }

    @Test func theZoomedExtentIsTheScrollFrameNotTheContentTimesZoom() {
        // S1's Z3: a 2× zoomer whose content is 148 pt wide in a 402 pt viewport scrolls the zoomed frame our pan uses.
        var i = SheetMirrorInput()
        i.viewport = CGSize(width: 402, height: 600)
        i.boundsX = AxisBounds(contentLength: 804, viewportLength: 402, insets: AxisInsets())
        i.boundsY = AxisBounds(contentLength: 1200, viewportLength: 600, insets: AxisInsets())
        i.isZoomEnabled = true
        let g = SheetProxyMirror.geometry(i)
        #expect(g.contentSize == CGSize(width: 804, height: 1200))
        #expect(g.maximumTouches == 1, "our pinch owns two-finger pans")
        #expect(Self.roundTrips(i))
    }

    @Test func contentThatFitsStillMirrorsItsInsetsAndAlwaysBounces() {
        var i = Self.list
        i.boundsY = AxisBounds(contentLength: 300, viewportLength: 700, insets: AxisInsets(start: 52, end: 34))
        let g = SheetProxyMirror.geometry(i)
        #expect(g.contentInset.top == 52)
        #expect(g.alwaysBounceVertical, ".automatic bounces an enabled axis whose content fits")
        #expect(Self.roundTrips(i))
    }

    @Test func insetsLargerThanTheViewportGoIntoANegativeEndInset() {
        var i = Self.list
        i.boundsY = AxisBounds(min: -900, max: -900)
        let g = SheetProxyMirror.geometry(i)
        #expect(g.contentSize.height == 0)
        #expect(g.contentInset.bottom == -200)
        #expect(Self.roundTrips(i))
    }

    @Test func theRefresherHoldIsLeftToTheRefreshControl() {
        var i = Self.list
        i.boundsY = AxisBounds(contentLength: 2000, viewportLength: 700, insets: AxisInsets(start: 52 + 60, end: 34))
        i.refresherHoldTop = 60
        let g = SheetProxyMirror.geometry(i)
        #expect(g.contentInset.top == 52, "the control adds its own 60 pt")
        #expect(Self.roundTrips(i, extraTop: 60))
    }

    @Test func aNonBouncingAxisBesideABouncingOneNeedsThePerAxisFlags() {
        var i = Self.list
        i.scrollsHorizontally = true
        i.boundsX = AxisBounds(contentLength: 800, viewportLength: 390, insets: AxisInsets())
        i.bouncesX = false
        let g = SheetProxyMirror.geometry(i)
        #expect(g.bounces && !g.bouncesHorizontally && g.bouncesVertically)
        #expect(SheetProxyMirror.needsPerAxisBounce(g))
        i.bouncesY = false
        let none = SheetProxyMirror.geometry(i)
        #expect(!none.bounces && !SheetProxyMirror.needsPerAxisBounce(none))
    }

    @Test func scrollEnabledAndDirectionalLockFollowOurs() {
        var i = Self.list
        i.isScrollEnabled = false
        i.isDirectionalLockEnabled = true
        let g = SheetProxyMirror.geometry(i)
        #expect(!g.isScrollEnabled && g.isDirectionalLockEnabled)
    }

    // MARK: Idle sync (item 6)

    static let moving: [(String, SheetProxyPhase)] = [
        ("tracking", SheetProxyPhase(isTracking: true)),
        ("dragging", SheetProxyPhase(isDragging: true)),
        ("decelerating", SheetProxyPhase(isDecelerating: true)),
        ("refresh inset animation", SheetProxyPhase(isAnimatingRefreshInset: true)),
    ]

    @Test func didScrollWritesUsOnlyWhileUIKitOwnsTheOffset() {
        for (name, phase) in Self.moving { #expect(SheetProxySync.acceptsDidScroll(phase), "\(name)") }
        #expect(!SheetProxySync.acceptsDidScroll(SheetProxyPhase()))
        #expect(!SheetProxySync.acceptsDidScroll(SheetProxyPhase(isRefreshing: true)))
    }

    @Test func nothingIsWrittenWhileUIKitOwnsTheOffset() {
        let wanted = SheetProxyMirror.geometry(Self.list)
        for (name, phase) in Self.moving {
            let w = SheetProxySync.write(wanted: wanted, ourOffset: CGPoint(x: 0, y: 300), current: SheetProxyGeometry(),
                                         proxyOffset: .zero, phase: phase)
            #expect(w.isEmpty, "\(name): \(w)")
        }
    }

    @Test func anIdleProxyGetsOnlyWhatChanged() {
        let wanted = SheetProxyMirror.geometry(Self.list)
        let same = SheetProxySync.write(wanted: wanted, ourOffset: CGPoint(x: 0, y: 300), current: wanted,
                                        proxyOffset: CGPoint(x: 0, y: 300.005), phase: SheetProxyPhase())
        #expect(same.isEmpty, "no rewrite every frame (S1's probe cost R1's pull)")
        let moved = SheetProxySync.write(wanted: wanted, ourOffset: CGPoint(x: 0, y: 300), current: wanted,
                                         proxyOffset: CGPoint(x: 0, y: 250), phase: SheetProxyPhase())
        #expect(moved.geometry == nil && moved.offset == CGPoint(x: 0, y: 300))
        let movedX = SheetProxySync.write(wanted: wanted, ourOffset: CGPoint(x: 5, y: 300), current: wanted,
                                          proxyOffset: CGPoint(x: 0, y: 300), phase: SheetProxyPhase())
        #expect(movedX.offset == CGPoint(x: 5, y: 300))
        var grown = wanted
        grown.contentSize.height += 400
        let resized = SheetProxySync.write(wanted: grown, ourOffset: CGPoint(x: 0, y: 300), current: wanted,
                                           proxyOffset: CGPoint(x: 0, y: 300), phase: SheetProxyPhase())
        #expect(resized.geometry == grown && resized.offset == nil)
        #expect(!resized.isEmpty)
    }

    @Test func whileTheControlRefreshesItsInsetAndTheOffsetStayUIKits() {
        let current = SheetProxyMirror.geometry(Self.list)
        var wanted = current
        wanted.contentInset.top = 112
        wanted.contentSize.height += 400
        let w = SheetProxySync.write(wanted: wanted, ourOffset: CGPoint(x: 0, y: -112), current: current,
                                     proxyOffset: CGPoint(x: 0, y: -52), phase: SheetProxyPhase(isRefreshing: true))
        #expect(w.offset == nil)
        #expect(w.geometry?.contentInset == current.contentInset)
        #expect(w.geometry?.contentSize.height == current.contentSize.height + 400, "content that grows can be reached")
        let insetOnly = SheetProxySync.write(wanted: { var g = current; g.contentInset.top = 112; return g }(),
                                             ourOffset: CGPoint(x: 0, y: -52), current: current,
                                             proxyOffset: CGPoint(x: 0, y: -52), phase: SheetProxyPhase(isRefreshing: true))
        #expect(insetOnly.isEmpty)
    }

    @Test func aTouchDownCatchesOurMotion() {
        let idle = SheetProxyPhase(), tracking = SheetProxyPhase(isTracking: true)
        #expect(SheetProxySync.catches(from: idle, to: tracking, isOurMotionRunning: true))
        #expect(!SheetProxySync.catches(from: idle, to: tracking, isOurMotionRunning: false))
        #expect(!SheetProxySync.catches(from: tracking, to: tracking, isOurMotionRunning: true))
        #expect(!SheetProxySync.catches(from: idle, to: idle, isOurMotionRunning: true))
    }

    // MARK: Release: R2 (item 5)

    @Test func theSheetMovesBeyondOnePoint() {
        var w = SheetMoveWatch()
        w.note(top: 500)
        #expect(!w.moved && w.topAtBegin == nil, "no drag yet")
        w.begin(top: 400)
        w.note(top: 401)
        #expect(!w.moved)
        w.note(top: 401.5)
        #expect(w.moved)
        w.note(top: 400)
        #expect(w.moved, "once moved, the drag stays held")
        w.begin(top: 400)
        #expect(!w.moved, "a new drag starts clean")
        w.note(top: 398.9)
        #expect(w.moved)
    }

    @Test func theRequestCarriesUIKitsVelocityInFingerPointsPerSecond() {
        let r = SheetRelease.request(origin: CGPoint(x: 0, y: 300), dragStart: CGPoint(x: 0, y: 200), liftTime: 5,
                                     uikitVelocity: CGPoint(x: 0.25, y: 1.5), panVelocity: CGVector(dx: -200, dy: -1400),
                                     sheetMoved: false, caughtAt: 4.5, caughtVelocity: CGVector(dx: 0, dy: 800))
        #expect(r.fallbackVelocity == CGVector(dx: -250, dy: -1500))
        #expect(r.springBackVelocity == CGVector(dx: -200, dy: -1400))
        #expect(!r.zeroVelocity && r.lock == nil)
        #expect(r.origin == CGPoint(x: 0, y: 300) && r.dragStart == CGPoint(x: 0, y: 200) && r.liftTime == 5)
        #expect(r.caughtAt == 4.5 && r.caughtVelocity == CGVector(dx: 0, dy: 800))
        #expect(SheetRelease.request(origin: .zero, dragStart: .zero, liftTime: 5, uikitVelocity: CGPoint(x: 0, y: 3),
                                     panVelocity: .zero, sheetMoved: true).zeroVelocity)
        #expect(SheetRelease.uikitTarget(contentOffset: CGPoint(x: 3, y: 4)) == CGPoint(x: 3, y: 4))
    }

    /// `endDrag` with an empty tracker, as the shell calls it: UIKit's velocity is the fallback.
    @MainActor static func rest(after r: ReleaseRequest) -> CGFloat {
        let s = ZTronScrollState()
        s.setMetrics(ScrollMetrics(viewportSize: CGSize(width: 100, height: 200),
                                   contentSize: CGSize(width: 100, height: 4000), displayScale: 2))
        s.track(offset: r.origin, zoom: 1)
        s.beginTracking(); s.beginDragging()
        let env = PanSessionTests.env { $0.axes = .vertical; $0.boundsY = AxisBounds(min: 0, max: 3800) }
        let (_, my) = s.endDrag(r, tracker: PointVelocityTracker(), env: env, settings: ReleaseSettings())
        return my.endPosition
    }

    @Test @MainActor func ourPipelineLandsWhereUIKitsVelocityTakesItAndNowhereWhenTheSheetMoved() {
        let origin = CGPoint(x: 0, y: 300)
        let fling = SheetRelease.request(origin: origin, dragStart: CGPoint(x: 0, y: 200), liftTime: .nan,
                                         uikitVelocity: CGPoint(x: 0, y: 1.5), panVelocity: CGVector(dx: 0, dy: -1500),
                                         sheetMoved: false)
        // The same release as our own pan's with a 1500 pt/s upward finger and no tracker samples.
        let ours = Self.rest(after: ReleaseRequest(origin: origin, dragStart: CGPoint(x: 0, y: 200), liftTime: .nan,
                                                   fallbackVelocity: CGVector(dx: 0, dy: -1500)))
        let landed = Self.rest(after: fling)
        #expect(landed == ours, "R2 is our pipeline fed UIKit's velocity: \(landed) vs \(ours)")
        let natural = TargetSnapping.projectedRest(origin: 300, velocity: 1500, rate: .normal)
        #expect(abs(landed - natural) < 8, "content moves down the list near the decay's projection: \(landed) vs \(natural)")
        let held = SheetRelease.request(origin: origin, dragStart: CGPoint(x: 0, y: 200), liftTime: .nan,
                                        uikitVelocity: CGPoint(x: 0, y: 1.5), panVelocity: CGVector(dx: 0, dy: -1500),
                                        sheetMoved: true)
        #expect(Self.rest(after: held) == 300, "the sheet held the content: no fling")
    }

    // MARK: Nesting: the tree route (item 7)

    @Test func aViewAloneOrInSwiftUIsScrollViewUsesTheHitHost() {
        let inner = CGRect(x: 20, y: 300, width: 350, height: 200)
        #expect(SheetNestPlacement.decide(inner: inner, outer: nil) == .hitHost)
        let other = SheetNestPlacement.Outer(viewport: .zero, contentOffset: .zero, isOnProxyPathInSameSheet: false)
        #expect(SheetNestPlacement.decide(inner: inner, outer: other) == .hitHost)
        #expect(!SheetNestPlacement.linksFailure)
    }

    @Test func theInnerProxyIsFramedInTheOuterContentAndKeepsItsFrameWhileTheOuterScrolls() {
        let outerViewport = CGRect(x: 0, y: 100, width: 390, height: 700)
        let before = SheetNestPlacement.decide(
            inner: CGRect(x: 20, y: 400, width: 350, height: 200),
            outer: SheetNestPlacement.Outer(viewport: outerViewport, contentOffset: CGPoint(x: 0, y: 50),
                                            isOnProxyPathInSameSheet: true))
        #expect(before == .insideOuterProxy(frame: CGRect(x: 20, y: 350, width: 350, height: 200)))
        // The outer scrolls 120 pt: the inner moves up on screen by as much.
        let after = SheetNestPlacement.decide(
            inner: CGRect(x: 20, y: 280, width: 350, height: 200),
            outer: SheetNestPlacement.Outer(viewport: outerViewport, contentOffset: CGPoint(x: 0, y: 170),
                                            isOnProxyPathInSameSheet: true))
        #expect(after == before)
    }

    @Test func theInnerFrameIsRewrittenOnlyWhileTheOuterIsIdle() {
        #expect(SheetNestPlacement.reframes(outerPhase: SheetProxyPhase()))
        #expect(SheetNestPlacement.reframes(outerPhase: SheetProxyPhase(isRefreshing: true)))
        for (name, phase) in Self.moving { #expect(!SheetNestPlacement.reframes(outerPhase: phase), "\(name)") }
    }

    // MARK: Controls and the mark (items 8, 9)

    static let frame = CGRect(x: 0, y: 100, width: 390, height: 700)

    @Test func everyTouchMayBeCancelled() {
        #expect(SheetTouchGate.touchesShouldCancel)
    }

    @Test func theMarkComesFromTheRepresentableFrom18() {
        #expect(SheetMarkSource.source(osMajor: 17) == .none)
        #expect(SheetMarkSource.source(osMajor: 18) == .representable)
        #expect(SheetMarkSource.source(osMajor: 27) == .representable)
    }

    @Test func aTouchOutsideTheProxyFrameIsNotReceived() {
        var g = SheetTouchGate()
        let r280 = g.receive(touchDownAt: 1, location: CGPoint(x: 10, y: 50), proxyFrame: Self.frame, isFirstTouch: true)
        #expect(!r280)
        let r281 = g.receive(touchDownAt: 1.1, location: CGPoint(x: 10, y: 300), proxyFrame: Self.frame, isFirstTouch: false)
        #expect(!r281,
                "a second finger follows the first one's answer")
        #expect(!g.shouldBegin(source: .none))
        #expect(!g.shouldBegin(source: .representable))
    }

    @Test func aMarkedTouchBeginsAndAnUnmarkedOneDoesNot() {
        var g = SheetTouchGate()
        let r289 = g.receive(touchDownAt: 2, location: CGPoint(x: 10, y: 300), proxyFrame: Self.frame, isFirstTouch: true)
        #expect(r289)
        #expect(g.shouldBegin(source: .none), "≤ 17: no confirmation (open for S3)")
        #expect(!g.shouldBegin(source: .representable), "an overlay above the viewport: no mark (O1-O6)")
        g.mark(touchDownAt: 2)
        #expect(g.shouldBegin(source: .representable))
        let r294 = g.receive(touchDownAt: 2.2, location: CGPoint(x: 10, y: 10), proxyFrame: Self.frame, isFirstTouch: false)
        #expect(r294)
        g.sequenceEnded()
        #expect(g.acceptedTouchDown == nil && g.markedTouchDown == nil)
        #expect(!g.shouldBegin(source: .none))
    }

    @Test func aStaleMarkFromAnEarlierTouchDoesNotConfirm() {
        var g = SheetTouchGate()
        g.mark(touchDownAt: 1)
        let r303 = g.receive(touchDownAt: 3, location: CGPoint(x: 10, y: 300), proxyFrame: Self.frame, isFirstTouch: true)
        #expect(r303)
        #expect(!g.shouldBegin(source: .representable))
        g.mark(touchDownAt: 3 + SheetTouchGate.timeTolerance / 2)
        #expect(g.shouldBegin(source: .representable))
    }
}
