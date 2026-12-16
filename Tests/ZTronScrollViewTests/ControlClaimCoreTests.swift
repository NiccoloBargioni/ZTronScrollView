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
        #expect(!Core.tracks(touches: 1, eventTouches: nil, inViewport: true, control: .slider))  // no event touches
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

    // D102 (route A in sheets, design §9.3) and D103 (the view's own window, §10)

    @Test func only17ChecksForASheet() {
        #expect(Core.route(osMajor: 17) == .sheetCheck)          // apps and app extensions (the registry, §10.3)
        #expect(Core.route(osMajor: 15) == .anchor)              // D31's anchor is there anyway
        #expect(Core.route(osMajor: 16) == .anchor)
        #expect(Core.route(osMajor: 18) == .anchor)              // no large-only pager sheet
        #expect(Core.route(osMajor: 26) == .anchor)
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

    /// Review item 97 (1): a frame report re-checks unless the last check found the frame unresolvable in its window and it
    /// still is there.
    @Test func aFrameReportReChecksUnlessItStaysOffScreen() {
        let window = CGRect(x: 0, y: 0, width: 400, height: 800)
        #expect(Core.rechecks(frame: CGRect(x: 400, y: 0, width: 400, height: 300), offscreenBounds: nil))        // no such check
        #expect(!Core.rechecks(frame: CGRect(x: 400, y: 0, width: 400, height: 300), offscreenBounds: window))    // still off
        #expect(!Core.rechecks(frame: CGRect(x: 0, y: 700, width: 72, height: 0), offscreenBounds: window))       // still empty
        #expect(Core.rechecks(frame: CGRect(x: 100, y: 0, width: 400, height: 300), offscreenBounds: window))     // centre inside
        #expect(Core.rechecks(frame: CGRect(x: 400, y: 0, width: 400, height: 300),                              // rotated
                              offscreenBounds: CGRect(x: 0, y: 0, width: 800, height: 400)))
    }

    @Test func theSheetCheckKeepsRouteAWhenInDoubt() {
        #expect(Core.sheetCheck(resolvable: false, outcome: nil, sheetBelow: false) == .wait)
        #expect(Core.sheetCheck(resolvable: false, outcome: .sheet, sheetBelow: false) == .wait)
        #expect(Core.sheetCheck(resolvable: true, outcome: nil, sheetBelow: false) == .wait)
        #expect(Core.sheetCheck(resolvable: true, outcome: .sheet, sheetBelow: false) == .sheet)
        #expect(Core.sheetCheck(resolvable: true, outcome: .outside, sheetBelow: false) == .anchor)
        #expect(Core.sheetCheck(resolvable: true, outcome: .outside, sheetBelow: true) == .sheet)   // §10.1: a cover on a sheet
        #expect(Core.sheetCheck(resolvable: true, outcome: .dismissing, sheetBelow: false) == .wait)
        #expect(Core.sheetCheck(resolvable: true, outcome: .unresolved, sheetBelow: false) == .wait)
        // D116: a presentation above the view still in flight: the anchor waits, route A in a sheet does not
        #expect(Core.sheetCheck(resolvable: true, outcome: .outside, sheetBelow: false, provisional: true) == .wait)
        #expect(Core.sheetCheck(resolvable: true, outcome: .outside, sheetBelow: true, provisional: true) == .sheet)
        #expect(Core.sheetCheck(resolvable: true, outcome: .sheet, sheetBelow: false, provisional: true) == .sheet)
    }

    private typealias Scene = Core.SceneWindows<String>

    @Test func oneWindowInAllNeedsNoIdentity() {
        let one = [Scene(windows: ["main"])]
        #expect(Core.place(scenes: one, identity: .pending, answers: { _ in false }) == .windows(["main"]))
        #expect(Core.place(scenes: one + [Scene(windows: [])], identity: .known, answers: { _ in false }) == .windows(["main"]))
        #expect(Core.place(scenes: [Scene]?.none, identity: .known, answers: { _ in true }) == .anchor)  // an extension, no window
        #expect(Core.place(scenes: [Scene](), identity: .known, answers: { _ in true }) == .wait)        // no foreground scene yet
        #expect(Core.place(scenes: [Scene(windows: [])], identity: .unavailable, answers: { _ in true }) == .wait)
    }

    /// Residue 2: only an app with no foreground scene holding a window waits for a scene's activation.
    @Test func aViewWaitsForASceneOnlyWhileNoneHoldsAWindow() {
        #expect(Core.waitsForScene([Scene]()))                                      // no foreground scene
        #expect(Core.waitsForScene([Scene(windows: []), Scene(windows: [])]))       // scenes still connecting
        #expect(!Core.waitsForScene([Scene(windows: []), Scene(windows: ["main"])]))
        #expect(!Core.waitsForScene([Scene]?.none))                                 // an app extension: E1's anchor
    }

    @Test func aKnownIdentityPicksTheViewsOwnWindow() {
        let overlay = [Scene(windows: ["overlay", "main", "text"])]                 // §10 (c): a key overlay window
        #expect(Core.place(scenes: overlay, identity: .known, answers: { $0 == "main" }) == .windows(["main"]))
        let split = [Scene(windows: ["left"]), Scene(windows: ["right", "rightOverlay"])]   // §10 (b): two scenes
        #expect(Core.place(scenes: split, identity: .known, answers: { $0 == "right" }) == .windows(["right"]))
        let external = [Scene(windows: ["phone"]), Scene(windows: ["tv"], interactive: false)]
        #expect(Core.place(scenes: external, identity: .known, answers: { $0 == "tv" }) == .windows(["tv"]))
        // One undo manager shared by the app across scenes: the windows cannot be told apart.
        #expect(Core.place(scenes: split, identity: .known, answers: { $0 != "rightOverlay" }) == .anchor)
        // Shared by two windows of one scene: both, key first, for the attribution.
        #expect(Core.place(scenes: overlay, identity: .known, answers: { $0 != "text" }) == .windows(["overlay", "main"]))
    }

    @Test func withoutAnIdentityTheViewWaitsThenTakesD102sRule() {
        let overlay = [Scene(windows: ["overlay", "main"])]
        let split = [Scene(windows: ["left"]), Scene(windows: ["right"])]
        let external = [Scene(windows: ["phone", "phoneOverlay"]), Scene(windows: ["tv"], interactive: false)]
        #expect(Core.place(scenes: overlay, identity: .pending, answers: { _ in true }) == .wait)
        #expect(Core.place(scenes: overlay, identity: .unavailable, answers: { _ in true }) == .windows(["overlay", "main"]))
        #expect(Core.place(scenes: split, identity: .unavailable, answers: { _ in true }) == .anchor)
        #expect(Core.place(scenes: external, identity: .unavailable, answers: { _ in true })
                == .windows(["phone", "phoneOverlay"]))                          // the external display does not count
        // A known identity that no window answers (an undo manager of the app's own, below the window): D102's rule.
        #expect(Core.place(scenes: overlay, identity: .known, answers: { _ in false }) == .windows(["overlay", "main"]))
        #expect(Core.place(scenes: split, identity: .known, answers: { _ in false }) == .anchor)
        #expect(Core.identityWait == 0.5)
    }

    @Test func theProbeNeedsExactlyOneWindow() {
        #expect(Core.probePlacement(Core.Placement.windows(["main"])) == .windows(["main"]))
        #expect(Core.probePlacement(Core.Placement.windows(["overlay", "main"])) == .anchor)
        #expect(Core.probePlacement(Core.Placement<String>.wait) == .wait)
        #expect(Core.probePlacement(Core.Placement<String>.anchor) == .anchor)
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
