#if canImport(UIKit) && os(iOS)
import SwiftUI
import Testing
import UIKit
import UIKit.UIGestureRecognizerSubclass
@testable import ZTronScrollView

// D102 (item 47, route A in sheets on 17.x; design docs/design/UIKIT-control-claim.md §9.3): the scene walk's adapter and hit
// test (`SheetSceneWalk.swift`), route A's sheet check with an injected scene source, its touch-down place and tip, the
// one-time switch to the anchor (the content's body does not run again) and the per-process policy. The unit tests run
// without an app, so presentations are faked through UIKit's public, overridable properties.

/// A controller UIKit would report as presented, without a presentation.
final class FakePresentedController: UIViewController {
    weak var presenter: UIViewController?
    var controller: UIPresentationController?
    var dismissing = false
    override var presentingViewController: UIViewController? { presenter }
    override var presentationController: UIPresentationController? { controller }
    override var isBeingDismissed: Bool { dismissing }
}

/// A window's root controller that reports `presented` as what it presents.
final class FakePresenterController: UIViewController {
    var presented: UIViewController?
    override var presentedViewController: UIViewController? { presented }
}

/// A 400 × 800 window whose root presents a 400 × 400 "sheet" in its lower half (the sheet's view above the root's).
@MainActor struct SceneRig {
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
    let root = FakePresenterController()
    let sheet = FakePresentedController()

    init(_ presentation: (UIViewController, UIViewController) -> UIPresentationController) {
        window.rootViewController = root
        window.makeKeyAndVisible()
        root.view.frame = window.bounds
        sheet.presenter = root
        sheet.controller = presentation(sheet, root)
        sheet.view.frame = CGRect(x: 0, y: 400, width: 400, height: 400)
        window.addSubview(sheet.view)
        root.presented = sheet
    }

    static func sheet() -> SceneRig {
        SceneRig { UISheetPresentationController(presentedViewController: $0, presenting: $1) }
    }
}

@MainActor
@Suite(.serialized)
struct ControlClaimRouteTests {
    init() {
        ControlClaimRoutePolicy.override = .sheetCheck
        ControlClaimRoute.sceneSource = { [] }
    }

    // MARK: The scene walk (D89's attribution in UIKit)

    @Test func theAdapterReadsPresentationsFromPublicUIKit() {
        let rig = SceneRig.sheet()
        #expect(rig.root.sheetNodePresentation == .notPresented)
        #expect(rig.root.sheetNodePresented === rig.sheet && rig.root.sheetNodeParent == nil)
        #expect(rig.sheet.sheetNodePresentation == .sheet && rig.sheet.sheetNodePresented == nil)
        let child = UIViewController()
        rig.root.addChild(child)
        #expect(child.sheetNodeParent === rig.root)
        #expect(!rig.sheet.sheetNodeIsBeingDismissed)
        rig.sheet.dismissing = true
        #expect(rig.sheet.sheetNodeIsBeingDismissed)

        let popover = SceneRig { UIPopoverPresentationController(presentedViewController: $0, presenting: $1) }
        let compact = popover.window.traitCollection.horizontalSizeClass == .compact
        #expect(popover.sheet.sheetNodePresentation == .popover(adaptsToSheet: compact))
        let cover = SceneRig { UIPresentationController(presentedViewController: $0, presenting: $1) }
        #expect(cover.sheet.sheetNodePresentation == .other)
    }

