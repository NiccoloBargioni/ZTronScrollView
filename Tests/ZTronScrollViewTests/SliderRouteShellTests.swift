#if canImport(UIKit) && os(iOS)
import SwiftUI
import Testing
import UIKit
import UIKit.UIGestureRecognizerSubclass
@testable import ZTronScrollView

// D118 and D119 (open items 128-130): the slider route's UIKit shell on a real `UIWindow` (the claim's and the probe's shell-test
// precedent): the registry, the touch-down sequence and its modes, the hold and the block (settings, steps, what may end or stop
// what), the member's window route, the leaves and the host, and the attach in a `ZTronScrollView` tree. The rules are
// `SliderRouteCoreTests`'.

extension FakeClaimOwner: SliderRouteOwner {}

/// A slider's own recognizer whose state the test sets: began (natively, the slider's long press under a touch on the thumb) or
/// possible (a touch on the bare track). Scripted touches never move a recognizer through UIKit's gesture environment.
final class SliderOwnRecognizer: UILongPressGestureRecognizer {
    var began = true
    override var state: UIGestureRecognizer.State {
        get { began ? .changed : .possible }
        set {}
    }
}

@MainActor
@Suite(.serialized, .claimHooks)
struct SliderRouteShellTests {
    init() {
        ViewWindowFinder.sceneSource = { [] }
        SliderRouteRegistry.reset()
        SliderRouteRegistry.holdInterval = SliderRouteCore.holdInterval
    }

    /// UIKit 26+ leaves a recognizer that the test feeds touches outside its gesture environment in `.possible` (UIKITPAN-s5):
    /// the state checks run below 26, the side effects everywhere.
    private static let statesMove: Bool = {
        if #available(iOS 26, *) { return false } else { return true }
    }()

    /// A window with a host view that holds a slider (its own hit view), a sibling and a scroll view, and one member over the
    /// window's top half (0, 0, 400, 400). The slider's own recognizers are the test's: none, or a pan and a recognizer that has
    /// begun (`onThumb`, natively a touch on the thumb) or not (the bare track) (`ownPan`).
    @MainActor struct Rig {
        let window = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        let host = UIView(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        let slider = UISlider(frame: CGRect(x: 20, y: 100, width: 200, height: 30))
        let sibling = UIView(frame: CGRect(x: 20, y: 300, width: 100, height: 30))
        let scroll = UIScrollView(frame: CGRect(x: 0, y: 500, width: 400, height: 200))
        let member = SliderRouteMember()
        let owner = FakeClaimOwner()
        let own = SliderOwnRecognizer()

        init(ownPan: Bool = false, onThumb: Bool = true, blocks: Bool = true, scrollsX: Bool = false, scrollsY: Bool = false) {
            ScrollViewWindows.keep(window)
            window.addSubview(host)
            host.addSubview(slider)
            host.addSubview(sibling)
            host.addSubview(scroll)
            slider.gestureRecognizers?.forEach(slider.removeGestureRecognizer)
            own.began = onThumb
            if ownPan {
                slider.addGestureRecognizer(UIPanGestureRecognizer())
                slider.addGestureRecognizer(own)
            }
            owner.scrollsX = scrollsX
            owner.scrollsY = scrollsY
            member.update(owner: owner, active: false, blocks: blocks)
            member.note(CGRect(x: 0, y: 0, width: 400, height: 400))
            SliderRouteRegistry.join(member, window)
        }

        var entry: SliderRouteRegistry.Entry? { SliderRouteRegistry.entry(on: window) }
        var hold: SliderHoldRecognizer { entry!.hold }
        var block: SliderBlockRecognizer { entry!.block }

        func touch(_ hit: UIView?, at p: CGPoint) -> ClaimTouch {
            let t = ClaimTouch()
            t.hit = hit
            t.at = p
            return t
        }

        func event(_ touches: UITouch...) -> ScriptedEvent {
            let e = ScriptedEvent()
            e.touchSet = Set(touches)
            return e
        }

        /// The touch-down as UIKit runs it: both recognizers asked, then the ones that receive it see `touchesBegan`.
        @discardableResult
        func down(_ t: ClaimTouch, event: ScriptedEvent? = nil) -> (hold: Bool, block: Bool) {
            let h = hold.gestureRecognizer(hold, shouldReceive: t)
            let b = block.gestureRecognizer(block, shouldReceive: t)
            let e = event ?? self.event(t)
            if h { hold.touchesBegan([t], with: e) }
            if b { block.touchesBegan([t], with: e) }
            return (h, b)
        }

        func move(_ t: ClaimTouch, by d: CGVector, receivers: (hold: Bool, block: Bool)) {
            t.at = CGPoint(x: t.at.x + d.dx, y: t.at.y + d.dy)
            if receivers.hold { hold.touchesMoved([t], with: event(t)) }
            if receivers.block { block.touchesMoved([t], with: event(t)) }
        }

        /// The sequence is over: UIKit resets both.
        func reset() {
            hold.reset()
            block.reset()
        }

        /// A recognizer on `view`.
        func recognizer(on view: UIView?) -> UIGestureRecognizer {
            let g = UIPanGestureRecognizer()
            view?.addGestureRecognizer(g)
            return g
        }
    }

    // MARK: Registry

