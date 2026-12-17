#if canImport(UIKit) && os(iOS)
import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

// D103 (design docs/design/UIKIT-control-claim.md §10.4), on every 17+ OS since PICKER-s4 S1b: D88's probe without a UIKit view
// in SwiftUI's content. The leaf finds the window (one candidate, or the one its undo manager answers) and the view joins that
// window's recognizer (`PickerProbeRegistry`); when the window cannot be told, `PickerProbeMode.fallback(enclosed:)` decides:
// the anchor once at the top of a tree under `.on`, the tree's window inside another ZTron view, no probe under `.onNoAnchor`.
// Every OS runs these with the route forced. S1b changed what a placed view owns (a registry membership, where it owned a
// recognizer): each test below reads the membership where it read `route.recognizer.view`. Since S1b's fix round the member is
// the route, which passes reports on to its coordinator (two routes of one view may live at once).

@MainActor
@Suite(.serialized, .claimHooks)
struct PickerProbeRouteTests {
    init() {
        ControlClaimRoutePolicy.override = .sheetCheck
        ViewWindowFinder.sceneSource = { [] }
    }

    private func route(_ mode: PickerProbeMode = .on, enclosing: PickerProbeScope? = nil) -> PickerProbeRoute {
        PickerProbeRoute(member: PanCoordinator(state: ZTronScrollState(), axes: .vertical), mode: mode, enclosing: enclosing)
    }

    private func scene(_ windows: UIWindow...) -> @MainActor () -> [ControlClaimCore.SceneWindows<UIWindow>]? {
        { [ControlClaimCore.SceneWindows(windows: windows)] }
    }

    /// The route is a member of `window`'s one recognizer.
    private func joined(_ probe: PickerProbeRoute, _ window: UIWindow) -> Bool {
        probe.window === window && PickerProbeRegistry.members(on: window).contains { $0 === probe }
            && recognizers(window).count == 1
    }

    /// The coordinators `window`'s routes tell.
    static func coordinators(on window: UIWindow) -> [PanCoordinator] {
        PickerProbeRegistry.members(on: window).compactMap { ($0 as? PickerProbeRoute)?.member }
    }

    @Test func theViewJoinsTheOneWindow() {
        ZTronRenderCounters.reset()
        let window = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        ViewWindowFinder.sceneSource = scene(window)
        let probe = route()
        #expect(probe.scope === probe.member.pickerProbeScope, "the top of a tree tells its own scope")
        probe.appear(identity: nil)
        pump(0.05)
        #expect(joined(probe, window) && !probe.usesAnchor && ZTronRenderCounters.value("probe.route.window") == 1)
        let probes = recognizers(window)
        #expect(probes.first?.feedsCore == false && probes.first?.reportsPickers == true)
        probe.noteIdentity(window.manager)                                   // placed: checks again, the same window
        pump(0.05)
        #expect(joined(probe, window) && ZTronRenderCounters.value("probe.route.window") == 1)
        probe.disappear()
        #expect(probe.window == nil && recognizers(window).isEmpty, "the last member took the recognizer away")
        probe.noteIdentity(nil)                                              // gone: no check
        pump(0.05)
        #expect(recognizers(window).isEmpty)
    }

