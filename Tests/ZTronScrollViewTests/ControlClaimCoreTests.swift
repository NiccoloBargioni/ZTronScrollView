import Foundation
import Testing
@testable import ZTronScrollView

// Item 47 (option B2): the control claim's pure rules (design docs/design/UIKIT-control-claim.md §2, §3; SPEC S2 amendment
// 2026-11-16) and its gate in `ZTronDragPathSelector`.

@Suite
struct ControlClaimCoreTests {
    typealias Core = ControlClaimCore

    @Test func theWalkFindsTheFirstControlWithinFiveViews() {
        #expect(Core.control(onWalk: []) == nil)
        #expect(Core.control(onWalk: [.slider]) == .slider)
        #expect(Core.control(onWalk: [nil, nil, nil, .toggle]) == .toggle)          // a Toggle's hit view, measured
        #expect(Core.control(onWalk: [nil, nil, nil, nil, .toggle]) == .toggle)     // the margin level
        #expect(Core.control(onWalk: [nil, nil, nil, nil, nil, .toggle]) == nil)    // beyond the walk
        #expect(Core.control(onWalk: [nil, .slider, .toggle]) == .slider)
        #expect(Core.control(onWalk: [nil, nil]) == nil)
    }

    @Test func touchDownNeedsOneTouchInTheViewportOnAControl() {
        #expect(Core.tracks(touches: 1, eventTouches: 1, inViewport: true, control: .slider))
        #expect(Core.tracks(touches: 1, eventTouches: 1, inViewport: true, control: .toggle))
        #expect(!Core.tracks(touches: 2, eventTouches: 2, inViewport: true, control: .slider))
        #expect(!Core.tracks(touches: 1, eventTouches: 2, inViewport: true, control: .slider))
        #expect(!Core.tracks(touches: 1, eventTouches: 1, inViewport: false, control: .slider))
        #expect(!Core.tracks(touches: 1, eventTouches: 1, inViewport: true, control: nil))
    }

    @Test func theDecisionWaitsFor4ptThenWantsMostlyHorizontalTravel() {
        #expect(Core.decide(dx: 3, dy: 0, viewScrollsX: false) == .undecided)
        #expect(Core.decide(dx: 2.8, dy: -2.8, viewScrollsX: false) == .undecided)
        #expect(Core.decide(dx: 4, dy: 0, viewScrollsX: false) == .claim)
        #expect(Core.decide(dx: -4, dy: 0, viewScrollsX: false) == .claim)
        #expect(Core.decide(dx: 130, dy: -75, viewScrollsX: false) == .claim)      // sD30: native moves the slider
        #expect(Core.decide(dx: 75, dy: -130, viewScrollsX: false) == .fail)       // sD60: native scrolls
        #expect(Core.decide(dx: 0, dy: -5, viewScrollsX: false) == .fail)
        #expect(Core.decide(dx: 3, dy: 3, viewScrollsX: false) == .fail)           // exactly 45°: not mostly horizontal
        #expect(Core.decide(dx: 4, dy: 0, viewScrollsX: true) == .fail)            // the view's own horizontal drag
    }

    @Test func onlyVerticalScrollViewsAndAClaimedSwitchsHostArePrevented() {
        for claimed: Core.Control? in [nil, .slider, .toggle] {
            #expect(Core.prevents(.scrollView(scrollsX: false), claimed: claimed))
            #expect(!Core.prevents(.scrollView(scrollsX: true), claimed: claimed))
            #expect(!Core.prevents(.window, claimed: claimed))
            #expect(!Core.prevents(.unrelated, claimed: claimed))
        }
        #expect(Core.prevents(.anchorAncestor, claimed: .toggle))
        #expect(!Core.prevents(.anchorAncestor, claimed: .slider))
        #expect(!Core.prevents(.anchorAncestor, claimed: nil))
    }

    @Test func aScrollViewScrollsXWhenWiderThanItsBoundsOrBouncingX() {
        #expect(!Core.scrollsHorizontally(contentWidth: 390, boundsWidth: 390, bouncesHorizontally: false))
        #expect(!Core.scrollsHorizontally(contentWidth: 390.4, boundsWidth: 390, bouncesHorizontally: false))
        #expect(Core.scrollsHorizontally(contentWidth: 391, boundsWidth: 390, bouncesHorizontally: false))
        #expect(Core.scrollsHorizontally(contentWidth: 0, boundsWidth: 390, bouncesHorizontally: true))
    }

    @Test func aLiftEndsAClaimAndFailsAnUndecidedOne() {
        #expect(Core.finish(recognized: true, cancelled: false) == .ended)
        #expect(Core.finish(recognized: true, cancelled: true) == .cancelled)
        #expect(Core.finish(recognized: false, cancelled: false) == .failed)
        #expect(Core.finish(recognized: false, cancelled: true) == .failed)
    }

    @Test func theClaimNeedsTheOptInTheOptionNoNAndTheOutermostView() {
        let on: ZTronUIKitPan = [.inSheet, .inNativeScrollView]
        #expect(ZTronDragPathSelector.claimsControls(scenarios: on, controlDrags: .control, nativePageSupported: false, outermost: true))
        #expect(ZTronDragPathSelector.claimsControls(scenarios: [.inNativeScrollView], controlDrags: .control,
                                                     nativePageSupported: false, outermost: true))
        #expect(!ZTronDragPathSelector.claimsControls(scenarios: .standard, controlDrags: .control,
                                                      nativePageSupported: false, outermost: true))
        #expect(!ZTronDragPathSelector.claimsControls(scenarios: on, controlDrags: .ancestorGestures,
                                                      nativePageSupported: false, outermost: true))
        #expect(!ZTronDragPathSelector.claimsControls(scenarios: on, controlDrags: .control, nativePageSupported: true, outermost: true))
        #expect(!ZTronDragPathSelector.claimsControls(scenarios: on, controlDrags: .control, nativePageSupported: false, outermost: false))
    }

    @MainActor @Test func theOptionIsLatchedAtTheFirstBody() {
        let state = ZTronDragPathState()
        #expect(state.latchedControlDrags == nil)
        #expect(state.latchControlDrags(.ancestorGestures) == .ancestorGestures)
        #expect(state.latchControlDrags(.control) == .ancestorGestures)
        #expect(state.latchedControlDrags == .ancestorGestures)
    }
}