    @Test func theRecognizersHoldTheTouchAndTheBlockTouchesNothing() {
        let rig = Rig()
        #expect(rig.hold.cancelsTouchesInView && rig.hold.delaysTouchesBegan && !rig.hold.delaysTouchesEnded)
        #expect(!rig.block.cancelsTouchesInView && !rig.block.delaysTouchesBegan && !rig.block.delaysTouchesEnded)
        #expect(rig.hold.view === rig.window && rig.block.view === rig.window)
        #expect(rig.hold.entry === rig.entry && rig.block.entry === rig.entry)
        #expect(!rig.hold.canPrevent(UIPanGestureRecognizer()) && !rig.block.canBePrevented(by: UIPanGestureRecognizer()))
        #expect(!rig.hold.canBePrevented(by: UIPanGestureRecognizer()), "no sequence: nothing ends the hold")
        #expect(!rig.block.canPrevent(UIPanGestureRecognizer()), "no sequence: the block stops nothing")
        rig.hold.install(on: rig.window)                                   // already there
        rig.block.install(on: rig.window)
        #expect(rig.window.gestureRecognizers?.filter { $0 is SliderHoldRecognizer || $0 is SliderBlockRecognizer }.count == 2)
    }

    @Test func theFirstMemberInstallsAndTheLastRemoves() {
        ZTronRenderCounters.reset()
        let rig = Rig()
        let second = SliderRouteMember()
        SliderRouteRegistry.join(second, rig.window)
        SliderRouteRegistry.join(second, rig.window)                       // already a member
        #expect(SliderRouteRegistry.members(on: rig.window).count == 2 && ZTronRenderCounters.value("slider.route.join") == 2)
        let hold = rig.hold
        SliderRouteRegistry.leave(rig.member)
        #expect(SliderRouteRegistry.members(on: rig.window).count == 1 && hold.view === rig.window)
        let other = IdentityWindow(frame: rig.window.frame)
        ScrollViewWindows.keep(other)
        SliderRouteRegistry.join(second, other)                            // moves: the first window's last member left
        #expect(hold.view == nil && SliderRouteRegistry.entry(on: rig.window) == nil)
        #expect(SliderRouteRegistry.members(on: other).count == 1 && SliderRouteRegistry.entry(on: other)?.hold.view === other)
        SliderRouteRegistry.reset()
        #expect(SliderRouteRegistry.members(on: other).isEmpty
                && other.gestureRecognizers?.contains { $0 is SliderHoldRecognizer || $0 is SliderBlockRecognizer } != true)
    }

    @Test func theMemberAtAPointIsTheSmallestThenTheLatest() {
        let rig = Rig()
        let small = SliderRouteMember(), twin = SliderRouteMember()
        small.note(CGRect(x: 0, y: 0, width: 200, height: 200))
        twin.note(CGRect(x: 0, y: 0, width: 200, height: 200))
        SliderRouteRegistry.join(small, rig.window)
        #expect(rig.entry?.member(at: CGPoint(x: 50, y: 50)) === small)
        #expect(rig.entry?.member(at: CGPoint(x: 300, y: 300)) === rig.member)
        #expect(rig.entry?.member(at: CGPoint(x: 50, y: 600)) == nil)
        SliderRouteRegistry.join(twin, rig.window)
        #expect(rig.entry?.member(at: CGPoint(x: 50, y: 50)) === twin, "a tie: the latest joined (a view shown above)")
        do {
            let gone = SliderRouteMember()
            gone.note(CGRect(x: 0, y: 0, width: 10, height: 10))
            SliderRouteRegistry.join(gone, rig.window)
        }
        #expect(rig.entry?.member(at: CGPoint(x: 5, y: 5)) === twin, "a member that went away is skipped")
        let big = SliderRouteMember()
        big.note(CGRect(x: 0, y: 0, width: 500, height: 500))
        SliderRouteRegistry.join(big, rig.window)
        #expect(rig.entry?.member(at: CGPoint(x: 50, y: 50)) === twin, "a larger member joined later loses")
    }

    // MARK: The sequence

    @Test func aTouchOffASliderOrAMemberIsNotHeld() {
        let rig = Rig(ownPan: true)
        #expect(rig.entry?.sequence(for: rig.touch(rig.sibling, at: CGPoint(x: 30, y: 310))).mode == .off)
        let outside = UISlider(frame: CGRect(x: 20, y: 600, width: 200, height: 30))
        outside.addGestureRecognizer(UIPanGestureRecognizer())
        rig.host.addSubview(outside)
        #expect(rig.entry?.sequence(for: rig.touch(outside, at: CGPoint(x: 50, y: 610))).mode == .off, "below the member")
        rig.slider.isEnabled = false
        #expect(rig.entry?.sequence(for: rig.touch(rig.slider, at: CGPoint(x: 50, y: 110))).mode == .off, "a disabled slider")
        #expect(rig.owner.asked.isEmpty && rig.owner.askedY.isEmpty)
    }

    /// Below 26 the touch is held where the views under it scroll along an axis (item 128: x, item 130: y), never elsewhere.
    @Test func aSliderThatTracksItsTouchesIsHeldWhereTheViewsScroll() {
        let rig = Rig()
        let at = CGPoint(x: 50, y: 110)
        #expect(rig.entry?.sequence(for: rig.touch(rig.slider, at: at)).mode == .off, "neither axis")
        rig.owner.scrollsX = true
        let pager = rig.entry?.sequence(for: rig.touch(rig.slider, at: at))
        #expect(pager?.mode == .discard(scrollsX: true, scrollsY: false) && pager?.local == at)
        rig.owner.scrollsX = false
        rig.owner.scrollsY = true
        #expect(rig.entry?.sequence(for: rig.touch(rig.slider, at: at)).mode == .discard(scrollsX: false, scrollsY: true))
        #expect(rig.owner.asked == [at, at, at] && rig.owner.askedY == [at, at, at], "the axis walks, once per touch")
    }

