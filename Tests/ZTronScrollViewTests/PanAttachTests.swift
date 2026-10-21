import Combine
import Foundation
import SwiftUI
import Testing
import ZTronScrollPhysics
import ScrollArbitration
@testable import ZTronScrollView

/// How the pan attaches (DBG-s5, D40; SHEET-s3, D47): the `.adaptive` default from iOS 18 (from 26 for every view, 18 to 25 for
/// the views with a vertical axis), the container latch that keeps an outer
/// scroll view's pan simultaneous once a `ZTronScrollView` is inside it, and the "finger is down" reading that defers it.
/// The attach itself is SwiftUI and is measured by the demo UI tests (`UIKitControlsUITests` wheel, `NestedPagerUITests`).
@MainActor
@Suite(.serialized)
struct PanAttachTests {
    final class Counter { var n = 0 }

    @Test func adaptiveIsTheDefaultFromIOS18AndSimultaneousBelow() {
        #expect(PanGestureMode.current == (RunningOS.isAtLeast((18, 0)) ? .adaptive : .simultaneous),
                "17.x keeps .simultaneous: there the sheet is frozen by either attach and the wheel's recognizer wins anyway")
    }

    @Test func adaptiveNeedsTheArmedSwiftUIObserver() {
        #expect(PanGestureMode.adaptive.attached(usesSpatialEvents: false, usesUIKitObserver: false) == .adaptive)
        #expect(PanGestureMode.adaptive.attached(usesSpatialEvents: true, usesUIKitObserver: false) == .simultaneous,
                "iOS 28+: the always-on SpatialEventGesture inside a .gesture is unmeasured")
        #expect(PanGestureMode.adaptive.attached(usesSpatialEvents: false, usesUIKitObserver: true) == .simultaneous,
                "the D31 UIKit observer path keeps its attach")
        for mode in [PanGestureMode.simultaneous, .gesture, .high] {
            for spatial in [false, true] {
                for uikit in [false, true] {
                    for axes: Axis.Set in [.vertical, .horizontal, [.horizontal, .vertical]] {
                        #expect(mode.attached(usesSpatialEvents: spatial, usesUIKitObserver: uikit, axes: axes) == mode)
                    }
                }
            }
        }
    }

    /// D47: from 18 to 25 the exclusive pan is for the views that scroll along the vertical axis (the bottom sheet's drag is vertical;
    /// an exclusive pan of a horizontal carousel would stop the native page around it from scrolling under the finger on 18.x).
    /// From 26 the page is blocked by either attach and every view takes it.
    @Test func belowIOS26AdaptiveIsForTheViewsWithAVerticalAxis() {
        let exclusiveForHorizontal: PanGestureMode = RunningOS.isAtLeast((26, 0)) ? .adaptive : .simultaneous
        for axes: Axis.Set in [.vertical, [.horizontal, .vertical]] {
            #expect(PanGestureMode.adaptive.attached(usesSpatialEvents: false, usesUIKitObserver: false, axes: axes) == .adaptive)
        }
        #expect(PanGestureMode.adaptive.attached(usesSpatialEvents: false, usesUIKitObserver: false, axes: .horizontal)
                == exclusiveForHorizontal)
        #expect(PanGestureMode.adaptive.attached(usesSpatialEvents: false, usesUIKitObserver: false, axes: [])
                == exclusiveForHorizontal, "a view without an axis has nothing to defend")
        #expect(PanGestureMode.adaptive.attached(usesSpatialEvents: false, usesUIKitObserver: true, axes: .vertical) == .simultaneous,
                "the observer exceptions beat the axis rule")
    }

    @Test func anInnerAppearingAtRestLatchesAndPublishesOnce() {
        let latch = InnerScrollViews()
        let published = Counter()
        let subscription = latch.objectWillChange.sink { published.n += 1 }
        #expect(!latch.hasSeenInner)
        latch.appeared(touchActive: false)
        #expect(latch.hasSeenInner)
        latch.appeared(touchActive: false)
        latch.appeared(touchActive: true)
        latch.settle(touchActive: false)
        #expect(published.n == 1, "one-way: a second inner, or the lift, changes nothing")
        subscription.cancel()
    }

    @Test func anInnerAppearingUnderAFingerWaitsForTheLift() {
        let latch = InnerScrollViews()
        let published = Counter()
        let subscription = latch.objectWillChange.sink { published.n += 1 }
        latch.appeared(touchActive: true)
        latch.settle(touchActive: true)
        #expect(!latch.hasSeenInner && published.n == 0, "changing the attach under a drag would cancel the drag")
        latch.settle(touchActive: false)
        #expect(latch.hasSeenInner && published.n == 1)
        subscription.cancel()
    }

    @Test func anInnerRegisteringIsAnnouncedToTheOuter() {
        let outer = PanCoordinator(state: makeState(.preferred), axes: .horizontal)
        let inner = PanCoordinator(state: makeState(.preferred), axes: .vertical)
        let announced = Counter()
        outer.nestedArbiter.onInnerAppeared = { announced.n += 1 }
        inner.setArbiter(outer.nestedArbiter, policy: .automatic)
        #expect(announced.n == 0, "nothing before the inner is on screen")
        inner.participant?.register(frame: CGRect(x: 0, y: 0, width: 100, height: 200))
        #expect(announced.n == 1)
        outer.nestedArbiter.innerAppeared()   // what an `.independent` inner, which does not register, calls when it appears
        #expect(announced.n == 2)
    }

    @Test func aFingerIsDownFromTheTouchUntilTheRelease() {
        let state = makeState(.preferred)
        state.setMetrics(ScrollMetrics(viewportSize: CGSize(width: 100, height: 200), contentSize: CGSize(width: 100, height: 1000),
                                       displayScale: 2))
        let c = PanCoordinator(state: state, axes: .vertical)
        let start = CGPoint(x: 50, y: 100)
        #expect(!c.isTouchActive)
        c.handle(.touchDown(location: start, time: 100, touchCount: 1))
        #expect(c.isTouchActive)
        c.handle(.dragChanged(translation: CGSize(width: 0, height: -30), startLocation: start, time: 100.03))
        #expect(c.isTouchActive)
        c.handle(.dragEnded(translation: CGSize(width: 0, height: -40), time: 100.06, fallbackVelocity: nil))
        c.handle(.touchesEnded(time: 100.06))
        #expect(!c.isTouchActive, "coasting after the lift is not a finger")
    }
}
