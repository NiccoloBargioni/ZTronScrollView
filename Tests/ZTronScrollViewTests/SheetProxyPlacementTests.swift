#if canImport(UIKit) && os(iOS)
import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

// S3 step 5 (design docs/design/SHEET-parity.md §14.2): where the proxy goes. Route A's leaf and check (`ControlClaimRoute`)
// serve it: after the one scene walk of a hop attributes the view to a sheet, `SheetProxyPlacement` finds the deepest view that
// holds the viewport, inserts the proxy there and puts its pan on the sheet's root view; each appearance, each touch-down and
// the view's disappearance re-validate it. Presentations are faked through public UIKit as in `ControlClaimRouteTests`; the
// gate (`SheetProxyGate.isLive`) is open only where a test says so, for that task alone (`SheetProxyGate.testOverride`).

@MainActor
@Suite(.serialized, .claimHooks)
struct SheetProxyPlacementTests {
    init() {
        ControlClaimRoutePolicy.override = .sheetCheck
        ViewWindowFinder.sceneSource = { [] }
        ZTronRenderCounters.reset()
    }

    static let frame = CGRect(x: 0, y: 500, width: 400, height: 200)

    /// The sheet's view holds `content` (where the viewport is) and `inner` below it (too small to hold the viewport).
    @MainActor struct Rig {
        let scene = SceneRig.sheet()
        let content = UIView(frame: CGRect(x: 0, y: 50, width: 400, height: 350))
        let inner = UIView(frame: CGRect(x: 0, y: 120, width: 400, height: 100))

        init() {
            scene.sheet.view.addSubview(content)
            content.addSubview(inner)
            ViewWindowFinder.sceneSource = scene.scene()
        }

        var sheetView: UIView { scene.sheet.view }
    }

    /// A route (the gate read now) that appeared with the frame stored and had one hop.
    private func placed(_ frame: CGRect = SheetProxyPlacementTests.frame, live: Bool = true) -> ControlClaimRoute {
        let route = SheetProxyGate.$testOverride.withValue(live) { ControlClaimRoute() }
        route.note(frame)
        route.appear(owner: FakeClaimOwner(), identity: nil)
        pump(0.05)
        return route
    }

    private func sheetAttribution(_ rig: Rig) -> SheetAttribution { SheetAttribution(outcome: .sheet, node: rig.scene.sheet) }

    // MARK: Gate off

    @Test func withTheGateOffNothingIsBuiltAndTheClaimIsAsItWas() {
        let rig = Rig()
        let route = placed(live: false)
        #expect(route.placement == nil && route.recognizer.view === rig.scene.window)
        #expect(ZTronRenderCounters.value("claim.route.sheet") == 1)
        #expect(ZTronRenderCounters.value("uikit.sheet.made") == 0 && ZTronRenderCounters.value("uikit.sheet.place.moved") == 0)
        #expect(rig.sheetView.subviews.allSatisfy { !($0 is SheetProxyView) } && rig.content.subviews == [rig.inner])
        #expect(rig.sheetView.gestureRecognizers?.contains { $0 is SheetTouchStamp } != true)
        route.disappear()
        #expect(route.recognizer.view == nil)
    }

    // MARK: Placement

    @Test func theProxyGoesInTheDeepestViewThatHoldsTheViewportAndItsPanOnTheRootView() {
        let rig = Rig()
        let route = SheetProxyGate.$testOverride.withValue(true) { ControlClaimRoute() }
        var changes: [Bool] = []
        route.placement?.onChange = { changes.append($0 != nil) }
        route.note(Self.frame)
        route.appear(owner: FakeClaimOwner(), identity: nil)
        #expect(route.placement?.shell == nil, "the placement is one run-loop hop out of the update")
        pump(0.05)
        let placement = try! #require(route.placement)
        let shell = try! #require(placement.shell)
        let proxy = shell.view
        #expect(placement.isPlaced && placement.host === rig.content && placement.attribution.outcome == .sheet)
        #expect(rig.content.subviews.first === proxy && rig.content.subviews.count == 2, "index 0, the content above it")
        #expect(!proxy.isUserInteractionEnabled && shell.sheetNode === rig.scene.sheet)
        #expect(proxy.frame == rig.content.convert(Self.frame, from: nil) && proxy.frame == CGRect(x: 0, y: 50, width: 400, height: 200))
        #expect(proxy.panGestureRecognizer.view === rig.sheetView, "the pan on the sheet's root view")
        #expect(rig.sheetView.gestureRecognizers?.contains { $0 is SheetTouchStamp } == true)
        #expect(changes == [true] && route.recognizer.view === rig.scene.window)
        #expect(ZTronRenderCounters.value("uikit.sheet.made") == 1 && ZTronRenderCounters.value("uikit.sheet.place.moved") == 1)
        pump(0.05)
        route.note(Self.frame)                                              // ancestor motion: a stored frame, no placement
        pump(0.05)
        #expect(ZTronRenderCounters.value("uikit.sheet.made") == 1)
    }

