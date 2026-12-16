#if canImport(UIKit) && os(iOS)
import SwiftUI
import Testing
import UIKit
import ZTronScrollPhysics
@testable import ZTronScrollView

// S3 step 2 (design docs/design/SHEET-parity.md §14.2): the proxy view and its delegate on a real `UIWindow`, driven directly (the
// D60 U3 shell-test precedent). The decisions are `SheetProxyCoreTests`'; these tests pin what the shell reads from UIKit and what
// it applies: the constants, the pan's gate and order, the diff-only writes, the delegate mapping and the teardown.

/// A touch whose location (in any view) and timestamp the test sets.
final class ProxyTouch: UITouch {
    var at = CGPoint.zero
    var time: TimeInterval = 1
    var phaseValue = UITouch.Phase.began
    override func location(in view: UIView?) -> CGPoint { at }
    override var timestamp: TimeInterval { time }
    override var phase: UITouch.Phase { phaseValue }
}

/// An event that reports the touches the test says are down.
final class ProxyEvent: UIEvent {
    var down: Set<UITouch>?
    override var allTouches: Set<UITouch>? { down }
}

@MainActor
@Suite(.serialized)
struct SheetProxyViewTests {
    /// A window with a host view, and a proxy at (20, 100) of 200 x 300 in the host's coordinates.
    @MainActor struct Rig {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 640))
        let host = UIView(frame: CGRect(x: 0, y: 0, width: 320, height: 640))
        let shell: SheetProxyShell
        var proxy: SheetProxyView { shell.view }

        init(attach: Bool = true) {
            shell = SheetProxyShell()
            window.addSubview(host)
            if attach {
                host.insertSubview(shell.view, at: 0)
                shell.view.frame = CGRect(x: 20, y: 100, width: 200, height: 300)
            }
        }

        static func geometry(_ change: (inout SheetMirrorInput) -> Void = { _ in }) -> SheetProxyGeometry {
            var i = SheetMirrorInput()
            i.viewport = CGSize(width: 200, height: 300)
            i.boundsY = AxisBounds(min: 0, max: 500)
            i.scrollsHorizontally = false
            change(&i)
            return SheetProxyMirror.geometry(i)
        }

        func touch(_ p: CGPoint, time: TimeInterval = 1) -> ProxyTouch {
            let t = ProxyTouch()
            t.at = p
            t.time = time
            return t
        }
    }

    // MARK: Constants and placement

    @Test func theConstantsOfTheShell() {
        let rig = Rig(), p = rig.proxy
        #expect(p.contentInsetAdjustmentBehavior == .never && !p.scrollsToTop)
        #expect(!p.showsHorizontalScrollIndicator && !p.showsVerticalScrollIndicator)
        #expect(p.backgroundColor == .clear && !p.isOpaque)
        #expect(!p.isAccessibilityElement && p.accessibilityElementsHidden)
        #expect(p.canCancelContentTouches && p.delegate === rig.shell)
        #expect(p.touchesShouldCancel(in: UIView()) && p.touchesShouldCancel(in: UISlider()))
        #expect(p.hitTest(CGPoint(x: 50, y: 50), with: nil) == nil)
    }

    /// The proxy is never a touch target, so a pan left on it never begins: it must live on a host.
    @Test func thePanMustLiveOnAHost() {
        var rig = Rig()
        let pan = rig.proxy.panGestureRecognizer
        rig.window.layoutIfNeeded()
        #expect(pan.view === rig.proxy)
        let inside = CGPoint(x: 120, y: 250)
        #expect(rig.host.hitTest(inside, with: nil) === rig.host && rig.host.gestureRecognizers?.contains(pan) != true)
        rig.proxy.movePan(to: rig.host)
        #expect(pan.view === rig.host && rig.host.gestureRecognizers?.contains(pan) == true)
        rig.proxy.restorePan()
        #expect(pan.view === rig.proxy && rig.host.gestureRecognizers?.contains(pan) != true)
        rig.proxy.restorePan()                                                    // already home: nothing moves
        #expect(pan.view === rig.proxy)
        rig = Rig(attach: false)
        #expect(rig.proxy.superview == nil)
    }

    // MARK: The pan's gate

    /// Hook-level: the stamp's touch is delivered to its own `touchesBegan` (no window event), as UIKit would deliver it.
    private func stampTouch(_ p: SheetProxyView, host: UIView, _ touch: ProxyTouch) -> SheetTouchStamp {
        p.movePan(to: host)
        let stamp = host.gestureRecognizers!.compactMap { $0 as? SheetTouchStamp }[0]
        stamp.reset()                                                           // UIKit resets it between sequences
        stamp.touchesBegan([touch], with: UIEvent())
        return stamp
    }

    @Test func theFirstTouchIsStampedAndFilteredToTheViewportWithoutShouldReceive() {
        let rig = Rig(), p = rig.proxy
        var stamp = stampTouch(p, host: rig.host, rig.touch(CGPoint(x: 100, y: 150), time: 3))
        #expect(p.gate.acceptedTouchDown == 3)
        stamp = stampTouch(p, host: rig.host, rig.touch(CGPoint(x: 300, y: 150), time: 4))
        #expect(p.gate.acceptedTouchDown == nil)
        // The stamp never touches the pan's behaviour: it is passive and has no delegate.
        #expect(!stamp.cancelsTouchesInView && !stamp.delaysTouchesBegan && !stamp.delaysTouchesEnded && stamp.delegate == nil)
        // Two fingers down at once: the earlier one is the sequence's first touch.
        stamp.reset()
        stamp.touchesBegan([rig.touch(CGPoint(x: 500, y: 150), time: 8.5), rig.touch(CGPoint(x: 50, y: 150), time: 9)], with: UIEvent())
        #expect(p.gate.acceptedTouchDown == nil, "the earlier touch is outside the frame")
        // A touch-less call and a stamp without a proxy are inert.
        stamp.reset()
        stamp.touchesBegan([], with: UIEvent())
        #expect(p.gate.acceptedTouchDown == nil)
        stamp.onFirstTouch = nil
        stamp.reset()
        stamp.touchesBegan([rig.touch(CGPoint(x: 100, y: 150), time: 6)], with: UIEvent())
        #expect(p.gate.acceptedTouchDown == nil, "no hook: the gate hears nothing")
        // A pinch beside the pan: UIKit's answer for it, and the pan's gate is not disturbed by it.
        _ = p.receive(touchDownAt: 5, location: CGPoint(x: 100, y: 150), isFirstTouch: true)
        let pinch = UIPinchGestureRecognizer()
        #expect(p.gestureRecognizerShouldBegin(pinch), "UIKit's own answer for a pinch")
        #expect(p.gate.acceptedTouchDown == 5)
        #expect(p.receive(touchDownAt: 7, location: CGPoint(x: 900, y: 900), isFirstTouch: false))   // later touches follow the first
    }

    /// M3a / M3b through the stamp: later touches (a second event, or the same event's other touch) reach the gate with their window place.
    @Test func theStampReportsLaterFingersToTheGateByIdentity() {
        let rig = Rig(), p = rig.proxy
        p.markSource = .representable
        let stamp = stampTouch(p, host: rig.host, rig.touch(CGPoint(x: 100, y: 150), time: 3))   // first finger, inside the frame
        stamp.touchesBegan([rig.touch(CGPoint(x: 140, y: 220), time: 6)], with: UIEvent())          // a second event: the second finger
        #expect(p.gate.acceptedTouches.map(\.time) == [3, 6])
        #expect(!p.gestureRecognizerShouldBegin(p.panGestureRecognizer))
        _ = p.gate
        // One event, two touches with equal times: the earliest (a tie) is the first, the other is a later touch.
        p.panGestureRecognizer.isEnabled = true
        stamp.reset()
        stamp.touchesBegan([rig.touch(CGPoint(x: 100, y: 150), time: 9), rig.touch(CGPoint(x: 140, y: 220), time: 9)], with: UIEvent())
        #expect(p.gate.acceptedTouches.count == 2 && p.gate.acceptedTouches.allSatisfy { $0.time == 9 })
        p.mark(touchDownAt: 9, at: CGPoint(x: 140, y: 220))
        #expect(p.gestureRecognizerShouldBegin(p.panGestureRecognizer), "the viewport's finger was marked")
    }

    @Test func theStampAndThePanTravelTogetherAndTheStampStartsEachSequenceByClosingTheGate() {
        let rig = Rig(), s = rig.shell, p = rig.proxy
        p.movePan(to: rig.host)
        #expect(rig.host.gestureRecognizers?.count == 2)
        let other = UIView()
        p.movePan(to: other)
        #expect(rig.host.gestureRecognizers?.isEmpty ?? true && other.gestureRecognizers?.count == 2)
        p.restorePan()
        #expect(other.gestureRecognizers?.isEmpty ?? true)
        // A fresh touch with no state write closes a gate a vetoed pan left open.
        let node = FakeSheetNode("sheet", .sheet)
        node.canExpand = true
        s.sheetNode = node
        let room = Self.collapsedRoom
        s.sync(Self.mirror(room: room), ourOffset: CGPoint(x: 0, y: -64), room: room)
        p.movePan(to: rig.host)
        _ = p.receive(touchDownAt: 1, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        p.reattribute = { true }
        p.pushGate?(CGPoint(x: 0, y: -20))                         // the gate opens (a later recognizer then vetoes the pan)
        #expect(p.contentInset.top == 64)
        _ = stampTouch(p, host: rig.host, rig.touch(CGPoint(x: 10, y: 10), time: 2))
        #expect(p.contentInset.top == 240 + SheetHeaderRoom.length, "restored by the next sequence's first touch")
    }

    @Test func shouldBeginRunsTheGateThenTheAttributionThenUIKitThenThePushGate() {
        let rig = Rig(), p = rig.proxy, pan = p.panGestureRecognizer
        p.apply(SheetProxyWrite(geometry: Rig.geometry(), offset: nil), supportsPerAxisBounce: true)
        var log: [String] = []
        p.reattribute = { log.append("attribute"); return true }
        p.pushGate = { log.append("push \(Int($0.x)),\(Int($0.y))") }
        // No touch received: the gate says no, and nothing after it runs.
        #expect(!p.gestureRecognizerShouldBegin(pan) && log.isEmpty)
        // A received touch, a stale attribution: no, and the push gate is not asked.
        p.reattribute = { log.append("attribute"); return false }
        _ = p.receive(touchDownAt: 1, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        #expect(!p.gestureRecognizerShouldBegin(pan) && log == ["attribute"] && p.gate.acceptedTouchDown == nil)
        // All yes: the push gate is asked once, with the pan's translation.
        log = []
        p.reattribute = { log.append("attribute"); return true }
        _ = p.receive(touchDownAt: 1, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        #expect(p.gestureRecognizerShouldBegin(pan) && log == ["attribute", "push 0,0"])
        // No hooks: accepted as is. Another recognizer is UIKit's alone.
        p.reattribute = nil
        p.pushGate = nil
        _ = p.receive(touchDownAt: 1, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        #expect(p.gestureRecognizerShouldBegin(pan))
        #expect(p.gestureRecognizerShouldBegin(UITapGestureRecognizer()) == p.gestureRecognizerShouldBegin(UITapGestureRecognizer()))
    }

    @Test func theMarkSourceNeedsAMarkForThatTouch() {
        let rig = Rig(), p = rig.proxy, pan = p.panGestureRecognizer
        p.apply(SheetProxyWrite(geometry: Rig.geometry(), offset: nil), supportsPerAxisBounce: true)
        p.markSource = SheetMarkSource.source(osMajor: 18)
        _ = p.receive(touchDownAt: 5, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        #expect(!p.gestureRecognizerShouldBegin(pan))
        _ = p.receive(touchDownAt: 5, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        p.mark(touchDownAt: 5.00001)
        #expect(p.gestureRecognizerShouldBegin(pan))
        p.markSource = SheetMarkSource.source(osMajor: 17)
        #expect(p.markSource == .none)
    }

    @Test func thePansStatesReachTheHookAndEndTheGate() {
        let rig = Rig(), p = rig.proxy
        let pan = ScriptedPan()
        var states: [UIGestureRecognizer.State] = []
        p.onPanState = { states.append($0) }
        var closed = 0
        p.closePushGate = { closed += 1 }
        for s in [UIGestureRecognizer.State.began, .changed, .ended, .cancelled] {
            _ = p.receive(touchDownAt: 1, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
            pan.scriptedState = s
            p.panFired(pan)
            #expect(p.gate.acceptedTouchDown == (s == .began || s == .changed ? 1 : nil))
        }
        #expect(states == [.began, .changed, .ended, .cancelled] && closed == 2, "the gate closes at the target-action's end states")
        p.onPanState = nil
        p.closePushGate = nil
        p.panFired(pan)
    }

    // MARK: Geometry

    /// Only what `SheetProxySync.write` marks is applied, and a second identical request is empty: nothing UIKit adjusts or
    /// clamps is touched, so no `didScroll` and no offset change follow it.
    @Test(arguments: [true, false]) func aWriteAppliesTheMarkedFieldsAndANoOpWritesNothing(perAxis: Bool) {
        let rig = Rig(), p = rig.proxy
        var scrolls = 0
        rig.shell.isAnimatingRefreshInset = true
        rig.shell.onDidScroll = { _ in scrolls += 1 }
        let wanted = SheetProxyView.comparable(Rig.geometry { $0.bouncesX = true; $0.bouncesY = false; $0.scrollsHorizontally = true },
                                               supportsPerAxisBounce: perAxis)
        let w1 = SheetProxySync.write(wanted: wanted, ourOffset: CGPoint(x: 0, y: 40), current: p.geometry(supportsPerAxisBounce: perAxis),
                                      proxyOffset: p.contentOffset, phase: rig.shell.view.phase(isAnimatingRefreshInset: false))
        #expect(w1.geometry != nil && w1.offset == CGPoint(x: 0, y: 40))
        p.apply(w1, supportsPerAxisBounce: perAxis)
        #expect(p.geometry(supportsPerAxisBounce: perAxis) == wanted, "\(p.geometry(supportsPerAxisBounce: perAxis)) vs \(wanted)")
        #expect(p.contentOffset == CGPoint(x: 0, y: 40))
        #expect(p.bounds.size == CGSize(width: 200, height: 300) && p.panGestureRecognizer.maximumNumberOfTouches > 1)
        let w2 = SheetProxySync.write(wanted: wanted, ourOffset: CGPoint(x: 0, y: 40), current: p.geometry(supportsPerAxisBounce: perAxis),
                                      proxyOffset: p.contentOffset, phase: SheetProxyPhase())
        #expect(w2.isEmpty)
        scrolls = 0
        p.apply(w2, supportsPerAxisBounce: perAxis)
        #expect(scrolls == 0 && p.contentOffset == CGPoint(x: 0, y: 40))
        // One touch while zoom is on, UIKit's own count after it.
        let zoomed = SheetProxyView.comparable(Rig.geometry { $0.isZoomEnabled = true }, supportsPerAxisBounce: perAxis)
        p.apply(SheetProxyWrite(geometry: zoomed, offset: nil), supportsPerAxisBounce: perAxis)
        #expect(p.panGestureRecognizer.maximumNumberOfTouches == 1 && p.geometry(supportsPerAxisBounce: perAxis).maximumTouches == 1)
        p.apply(SheetProxyWrite(geometry: wanted, offset: nil), supportsPerAxisBounce: perAxis)
        #expect(p.geometry(supportsPerAxisBounce: perAxis).maximumTouches == nil)
    }

    @Test func theComparableGeometryFollowsTheOS() {
        var g = Rig.geometry()
        g.bounces = true
        g.bouncesHorizontally = false
        g.bouncesVertically = true
        #expect(SheetProxyView.comparable(g, supportsPerAxisBounce: true) == g)
        let flat = SheetProxyView.comparable(g, supportsPerAxisBounce: false)
        #expect(flat.bouncesHorizontally && flat.bouncesVertically)
        g.bounces = false
        let off = SheetProxyView.comparable(g, supportsPerAxisBounce: false)
        #expect(!off.bouncesHorizontally && !off.bouncesVertically)
    }

    @Test func aWriteOnlyResizesWhenTheSizeDiffers() {
        let rig = Rig(), p = rig.proxy
        let g = Rig.geometry()
        p.apply(SheetProxyWrite(geometry: g, offset: nil), supportsPerAxisBounce: true)
        #expect(p.frame == CGRect(x: 20, y: 100, width: 200, height: 300))
        var taller = g
        taller.size.height = 340
        p.apply(SheetProxyWrite(geometry: taller, offset: nil), supportsPerAxisBounce: true)
        #expect(p.frame == CGRect(x: 20, y: 100, width: 200, height: 340))
    }

    // MARK: The delegate

    @Test func theDelegateMapsUIKitsCallsToTheCore() {
        let rig = Rig(), s = rig.shell, p = rig.proxy
        p.apply(SheetProxyWrite(geometry: Rig.geometry(), offset: CGPoint(x: 0, y: 25)), supportsPerAxisBounce: true)
        var log: [String] = []
        s.onBeginDragging = { log.append("begin") }
        s.onDidScroll = { log.append("scroll \(Int($0.y))") }
        s.onWillEndDragging = { log.append("end \($0.y) \(Int($1.y))") }
        s.onDidEndDragging = { log.append("did \($0)") }
        s.scrollViewWillBeginDragging(p)
        // Our own write's `didScroll` comes while UIKit does not own the offset: dropped.
        s.scrollViewDidScroll(p)
        #expect(log == ["begin"] && !s.phase.ownsOffset)
        s.isAnimatingRefreshInset = true
        s.scrollViewDidScroll(p)
        #expect(log == ["begin", "scroll 25"] && s.phase.ownsOffset)
        var target = CGPoint(x: 9, y: 9)
        s.scrollViewWillEndDragging(p, withVelocity: CGPoint(x: 0, y: 1.5), targetContentOffset: &target)
        #expect(target == p.contentOffset && log.last == "end 1.5 25")
        s.scrollViewDidEndDragging(p, willDecelerate: false)
        #expect(log.last == "did false")
        // Without hooks the calls are safe.
        s.teardown()
        target = CGPoint(x: 9, y: 9)
        s.scrollViewWillBeginDragging(p)
        s.scrollViewDidScroll(p)
        s.scrollViewWillEndDragging(p, withVelocity: .zero, targetContentOffset: &target)
        s.scrollViewDidEndDragging(p, willDecelerate: true)
        #expect(log.count == 4 && target == p.contentOffset)
    }

    @Test func thePhaseReadsUIKitsStateAndTheRefreshControl() {
        let rig = Rig(), p = rig.proxy
        #expect(p.phase(isAnimatingRefreshInset: false) == SheetProxyPhase())
        #expect(p.phase(isAnimatingRefreshInset: true).isAnimatingRefreshInset)
        let rc = UIRefreshControl()
        p.refreshControl = rc
        #expect(!rig.shell.phase.isRefreshing)
        rc.beginRefreshing()
        #expect(rig.shell.phase.isRefreshing)
    }

    // MARK: Idle sync (§14.2 step 3)

    static let collapsedRoom = SheetHeaderRoom(edge: -240, viewport: 420, collapseDistance: 176)

    /// The header list's mirror (`SheetHeaderRoomTests.environment`): 402 x 420, 240 pt header inset, 3100 pt to scroll.
    static func mirror(_ change: (inout PanEnvironment) -> Void = { _ in }, zoom: Bool = false,
                       room: SheetHeaderRoom? = nil, hold: CGFloat = 0) -> SheetMirrorInput {
        var e = SheetHeaderRoomTests.environment
        e.isScrollEnabled = true
        change(&e)
        return SheetMirrorInput(environment: e, refresherHoldTop: hold, isZoomEnabled: zoom, room: room)
    }

    @Test(arguments: [true, false]) func theIdleSyncMirrorsOurGeometryAndOffset(perAxis: Bool) {
        let rig = Rig(), s = rig.shell, p = rig.proxy
        var scrolls = 0
        s.onDidScroll = { _ in scrolls += 1 }
        let w1 = s.sync(Self.mirror(), ourOffset: CGPoint(x: 0, y: 500), room: nil, supportsPerAxisBounce: perAxis)
        #expect(w1.geometry != nil && w1.offset == CGPoint(x: 0, y: 500))
        #expect(p.bounds.size == CGSize(width: 402, height: 420) && p.contentInset.top == 240)
        #expect(p.contentSize == CGSize(width: 402, height: 3100 + 420) && p.contentOffset == CGPoint(x: 0, y: 500))
        #expect(p.isScrollEnabled && s.room == nil)
        // Our own write's `didScroll` came while UIKit did not own the offset: dropped. A second sync writes nothing.
        #expect(scrolls == 0)
        let w2 = s.sync(Self.mirror(), ourOffset: CGPoint(x: 0, y: 500), room: nil, supportsPerAxisBounce: perAxis)
        #expect(w2.isEmpty && scrolls == 0 && p.contentOffset == CGPoint(x: 0, y: 500))
        // Zoom 2x: a bounds-based content size and one touch.
        _ = s.sync(Self.mirror({ $0.boundsY = AxisBounds(min: -480, max: 6000) }, zoom: true), ourOffset: CGPoint(x: 0, y: 500),
                   room: nil, supportsPerAxisBounce: perAxis)
        #expect(p.contentSize.height == 6420 && p.contentInset.top == 480 && p.panGestureRecognizer.maximumNumberOfTouches == 1)
    }

    @Test func noWriteWhileUIKitOwnsTheOffsetAndOnlyTheSizeWhileRefreshing() {
        let rig = Rig(), s = rig.shell, p = rig.proxy
        _ = s.sync(Self.mirror(), ourOffset: CGPoint(x: 0, y: 500), room: nil, supportsPerAxisBounce: true)
        // UIKit animates the refresh inset: nothing at all is written.
        s.isAnimatingRefreshInset = true
        let held = s.sync(Self.mirror({ $0.boundsY = AxisBounds(min: -100, max: 900) }), ourOffset: CGPoint(x: 0, y: 40),
                          room: nil, supportsPerAxisBounce: true)
        #expect(held.isEmpty && p.contentOffset == CGPoint(x: 0, y: 500) && p.contentInset.top == 240)
        s.isAnimatingRefreshInset = false
        // Refreshing: the control holds the inset and the offset; the rest follows (content that grows can be reached).
        let rc = UIRefreshControl()
        p.refreshControl = rc
        rc.beginRefreshing()
        let inset = p.contentInset, offset = p.contentOffset
        let grown = s.sync(Self.mirror({ $0.boundsY = AxisBounds(min: -100, max: 9000) }), ourOffset: CGPoint(x: 0, y: 40),
                           room: nil, supportsPerAxisBounce: true)
        #expect(grown.geometry != nil && grown.offset == nil)
        #expect(p.contentInset == inset && p.contentOffset == offset && p.contentSize.height == 9420)
    }

    @Test func theRoomRaisesTheTopInsetAndOurOffsetIsTheBandsOfTheProxys() {
        let rig = Rig(), s = rig.shell, p = rig.proxy
        _ = s.sync(Self.mirror(room: Self.collapsedRoom), ourOffset: CGPoint(x: 0, y: -64), room: Self.collapsedRoom, supportsPerAxisBounce: true)
        #expect(p.contentInset.top == 240 + SheetHeaderRoom.length && p.contentOffset.y == -64 && s.room == Self.collapsedRoom)
        // Past our top edge the proxy moves 1:1 and our offset is the band's displacement; syncing it back leaves the proxy.
        let ours = Self.collapsedRoom.ours(fromProxy: -300)
        #expect(ours > -300 && ours < -240)
        let w = s.sync(Self.mirror(room: Self.collapsedRoom), ourOffset: CGPoint(x: 0, y: ours), room: Self.collapsedRoom, supportsPerAxisBounce: true)
        #expect(abs(p.contentOffset.y + 300) < 0.01 && w.geometry == nil)
        // The mirror's room flag follows the room argument, not the input's.
        s.sync(Self.mirror(room: Self.collapsedRoom), ourOffset: CGPoint(x: 0, y: -64), room: nil, supportsPerAxisBounce: true)
        #expect(p.contentInset.top == 240 && s.room == nil)
    }

    @Test func thePushGateWritesOnlyTheTopInsetAndTheNextIdleWriteRestoresTheRoom() {
        let rig = Rig(), s = rig.shell, p = rig.proxy
        let node = FakeSheetNode("sheet", .sheet)
        node.canExpand = true
        s.sheetNode = node
        let room = Self.collapsedRoom
        s.sync(Self.mirror(room: room), ourOffset: CGPoint(x: 0, y: -64), room: room, supportsPerAxisBounce: true)
        let size = p.contentSize, offset = p.contentOffset, left = p.contentInset.left, bottom = p.contentInset.bottom
        // The installed hook is the shell's: a push up with the header collapsed opens the gate.
        p.pushGate?(CGPoint(x: 0, y: -20))
        #expect(p.contentInset.top == 64 && p.contentOffset == offset && p.contentSize == size)
        #expect(p.contentInset.left == left && p.contentInset.bottom == bottom)
        // The drag failed (a veto): the next idle write restores the room and leaves the offset.
        let w = s.sync(Self.mirror(room: room), ourOffset: CGPoint(x: 0, y: -64), room: room, supportsPerAxisBounce: true)
        #expect(w.geometry != nil && p.contentInset.top == 240 + SheetHeaderRoom.length && p.contentOffset == offset)
        // A pull, a push with the header open, a sheet that cannot expand, no room and no sheet keep the room.
        s.openPushGate(translation: CGPoint(x: 0, y: 20))
        #expect(p.contentInset.top == 240 + SheetHeaderRoom.length)
        node.canExpand = false
        s.openPushGate(translation: CGPoint(x: 0, y: -20))
        #expect(p.contentInset.top == 240 + SheetHeaderRoom.length)
        s.sheetNode = nil
        s.openPushGate(translation: CGPoint(x: 0, y: -20))
        #expect(p.contentInset.top == 240 + SheetHeaderRoom.length)
        node.canExpand = true
        s.sheetNode = node
        s.sync(Self.mirror(room: room), ourOffset: CGPoint(x: 0, y: -240), room: room, supportsPerAxisBounce: true)
        s.openPushGate(translation: CGPoint(x: 0, y: -20))
        #expect(p.contentInset.top == 240 + SheetHeaderRoom.length, "the header is still open")
        s.sync(Self.mirror(), ourOffset: CGPoint(x: 0, y: -64), room: nil, supportsPerAxisBounce: true)
        s.openPushGate(translation: CGPoint(x: 0, y: -20))
        #expect(p.contentInset.top == 240, "no room, no gate")
    }

    /// The gate is asked from `gestureRecognizerShouldBegin`, with the pan's own translation (zero here: no gate).
    @Test func shouldBeginAsksTheInstalledPushGate() {
        let rig = Rig(), s = rig.shell, p = rig.proxy
        let node = FakeSheetNode("sheet", .sheet)
        node.canExpand = true
        s.sheetNode = node
        s.sync(Self.mirror(room: Self.collapsedRoom), ourOffset: CGPoint(x: 0, y: -64), room: Self.collapsedRoom, supportsPerAxisBounce: true)
        _ = p.receive(touchDownAt: 1, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        #expect(p.gestureRecognizerShouldBegin(p.panGestureRecognizer))
        #expect(p.contentInset.top == 240 + SheetHeaderRoom.length, "a zero translation is no push")
    }

    /// Hook-level: a drag that ended after `shouldBegin` returned true leaves the gate open; `closePushGate` restores the room.
    @Test func closingThePushGateRestoresTheRoomsInsetOnlyWhenItDiffers() {
        let rig = Rig(), s = rig.shell, p = rig.proxy
        s.closePushGate()                                            // no sync yet: nothing to restore
        let node = FakeSheetNode("sheet", .sheet)
        node.canExpand = true
        s.sheetNode = node
        let room = Self.collapsedRoom
        s.sync(Self.mirror(room: room), ourOffset: CGPoint(x: 0, y: -64), room: room)
        s.closePushGate()                                            // closed already: no write
        #expect(p.contentInset.top == 240 + SheetHeaderRoom.length)
        s.openPushGate(translation: CGPoint(x: 0, y: -20))
        #expect(p.contentInset.top == 64)
        let pan = ScriptedPan()
        pan.scriptedState = .ended
        p.panFired(pan)                                              // the pan's end state closes it
        #expect(p.contentInset.top == 240 + SheetHeaderRoom.length && p.contentOffset.y == -64)
        s.openPushGate(translation: CGPoint(x: 0, y: -20))
        s.teardown()                                                 // teardown closes it too
        #expect(p.contentInset.top == 240 + SheetHeaderRoom.length)
    }

    /// Only an inset the gate wrote is restored: an open gate whose inset something else already put back writes nothing, and an
    /// inset the gate did not write (the refresh control's) is never touched, whatever the wanted one is.
    @Test func closingThePushGateWritesNothingWhenTheGateIsClosedOrAlreadyRestored() {
        let rig = Rig(), s = rig.shell, p = rig.proxy
        let node = FakeSheetNode("sheet", .sheet)
        node.canExpand = true
        s.sheetNode = node
        let room = Self.collapsedRoom
        s.sync(Self.mirror(room: room), ourOffset: CGPoint(x: 0, y: -64), room: room)
        s.openPushGate(translation: CGPoint(x: 0, y: -20))
        p.contentInset.top = 240 + SheetHeaderRoom.length            // restored by someone else
        s.closePushGate()
        #expect(p.contentInset.top == 240 + SheetHeaderRoom.length)
        p.contentInset.top = 300                                     // not the gate's: left alone
        s.closePushGate()
        #expect(p.contentInset.top == 300)
    }

    /// UIKit never reports `.failed` to a target-action: a drag the later checks veto closes the gate in `shouldBegin` itself.
    @Test func aVetoedDragClosesThePushGateInShouldBegin() {
        let rig = Rig(), s = rig.shell, p = rig.proxy
        let node = FakeSheetNode("sheet", .sheet)
        node.canExpand = true
        s.sheetNode = node
        let room = Self.collapsedRoom
        s.sync(Self.mirror(room: room), ourOffset: CGPoint(x: 0, y: -64), room: room, supportsPerAxisBounce: true)
        s.openPushGate(translation: CGPoint(x: 0, y: -20))
        #expect(p.contentInset.top == 64)
        p.reattribute = { false }
        _ = p.receive(touchDownAt: 1, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        #expect(!p.gestureRecognizerShouldBegin(p.panGestureRecognizer))
        #expect(p.contentInset.top == 240 + SheetHeaderRoom.length && p.contentOffset.y == -64 && p.gate.acceptedTouchDown == nil)
    }

    @Test func theRoomsBandUsesTheEnvironmentsRubberBandCoefficient() throws {
        var e = SheetHeaderRoomTests.environment
        e.rubberBandCoefficient = 0.3
        let room = try #require(SheetHeaderRoom.make(environment: e, header: SheetHeaderRoomTests.headerGeometry, swallows: true, hasRefresher: false))
        #expect(room == SheetHeaderRoom(edge: -240, viewport: 420, collapseDistance: 176, coefficient: 0.3))
        #expect(room != SheetHeaderRoom(edge: -240, viewport: 420, collapseDistance: 176))
    }

    @Test func theShellDecidesPerAxisBounceFromTheOS() {
        var expected = false
        if #available(iOS 17.4, *) { expected = true }
        #expect(SheetProxyShell.supportsPerAxisBounce == expected)
        let rig = Rig()
        let w = rig.shell.sync(Self.mirror(), ourOffset: CGPoint(x: 0, y: 500), room: nil)   // the default argument is the OS's
        let again = rig.shell.sync(Self.mirror(), ourOffset: CGPoint(x: 0, y: 500), room: nil)
        #expect(w.geometry != nil, "first \(w)")
        #expect(again.isEmpty, "second \(again)")
    }

    // MARK: The stamp reports the touch down and the end of a sequence the pan never took (step 6)

    @Test func theTouchDownHookGetsTheViewportPointOfAnAcceptedTouchOnly() {
        let rig = Rig(), p = rig.proxy
        var points: [CGPoint] = []
        p.onTouchDown = { points.append($0) }
        _ = stampTouch(p, host: rig.host, rig.touch(CGPoint(x: 100, y: 150), time: 3))
        #expect(points == [CGPoint(x: 100, y: 150)])
        p.setContentOffset(CGPoint(x: 0, y: 40), animated: false)           // the bounds' origin is the content offset
        _ = stampTouch(p, host: rig.host, rig.touch(CGPoint(x: 100, y: 150), time: 4))
        #expect(points.last == CGPoint(x: 100, y: 110))
        _ = stampTouch(p, host: rig.host, rig.touch(CGPoint(x: 900, y: 150), time: 5))
        #expect(points.count == 2, "a touch outside the proxy is nobody's")
    }

    @Test func theStampStaysUndecidedUntilTheLastFingerLiftsAndThenReportsTheEnd() {
        let rig = Rig(), p = rig.proxy
        var ends = 0
        p.onTouchEnd = { ends += 1 }
        let stamp = stampTouch(p, host: rig.host, rig.touch(CGPoint(x: 100, y: 150)))
        #expect(stamp.state == .possible, "no pan state to wait for: it stays undecided and blocks nothing")
        // A second finger's touch-down is not a new sequence.
        let first = rig.touch(CGPoint(x: 100, y: 150), time: 1), second = rig.touch(CGPoint(x: 120, y: 150), time: 2)
        stamp.touchesBegan([second], with: UIEvent())
        #expect(p.gate.acceptedTouchDown == 1 && ends == 0)
        // One finger lifts while another is still down: not yet.
        let event = ProxyEvent()
        first.phaseValue = .ended
        second.phaseValue = .moved
        event.down = [first, second]
        stamp.touchesEnded([first], with: event)
        #expect(ends == 0 && stamp.state == .possible)
        // The last one lifts.
        second.phaseValue = .ended
        stamp.touchesEnded([second], with: event)
        #expect(ends == 1)
        // An event that lists no touches (nothing down): the end too. A cancel ends at once.
        let again = stampTouch(p, host: rig.host, rig.touch(CGPoint(x: 100, y: 150)))
        again.touchesEnded([], with: UIEvent())
        #expect(ends == 2)
        let third = stampTouch(p, host: rig.host, rig.touch(CGPoint(x: 100, y: 150)))
        third.touchesCancelled([], with: UIEvent())
        #expect(ends == 3)
        // A stamp whose proxy is gone has no hook to call.
        p.onTouchEnd = nil
        let last = stampTouch(p, host: rig.host, rig.touch(CGPoint(x: 100, y: 150)))
        last.touchesCancelled([], with: UIEvent())
        #expect(ends == 3)
    }

    // MARK: Review fixes (S3 step 6)

    /// A touch outside the proxy's frame is nobody's: its end is not reported (it would cancel another sequence's catch). An
    /// accepted sequence's end closes the push gate too (no pan state will).
    @Test func aTouchOutsideTheProxyReportsNoEndAndAnAcceptedEndClosesThePushGate() {
        let rig = Rig(), p = rig.proxy
        var ends = 0, closes = 0
        p.onTouchEnd = { ends += 1 }
        p.closePushGate = { closes += 1 }
        let outside = stampTouch(p, host: rig.host, rig.touch(CGPoint(x: 900, y: 150), time: 3))
        closes = 0
        outside.touchesEnded([], with: UIEvent())
        #expect(ends == 0 && closes == 0, "an unaccepted sequence reports nothing")
        outside.touchesCancelled([], with: UIEvent())
        #expect(ends == 0)
        let inside = stampTouch(p, host: rig.host, rig.touch(CGPoint(x: 100, y: 150), time: 4))
        closes = 0
        inside.touchesEnded([], with: UIEvent())
        #expect(ends == 1 && closes == 1)
        // The next sequence starts clean: the accepted mark does not outlive the sequence.
        let again = stampTouch(p, host: rig.host, rig.touch(CGPoint(x: 900, y: 150), time: 5))
        again.touchesEnded([], with: UIEvent())
        #expect(ends == 1)
    }

    /// A control claim stops the proxy's own pan for the sequence: `shouldBegin` declines it (and closes the gate), the claim's end
    /// lets it begin again.
    @Test func aControlClaimDeclinesTheProxysPanForTheSequenceAndItsEndReleasesIt() {
        let rig = Rig(), p = rig.proxy, pan = p.panGestureRecognizer
        p.apply(SheetProxyWrite(geometry: Rig.geometry(), offset: nil), supportsPerAxisBounce: true)
        var closes = 0
        p.closePushGate = { closes += 1 }
        _ = p.receive(touchDownAt: 1, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        p.isClaimedByControl = true
        #expect(!p.gestureRecognizerShouldBegin(pan) && closes == 1, "the claim's sequence is the control's")
        p.isClaimedByControl = true                                          // a second claim write changes nothing
        p.isClaimedByControl = false
        _ = p.receive(touchDownAt: 2, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        #expect(p.gestureRecognizerShouldBegin(pan))
        #expect(pan.isEnabled, "a claim that landed on a pan in flight cancelled it by toggling, and it is enabled again")
    }

    /// An unchanged input skips the geometry; whatever else writes the proxy's geometry (the push gate, the frame, UIKit's refresh)
    /// makes the next sync read it afresh.
    @Test func anIdleSyncWithAnUnchangedInputSkipsTheGeometry() {
        let rig = Rig(), s = rig.shell, p = rig.proxy
        ZTronRenderCounters.reset()
        _ = s.sync(Self.mirror(), ourOffset: CGPoint(x: 0, y: 500), room: nil, supportsPerAxisBounce: true)
        #expect(ZTronRenderCounters.value("uikit.sheet.sync.geometry") == 1)
        let w = s.sync(Self.mirror(), ourOffset: CGPoint(x: 0, y: 500), room: nil, supportsPerAxisBounce: true)
        #expect(ZTronRenderCounters.value("uikit.sheet.sync.geometry") == 1 && w.isEmpty, "cached")
        let moved = s.sync(Self.mirror(), ourOffset: CGPoint(x: 0, y: 650), room: nil, supportsPerAxisBounce: true)
        #expect(ZTronRenderCounters.value("uikit.sheet.sync.geometry") == 1 && moved.offset?.y == 650 && p.contentOffset.y == 650,
                "only the offset follows")
        _ = s.sync(Self.mirror({ $0.boundsY = AxisBounds(min: 0, max: 900) }), ourOffset: CGPoint(x: 0, y: 650), room: nil,
                   supportsPerAxisBounce: true)
        #expect(ZTronRenderCounters.value("uikit.sheet.sync.geometry") == 2, "a changed input")
        _ = s.sync(Self.mirror({ $0.boundsY = AxisBounds(min: 0, max: 900) }), ourOffset: CGPoint(x: 0, y: 650), room: nil,
                   supportsPerAxisBounce: false)
        #expect(ZTronRenderCounters.value("uikit.sheet.sync.geometry") == 3, "the OS's per-axis flag is part of the key")
        s.invalidateGeometryCache()
        _ = s.sync(Self.mirror({ $0.boundsY = AxisBounds(min: 0, max: 900) }), ourOffset: CGPoint(x: 0, y: 650), room: nil,
                   supportsPerAxisBounce: false)
        #expect(ZTronRenderCounters.value("uikit.sheet.sync.geometry") == 4)
        // UIKit owns the offset: nothing is written and the cache is dropped.
        s.isAnimatingRefreshInset = true
        _ = s.sync(Self.mirror({ $0.boundsY = AxisBounds(min: 0, max: 900) }), ourOffset: CGPoint(x: 0, y: 650), room: nil,
                   supportsPerAxisBounce: false)
        s.isAnimatingRefreshInset = false
        _ = s.sync(Self.mirror({ $0.boundsY = AxisBounds(min: 0, max: 900) }), ourOffset: CGPoint(x: 0, y: 650), room: nil,
                   supportsPerAxisBounce: false)
        #expect(ZTronRenderCounters.value("uikit.sheet.sync.geometry") == 6)
        // The push gate writes the inset: the next sync restores it from a fresh read.
        let node = FakeSheetNode("sheet", .sheet)
        node.canExpand = true
        s.sheetNode = node
        let room = Self.collapsedRoom
        _ = s.sync(Self.mirror(room: room), ourOffset: CGPoint(x: 0, y: -64), room: room, supportsPerAxisBounce: true)
        _ = s.sync(Self.mirror(room: room), ourOffset: CGPoint(x: 0, y: -64), room: room, supportsPerAxisBounce: true)
        let cachedCount = ZTronRenderCounters.value("uikit.sheet.sync.geometry")
        s.openPushGate(translation: CGPoint(x: 0, y: -20))
        #expect(p.contentInset.top == 64)
        _ = s.sync(Self.mirror(room: room), ourOffset: CGPoint(x: 0, y: -64), room: room, supportsPerAxisBounce: true)
        #expect(ZTronRenderCounters.value("uikit.sheet.sync.geometry") == cachedCount + 1 && p.contentInset.top == 240 + SheetHeaderRoom.length)
        s.openPushGate(translation: CGPoint(x: 0, y: -20))
        s.closePushGate()
        #expect(p.contentInset.top == 240 + SheetHeaderRoom.length)
        // A refreshing control: the geometry is read afresh, never cached.
        let rc = UIRefreshControl()
        p.refreshControl = rc
        rc.beginRefreshing()
        let before = ZTronRenderCounters.value("uikit.sheet.sync.geometry")
        _ = s.sync(Self.mirror(), ourOffset: CGPoint(x: 0, y: 40), room: nil, supportsPerAxisBounce: true)
        _ = s.sync(Self.mirror(), ourOffset: CGPoint(x: 0, y: 40), room: nil, supportsPerAxisBounce: true)
        #expect(ZTronRenderCounters.value("uikit.sheet.sync.geometry") == before + 2)
    }

    /// A touch-down sync writes through the touch's own `isTracking` (nothing is dragging yet); another phase flag still holds it.
    @Test func aTouchDownSyncWritesThroughTheTouchsTrackingButNotThroughADrag() {
        let rig = Rig(), s = rig.shell
        _ = s.sync(Self.mirror(), ourOffset: CGPoint(x: 0, y: 500), room: nil, supportsPerAxisBounce: true)
        s.isAnimatingRefreshInset = true
        let held = s.sync(Self.mirror(), ourOffset: CGPoint(x: 0, y: 700), room: nil, supportsPerAxisBounce: true, atTouchDown: true)
        #expect(held.isEmpty, "UIKit's own inset animation still owns the offset")
        s.isAnimatingRefreshInset = false
        let written = s.sync(Self.mirror(), ourOffset: CGPoint(x: 0, y: 700), room: nil, supportsPerAxisBounce: true, atTouchDown: true)
        #expect(written.offset?.y == 700)
    }

    /// UIKit's own deceleration ending reaches the owner.
    @Test func theEndOfUIKitsDecelerationIsReported() {
        let rig = Rig(), s = rig.shell
        var ends = 0
        s.onDidEndDecelerating = { ends += 1 }
        s.scrollViewDidEndDecelerating(rig.proxy)
        #expect(ends == 1)
        s.teardown()
        s.scrollViewDidEndDecelerating(rig.proxy)
        #expect(ends == 1)
    }

    // MARK: Teardown

    @Test func teardownLeavesNothingInTheSheetsViews() {
        let rig = Rig(), s = rig.shell, p = rig.proxy
        p.movePan(to: rig.host)
        let pan = p.panGestureRecognizer
        p.reattribute = { true }
        p.pushGate = { _ in }
        p.onPanState = { _ in }
        p.onTouchDown = { _ in }
        p.onTouchEnd = {}
        s.sheetNode = FakeSheetNode("sheet")
        s.sync(Self.mirror(room: Self.collapsedRoom), ourOffset: .zero, room: Self.collapsedRoom, supportsPerAxisBounce: true)
        s.teardown()
        #expect(s.sheetNode == nil && s.room == nil)
        #expect(pan.view === p && rig.host.gestureRecognizers?.contains(pan) != true)
        #expect(p.superview == nil && p.delegate == nil && p.reattribute == nil && p.pushGate == nil && p.onPanState == nil
                && p.onTouchDown == nil && p.onTouchEnd == nil)
        #expect(rig.host.subviews == [])
        s.teardown()                                                              // idempotent
    }

    /// Released without `teardown()`: the shell's deinit is the net.
    @Test func aShellReleasedWithoutTeardownLeavesNoPanOnTheHost() {
        let host = UIView(frame: CGRect(x: 0, y: 0, width: 320, height: 640))
        var shell: SheetProxyShell? = SheetProxyShell()
        weak var weakProxy = shell?.view
        host.addSubview(shell!.view)
        shell!.view.movePan(to: host)
        #expect(host.gestureRecognizers?.count == 2)
        shell = nil
        #expect(weakProxy == nil || weakProxy?.superview == nil)
        #expect(host.gestureRecognizers?.isEmpty ?? true)
    }

    /// A proxy released alone while its pan sits on a host (no shell, no superview holding it): the pan would aim at a freed view.
    @Test func aProxyReleasedAloneLeavesNoPanOnTheHost() {
        let host = UIView(frame: CGRect(x: 0, y: 0, width: 320, height: 640))
        var proxy: SheetProxyView? = SheetProxyView(frame: .zero)
        weak var weakProxy = proxy
        proxy!.movePan(to: host)
        #expect(host.gestureRecognizers?.count == 2)
        proxy = nil
        #expect(weakProxy == nil)
        #expect(host.gestureRecognizers?.isEmpty ?? true)
    }

    /// A stamp that outlives its proxy accepts nothing and reports nothing.
    @Test func aStampThatOutlivesItsProxyAcceptsNothing() {
        let host = UIView(frame: CGRect(x: 0, y: 0, width: 320, height: 640))
        var proxy: SheetProxyView? = SheetProxyView(frame: .zero)
        proxy!.configure()
        proxy!.movePan(to: host)
        let stamp = host.gestureRecognizers!.compactMap { $0 as? SheetTouchStamp }[0]
        let onFirst = try! #require(stamp.onFirstTouch)
        let onEnd = try! #require(stamp.onEnd)
        proxy = nil
        #expect(onFirst(1, .zero, .zero) == false)
        stamp.onLaterTouch?(2, .zero)
        onEnd()
    }

    /// Drops the last reference (`owned`'s) on a background queue, then waits for the main queue to run what the release queued.
    private func releaseOffMain<T: AnyObject>(_ owned: Unmanaged<T>) async {
        nonisolated(unsafe) let ref = owned
        await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
            DispatchQueue.global().async {
                ref.release()                                  // the last release, off the main thread
                DispatchQueue.main.async { done.resume() }     // behind whatever the release queued
            }
        }
    }

    /// A last release off the main thread: the net runs on the main queue, through the stamp (not `self`).
    @Test func aProxyReleasedOffTheMainThreadLeavesNoPanOnTheHostOnceTheMainQueueRuns() async {
        let host = UIView(frame: CGRect(x: 0, y: 0, width: 320, height: 640))
        var proxy: SheetProxyView? = SheetProxyView(frame: .zero)
        proxy!.movePan(to: host)
        #expect(host.gestureRecognizers?.count == 2)
        let owned = Unmanaged.passRetained(proxy!)
        proxy = nil
        await releaseOffMain(owned)
        #expect(host.gestureRecognizers?.isEmpty ?? true)
    }

    /// The same for a shell: its view is dismantled on the main queue.
    @Test func aShellReleasedOffTheMainThreadDismantlesItsViewOnTheMainQueue() async {
        let host = UIView(frame: CGRect(x: 0, y: 0, width: 320, height: 640))
        var shell: SheetProxyShell? = SheetProxyShell()
        let view = shell!.view
        host.addSubview(view)
        view.movePan(to: host)
        let owned = Unmanaged.passRetained(shell!)
        shell = nil
        await releaseOffMain(owned)
        #expect(view.superview == nil && view.delegate == nil && host.gestureRecognizers?.contains(view.panGestureRecognizer) != true)
    }
}
#endif