    @Test func theWalkHitTestsTheCentreTopDown() {
        let rig = SceneRig.sheet()
        let inSheet = SheetSceneWalk.attribute(windowPoint: CGPoint(x: 200, y: 600), windows: [rig.window])
        #expect(inSheet.outcome == .sheet && inSheet.node === rig.sheet)
        let above = SheetSceneWalk.attribute(windowPoint: CGPoint(x: 200, y: 200), windows: [rig.window])
        #expect(above.outcome == .outside && above.node === rig.root)
        let off = SheetSceneWalk.attribute(windowPoint: CGPoint(x: 600, y: 200), windows: [rig.window])
        #expect(off.outcome == .unresolved)
        rig.sheet.dismissing = true
        #expect(SheetSceneWalk.attribute(windowPoint: CGPoint(x: 200, y: 600), windows: [rig.window]).outcome == .dismissing)
        #expect(SheetSceneWalk.attribute(windowPoint: CGPoint(x: 200, y: 600), windows: []).outcome == .unresolved)

        #expect(!SheetSceneWalk.hitTests(FakeSheetNode("fake"), at: CGPoint(x: 1, y: 1)))     // not a controller
        #expect(!SheetSceneWalk.hitTests(UIViewController(), at: CGPoint(x: 1, y: 1)))        // its view never loaded
        let detached = UIViewController()
        _ = detached.view
        #expect(!SheetSceneWalk.hitTests(detached, at: CGPoint(x: 1, y: 1)))                  // loaded, in no window
    }

    // MARK: Route A's sheet check

    /// A route that appeared with `frame` stored, then had one hop.
    private func placed(_ frame: CGRect, owner: FakeClaimOwner = FakeClaimOwner()) -> ControlClaimRoute {
        let route = ControlClaimRoute()
        route.note(frame)                       // before the appearance: stored, no check
        route.appear(owner: owner)
        pump(0.05)
        return route
    }

    @Test func aViewInASheetKeepsRouteAOnTheSheetsWindow() {
        ZTronRenderCounters.reset()
        let rig = SceneRig.sheet()
        ControlClaimRoute.sceneSource = { [[rig.window]] }
        let owner = FakeClaimOwner()
        let route = placed(CGRect(x: 0, y: 500, width: 400, height: 200), owner: owner)
        #expect(route.recognizer.view === rig.window && !route.usesAnchor && route.recognizer.owner === owner)
        #expect(ZTronRenderCounters.value("claim.route.sheet") == 1 && ZTronRenderCounters.value("claim.made") == 1)
        route.note(CGRect(x: 0, y: 520, width: 400, height: 200))   // ancestor motion: a stored frame, no further check
        pump(0.05)
        #expect(ZTronRenderCounters.value("claim.route.sheet") == 1 && ZTronRenderCounters.value("claim.route.action") == 2)
        #expect(route.global == CGRect(x: 0, y: 520, width: 400, height: 200))
        route.disappear()
        #expect(route.recognizer.view == nil)
        route.appear(owner: owner)                                  // each appearance checks again
        pump(0.05)
        #expect(route.recognizer.view === rig.window && ZTronRenderCounters.value("claim.route.sheet") == 2)
    }

    @Test func aViewOutsideAnySheetSwitchesToTheAnchorOnce() {
        ZTronRenderCounters.reset()
        let rig = SceneRig.sheet()
        ControlClaimRoute.sceneSource = { [[rig.window]] }
        let route = placed(CGRect(x: 0, y: 100, width: 400, height: 200))   // the presenter's part, above the sheet
        #expect(route.usesAnchor && route.recognizer.view == nil && ZTronRenderCounters.value("claim.route.anchor") == 1)
        route.note(CGRect(x: 0, y: 110, width: 400, height: 200))
        pump(0.05)
        route.check()                                                       // decided: nothing runs again
        #expect(ZTronRenderCounters.value("claim.route.anchor") == 1 && route.recognizer.view == nil)
    }

    @Test func anUnresolvableFrameWaitsForTheNextReport() {
        ZTronRenderCounters.reset()
        let rig = SceneRig.sheet()
        ControlClaimRoute.sceneSource = { [[rig.window]] }
        let route = placed(CGRect(x: 0, y: 700, width: 72, height: 0))       // 17.5's first sheet frame
        #expect(route.recognizer.view == nil && !route.usesAnchor && ZTronRenderCounters.value("claim.route.wait") == 1)
        route.note(CGRect(x: 400, y: 500, width: 400, height: 200))          // a pager page off screen
        pump(0.05)
        #expect(route.recognizer.view == nil && ZTronRenderCounters.value("claim.route.wait") == 2)
        route.note(CGRect(x: 0, y: 500, width: 400, height: 200))            // swiped in
        pump(0.05)
        #expect(route.recognizer.view === rig.window && ZTronRenderCounters.value("claim.route.sheet") == 1)
    }

