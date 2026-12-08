#if canImport(UIKit) && os(iOS)
import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

// D103 (design docs/design/UIKIT-control-claim.md §10.4): D88's probe on 17.x without a UIKit view in SwiftUI's content. The
// leaf finds the window (one candidate, or the one its undo manager answers) and the probe-only recognizer goes there; when the
// window cannot be told, the host switches to the anchor once. Every OS runs these with the route forced.

@MainActor
@Suite(.serialized, .claimHooks)
struct PickerProbeRouteTests {
    init() {
        ControlClaimRoutePolicy.override = .sheetCheck
        ViewWindowFinder.sceneSource = { [] }
    }

    private func route() -> PickerProbeRoute {
        PickerProbeRoute(coordinator: PanCoordinator(state: ZTronScrollState(), axes: .vertical), catchState: CatchObserverState())
    }

    private func scene(_ windows: UIWindow...) -> @MainActor () -> [ControlClaimCore.SceneWindows<UIWindow>]? {
        { [ControlClaimCore.SceneWindows(windows: windows)] }
    }

    @Test func theProbeGoesOnTheOneWindow() {
        ZTronRenderCounters.reset()
        let window = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        ViewWindowFinder.sceneSource = scene(window)
        let probe = route()
        #expect(probe.recognizer.feedsCore == false && probe.recognizer.reportsPickers)
        probe.appear(identity: nil)
        pump(0.05)
        #expect(probe.recognizer.view === window && !probe.usesAnchor && ZTronRenderCounters.value("probe.route.window") == 1)
        probe.noteIdentity(window.manager)                                   // placed: no check
        probe.check()
        #expect(ZTronRenderCounters.value("probe.route.window") == 1)
        probe.disappear()
        #expect(probe.recognizer.view == nil)
        probe.noteIdentity(nil)                                              // gone: no check
        pump(0.05)
        #expect(probe.recognizer.view == nil)
    }

    @Test func thePendingIdentityWaitsThenFindsTheWindow() {
        ZTronRenderCounters.reset()
        let main = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800)), overlay = overlayWindow()
        ViewWindowFinder.sceneSource = scene(overlay, main)
        let probe = route()
        probe.appear(identity: nil)
        pump(0.05)
        #expect(probe.recognizer.view == nil && ZTronRenderCounters.value("probe.route.wait") == 1)
        probe.noteIdentity(main.manager)
        pump(0.05)
        #expect(probe.recognizer.view === main && !probe.usesAnchor)
    }

    /// No identity after `identityWait`, or one shared by two windows: the window cannot be told, so the anchor.
    @Test func aWindowThatCannotBeToldTakesTheAnchor() {
        ZTronRenderCounters.reset()
        let main = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800)), overlay = overlayWindow()
        ViewWindowFinder.sceneSource = scene(overlay, main)
        let never = route()
        never.appear(identity: nil)
        pump(ControlClaimCore.identityWait + 0.15)
        #expect(never.usesAnchor && never.recognizer.view == nil && ZTronRenderCounters.value("probe.route.anchor") == 1)
        never.check()                                                        // decided: nothing runs again
        #expect(ZTronRenderCounters.value("probe.route.anchor") == 1)
        let hop = route()
        hop.appear(identity: nil)
        hop.disappear()                                                      // the hop finds the view gone
        pump(0.05)
        #expect(hop.recognizer.view == nil && !hop.usesAnchor)
        _ = overlay
    }

    /// Residue 2: the view appeared while no foreground scene held a window. A scene's activation places it.
    @Test func aSceneActivationPlacesAViewThatWaitedForAScene() {
        ZTronRenderCounters.reset()
        let activation = Notification.Name("PickerProbeRouteTests.activation")
        ViewWindowFinder.activation = activation
        defer { ViewWindowFinder.activation = UIScene.didActivateNotification }
        let probe = route()
        probe.appear(identity: nil)
        probe.noteIdentity(nil)                                              // a second report before the hop: one check
        pump(0.05)
        #expect(probe.recognizer.view == nil && ZTronRenderCounters.value("probe.route.wait") == 1)
        let window = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        ViewWindowFinder.sceneSource = scene(window)
        NotificationCenter.default.post(name: activation, object: nil)
        pump(0.05)
        #expect(probe.recognizer.view === window && !probe.usesAnchor)
    }

    /// The leaf reports its window's undo manager again when the view moves to another window.
    @Test func theLeafReportsANewWindowsIdentity() {
        let a = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
        let b = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
        ViewWindowFinder.sceneSource = scene(a, b)
        let probe = route()
        _ = host(PickerProbeLeaf(route: probe), in: a)
        #expect(probe.finder.identity === a.manager && probe.recognizer.view === a)
        let controller = a.rootViewController
        a.rootViewController = nil
        b.rootViewController = controller
        b.makeKeyAndVisible()
        pump(0.1)
        #expect(probe.finder.identity === b.manager)
    }

    private struct Host: View {
        let coordinator: PanCoordinator
        let catchState: CatchObserverState
        var body: some View { PickerProbeHost(coordinator: coordinator, catchState: catchState).frame(width: 100, height: 100) }
    }

    private func recognizers(_ window: UIWindow) -> [UIKitTouchObserverRecognizer] {
        (window.gestureRecognizers ?? []).compactMap { $0 as? UIKitTouchObserverRecognizer }
    }

    private static func anchors(in view: UIView) -> [UIKitTouchAnchorView] {
        ((view as? UIKitTouchAnchorView).map { [$0] } ?? []) + view.subviews.flatMap { anchors(in: $0) }
    }

    /// The host shows the leaf (no UIKit view in the content) and switches to the anchor once when the window cannot be told.
    @Test func theHostShowsTheLeafOrSwitchesToTheAnchor() {
        let c = PanCoordinator(state: ZTronScrollState(), axes: .vertical), catchState = CatchObserverState()
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
        ViewWindowFinder.sceneSource = scene(window)
        _ = host(Host(coordinator: c, catchState: catchState), in: window)
        pump(0.1)
        #expect(Self.anchors(in: window).isEmpty && recognizers(window).count == 1)
        #expect(recognizers(window).first?.feedsCore == false)
        ViewWindowFinder.sceneSource = { nil }                               // an app extension with no known window (E1)
        let anchored = host(Host(coordinator: c, catchState: catchState))
        pump(0.1)
        #expect(Self.anchors(in: anchored).count == 1 && recognizers(anchored).count == 1)
        #expect(recognizers(anchored).first?.reportsPickers == true && recognizers(anchored).first?.feedsCore == false)
    }
}
#endif