    @Test func theRootViewIsTheHostWhenNothingDeeperHoldsTheViewport() {
        let rig = Rig()
        rig.content.removeFromSuperview()
        let route = placed()
        #expect(route.placement?.host === rig.sheetView && rig.sheetView.subviews.first === route.placement?.shell?.view)
    }

    /// 27.0 gate on logged "Adding 'SheetProxyView' as a subview of UIHostingController.view is not supported" for a proxy in the root
    /// view of the sheet's controller (the hosting view): the proxy goes one level up, in the sheet container's view.
    @Test func aControllersRootViewIsNeverTheHostTheContainerAboveItIs() {
        let rig = Rig()
        rig.content.removeFromSuperview()
        let container = UIView(frame: rig.scene.window.bounds)
        rig.scene.window.addSubview(container)
        container.addSubview(rig.sheetView)                     // as UIKit's sheet container holds the presented view
        #expect(SheetProxyPlacement.insertionView(for: rig.sheetView, sheetView: rig.sheetView) === container)
        #expect(SheetProxyPlacement.insertionView(for: container, sheetView: rig.sheetView) === container, "not a controller's root view")
        #expect(SheetProxyPlacement.insertionView(for: rig.inner, sheetView: rig.sheetView) === rig.inner)
        let loose = UIViewController()
        #expect(SheetProxyPlacement.insertionView(for: loose.view, sheetView: rig.sheetView) === loose.view, "no superview: the root view stays")
        let wrapper = UIView(), nested = UIViewController()
        wrapper.addSubview(nested.view)
        #expect(SheetProxyPlacement.insertionView(for: nested.view, sheetView: rig.sheetView) === wrapper, "a controller's root view: its responder parent is the controller")
        // 27.0: SwiftUI's hosting view has a non-view responder between it and its controller.
        final class Relay: UIResponder {
            weak var forward: UIResponder?
            override var next: UIResponder? { forward }
        }
        final class RelayedView: UIView {
            var relay: UIResponder?
            override var next: UIResponder? { relay }
        }
        let relayed = RelayedView(), relay = Relay(), hostController = UIViewController()
        relay.forward = hostController
        relayed.relay = relay
        hostController.view = relayed
        let holder = UIView()
        holder.addSubview(relayed)
        #expect(SheetProxyPlacement.insertionView(for: relayed, sheetView: rig.sheetView) === holder, "a responder between the view and its controller")
        // A pager page's hosting view has the relay but no controller at all (`TabView(.page)`): the same rule.
        let page = RelayedView(), pageRelay = Relay()
        page.relay = pageRelay
        let cell = UIView()
        cell.addSubview(page)
        #expect(SheetProxyPlacement.insertionView(for: page, sheetView: rig.sheetView) === cell, "a hosting view without a controller")
        // An ordinary view's responder parent is its superview: it stays.
        let ordinary = UIView(), parent = UIView()
        parent.addSubview(ordinary)
        #expect(SheetProxyPlacement.insertionView(for: ordinary, sheetView: rig.sheetView) === ordinary)
        #expect(!SheetProxyPlacement.hasNonViewParent(UIView()), "no responder parent")
        let route = placed()
        let shell = try! #require(route.placement?.shell)
        #expect(route.placement?.host === container && shell.view.superview === container && container.subviews.first === shell.view)
        #expect(!rig.sheetView.subviews.contains(shell.view))
        #expect(shell.view.frame == container.convert(Self.frame, from: nil), "the frame is the viewport's, in the container's coordinates")
        #expect(shell.view.panGestureRecognizer.view === rig.sheetView, "the pan stays on the sheet's root view")
        route.disappear()
        #expect(shell.view.superview == nil)
    }

