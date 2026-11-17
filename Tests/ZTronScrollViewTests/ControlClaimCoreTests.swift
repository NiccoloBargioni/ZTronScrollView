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
        #expect(Core.tracks(touches: 1, eventTouches: 1, inViewport: true, hasTip: true, control: .slider))
        #expect(Core.tracks(touches: 1, eventTouches: 1, inViewport: true, hasTip: true, control: .toggle))
        #expect(!Core.tracks(touches: 2, eventTouches: 2, inViewport: true, hasTip: true, control: .slider))
        #expect(!Core.tracks(touches: 1, eventTouches: 2, inViewport: true, hasTip: true, control: .slider))
        #expect(!Core.tracks(touches: 1, eventTouches: 1, inViewport: false, hasTip: true, control: .slider))
        #expect(!Core.tracks(touches: 1, eventTouches: 1, inViewport: true, hasTip: true, control: nil))
        #expect(!Core.tracks(touches: 1, eventTouches: 1, inViewport: true, hasTip: false, control: .slider))   // route A, no tip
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

    // D102 (route A in sheets, design §9.3)

    @Test func onlyAnAppOn17ChecksForASheet() {
        #expect(Core.route(osMajor: 17, isAppExtension: false) == .sheetCheck)
        #expect(Core.route(osMajor: 17, isAppExtension: true) == .anchor)          // no UIApplication.shared for the walk
        #expect(Core.route(osMajor: 15, isAppExtension: false) == .anchor)         // D31's anchor is there anyway
        #expect(Core.route(osMajor: 16, isAppExtension: false) == .anchor)
        #expect(Core.route(osMajor: 18, isAppExtension: false) == .anchor)         // no large-only pager sheet
        #expect(Core.route(osMajor: 26, isAppExtension: false) == .anchor)
        #expect(Core.Route(rawValue: "sheetCheck") == .sheetCheck && Core.Route(rawValue: "anchor") == .anchor)
        #expect(Core.Route(rawValue: "route") == nil)
    }

    @Test func aFrameIsResolvableWhenItIsNotEmptyAndItsCentreIsInTheWindow() {
        let window = CGRect(x: 0, y: 0, width: 400, height: 800)
        #expect(Core.isResolvable(frame: CGRect(x: 0, y: 400, width: 400, height: 300), windowBounds: window))
        #expect(Core.isResolvable(frame: CGRect(x: -150, y: 0, width: 400, height: 300), windowBounds: window))  // centre at 50
        #expect(!Core.isResolvable(frame: CGRect(x: 400, y: 0, width: 400, height: 300), windowBounds: window))  // the next page
        #expect(!Core.isResolvable(frame: CGRect(x: 0, y: 700, width: 72, height: 0), windowBounds: window))     // 17.5's first
        #expect(!Core.isResolvable(frame: CGRect(x: 0, y: 0, width: 0, height: 300), windowBounds: window))
        #expect(!Core.isResolvable(frame: CGRect(x: 0, y: 0, width: 400, height: 300), windowBounds: .zero))      // no window
    }

    @Test func theSheetCheckKeepsRouteAWhenInDoubt() {
        #expect(Core.sheetCheck(foregroundScenes: 2, resolvable: true, outcome: .sheet) == .anchor)   // which window?
        #expect(Core.sheetCheck(foregroundScenes: 3, resolvable: false, outcome: nil) == .anchor)
        #expect(Core.sheetCheck(foregroundScenes: 0, resolvable: false, outcome: nil) == .wait)
        #expect(Core.sheetCheck(foregroundScenes: 1, resolvable: false, outcome: nil) == .wait)
        #expect(Core.sheetCheck(foregroundScenes: 1, resolvable: true, outcome: nil) == .wait)
        #expect(Core.sheetCheck(foregroundScenes: 1, resolvable: true, outcome: .sheet) == .sheet)
        #expect(Core.sheetCheck(foregroundScenes: 1, resolvable: true, outcome: .outside) == .anchor)
        #expect(Core.sheetCheck(foregroundScenes: 1, resolvable: true, outcome: .dismissing) == .wait)
        #expect(Core.sheetCheck(foregroundScenes: 1, resolvable: true, outcome: .unresolved) == .wait)
    }

    @Test func routeALocatesTheTouchInTheStoredFrame() {
        let frame = CGRect(x: 10, y: 400, width: 300, height: 200)
        let inside = Core.locate(windowPoint: CGPoint(x: 60, y: 450), frame: frame)
        #expect(inside.local == CGPoint(x: 50, y: 50) && inside.inViewport)
        let above = Core.locate(windowPoint: CGPoint(x: 60, y: 390), frame: frame)
        #expect(above.local == CGPoint(x: 50, y: -10) && !above.inViewport)
    }

    @Test func theVisiblePartIsTheFrameInTheWindowInsetBy1pt() {
        let window = CGRect(x: 0, y: 0, width: 400, height: 800)
        #expect(Core.visiblePart(frame: CGRect(x: 0, y: 600, width: 400, height: 400), windowBounds: window)
                == CGRect(x: 1, y: 601, width: 398, height: 198))
        #expect(Core.visiblePart(frame: CGRect(x: 400, y: 0, width: 400, height: 400), windowBounds: window) == nil)  // off
        #expect(Core.visiblePart(frame: CGRect(x: 0, y: 0, width: 2, height: 400), windowBounds: window) == nil)      // a sliver
    }

    @Test func theKeyWindowComesFirst() {
        #expect(Core.keyFirst([1, 2, 3], isKey: { $0 == 2 }) == [2, 1, 3])
        #expect(Core.keyFirst([1, 2], isKey: { _ in false }) == [1, 2])
        #expect(Core.keyFirst([Int](), isKey: { _ in true }).isEmpty)
    }
}