    @Test func noForegroundSceneWaitsAndSeveralTakeTheAnchor() {
        ZTronRenderCounters.reset()
        let rig = SceneRig.sheet()
        let frame = CGRect(x: 0, y: 500, width: 400, height: 200)
        let none = placed(frame)                                             // the suite's source: no scene
        #expect(none.recognizer.view == nil && !none.usesAnchor && ZTronRenderCounters.value("claim.route.wait") == 1)
        ControlClaimRoute.sceneSource = { [[rig.window], [UIWindow(frame: rig.window.frame)]] }
        let two = placed(frame)
        #expect(two.usesAnchor && two.recognizer.view == nil)
    }

    @Test func aHopAfterTheViewDisappearedDoesNothing() {
        ZTronRenderCounters.reset()
        let rig = SceneRig.sheet()
        ControlClaimRoute.sceneSource = { [[rig.window]] }
        let route = ControlClaimRoute()
        route.appear(owner: FakeClaimOwner())
        route.note(CGRect(x: 0, y: 500, width: 400, height: 200))           // the hop is pending: one check only
        route.disappear()
        pump(0.05)
        #expect(route.recognizer.view == nil && ZTronRenderCounters.value("claim.route.sheet") == 0
                && ZTronRenderCounters.value("claim.route.wait") == 0)
    }

    // MARK: Route A at touch-down

    /// Route A placed on a window that holds a host view (as SwiftUI's hosting view), a slider and a switch whose hit view is
    /// three levels inside it; the viewport's frame at (10, 20), 300 × 500.
    @MainActor struct TouchRig {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        let host = UIView(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        let slider = UISlider(frame: CGRect(x: 20, y: 100, width: 200, height: 30))
        let toggle = UISwitch(frame: CGRect(x: 20, y: 200, width: 60, height: 30))
        let switchHit = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        let owner = FakeClaimOwner()
        let route = ControlClaimRoute()
        var claim: ControlClaimRecognizer { route.recognizer }

        init(frame: CGRect = CGRect(x: 10, y: 20, width: 300, height: 500)) {
            window.addSubview(host)
            host.addSubview(slider)
            host.addSubview(toggle)
            let a = UIView(), b = UIView()
            toggle.addSubview(a)
            a.addSubview(b)
            b.addSubview(switchHit)
            route.note(frame)
            route.recognizer.owner = owner
            route.recognizer.install(on: window)
        }

        func drag(_ hit: UIView?, at p: CGPoint, by d: CGVector) {
            let t = ClaimTouch()
            t.hit = hit
            t.at = p
            let e = ScriptedEvent()
            e.touchSet = [t]
            claim.touchesBegan([t], with: e)
            t.at = CGPoint(x: p.x + d.dx, y: p.y + d.dy)
            claim.touchesMoved([t], with: e)
        }
    }

    private static let statesMove: Bool = {
        if #available(iOS 26, *) { return false } else { return true }
    }()

    @Test func routeALocatesTheTouchInTheStoredFrameAndFindsTheTip() {
        let rig = TouchRig()
        #expect(rig.route.locate(ClaimTouchAt(CGPoint(x: 60, y: 120))).local == CGPoint(x: 50, y: 100))
        #expect(rig.route.tip(above: rig.slider) === rig.host)                 // the slider's frame does not hold it
        #expect(rig.route.tip(above: rig.switchHit) === rig.host)
        rig.drag(rig.slider, at: CGPoint(x: 60, y: 115), by: CGVector(dx: 6, dy: 0))
        #expect(rig.claim.claimed == .slider && (!Self.statesMove || rig.claim.state == .began))
        #expect(rig.owner.claimedAt == [CGPoint(x: 50, y: 95)])               // viewport space

        let toggle = TouchRig()
        let hostPan = UIPanGestureRecognizer()
        toggle.host.addGestureRecognizer(hostPan)
        toggle.drag(toggle.switchHit, at: CGPoint(x: 25, y: 205), by: CGVector(dx: 6, dy: 0))
        #expect(toggle.claim.claimed == .toggle && toggle.claim.canPrevent(hostPan))   // B2's host stop through the tip
    }

    @Test func noTipFailsTheClaim() {
        let wide = TouchRig(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        wide.host.frame = CGRect(x: 0, y: 0, width: 400, height: 600)                 // only the window holds the viewport
        #expect(wide.route.tip(above: wide.slider) == nil)
        wide.drag(wide.slider, at: CGPoint(x: 60, y: 115), by: CGVector(dx: 6, dy: 0))
        #expect(wide.claim.claimed == nil && (!Self.statesMove || wide.claim.state == .failed))

        let off = TouchRig(frame: CGRect(x: 400, y: 0, width: 300, height: 500))      // off screen: nothing visible
        #expect(off.route.tip(above: off.slider) == nil)
        #expect(TouchRig().route.tip(above: UISlider()) == nil)                       // a hit view in no window
        #expect(TouchRig().route.tip(above: nil) == nil)
    }

    // MARK: The host and the policy

    /// The content's body runs as often with the switch to the anchor as with the anchor from the start: the switch runs the
    /// host's body only (S4).
    @Test func theSwitchToTheAnchorNeverRunsTheContentsBody() {
        guard !ZTronDragPathSelector.nativePageSupported else { return }             // no claim from 26 (N)
        func run(_ route: ControlClaimCore.Route) -> (bodies: Int, anchors: Int, made: Int, switched: Int) {
            ZTronRenderCounters.reset()
            ControlClaimRoutePolicy.override = route
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
            ControlClaimRoute.sceneSource = { [[window]] }
            _ = host(ZTronScrollView(.vertical) { ClaimCountedContent() }
                .ztronScrollUIKitPan([.inSheet, .inNativeScrollView], controlDrags: .control), in: window)
            pump(0.2)
            defer { ControlClaimRoute.sceneSource = { [] } }
            return (ZTronRenderCounters.value("test.claim.content"), Self.anchors(in: window).count,
                    ZTronRenderCounters.value("claim.made"), ZTronRenderCounters.value("claim.route.anchor"))
        }
        let anchor = run(.anchor)
        let switched = run(.sheetCheck)
        #expect(anchor.anchors == 1 && anchor.made == 1 && anchor.switched == 0)
        #expect(switched.anchors == 1 && switched.made == 1 && switched.switched == 1)
        #expect(switched.bodies == anchor.bodies && anchor.bodies >= 1)
    }

    @Test func theHostShowsTheLeafUntilTheCheckAndThePolicyFollowsTheOverride() {
        guard #available(iOS 16.0, *) else { return }
        ZTronRenderCounters.reset()
        let window = host(ControlClaimHost(owner: FakeClaimOwner()))               // the suite's source: no scene, wait
        #expect(Self.anchors(in: window).isEmpty && ZTronRenderCounters.value("claim.route.wait") >= 1)
        ControlClaimRoutePolicy.override = .anchor
        #expect(ControlClaimRoutePolicy.route == .anchor)
        let anchored = host(ControlClaimHost(owner: FakeClaimOwner()))
        #expect(Self.anchors(in: anchored).count == 1)
        ControlClaimRoutePolicy.override = nil
        #expect(ControlClaimRoutePolicy.route == ControlClaimRoutePolicy.launch)
        #expect(ControlClaimRoutePolicy.launch == ControlClaimCore.route(osMajor: ZTronDragPathSelector.osMajor,
                                                                          isAppExtension: false))
    }

    private static func anchors(in view: UIView) -> [ControlClaimAnchorView] {
        ((view as? ControlClaimAnchorView).map { [$0] } ?? []) + view.subviews.flatMap { anchors(in: $0) }
    }
}

/// A touch at a window point (route A reads `location(in: nil)`).
@MainActor func ClaimTouchAt(_ p: CGPoint) -> ClaimTouch {
    let t = ClaimTouch()
    t.at = p
    return t
}

/// Content that counts its body evaluations.
struct ClaimCountedContent: View {
    var body: some View {
        ZTronRenderCounters.increment("test.claim.content")
        return Color.red.frame(height: 400)
    }
}
#endif