    @Test func eachAppearanceChecksAgainAndTheDisappearanceDropsTheProxy() {
        let rig = Rig()
        let route = placed()
        let proxy = try! #require(route.placement?.shell?.view)
        var changes: [Bool] = []
        route.placement?.onChange = { changes.append($0 != nil) }
        route.disappear()
        #expect(route.placement?.shell == nil && proxy.superview == nil && proxy.delegate == nil)
        #expect(proxy.panGestureRecognizer.view === proxy && rig.sheetView.gestureRecognizers?.contains { $0 is SheetTouchStamp } != true)
        #expect(rig.content.subviews == [rig.inner] && changes == [false])
        route.disappear()                                                   // nothing left to drop
        #expect(changes == [false] && ZTronRenderCounters.value("uikit.sheet.place.dropped") == 1)
        route.appear(owner: FakeClaimOwner(), identity: nil)
        pump(0.05)
        #expect(route.placement?.isPlaced == true && ZTronRenderCounters.value("uikit.sheet.made") == 2 && changes == [false, true])
    }

    @Test func aStaleHostIsLeftForTheNewDeepestHostAtTheNextAppearance() {
        let rig = Rig()
        let route = placed()
        let proxy = try! #require(route.placement?.shell?.view)
        rig.content.removeFromSuperview()                                   // the page was rebuilt (pager and lazy cells are reused)
        let other = UIView(frame: CGRect(x: 0, y: 20, width: 400, height: 380))
        rig.sheetView.addSubview(other)
        route.appear(owner: FakeClaimOwner(), identity: nil)
        pump(0.05)
        #expect(route.placement?.host === other && proxy.superview === other && !rig.content.subviews.contains(proxy))
        #expect(route.placement?.shell?.view === proxy, "the same shell moved")
        #expect(ZTronRenderCounters.value("uikit.sheet.made") == 1 && ZTronRenderCounters.value("uikit.sheet.place.moved") == 2)
        route.appear(owner: FakeClaimOwner(), identity: nil)                // same host: nothing moves
        pump(0.05)
        #expect(ZTronRenderCounters.value("uikit.sheet.place.moved") == 2)
    }

    // MARK: A presentation in flight (D116, item 99)

    /// 18.x lays a medium sheet out at the large size and then at its detent, and its views take no hit test for 50-100 ms after
    /// that: the one check found the presenter and settled the view outside every sheet, so the proxy was never placed. The check
    /// at the presentation's end places it.
    @Test func aSheetStillBeingPresentedGetsItsProxyWhenThePresentationEnds() {
        let rig = Rig()
        let coordinator = FakeTransitionCoordinator()
        rig.scene.sheet.presenting = true
        rig.scene.sheet.coordinator = coordinator
        rig.sheetView.isUserInteractionEnabled = false
        let route = placed()
        #expect(route.placement?.isPlaced == false && route.recognizer.view == nil && !route.usesAnchor)
        #expect(coordinator.completions == 1 && rig.content.subviews == [rig.inner])
        rig.sheetView.isUserInteractionEnabled = true
        rig.scene.sheet.presenting = false
        coordinator.finish()
        pump(0.05)
        #expect(route.placement?.isPlaced == true && route.placement?.host === rig.content)
        #expect(route.recognizer.view === rig.scene.window && !route.usesAnchor)
    }

    // MARK: Drops

    @Test func aDismissingSheetDropsTheProxyAtTheNextCheck() {
        let rig = Rig()
        let route = placed()
        #expect(route.placement?.isPlaced == true)
        rig.scene.sheet.dismissing = true
        route.appear(owner: FakeClaimOwner(), identity: nil)
        pump(0.05)
        #expect(route.placement?.isPlaced == false && rig.content.subviews == [rig.inner])
        #expect(route.recognizer.view === rig.scene.window, "the claim decided once and stays")
    }

    /// A placement dropped after the claim installed is placed again by the leaf's next report (or identity), without an appearance.
    @Test func aDroppedPlacementIsPlacedAgainAtTheNextReportOrIdentity() {
        let rig = Rig()
        let route = placed()
        rig.scene.sheet.dismissing = true
        route.appear(owner: FakeClaimOwner(), identity: nil)
        pump(0.05)
        #expect(route.placement?.isPlaced == false && route.recognizer.view === rig.scene.window)
        route.note(Self.frame)                                              // still dismissing: checked, still dropped
        pump(0.05)
        #expect(route.placement?.isPlaced == false)
        rig.scene.sheet.dismissing = false
        route.note(Self.frame)
        pump(0.05)
        #expect(route.placement?.isPlaced == true && route.placement?.host === rig.content)
        rig.scene.sheet.dismissing = true
        route.appear(owner: FakeClaimOwner(), identity: nil)
        pump(0.05)
        rig.scene.sheet.dismissing = false
        route.noteIdentity(nil)
        pump(0.05)
        #expect(route.placement?.isPlaced == true)
    }