    @Test func thePendingIdentityWaitsThenFindsTheWindow() {
        ZTronRenderCounters.reset()
        let main = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800)), overlay = overlayWindow()
        ViewWindowFinder.sceneSource = scene(overlay, main)
        let probe = route()
        probe.appear(identity: nil)
        pump(0.05)
        #expect(probe.window == nil && recognizers(main).isEmpty && ZTronRenderCounters.value("probe.route.wait") == 1)
        probe.noteIdentity(main.manager)
        pump(0.05)
        #expect(joined(probe, main) && !probe.usesAnchor && recognizers(overlay).isEmpty)
        probe.disappear()
    }

    /// No identity after `identityWait`, or one shared by two windows: the window cannot be told, so the anchor.
    @Test func aWindowThatCannotBeToldTakesTheAnchor() {
        ZTronRenderCounters.reset()
        let main = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800)), overlay = overlayWindow()
        ViewWindowFinder.sceneSource = scene(overlay, main)
        let never = route()
        never.appear(identity: nil)
        pump(ControlClaimCore.identityWait + 0.15)
        #expect(never.usesAnchor && never.window == nil && ZTronRenderCounters.value("probe.route.anchor") == 1)
        never.check()                                                        // decided: nothing runs again
        #expect(ZTronRenderCounters.value("probe.route.anchor") == 1)
        never.disappear()                                                    // the leaf leaves for the anchor: no leave
        let hop = route()
        hop.appear(identity: nil)
        hop.disappear()                                                      // the hop finds the view gone
        pump(0.05)
        #expect(hop.window == nil && !hop.usesAnchor)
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
        #expect(probe.window == nil && ZTronRenderCounters.value("probe.route.wait") == 1)
        let window = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        ViewWindowFinder.sceneSource = scene(window)
        NotificationCenter.default.post(name: activation, object: nil)
        pump(0.05)
        #expect(joined(probe, window) && !probe.usesAnchor)
        probe.disappear()
    }

    /// The leaf reports its window's undo manager again when the view moves to another window, and the view's membership
    /// moves with it (S1b): the old window loses its recognizer, the new one gets one.
    @Test func theLeafReportsANewWindowsIdentityAndTheViewMoves() {
        let a = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
        let b = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
        ViewWindowFinder.sceneSource = scene(a, b)
        let probe = route()
        _ = host(PickerProbeLeaf(route: probe), in: a)
        #expect(probe.finder.identity === a.manager && joined(probe, a))
        let controller = a.rootViewController
        a.rootViewController = nil
        b.rootViewController = controller
        b.makeKeyAndVisible()
        pump(0.1)
        #expect(probe.finder.identity === b.manager)
        #expect(joined(probe, b) && recognizers(a).isEmpty, "moved: \(recognizers(a).count) left on the old window")
        b.rootViewController = nil
        pump(0.05)
    }

    /// Inside another ZTron view the window that cannot be told never takes the anchor (PICKER-decline §5.1): the view waits
    /// for the window its tree joins, joins it, follows it, and stops waiting when it goes away.
    @Test func aNestedViewWaitsForItsTreesWindowInsteadOfAnAnchor() {
        ZTronRenderCounters.reset()
        ViewWindowFinder.sceneSource = { nil }                               // no app, or an extension with no known window
        let tree = PickerProbeScope()
        let nested = route(enclosing: tree)
        #expect(nested.scope === tree, "a nested view tells its tree's scope")
        nested.appear(identity: nil)
        pump(0.05)
        #expect(!nested.usesAnchor && nested.window == nil && tree.waiterCount == 1)
        #expect(ZTronRenderCounters.value("probe.route.scope") == 1 && ZTronRenderCounters.value("probe.route.anchor") == 0)
        let a = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
        tree.publish(a)
        #expect(joined(nested, a))
        let b = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
        tree.publish(b)
        #expect(joined(nested, b) && recognizers(a).isEmpty)
        nested.disappear()
        #expect(tree.waiterCount == 0 && recognizers(b).isEmpty)
        let late = route(enclosing: tree)                                    // the tree's window is known already
        late.appear(identity: nil)
        pump(0.05)
        #expect(joined(late, b))
        late.disappear()
    }

    /// Two routes of one view live at once while the host's `.id(probe)` switches (the new one may join before the old leaf
    /// disappears). Each is its own member: the stale one's leave keeps the live one's membership, and the view still hears a
    /// report (with the coordinator as the member, the stale leave evicted the view for good). A report while both are members
    /// reaches the view twice, harmless at a touch-down.
    @Test func aStaleRouteOfTheSameViewLeavesOnlyItsOwnMembership() {
        let window = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        ViewWindowFinder.sceneSource = scene(window)
        let c = PanCoordinator(state: ZTronScrollState(), axes: .vertical)
        let stale = PickerProbeRoute(member: c, mode: .on, enclosing: nil)
        let live = PickerProbeRoute(member: c, mode: .onNoAnchor, enclosing: nil)
        live.appear(identity: nil)
        stale.appear(identity: nil)
        pump(0.05)
        #expect(joined(stale, window) && joined(live, window) && PickerProbeRegistry.members(on: window).count == 2)
        PickerDeclineTests.report(window, onPicker: true)
        #expect(c.sequenceBeganOnPicker)
        stale.disappear()
        #expect(stale.window == nil && joined(live, window) && PickerProbeRegistry.members(on: window).count == 1)
        PickerDeclineTests.report(window, onPicker: false)
        #expect(!c.sequenceBeganOnPicker)
        PickerDeclineTests.report(window, onPicker: true)
        #expect(c.sequenceBeganOnPicker, "the view still hears its window")
        live.disappear()
        #expect(recognizers(window).isEmpty)
    }

    /// The unset state once the default is on: where the window cannot be told there is no probe and nothing UIKit; where it
    /// can, the view joins as under `.on`.
    @Test func onNoAnchorHasNoProbeWhereTheWindowCannotBeTold() {
        ZTronRenderCounters.reset()
        ViewWindowFinder.sceneSource = { nil }
        let top = route(.onNoAnchor), nested = route(.onNoAnchor, enclosing: PickerProbeScope())
        top.appear(identity: nil)
        nested.appear(identity: nil)
        pump(0.05)
        #expect(!top.usesAnchor && !nested.usesAnchor && top.window == nil && nested.window == nil)
        #expect(nested.enclosing?.waiterCount == 0 && ZTronRenderCounters.value("probe.route.none") == 2)
        let window = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        ViewWindowFinder.sceneSource = scene(window)
        top.noteIdentity(window.manager)
        pump(0.05)
        #expect(joined(top, window))
        top.disappear()
        nested.disappear()
    }

    /// DEBUG `-ZTronClaimRoute anchor` (here the tests' override): no window search; the fallback at once.
    @Test func aForcedAnchorRouteTakesTheFallbackWithoutASearch() {
        ZTronRenderCounters.reset()
        ControlClaimRoutePolicy.override = .anchor
        defer { ControlClaimRoutePolicy.override = .sheetCheck }
        let window = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        ViewWindowFinder.sceneSource = scene(window)
        #expect(PickerProbeRoutePolicy.forcesAnchor)
        let top = route(), tree = PickerProbeScope(), nested = route(enclosing: tree)
        top.appear(identity: window.manager)
        nested.appear(identity: window.manager)
        pump(0.05)
        #expect(top.usesAnchor && !nested.usesAnchor && tree.waiterCount == 1 && recognizers(window).isEmpty)
        top.anchorMoved(to: window)                                          // the anchor's `didMoveToWindow`
        #expect(joined(top, window))
        top.anchorMoved(to: nil)
        #expect(top.window == nil && recognizers(window).isEmpty)
        nested.disappear()
        ControlClaimRoutePolicy.override = nil
        #expect(!PickerProbeRoutePolicy.forcesAnchor, "this process has no -ZTronClaimRoute argument")
    }

    private struct Host: View {
        let coordinator: PanCoordinator
        let mode: PickerProbeMode
        var body: some View {
            PickerProbeHost(coordinator: coordinator, mode: mode, enclosing: nil).frame(width: 100, height: 100)
        }
    }

    private func recognizers(_ window: UIWindow) -> [UIKitTouchObserverRecognizer] {
        (window.gestureRecognizers ?? []).compactMap { $0 as? UIKitTouchObserverRecognizer }
    }

    static func anchors(in view: UIView) -> [UIView] {
        ((view is PickerProbeAnchorView || view is UIKitTouchAnchorView) ? [view] : []) + view.subviews.flatMap { anchors(in: $0) }
    }

    /// The host shows the leaf (no UIKit view in the content) and switches to the anchor once when the window cannot be told.
    /// The anchor owns no recognizer: it learns its window, the view joins that window's, and the window is noted for app
    /// extensions. `.onNoAnchor` builds no anchor.
    @Test func theHostShowsTheLeafOrSwitchesToTheAnchor() {
        let c = PanCoordinator(state: ZTronScrollState(), axes: .vertical)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
        ViewWindowFinder.sceneSource = scene(window)
        _ = host(Host(coordinator: c, mode: .on), in: window)
        pump(0.1)
        #expect(Self.anchors(in: window).isEmpty && recognizers(window).count == 1)
        #expect(Self.coordinators(on: window).contains { $0 === c })
        ViewWindowFinder.sceneSource = { nil }                               // an app extension with no known window (E1)
        let anchoredCoordinator = PanCoordinator(state: ZTronScrollState(), axes: .vertical)
        let anchored = host(Host(coordinator: anchoredCoordinator, mode: .on))
        pump(0.1)
        #expect(Self.anchors(in: anchored).count == 1 && Self.anchors(in: anchored).allSatisfy { $0 is PickerProbeAnchorView })
        #expect(recognizers(anchored).count == 1 && recognizers(anchored).first?.feedsCore == false)
        #expect(Self.coordinators(on: anchored).contains { $0 === anchoredCoordinator })
        #expect(ZTronWindowRegistry.windows.contains { $0 === anchored })
        let none = host(Host(coordinator: PanCoordinator(state: ZTronScrollState(), axes: .vertical), mode: .onNoAnchor))
        pump(0.1)
        #expect(Self.anchors(in: none).isEmpty && recognizers(none).isEmpty)
        anchored.rootViewController = nil                                    // the anchor leaves its window: the view leaves
        pump(0.05)
        #expect(recognizers(anchored).isEmpty && PickerProbeRegistry.members(on: anchored).isEmpty)
    }
}
#endif