    @Test func aSliderWithItsOwnPanIsHeldWithTheMembersBlock() {
        ZTronRenderCounters.reset()
        let rig = Rig(ownPan: true)
        let t = rig.touch(rig.slider, at: CGPoint(x: 50, y: 110))
        let sequence = rig.entry?.sequence(for: t)
        #expect(sequence?.mode == .hold(blocks: true) && rig.owner.asked.isEmpty && rig.owner.askedY.isEmpty,
                "no axis walk where it decides nothing")
        #expect(rig.entry?.sequence(for: t) === sequence, "the second recognizer reads the same sequence")
        #expect(ZTronRenderCounters.value("slider.hold") == 1)
        rig.member.update(owner: rig.owner, active: false, blocks: false)
        #expect(rig.entry?.sequence(for: rig.touch(rig.slider, at: CGPoint(x: 50, y: 110))).mode == .hold(blocks: false))
    }

    @Test func theWalkFindsASliderWithinFiveViews() {
        let rig = Rig()
        var view: UIView = rig.slider
        for _ in 0..<5 {
            let inner = UIView(frame: rig.slider.bounds)
            view.addSubview(inner)
            view = inner
        }
        #expect(SliderRouteRegistry.Entry.slider(at: view.superview) === rig.slider, "the hit view and four superviews")
        #expect(SliderRouteRegistry.Entry.slider(at: view) == nil, "a fifth superview is too far")
        #expect(SliderRouteRegistry.Entry.slider(at: nil) == nil)
    }

    @Test func otherRecognizersAreClassifiedByTheirView() {
        let rig = Rig(ownPan: true)
        let sequence = rig.entry?.sequence(for: rig.touch(rig.slider, at: CGPoint(x: 50, y: 110)))
        let inside = UIView(frame: rig.slider.bounds)
        rig.slider.addSubview(inside)
        #expect(sequence?.classify(rig.recognizer(on: rig.slider)) == .slider)
        #expect(sequence?.classify(rig.recognizer(on: inside)) == .slider)
        #expect(sequence?.classify(rig.recognizer(on: rig.window)) == .window)
        #expect(sequence?.classify(rig.recognizer(on: rig.scroll)) == .scrollView)
        #expect(sequence?.classify(rig.recognizer(on: rig.host)) == .swiftUI)
        #expect(sequence?.classify(rig.recognizer(on: rig.sibling)) == .unrelated)
        #expect(sequence?.classify(UIPanGestureRecognizer()) == .unrelated, "no view")
        let off = rig.entry?.sequence(for: rig.touch(rig.sibling, at: CGPoint(x: 30, y: 310)))
        #expect(off?.classify(rig.recognizer(on: rig.host)) == .unrelated, "no slider under the touch")
    }

    @Test func theDecisionIsTakenOnceAndADropIsUndoneOnce() {
        let rig = Rig(ownPan: true)
        let t = rig.touch(rig.slider, at: CGPoint(x: 50, y: 110))
        let sequence = rig.entry!.sequence(for: t)
        #expect(sequence.decide(at: CGPoint(x: 52, y: 110)) == .undecided && !sequence.dropped && !sequence.sliderTakes)
        #expect(sequence.decide(at: CGPoint(x: 56, y: 111)) == .horizontal && sequence.dropped && sequence.sliderTakes)
        #expect(sequence.decide(at: CGPoint(x: 50, y: 140)) == .horizontal, "decided once")
        #expect(rig.owner.claimedAt == [CGPoint(x: 50, y: 110)], "the views under the touch drop it, once")
        sequence.end()
        sequence.end()
        #expect(rig.owner.ended == 1 && !sequence.dropped)
        let vertical = rig.entry!.sequence(for: rig.touch(rig.slider, at: CGPoint(x: 50, y: 110)))
        #expect(vertical.decide(at: CGPoint(x: 50, y: 120)) == .vertical && vertical.dropped,
                "item 130: the thumb's, any direction")
        vertical.end()
        #expect(rig.owner.ended == 2)
    }

    /// From 26 a touch the slider's own recognizers did not take (natively, one on the bare track) stays the views', whatever its
    /// direction (item 130; D118 took a horizontal one, and a pager's drag from the track stopped).
    @Test func aDragTheSlidersOwnRecognizersDidNotTakeStaysTheViews() {
        let rig = Rig(ownPan: true, onThumb: false)
        for to in [CGPoint(x: 60, y: 110), CGPoint(x: 50, y: 100)] {
            let sequence = rig.entry!.sequence(for: rig.touch(rig.slider, at: CGPoint(x: 50, y: 110)))
            #expect(sequence.decide(at: to) != .undecided && !sequence.sliderTakes && !sequence.dropped)
        }
        #expect(rig.owner.claimedAt.isEmpty)
        // A slider gone, or with no recognizer left, by the decision: nothing tracks the touch.
        let lone = SliderRouteSequence(touch: rig.touch(rig.slider, at: .zero), mode: .hold(blocks: true), member: rig.member,
                                       slider: nil, start: .zero, local: .zero)
        #expect(lone.decide(at: CGPoint(x: 0, y: 9)) == .vertical && !lone.sliderTakes && !lone.dropped)
        #expect(rig.owner.claimedAt.isEmpty)
    }

    // MARK: The hold

    @Test func onlyAHeldTouchMeetsTheRecognizers() {
        let rig = Rig(ownPan: true, blocks: false)
        let off = rig.down(rig.touch(rig.sibling, at: CGPoint(x: 30, y: 310)))
        #expect(!off.hold && !off.block)
        let held = rig.down(rig.touch(rig.slider, at: CGPoint(x: 50, y: 110)))
        #expect(held.hold && held.block, "the block holds every routed touch to its end, `.ancestorGestures` too")
        #expect(!rig.hold.gestureRecognizer(rig.hold, shouldReceive: rig.touch(rig.slider, at: CGPoint(x: 60, y: 110))),
                "a second finger while a touch is held")
        rig.reset()
        rig.member.update(owner: rig.owner, active: false, blocks: true)
        let blocked = rig.down(rig.touch(rig.slider, at: CGPoint(x: 50, y: 110)))
        #expect(blocked.hold && blocked.block)
        #expect(!rig.block.gestureRecognizer(rig.block, shouldReceive: rig.touch(rig.slider, at: CGPoint(x: 60, y: 110))))
        let heldTouch = rig.hold.sequence?.touch
        rig.hold.touchesBegan(Set([heldTouch].compactMap { $0 }), with: rig.event())   // the interval already runs: nothing
        rig.hold.touchesMoved([], with: rig.event())                       // no touch: no step
        rig.block.touchesMoved([], with: rig.event())
        #expect(rig.owner.claimedAt.isEmpty)
        rig.reset()
        rig.hold.touchesMoved(Set([heldTouch].compactMap { $0 }), with: rig.event())   // no sequence: no step
        rig.block.touchesMoved([], with: rig.event())                      // no sequence: no step
        #expect(rig.owner.claimedAt.isEmpty)
    }

    /// Below 26: 4 pt along an axis the views scroll recognizes (the held touch is discarded, the views' pan takes the drag).
    @Test func belowTwentySixAHorizontalDragIsDiscarded() {
        let rig = Rig(scrollsX: true)
        let t = rig.touch(rig.slider, at: CGPoint(x: 50, y: 110))
        let r = rig.down(t)
        #expect(r.hold && r.block && rig.hold.sequence?.mode == .discard(scrollsX: true, scrollsY: false))
        rig.move(t, by: CGVector(dx: 2, dy: 0), receivers: r)
        if Self.statesMove { #expect(rig.hold.state == .possible) }
        rig.move(t, by: CGVector(dx: 3, dy: 1), receivers: r)
        if Self.statesMove { #expect(rig.hold.state == .ended) }
        #expect(rig.owner.claimedAt.isEmpty, "the views keep it")
        rig.reset()
        #expect(rig.hold.sequence == nil)
    }

    /// The slider's drag below 26: the slider gets the touch and the views drop the sequence (17.5's stray sample), until its end.
    @Test func belowTwentySixAVerticalDragReachesTheSliderWhereTheViewsScrollXOnly() {
        let rig = Rig(scrollsX: true)
        let t = rig.touch(rig.slider, at: CGPoint(x: 50, y: 110))
        let r = rig.down(t)
        rig.move(t, by: CGVector(dx: 1, dy: 5), receivers: r)
        if Self.statesMove { #expect(rig.hold.state == .failed) }
        #expect(rig.owner.claimedAt == [CGPoint(x: 50, y: 110)])
        rig.move(t, by: CGVector(dx: 9, dy: 0), receivers: r)             // failed: no step
        rig.reset()
        #expect(rig.owner.ended == 1)
    }

    /// Item 130 below 26: in a vertical view a vertical drag from the slider is the view's (the held touch is discarded), and a
    /// horizontal one reaches the slider.
    @Test func belowTwentySixAVerticalDragIsDiscardedWhereTheViewsScrollY() {
        let rig = Rig(scrollsY: true)
        let t = rig.touch(rig.slider, at: CGPoint(x: 50, y: 110))
        let r = rig.down(t)
        #expect(r.hold && r.block && rig.hold.sequence?.mode == .discard(scrollsX: false, scrollsY: true))
        rig.move(t, by: CGVector(dx: 1, dy: -5), receivers: r)
        if Self.statesMove { #expect(rig.hold.state == .ended) }
        #expect(rig.owner.claimedAt.isEmpty, "the views keep it")
        rig.reset()
        let next = Rig(scrollsY: true)                                     // a fresh recognizer: UIKit resets states, not reset()
        let h = next.touch(next.slider, at: CGPoint(x: 50, y: 110))
        let rh = next.down(h)
        next.move(h, by: CGVector(dx: 6, dy: -4), receivers: rh)
        if Self.statesMove { #expect(next.hold.state == .failed) }
        next.reset()
        #expect(next.owner.claimedAt == [CGPoint(x: 50, y: 110)] && next.owner.ended == 1,
                "a mostly horizontal drag in a vertical view is the slider's: the views drop it")
    }

    /// From 26 the hold never recognizes: a drag the slider's own recognizers took is the slider's in any direction, so the
    /// views drop it; the end undoes it.
    @Test(arguments: [CGVector(dx: 6, dy: 0), CGVector(dx: 1, dy: -6)])
    func fromTwentySixTheHoldWaitsAndTheViewsDropADragTheSliderTook(by d: CGVector) {
        let rig = Rig(ownPan: true, blocks: false)
        let t = rig.touch(rig.slider, at: CGPoint(x: 50, y: 110))
        let r = rig.down(t)
        rig.move(t, by: d, receivers: r)
        if Self.statesMove { #expect(rig.hold.state == .possible) }
        #expect(rig.owner.claimedAt == [CGPoint(x: 50, y: 110)])
        rig.hold.touchesEnded([t], with: rig.event(t))
        if Self.statesMove { #expect(rig.hold.state == .failed) }
        rig.reset()
        #expect(rig.owner.ended == 1)
    }

    @Test func aSecondFingerOrACancelEndsTheHold() {
        let rig = Rig(ownPan: true)
        let t = rig.touch(rig.slider, at: CGPoint(x: 50, y: 110)), u = rig.touch(rig.sibling, at: CGPoint(x: 30, y: 310))
        let r = rig.down(t, event: rig.event(t, u))
        #expect(r.hold && r.block && rig.hold.finished && rig.block.phase == .over)
        if Self.statesMove { #expect(rig.hold.state == .failed && rig.block.state == .failed) }
        rig.hold.touchesBegan([t], with: rig.event(t))                    // not possible any more (or the timer set): nothing
        rig.reset()
        let c = rig.touch(rig.slider, at: CGPoint(x: 50, y: 110))
        let rc = rig.down(c)
        rig.hold.touchesCancelled([c], with: rig.event(c))
        rig.block.touchesCancelled([c], with: rig.event(c))
        if Self.statesMove { #expect(rig.hold.state == .failed && rig.block.state == .failed) }
        rig.move(c, by: CGVector(dx: 9, dy: 0), receivers: rc)            // over: no step (below 26)
        rig.hold.touchesEnded([c], with: rig.event(c))
        rig.block.touchesEnded([c], with: rig.event(c))
        rig.reset()
        if Self.statesMove { #expect(rig.owner.claimedAt.isEmpty) }
    }

    /// Another finger that goes down while a touch is routed (a pinch, a two-finger drag) is never received; the sequence notes
    /// it, and from then on nothing is the slider's: no drop at the decision or the interval, no block.
    @Test func anotherFingerMakesTheGestureTheViews() {
        SliderRouteRegistry.holdInterval = 0.01
        let rig = Rig(ownPan: true)
        let t = rig.touch(rig.slider, at: CGPoint(x: 50, y: 110))
        let r = rig.down(t)
        #expect(rig.block.gestureRecognizer(rig.block, shouldReceive: t) == false && rig.block.sequence?.otherFinger == false,
                "the routed touch itself is no other finger")
        let second = rig.touch(rig.sibling, at: CGPoint(x: 30, y: 310))
        #expect(!rig.hold.gestureRecognizer(rig.hold, shouldReceive: second))
        #expect(!rig.block.gestureRecognizer(rig.block, shouldReceive: second))
        #expect(rig.hold.sequence?.otherFinger == true)
        pump(0.08)                                                         // the interval: no drop
        rig.move(t, by: CGVector(dx: 0, dy: -6), receivers: r)            // the decision on the thumb: no drop, no block
        if Self.statesMove { #expect(rig.block.state == .possible) }
        #expect(rig.owner.claimedAt.isEmpty)
        rig.reset()
        #expect(rig.owner.ended == 0)
        SliderRouteRegistry.holdInterval = SliderRouteCore.holdInterval
    }

    /// The view leaves mid-touch (its member leaves the window, which removes the recognizers): the routed touch ends there,
    /// whether or not UIKit resets removed recognizers, so a drop never outlives them; a pending interval never fires.
    @Test func aRemovalMidTouchEndsTheRoutedTouch() {
        let rig = Rig(ownPan: true)
        let t = rig.touch(rig.slider, at: CGPoint(x: 50, y: 110))
        let r = rig.down(t)
        rig.move(t, by: CGVector(dx: 0, dy: -6), receivers: r)            // the thumb's drag: dropped
        #expect(rig.owner.claimedAt.count == 1)
        let hold = rig.hold, block = rig.block
        SliderRouteRegistry.leave(rig.member)
        #expect(rig.owner.ended == 1 && hold.sequence == nil && block.sequence == nil && hold.view == nil && block.view == nil)
        SliderRouteRegistry.holdInterval = 0.01
        let next = Rig(ownPan: true)                                       // undecided: the interval is pending at the removal
        next.down(next.touch(next.slider, at: CGPoint(x: 50, y: 110)))
        SliderRouteRegistry.leave(next.member)
        pump(0.08)
        #expect(next.owner.claimedAt.isEmpty && next.owner.ended == 0, "the interval died with the removal")
        SliderRouteRegistry.holdInterval = SliderRouteCore.holdInterval
    }

    /// UIScrollView's delay: an undecided touch reaches the slider after the interval and stays its, so the views drop the
    /// drag (a press, then a drag: native never scrolls), once; the end undoes it.
    @Test(arguments: [false, true]) func theIntervalEndsAnUndecidedHold(ownPan: Bool) {
        SliderRouteRegistry.holdInterval = 0.01
        let rig = Rig(ownPan: ownPan, scrollsY: true)
        let t = rig.touch(rig.slider, at: CGPoint(x: 50, y: 110))
        let r = rig.down(t)
        pump(0.08)
        if Self.statesMove { #expect(rig.hold.state == .failed) }
        #expect(rig.owner.claimedAt == [CGPoint(x: 50, y: 110)] && rig.hold.finished)
        rig.hold.intervalElapsed()                                         // already over: nothing
        rig.move(t, by: CGVector(dx: 0, dy: -9), receivers: r)            // a later decision drops nothing more
        #expect(rig.owner.claimedAt.count == 1)
        rig.reset()
        #expect(rig.owner.ended == 1)
        SliderRouteRegistry.holdInterval = SliderRouteCore.holdInterval
        let off = rig.entry!.sequence(for: rig.touch(rig.sibling, at: CGPoint(x: 30, y: 310)))
        off.intervalElapsed()                                              // no mode: never the hold's, nothing to drop
        #expect(off.mode == .off && !off.dropped && rig.owner.claimedAt.count == 1)
    }

    /// From 26 the slider's own pan, SwiftUI's recognizer and a scroll view's end the hold; nothing else does, and below 26 nothing.
    @Test func whatEndsTheHold() {
        let rig = Rig(ownPan: true)
        let t = rig.touch(rig.slider, at: CGPoint(x: 50, y: 110))
        rig.down(t)
        for (view, ends) in [(rig.slider as UIView, true), (rig.host, true), (rig.scroll, true), (rig.window, false),
                             (rig.sibling, false)] {
            let g = rig.recognizer(on: view)
            #expect(rig.hold.canBePrevented(by: g) == ends)
            #expect(rig.hold.gestureRecognizer(rig.hold, shouldRecognizeSimultaneouslyWith: g) == !ends)
        }
        rig.reset()
        rig.owner.scrollsX = true
        rig.slider.gestureRecognizers?.forEach(rig.slider.removeGestureRecognizer)
        rig.down(rig.touch(rig.slider, at: CGPoint(x: 50, y: 110)))
        #expect(rig.hold.sequence?.mode == .discard(scrollsX: true, scrollsY: false)
                && !rig.hold.canBePrevented(by: rig.recognizer(on: rig.host)))
        rig.reset()
    }

    // MARK: The block

    @Test func theBlockTakesADragTheSliderTookAndStopsSwiftUIOnly() {
        ZTronRenderCounters.reset()
        let rig = Rig(ownPan: true)
        let t = rig.touch(rig.slider, at: CGPoint(x: 50, y: 110))
        let r = rig.down(t)
        let swiftUI = rig.recognizer(on: rig.host), own = rig.recognizer(on: rig.slider), gate = rig.recognizer(on: rig.window)
        #expect(rig.block.canPrevent(swiftUI) && !rig.block.canPrevent(own) && !rig.block.canPrevent(gate))
        #expect(!rig.block.gestureRecognizer(rig.block, shouldRecognizeSimultaneouslyWith: swiftUI))
        #expect(rig.block.gestureRecognizer(rig.block, shouldRecognizeSimultaneouslyWith: own))
        rig.move(t, by: CGVector(dx: 2, dy: 0), receivers: r)
        if Self.statesMove { #expect(rig.block.state == .possible) }
        rig.move(t, by: CGVector(dx: 4, dy: 0), receivers: r)
        #expect(rig.block.phase == .blocking)
        if Self.statesMove { #expect(rig.block.state == .began, "a continuous block: it holds the touch to its end") }
        #expect(ZTronRenderCounters.value("slider.block") == 1 && rig.owner.claimedAt.count == 1)
        rig.hold.reset()                                                   // UIKit resets the hold at once, mid-touch
        #expect(rig.owner.ended == 0, "the hold's reset leaves the drop")
        rig.move(t, by: CGVector(dx: 9, dy: 0), receivers: (hold: false, block: true))
        #expect(rig.block.phase == .blocking && ZTronRenderCounters.value("slider.block") == 1)
        if Self.statesMove { #expect(rig.block.state == .changed) }
        rig.block.touchesEnded([t], with: rig.event(t))
        #expect(rig.block.phase == .over)
        if Self.statesMove { #expect(rig.block.state == .ended) }
        rig.block.reset()
        #expect(rig.block.phase == .possible)
        #expect(rig.block.sequence == nil && rig.owner.ended == 1, "the touch's end undoes the drop, once")
        let next = Rig(ownPan: true)                                       // item 130: a vertical drag from the thumb too
        let v = next.touch(next.slider, at: CGPoint(x: 50, y: 110))
        let rv = next.down(v)
        next.move(v, by: CGVector(dx: 0, dy: -6), receivers: rv)
        #expect(next.block.phase == .blocking)
        if Self.statesMove { #expect(next.block.state == .began) }
        #expect(ZTronRenderCounters.value("slider.block") == 2 && next.owner.claimedAt.count == 1)
        next.block.touchesCancelled([v], with: next.event(v))             // a cancelled touch cancels the block
        #expect(next.block.phase == .over)
        if Self.statesMove { #expect(next.block.state == .cancelled) }
        next.block.touchesEnded([v], with: next.event(v))                 // already over: nothing
        next.move(v, by: CGVector(dx: 0, dy: -9), receivers: (hold: false, block: true))   // over: no step
        #expect(next.block.phase == .over)
        next.reset()
        #expect(next.owner.ended == 1)
    }

    /// Where it does not block (below 26, or `.ancestorGestures`), the block still holds the touch to its end, never begins and
    /// prevents nothing: its reset ends a drop the hold made at its own decision or interval.
    @Test func whereItDoesNotBlockTheBlockKeepsTheDropToTheTouchsEnd() {
        ZTronRenderCounters.reset()
        let below = Rig(scrollsX: true)                                   // below 26: a pager
        let t = below.touch(below.slider, at: CGPoint(x: 50, y: 110))
        let r = below.down(t)
        let swiftUI = below.recognizer(on: below.host)
        #expect(r.hold && r.block && !below.block.canPrevent(swiftUI))
        #expect(below.block.gestureRecognizer(below.block, shouldRecognizeSimultaneouslyWith: swiftUI))
        below.move(t, by: CGVector(dx: 1, dy: -6), receivers: r)          // vertical in a pager: the slider's, the views drop it
        #expect(below.hold.finished && below.block.phase == .possible)
        if Self.statesMove { #expect(below.hold.state == .failed && below.block.state == .possible) }
        below.hold.reset()
        #expect(below.owner.claimedAt.count == 1 && below.owner.ended == 0, "the hold's reset leaves the drop")
        below.move(t, by: CGVector(dx: 0, dy: -9), receivers: (hold: false, block: true))
        #expect(below.block.phase == .possible)
        below.block.touchesEnded([t], with: below.event(t))
        #expect(below.block.phase == .over)
        if Self.statesMove { #expect(below.block.state == .failed) }
        below.block.reset()
        #expect(below.owner.ended == 1)
        let opted = Rig(ownPan: true, blocks: false)                       // `.ancestorGestures`: the views drop, none stopped
        let u = opted.touch(opted.slider, at: CGPoint(x: 50, y: 110))
        let ru = opted.down(u)
        #expect(!opted.block.canPrevent(opted.recognizer(on: opted.host)))
        opted.move(u, by: CGVector(dx: 6, dy: 0), receivers: ru)
        #expect(opted.block.phase == .possible)
        #expect(opted.owner.claimedAt.count == 1 && ZTronRenderCounters.value("slider.block") == 0)
        opted.reset()
        #expect(opted.owner.ended == 1)
    }

    /// A drag the slider's own recognizers did not take (from the bare track) is the views', in any direction (item 130).
    @Test func theBlockStepsAsideForADragTheSliderDidNotTakeOrAnEnd() {
        for d in [CGVector(dx: 0, dy: -6), CGVector(dx: 6, dy: 0)] {
            let track = Rig(ownPan: true, onThumb: false)
            let t = track.touch(track.slider, at: CGPoint(x: 50, y: 110))
            let r = track.down(t)
            track.move(t, by: d, receivers: r)
            #expect(track.block.phase == .possible, "it steps aside, holding the touch to its end")
            #expect(track.owner.claimedAt.isEmpty)
            track.block.touchesCancelled([t], with: track.event(t))
            #expect(track.block.phase == .over)
            if Self.statesMove { #expect(track.block.state == .failed) }
            track.reset()
        }
        let rig = Rig(ownPan: true, onThumb: false)
        let e = rig.touch(rig.slider, at: CGPoint(x: 50, y: 110))
        rig.down(e)
        rig.block.touchesEnded([e], with: rig.event(e))
        rig.hold.touchesEnded([e], with: rig.event(e))
        if Self.statesMove { #expect(rig.block.state == .failed && rig.hold.state == .failed) }
        rig.reset()
        #expect(rig.owner.claimedAt.isEmpty)
    }

    // MARK: The member's window

    private func scene(_ windows: UIWindow...) -> @MainActor () -> [ControlClaimCore.SceneWindows<UIWindow>]? {
        { [ControlClaimCore.SceneWindows(windows: windows)] }
    }

    @Test func theMemberJoinsItsOneWindowWhileOnTheSwiftUIPath() {
        let window = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        ScrollViewWindows.keep(window)
        ViewWindowFinder.sceneSource = scene(window)
        let member = SliderRouteMember(), owner = FakeClaimOwner()
        member.appear(identity: nil)
        pump(0.05)
        #expect(member.window == nil, "not active yet")
        member.update(owner: owner, active: true, blocks: true)
        member.update(owner: owner, active: true, blocks: false)             // same path: no new check
        pump(0.05)
        #expect(member.window === window && SliderRouteRegistry.members(on: window).contains { $0 === member })
        #expect(member.owner === owner && !member.blocks && member.active)
        member.noteIdentity(window.manager)                                  // placed: checks again, the same window
        pump(0.05)
        #expect(SliderRouteRegistry.members(on: window).count == 1)
        member.update(owner: owner, active: false, blocks: false)            // D60's pan or the proxy: out
        #expect(member.window == nil && SliderRouteRegistry.entry(on: window) == nil)
        member.update(owner: owner, active: true, blocks: false)
        pump(0.05)
        #expect(member.window === window)
        member.disappear()
        #expect(member.window == nil && SliderRouteRegistry.members(on: window).isEmpty)
        member.noteIdentity(nil)                                             // gone: no check
        member.check()
        #expect(member.window == nil)
    }

    @Test func noWindowYetWaitsAndTwoUntoldWindowsGetNoRoute() {
        let main = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800)), overlay = overlayWindow()
        ScrollViewWindows.keep(main)
        let member = SliderRouteMember()
        member.update(owner: FakeClaimOwner(), active: true, blocks: true)
        member.appear(identity: nil)
        pump(0.05)
        #expect(member.window == nil, "no candidate yet: it waits")
        ViewWindowFinder.sceneSource = scene(overlay, main)
        member.noteIdentity(nil)
        pump(ControlClaimCore.identityWait + 0.2)
        #expect(member.window == nil && SliderRouteRegistry.entry(on: main) == nil && SliderRouteRegistry.entry(on: overlay) == nil)
        member.noteIdentity(main.manager)
        pump(0.05)
        #expect(member.window === main, "the window its undo manager answers")
        member.disappear()
    }

    @Test func theMemberLocatesATouchInItsViewport() {
        let member = SliderRouteMember()
        member.note(CGRect(x: 10, y: 20, width: 100, height: 100))
        #expect(member.frame == CGRect(x: 10, y: 20, width: 100, height: 100))
        let inside = member.locate(CGPoint(x: 30, y: 50)), outside = member.locate(CGPoint(x: 5, y: 50))
        #expect(inside.local == CGPoint(x: 20, y: 30) && inside.inViewport && !outside.inViewport)
        #expect(SliderRouteFrameKey.defaultValue == .zero)
        var value = CGRect.zero
        SliderRouteFrameKey.reduce(value: &value) { CGRect(x: 1, y: 2, width: 3, height: 4) }
        #expect(value == CGRect(x: 1, y: 2, width: 3, height: 4), "the last report wins")
    }

    // MARK: Leaves, host and attach

    @MainActor final class HostModel: ObservableObject {
        @Published var shown = true
        @Published var active = true
        let owner = FakeClaimOwner()
    }

    /// The host and a leaf, as `SliderRouteBackground` builds them.
    struct LeafHost: View {
        @ObservedObject var model: HostModel
        let preference: Bool
        let coordinator = PanCoordinator(state: ZTronScrollState(), axes: .horizontal)

        var body: some View {
            VStack {
                if model.shown {
                    Group {
                        if preference {
                            SliderRouteHost(owner: coordinator, active: model.active, blocks: true) { SliderRouteFrameLeaf(member: $0) }
                        } else {
                            SliderRouteHost(owner: coordinator, active: model.active, blocks: true) { SliderRouteLeaf(member: $0) }
                        }
                    }
                    .frame(width: 120, height: 80)
                }
            }
        }
    }

    @Test(arguments: [false, true]) func theLeafPlacesTheMemberAndTheHostFollowsThePath(preference: Bool) {
        let window = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
        ViewWindowFinder.sceneSource = scene(window)
        let model = HostModel()
        let w = host(LeafHost(model: model, preference: preference), in: window)
        pump(0.1)
        let members = SliderRouteRegistry.members(on: window)
        #expect(members.count == 1 && members.first?.frame.size == CGSize(width: 120, height: 80))
        model.active = false
        pump(0.1)
        #expect(SliderRouteRegistry.members(on: window).isEmpty, "off the SwiftUI path")
        model.active = true
        pump(0.1)
        #expect(SliderRouteRegistry.members(on: window).count == 1)
        // Moved to another window: the leaf reads that window's undo manager, and the member follows its view there.
        let other = IdentityWindow(frame: window.frame)
        ViewWindowFinder.sceneSource = scene(window, other)
        let controller = window.rootViewController
        window.rootViewController = nil
        other.rootViewController = controller
        other.makeKeyAndVisible()
        pump(0.2)
        #expect(SliderRouteRegistry.members(on: other).count == 1 && SliderRouteRegistry.members(on: window).isEmpty)
        model.shown = false
        pump(0.1)
        #expect(SliderRouteRegistry.members(on: other).isEmpty, "gone")
        unhost(other)
        unhost(w)
    }

    /// The outermost view of a tree joins; the views nested in it do not.
    @Test func theOutermostViewOfATreeJoinsItsWindow() {
        let window = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 300))
        ViewWindowFinder.sceneSource = scene(window)
        let w = host(ZTronScrollView(.horizontal) {
            HStack(spacing: 0) {
                ZTronScrollView(.vertical) { Color.red.frame(height: 600) }.frame(width: 300, height: 300)
                Color.blue.frame(width: 300, height: 300)
            }
        }.frame(width: 300, height: 300), in: window)
        pump(0.1)
        #expect(SliderRouteRegistry.members(on: window).count == 1)
        unhost(w)
        pump(0.1)
    }

    /// Item 130's y walk (D119), as the claim's x walk: a pager whose page is a vertical view scrolls y under the page only, and
    /// a vertical view scrolls y itself unless it is disabled.
    @Test func theVerticalWalkFindsAVerticalViewNestedUnderThePoint() {
        func coordinator(_ axes: Axis.Set, viewport: CGSize, content: CGSize) -> PanCoordinator {
            let s = makeState(.preferred)
            s.setMetrics(ScrollMetrics(viewportSize: viewport, contentSize: content, displayScale: 2))
            return PanCoordinator(state: s, axes: axes)
        }
        let pager = coordinator(.horizontal, viewport: CGSize(width: 300, height: 500), content: CGSize(width: 900, height: 500))
        let page = coordinator(.vertical, viewport: CGSize(width: 300, height: 500), content: CGSize(width: 300, height: 2000))
        let p = ArbitrationParticipant(arbiter: pager.nestedArbiter, coordinator: page)
        p.register(frame: CGRect(x: 0, y: 0, width: 300, height: 500))            // page 0, in the pager's content space
        #expect(pager.scrollsVertically(under: CGPoint(x: 50, y: 50)), "the page under the point")
        #expect(!pager.scrollsVertically(under: CGPoint(x: 350, y: 50)), "page 1 holds no vertical view")
        #expect(pager.scrollsHorizontally(under: CGPoint(x: 350, y: 50)))
        p.unregister()
        #expect(!pager.scrollsVertically(under: CGPoint(x: 50, y: 50)))
        #expect(page.scrollsVertically(under: CGPoint(x: 50, y: 50)) && !page.scrollsHorizontally(under: CGPoint(x: 50, y: 50)))
        page.settings.isScrollEnabled = false
        #expect(!page.scrollsVertically(under: CGPoint(x: 50, y: 50)), "disabled: takes no drag")
    }
}
#endif