    @Test func anUnresolvableFrameDropsTheProxy() {
        let rig = Rig()
        let route = placed()
        route.note(CGRect(x: 600, y: 500, width: 400, height: 200))         // off the window: no walk
        route.appear(owner: FakeClaimOwner(), identity: nil)
        pump(0.05)
        #expect(route.placement?.isPlaced == false && rig.content.subviews == [rig.inner])
    }

    @Test func noSceneDropsTheProxyAndAnExtensionWithNoWindowReadsAsUnavailable() {
        let rig = Rig()
        let route = placed()
        ViewWindowFinder.sceneSource = { [] }
        route.appear(owner: FakeClaimOwner(), identity: nil)
        pump(0.05)
        #expect(route.placement?.isPlaced == false && rig.content.subviews == [rig.inner])
        #expect(SheetSceneWalk.sceneSource(inExtension: true, scenes: { nil }) == .unavailable)
        #expect(SheetSceneWalk.sceneSource(inExtension: true, scenes: { [] }) == .observedKeyWindow)
        #expect(SheetSceneWalk.sceneSource(inExtension: false, scenes: { [] }) == .connectedScenes)
        ViewWindowFinder.sceneSource = { nil }                              // E1: an extension that has seen no window
        #expect(SheetSceneWalk.sceneSource(inExtension: true) == .unavailable)
        #expect(SheetSceneWalk.sceneSource() == (SheetSceneWalk.isAppExtension ? .unavailable : .connectedScenes))
    }

    /// The pure outcomes and the host walk's failures, through `update` directly.
    @Test func everyOutcomeButASheetWithAHostDropsTheProxy() {
        let rig = Rig()
        let placement = SheetProxyPlacement()
        placement.viewport = { Self.frame }
        placement.update(sheetAttribution(rig))
        #expect(placement.isPlaced)
        let outcomes: [SheetAttribution.Outcome] = [.dismissing, .outside, .unresolved]
        for outcome in outcomes {
            placement.update(sheetAttribution(rig))
            #expect(placement.isPlaced)
            placement.update(SheetAttribution(outcome: outcome, node: rig.scene.sheet))
            #expect(!placement.isPlaced && placement.attribution.outcome == .unresolved && placement.host == nil)
        }
        let failures: [SheetAttribution?] = [
            nil,
            SheetAttribution(outcome: .sheet, node: nil),                         // a sheet without a node
            SheetAttribution(outcome: .sheet, node: FakeSheetNode("not a controller", .sheet)),
            SheetAttribution(outcome: .sheet, node: UIViewController()),          // its view never loaded
        ]
        for failure in failures {
            placement.update(sheetAttribution(rig))
            placement.update(failure)
            #expect(!placement.isPlaced)
        }
        let detached = UIViewController()
        _ = detached.view                                                       // loaded, in no window: no hit
        placement.update(sheetAttribution(rig))
        placement.update(SheetAttribution(outcome: .sheet, node: detached))
        #expect(!placement.isPlaced)
        placement.viewport = { CGRect(x: 600, y: 500, width: 400, height: 200) }   // the centre misses the sheet's view
        placement.update(sheetAttribution(rig))
        #expect(!placement.isPlaced)
        placement.viewport = { CGRect(x: 200, y: 600, width: 1, height: 1) }       // hit, but no view holds a viewport this small
        placement.update(sheetAttribution(rig))
        #expect(!placement.isPlaced && rig.content.subviews == [rig.inner])
        placement.update(nil)                                                   // nothing placed: nothing to drop
        placement.viewport = { .zero }
        SheetProxyPlacement().update(nil)                                       // the defaults
    }

    @Test func aViewOutsideAnySheetBuildsNothing() {
        let rig = Rig()
        let route = placed(CGRect(x: 0, y: 100, width: 400, height: 200))      // the presenter's part, above the sheet
        #expect(route.usesAnchor && route.placement?.shell == nil)
        #expect(ZTronRenderCounters.value("uikit.sheet.made") == 0 && rig.content.subviews == [rig.inner])
        route.disappear()
    }

    @Test func aCoverPresentedFromTheSheetKeepsRouteAAndBuildsNoProxy() {
        let rig = Rig()
        _ = rig.scene.presentCover()
        let route = placed()
        #expect(route.recognizer.view === rig.scene.window, "§10.1: the claim keeps route A")
        #expect(route.placement?.shell == nil && ZTronRenderCounters.value("uikit.sheet.made") == 0, "the proxy reads the outcome alone")
    }

    // MARK: Touch-down

    @Test func aTouchDownChecksTheAttributionAgain() {
        let rig = Rig()
        let route = placed()
        let placement = try! #require(route.placement)
        let proxy = try! #require(placement.shell?.view)
        #expect(proxy.reattribute?() == true, "the same sheet, the same host")
        #expect(ZTronRenderCounters.value("uikit.sheet.place.stale") == 0)
        rig.scene.sheet.dismissing = true                                   // the sheet started its dismissal
        #expect(proxy.reattribute?() == false && ZTronRenderCounters.value("uikit.sheet.place.stale") == 1)
        pump(0.05)                                                          // the stale touch-down asked for a hop
        #expect(!placement.isPlaced && rig.content.subviews == [rig.inner])
    }

    @Test func anotherSheetOrNoResolutionOrAHostThatLeftTheWindowDeclinesTheDrag() {
        let rig = Rig()
        let route = placed()
        let placement = try! #require(route.placement)
        let proxy = try! #require(placement.shell?.view)
        placement.resolve = { SheetAttribution(outcome: .sheet, node: FakeSheetNode("another", .sheet)) }
        #expect(proxy.reattribute?() == false)
        placement.resolve = { nil }
        #expect(proxy.reattribute?() == false)
        placement.resolve = { SheetAttribution(outcome: .outside, node: rig.scene.sheet) }
        #expect(proxy.reattribute?() == false)
        placement.resolve = { [sheet = sheetAttribution(rig)] in sheet }
        #expect(proxy.reattribute?() == true)
        rig.content.removeFromSuperview()                                   // the host left its window
        #expect(proxy.reattribute?() == false)
        pump(0.05)
        #expect(placement.isPlaced == false || placement.host !== rig.content)
    }

    @Test func theDefaultsOfAStandalonePlacementDeclineAStaleDrag() {
        let rig = Rig()
        let placement = SheetProxyPlacement()
        placement.viewport = { Self.frame }
        placement.update(sheetAttribution(rig))
        #expect(placement.shell?.view.reattribute?() == false, "no fresh attribution resolves: stale, and the default hop is a no-op")
        #expect(placement.isPlaced)
    }

    @Test func theFrameFollowsTheViewportAtTheFirstTouch() {
        let rig = Rig()
        let route = placed()
        let proxy = try! #require(route.placement?.shell?.view)
        let moved = CGRect(x: 0, y: 520, width: 400, height: 180)
        route.note(moved)                                                   // a stored frame: the proxy is not touched
        #expect(proxy.frame == rig.content.convert(Self.frame, from: nil))
        let stamp = try! #require(rig.sheetView.gestureRecognizers?.compactMap { $0 as? SheetTouchStamp }.first)
        let touch = ProxyTouch()
        touch.at = CGPoint(x: 100, y: 100)
        stamp.touchesBegan([touch], with: UIEvent())                        // the first touch refreshes the frame, then the gate reads it
        #expect(proxy.frame == rig.content.convert(moved, from: nil))
        proxy.beforeFirstTouch?()                                           // unchanged: no write
        #expect(proxy.frame == rig.content.convert(moved, from: nil))
        let bare = SheetProxyPlacement()
        bare.refreshFrame()                                                 // nothing placed
        #expect(!bare.isPlaced)
    }

    // MARK: Lifetimes

    @Test func closuresOfAReleasedOwnerAnswerSafely() {
        let rig = Rig()
        var route: ControlClaimRoute? = placed()
        let placement = try! #require(route?.placement)
        let shell = try! #require(placement.shell)
        route = nil
        #expect(placement.viewport() == .zero && placement.resolve() == nil)
        placement.onStale()                                                 // the released route: nothing to check
        var owner: SheetProxyPlacement? = SheetProxyPlacement()
        owner?.viewport = { Self.frame }
        owner?.update(sheetAttribution(rig))
        let kept = try! #require(owner?.shell)
        owner = nil
        #expect(kept.view.reattribute?() == false)
        kept.view.beforeFirstTouch?()
        _ = shell
    }

    @Test func theLeafOfARouteThatNeverAppearedChecksNothing() {
        let rig = Rig()
        let route = SheetProxyGate.$testOverride.withValue(true) { ControlClaimRoute() }
        route.note(Self.frame)
        route.check()                                                       // not appeared: no walk, no proxy
        #expect(route.placement?.isPlaced == false && rig.content.subviews == [rig.inner])
    }
}
#endif
