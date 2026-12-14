#if canImport(UIKit) && os(iOS)
import SwiftUI
import Testing
import UIKit
import ZTronScrollPhysics
@testable import ZTronScrollView

// S3 step 6 (design docs/design/SHEET-parity.md §14.2): the proxy's wiring to the view that owns it. `SheetProxyBinding` owns the
// view's route, connects the placed shell's callbacks to `PanCoordinator`'s proxy entries and the state's writes to the shell's idle
// sync, and publishes the attribution the path selector reads. UIKit's calls are made through the hooks (a real pan needs a real
// touch); the adapter's side (the leaf, the gestures' mask, the path) is driven through a real hosted adapter in a fake sheet.

@MainActor
@Suite(.serialized, .claimHooks)
struct SheetProxyBindingTests {
    init() {
        ControlClaimRoutePolicy.override = .sheetCheck
        ViewWindowFinder.sceneSource = { [] }
        ZTronRenderCounters.reset()
        SheetProxyGate.isLive = true
    }

    final class Clock { var t: TimeInterval = 100 }

    static let frame = CGRect(x: 0, y: 500, width: 400, height: 200)

    /// A fake sheet whose view holds `content`, a state with a 400 x 200 viewport on 400 x 1000 content, a coordinator, and the binding.
    @MainActor struct Rig {
        let scene: SceneRig
        let content = UIView(frame: CGRect(x: 0, y: 50, width: 400, height: 350))
        let state: ZTronScrollState
        let coord: PanCoordinator
        let delegate = ReleaseDelegate()
        let clock = Clock()
        let pathState = ZTronDragPathState()
        let binding: SheetProxyBinding

        init(_ scene: SceneRig = SceneRig.sheet()) {
            self.scene = scene
            scene.sheet.view.addSubview(content)
            ViewWindowFinder.sceneSource = scene.scene()
            let state = makeState(.preferred)
            self.state = state
            state.delegate = delegate
            let clock = clock
            state.now = { clock.t }
            state.setMetrics(ScrollMetrics(viewportSize: CGSize(width: 400, height: 200), contentSize: CGSize(width: 400, height: 1000),
                                           displayScale: 2))
            state.track(offset: CGPoint(x: 0, y: 100), zoom: 1)
            delegate.log.removeAll()
            let coord = withOSPath(.preferred) { PanCoordinator(state: state, axes: .vertical) }
            self.coord = coord
            binding = SheetProxyBinding(coordinator: coord, pathState: pathState)
            pathState.sheetProxy = binding
        }

        var route: ControlClaimRoute { binding.route }
        var shell: SheetProxyShell? { route.placement?.shell }
        var offset: CGPoint { state.peek.presentationOffset }
        func tick(_ n: Int = 1) {
            for _ in 0..<n {
                clock.t += 1.0 / 60
                state.step(to: Date(timeIntervalSinceReferenceDate: clock.t))
            }
        }

        /// The leaf's report and appearance, then the hop.
        func place() {
            route.note(SheetProxyBindingTests.frame)
            route.appear(owner: coord, identity: nil)
            pump(0.05)
        }

        /// Our own motion, a spring from the current offset.
        func startMotion() {
            let t = clock.t
            state.beginDeceleration(x: .rest(position: 0), y: .spring(CriticalSpring(origin: 100, target: 400), start: t), at: t)
            tick(3)
        }
    }

    // MARK: The route and the published outcome

    @Test func theBindingOwnsTheProxysRouteAndPublishesTheOutcomeOnlyWhileThePlacementHolds() {
        let rig = Rig()
        #expect(rig.route.claims == false && rig.route.placement != nil)
        #expect(ZTronRenderCounters.value("claim.made") == 0, "a route that serves the proxy alone counts no claim")
        var sends = 0
        let sub = rig.pathState.objectWillChange.sink { sends += 1 }
        rig.place()
        #expect(rig.shell != nil && rig.pathState.sheetAttribution == .sheet && sends == 1)
        #expect(rig.route.recognizer.view == nil, "the claim's recognizer is never installed on the proxy's own route")
        #expect(rig.state.onBatchEnd != nil)
        // Not placeable (the root view of a sheet that is gone): the selector must not read `.sheet`.
        rig.scene.sheet.view.removeFromSuperview()
        rig.route.appear(owner: rig.coord, identity: nil)
        pump(0.05)
        #expect(rig.shell == nil && rig.pathState.sheetAttribution != .sheet)
        #expect(rig.state.onBatchEnd == nil)
        sub.cancel()
        // The mapping itself.
        let sheet = SheetAttribution(outcome: .sheet, node: nil)
        #expect(SheetProxyPlacement.publishedOutcome(of: sheet, placed: true) == .sheet)
        #expect(SheetProxyPlacement.publishedOutcome(of: sheet, placed: false) == .unresolved)
        #expect(SheetProxyPlacement.publishedOutcome(of: SheetAttribution(outcome: .dismissing, node: nil), placed: false) == .dismissing)
        #expect(SheetProxyPlacement.publishedOutcome(of: SheetAttribution(outcome: .outside, node: nil), placed: false) == .outside)
        #expect(SheetProxyPlacement.publishedOutcome(of: nil, placed: false) == .unresolved)
    }

    @Test func theDisappearanceDropsTheProxyEndsTheSequenceAndUnsyncs() {
        let rig = Rig()
        rig.place()
        rig.startMotion()
        rig.shell?.view.onTouchDown?(CGPoint(x: 100, y: 100))                // a catch: the sequence began
        #expect(rig.coord.isSequenceActive)
        rig.route.disappear()
        #expect(rig.shell == nil && !rig.coord.isSequenceActive && !rig.state.isTracking)
        #expect(rig.state.onBatchEnd == nil && rig.pathState.sheetAttribution == .unresolved)
    }

    @Test func aViewOutsideEverySheetSettlesAndAsksForNoMoreWalks() {
        let rig = Rig(SceneRig { UIPresentationController(presentedViewController: $0, presenting: $1) })   // a cover, nothing below
        var walks = 0
        let source = rig.scene.scene()
        ViewWindowFinder.sceneSource = { walks += 1; return source() }
        rig.place()
        #expect(rig.pathState.sheetAttribution == .outside && rig.shell == nil)
        let settled = walks
        for _ in 0..<5 {
            rig.route.note(Self.frame)
            rig.route.noteIdentity(nil)
        }
        pump(0.05)
        #expect(walks == settled, "no walk per frame report outside a sheet")
        rig.route.appear(owner: rig.coord, identity: nil)                    // the next appearance asks again
        pump(0.05)
        #expect(walks > settled)
    }

    // MARK: Idle sync

    @Test func theStatesWritesCarryTheProxyAndNothingForcesAClockOn() {
        let rig = Rig()
        rig.place()
        let proxy = try! #require(rig.shell?.view)
        #expect(proxy.bounds.size == CGSize(width: 400, height: 200) && proxy.contentOffset.y == 100 && proxy.contentSize.height == 1000)
        #expect(!rig.state.isClockRunning)
        rig.state.setContentOffset(CGPoint(x: 0, y: 300), animated: false)
        #expect(proxy.contentOffset.y == 300, "an offset write reaches the proxy")
        rig.state.setContentSize(CGSize(width: 400, height: 1400))
        #expect(proxy.contentSize.height == 1400, "so does a size write")
        #expect(!rig.state.isClockRunning, "the sync never wakes the clock")
        rig.startMotion()
        let before = proxy.contentOffset.y
        rig.tick(10)
        #expect(rig.state.phase != .idle && rig.offset.y != before, "the motion runs")
        #expect(proxy.contentOffset.y != before, "our motion carries the proxy")
        #expect(abs(proxy.contentOffset.y - rig.offset.y) < 0.5, "to where (UIKit aligns the offset to a pixel) our own offset is: \(proxy.contentOffset.y) vs \(rig.offset.y)")
    }

    @Test func nothingIsWrittenWhileUIKitOwnsTheOffsetAndAYieldingViewDisablesTheProxy() {
        let rig = Rig()
        rig.place()
        let shell = try! #require(rig.shell)
        shell.isAnimatingRefreshInset = true                                // UIKit owns the offset
        rig.state.setContentOffset(CGPoint(x: 0, y: 250), animated: false)
        #expect(shell.view.contentOffset.y == 100)
        shell.isAnimatingRefreshInset = false
        rig.binding.sync()
        #expect(shell.view.contentOffset.y == 250)
        rig.coord.yieldsToSheet = true
        rig.pathState.syncSheetProxy()
        #expect(!shell.view.isScrollEnabled, "the sheet takes every drag")
        rig.coord.yieldsToSheet = false
        rig.pathState.syncSheetProxy()
        #expect(shell.view.isScrollEnabled)
        ZTronDragPathState().syncSheetProxy()                               // no binding: nothing happens
    }

    @Test func theBindingIsMadeOnceAndAReleasedCoordinatorLeavesItInert() {
        let rig = Rig()
        let a = rig.pathState.sheetBinding(for: rig.coord)
        #expect(a === rig.pathState.sheetBinding(for: rig.coord) && rig.pathState.sheetProxy === a)
        var coord: PanCoordinator? = withOSPath(.preferred) { PanCoordinator(state: makeState(.preferred), axes: .vertical) }
        let binding = SheetProxyBinding(coordinator: coord!, pathState: ZTronDragPathState())
        binding.route.note(Self.frame)
        binding.route.appear(owner: FakeClaimOwner(), identity: nil)
        pump(0.05)
        let shell = try! #require(binding.route.placement?.shell)
        coord = nil
        shell.view.onTouchDown?(.zero)
        shell.view.onTouchEnd?()
        shell.view.onPanState?(.cancelled)
        shell.onBeginDragging?()
        shell.onDidScroll?(.zero)
        shell.onWillEndDragging?(.zero, .zero)
        binding.sync()
        binding.route.disappear()
        #expect(binding.route.placement?.shell == nil)
    }

    // MARK: The drag

    @Test func aCatchAtTouchDownBeginsTheSequenceAndALiftWithoutADragSettlesIt() {
        let rig = Rig()
        rig.place()
        let view = try! #require(rig.shell?.view)
        view.onTouchDown?(CGPoint(x: 100, y: 100))                          // nothing moves: not a catch
        #expect(!rig.coord.isSequenceActive && !rig.state.isTracking)
        view.onTouchEnd?()
        rig.startMotion()
        #expect(rig.coord.peekEnvironment().isMovingWithoutFinger)
        ZTronRenderCounters.reset()
        view.onTouchDown?(CGPoint(x: 100, y: 100))
        #expect(rig.coord.isSequenceActive && rig.state.isTracking && ZTronRenderCounters.value("pan.catch") == 1)
        view.onTouchEnd?()                                                  // the finger lifted before the pan began
        rig.tick(120)
        #expect(!rig.coord.isSequenceActive && !rig.state.isTracking && !rig.state.catchLocksContent)
        #expect(!rig.delegate.log.contains("willBeginDragging"), "\(rig.delegate.log)")
    }

    @Test func aDragRunsTheEntriesInUIKitsOrderAndTheProxysPanVelocitySeedsTheRelease() {
        let rig = Rig()
        rig.place()
        let shell = try! #require(rig.shell)
        shell.view.onTouchDown?(CGPoint(x: 100, y: 100))
        shell.scrollViewWillBeginDragging(shell.view)
        #expect(rig.coord.isSequenceActive && rig.state.isTracking)
        shell.onDidScroll?(CGPoint(x: 0, y: 160))
        shell.view.onPanState?(.changed)
        #expect(rig.offset.y == 160 && rig.delegate.log.first == "willBeginDragging")
        rig.clock.t += 0.016
        shell.onWillEndDragging?(CGPoint(x: 0, y: 1.5), CGPoint(x: 0, y: 180))
        #expect(rig.delegate.log.contains("willEndDragging") && rig.delegate.log.contains("didEndDragging(true)"))
        #expect(!rig.coord.isSequenceActive && rig.delegate.seenVelocity.map { $0.y > 0.5 } == true, "UIKit's velocity, content direction")
        shell.view.onTouchEnd?()                                            // a late touch end after the pan's end: nothing left to cancel
        #expect(!rig.coord.isSequenceActive)
    }

    @Test func aSheetThatMovedDuringTheDragGivesNoFling() {
        let rig = Rig()
        rig.place()
        let shell = try! #require(rig.shell)
        shell.view.onTouchDown?(CGPoint(x: 100, y: 100))
        shell.scrollViewWillBeginDragging(shell.view)
        shell.onDidScroll?(CGPoint(x: 0, y: 140))
        rig.scene.sheet.view.frame.origin.y += 30                           // the sheet followed the finger
        shell.view.onPanState?(.changed)
        shell.onWillEndDragging?(CGPoint(x: 0, y: 2), CGPoint(x: 0, y: 140))
        #expect(!rig.delegate.log.contains("willBeginDecelerating") && rig.delegate.seenVelocity == .zero)
    }

    /// A catch at touch-down began the sequence: `willBeginDragging` does not begin it again (that would settle the caught motion), and
    /// a touch end after the pan began is the pan's to report.
    @Test func aCaughtSequenceIsNotBegunTwiceAndThePansEndIsNotTheTouchs() {
        let rig = Rig()
        rig.place()
        let shell = try! #require(rig.shell)
        rig.startMotion()
        ZTronRenderCounters.reset()
        shell.view.onTouchDown?(CGPoint(x: 100, y: 100))
        shell.scrollViewWillBeginDragging(shell.view)
        #expect(ZTronRenderCounters.value("pan.catch") == 1 && rig.coord.isSequenceActive && rig.state.isTracking)
        shell.view.onTouchEnd?()                                            // the stamp's end after the pan began: not ours to end
        #expect(rig.coord.isSequenceActive)
        shell.onDidScroll?(CGPoint(x: 0, y: 150))
        shell.onWillEndDragging?(CGPoint(x: 0, y: 1), CGPoint(x: 0, y: 150))
        #expect(!rig.coord.isSequenceActive)
    }

    @Test func aDragThatStartsWithoutACatchBeginsAtWillBeginDraggingWithTheTranslationAsItsHeading() {
        let rig = Rig()
        rig.place()
        let shell = try! #require(rig.shell)
        // A drag of a view with no touch-down (the stamp's gate said no): the pan began on its own.
        shell.scrollViewWillBeginDragging(shell.view)
        #expect(rig.coord.isSequenceActive)
        shell.view.onPanState?(.ended)                                      // other states change nothing
        shell.view.onPanState?(.cancelled)                                  // the system cancelled the pan
        #expect(!rig.coord.isSequenceActive && !rig.state.isTracking)
        shell.view.onTouchEnd?()
    }

    @Test func aCancelledTouchIsACancelledSequence() {
        let rig = Rig()
        rig.place()
        let shell = try! #require(rig.shell)
        shell.view.onTouchDown?(CGPoint(x: 100, y: 100))
        shell.scrollViewWillBeginDragging(shell.view)
        shell.onDidScroll?(CGPoint(x: 0, y: 130))
        shell.view.onPanState?(.cancelled)
        #expect(!rig.coord.isSequenceActive && rig.delegate.seenVelocity == .zero && rig.delegate.log.contains("didEndDragging(false)"))
        shell.view.onTouchEnd?()
    }

    @Test func aSheetNodeThatIsNoControllerMovesNothingInTheWatch() {
        let rig = Rig()
        rig.place()
        let shell = try! #require(rig.shell)
        shell.sheetNode = FakeSheetNode("fake", .sheet)
        shell.view.onTouchDown?(CGPoint(x: 100, y: 100))
        shell.scrollViewWillBeginDragging(shell.view)
        shell.onWillEndDragging?(CGPoint(x: 0, y: 1.5), CGPoint(x: 0, y: 120))
        #expect(rig.delegate.log.contains("willBeginDecelerating"), "no sheet edge to watch: the fling stays")
    }

    @Test func theSessionIgnoresAnObserversSamplesWhileTheProxyCarriesTheDrag() {
        let rig = Rig()
        rig.coord.dragPath = .sheetProxy(.hit)
        rig.coord.handle(.touchDown(location: CGPoint(x: 100, y: 100), time: rig.clock.t, touchCount: 1))
        rig.coord.handle(.dragChanged(translation: CGSize(width: 0, height: -40), startLocation: CGPoint(x: 100, y: 100), time: rig.clock.t))
        rig.coord.handle(.dragEnded(translation: CGSize(width: 0, height: -40), time: rig.clock.t, fallbackVelocity: nil))
        #expect(!rig.coord.isSequenceActive && !rig.state.isTracking && rig.offset.y == 100 && rig.delegate.log.isEmpty)
        rig.coord.dragPath = .swiftUI
        rig.coord.handle(.touchDown(location: CGPoint(x: 100, y: 100), time: rig.clock.t, touchCount: 1))
        #expect(rig.state.isTracking, "off the proxy path the session runs as before")
        rig.coord.handle(.cancelled)
    }

    // MARK: The route shared with the control claim

    @Test func theClaimJoinsTheProxysRouteAndDecidesOnTheSameWalk() {
        let rig = Rig()
        #expect(!rig.route.claims)
        _ = ControlClaimSheetHost(owner: FakeClaimOwner(), shared: rig.route)
        #expect(rig.route.claims && ZTronRenderCounters.value("claim.made") == 1)
        rig.route.joinClaim()                                               // once
        #expect(ZTronRenderCounters.value("claim.made") == 1)
        rig.place()
        #expect(rig.route.recognizer.view === rig.scene.window && rig.shell != nil, "one walk, both served")
        #expect(ZTronRenderCounters.value("claim.route.sheet") == 1)
        let own = ControlClaimRoute(placesProxy: false)
        #expect(own.claims && own.placement == nil)
        // Hosted, both ways: the host shows the shared route's leaf, or a route of its own (no placement, whatever the gate).
        if #available(iOS 16.0, *) {
            let shared = ControlClaimRoute(placesProxy: true, claims: false)
            _ = host(ControlClaimHost(owner: FakeClaimOwner(), shared: shared))
            #expect(shared.claims)
            _ = host(ControlClaimHost(owner: FakeClaimOwner()))
        }
    }

    // MARK: The leaf where the geometry reporter's fallback is needed

    @Test func theFallbackLeafReportsTheFrameAndTheAppearance() {
        let rig = Rig()
        let route = rig.route
        let window = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 400))
        window.rootViewController = UIHostingController(rootView: SheetProxyFrameLeaf(owner: rig.coord, route: route)
            .frame(width: 120, height: 80).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading))
        window.makeKeyAndVisible()
        pump(0.2)
        #expect(route.global.size == CGSize(width: 120, height: 80))
        #expect(SheetProxyFrameKey.defaultValue == .zero)
        var value = CGRect.zero
        SheetProxyFrameKey.reduce(value: &value) { CGRect(x: 1, y: 2, width: 3, height: 4) }
        #expect(value == CGRect(x: 1, y: 2, width: 3, height: 4))
        window.rootViewController = UIViewController()                      // the leaf disappears
        pump(0.1)
    }

    /// The view moves to another window: SwiftUI's `undoManager` changes, and the leaf tells the route.
    @Test func theFallbackLeafFollowsTheWindowIdentity() {
        let rig = Rig()
        let a = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 400))
        let b = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 400))
        let controller = UIHostingController(rootView: SheetProxyFrameLeaf(owner: rig.coord, route: rig.route))
        a.rootViewController = controller
        a.makeKeyAndVisible()
        pump(0.2)
        a.rootViewController = nil
        b.rootViewController = controller
        b.makeKeyAndVisible()
        pump(0.3)
        #expect(rig.route.finder.identity === b.manager)
        b.rootViewController = UIViewController()
        pump(0.1)
    }

    @Test func theBackgroundChoosesTheReporterByCapability() {
        guard #available(iOS 16.0, *) else { return }
        for forced in [false, true] {
            ZTronAvailability.forceFallback(.geometryChange, forced)
            let rig = Rig()
            let window = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 400))
            window.rootViewController = UIHostingController(rootView: SheetProxyBackground(route: rig.route, owner: rig.coord)
                .frame(width: 120, height: 80).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading))
            window.makeKeyAndVisible()
            pump(0.2)
            #expect(rig.route.global.size == CGSize(width: 120, height: 80), "forced: \(forced)")
            window.rootViewController = UIViewController()
            pump(0.1)
        }
        ZTronAvailability.forceFallback(.geometryChange, false)
    }

    // MARK: The adapter in a sheet

    /// Hosts the adapter with the pan opted into sheets inside the fake sheet, on the rig's scene.
    private func hostInSheet(_ rig: Rig, _ coordinator: PanCoordinator, _ state: ZTronDragPathState, _ content: some View,
                             outer: (AnyView) -> AnyView = { $0 }) -> UIHostingController<AnyView> {
        let adapted = content.frame(width: 400, height: 200)
            .modifier(PanGestureAdapter(coordinator: coordinator, axes: .vertical, pathState: state))
        let hosting = UIHostingController(rootView: outer(AnyView(adapted)))
        let sheet = rig.scene.sheet
        sheet.addChild(hosting)
        hosting.view.frame = CGRect(x: 0, y: 0, width: 400, height: 400)
        sheet.view.addSubview(hosting.view)
        hosting.didMove(toParent: sheet)
        rig.scene.window.layoutIfNeeded()
        pump(0.4)
        return hosting
    }

    @Test func aViewInASheetTakesTheProxyPathAndTheContentRunsOnce() {
        let rig = Rig()
        let coordinator = withOSPath(.preferred) { PanCoordinator(state: makeState(.preferred), axes: .vertical) }
        let state = ZTronDragPathState()
        let counts = SheetGateTests.Counts()
        let hosting = hostInSheet(rig, coordinator, state, SheetGateTests.Content(counts: counts))
        let binding = try! #require(state.sheetProxy as? SheetProxyBinding, "the gate is live and the view opted into sheets")
        #expect(state.sheetAttribution == .sheet && coordinator.dragPath == .sheetProxy(.hit) && binding.route.placement?.isPlaced == true)
        #expect(coordinator.dragPath.usesSheetProxy && !coordinator.dragPath.usesUIKitPan)
        #expect(!binding.route.claims && ZTronRenderCounters.value("claim.made") == 0 && ZTronRenderCounters.value("uikit.sheet.made") == 1)
        #expect(counts.content == 1, "the flip to the proxy never re-ran the content's body")
        hosting.rootView = AnyView(EmptyView())                              // the view leaves the tree: the leaf's onDisappear
        pump(0.4)
        #expect(binding.route.placement?.isPlaced == false && state.sheetAttribution == .unresolved, "the leaf's disappearance drops it")
    }

    @MainActor final class YieldModel: ObservableObject { @Published var on = false }
    struct YieldWrap: View {
        @ObservedObject var model: YieldModel
        let inner: AnyView
        var body: some View { inner.ztronScrollYieldsToSheet(model.on) }
    }

    /// Yield beats proxy: the selector says `.yielding`, the proxy's pan is disabled so the sheet takes every drag, and the flip back
    /// restores it, with the content's body untouched.
    @Test func theYieldBeatsTheProxyAndItsFlipSyncsIt() {
        let rig = Rig()
        let coordinator = withOSPath(.preferred) { PanCoordinator(state: makeState(.preferred), axes: .vertical) }
        let state = ZTronDragPathState()
        let counts = SheetGateTests.Counts()
        let model = YieldModel()
        _ = hostInSheet(rig, coordinator, state, SheetGateTests.Content(counts: counts), outer: { AnyView(YieldWrap(model: model, inner: $0)) })
        let proxy = try! #require((state.sheetProxy as? SheetProxyBinding)?.route.placement?.shell?.view)
        #expect(coordinator.dragPath == .sheetProxy(.hit) && proxy.isScrollEnabled)
        let before = counts.content
        model.on = true
        pump(0.3)
        #expect(coordinator.dragPath == .yielding && !proxy.isScrollEnabled && coordinator.yieldsToSheet)
        #expect(counts.content == before, "the content's body did not re-run for the yield")
        model.on = false
        pump(0.3)
        #expect(coordinator.dragPath == .sheetProxy(.hit) && proxy.isScrollEnabled)
    }

    @Test func withTheGateOffOrWithoutTheOptInNothingIsMade() {
        let rig = Rig()
        SheetProxyGate.isLive = false
        let coordinator = withOSPath(.preferred) { PanCoordinator(state: makeState(.preferred), axes: .vertical) }
        let state = ZTronDragPathState()
        _ = hostInSheet(rig, coordinator, state, SheetGateTests.Content(counts: SheetGateTests.Counts()))
        #expect(state.sheetProxy == nil && coordinator.dragPath == .swiftUI && ZTronRenderCounters.value("uikit.sheet.made") == 0)
        #expect(rig.content.subviews.allSatisfy { !($0 is SheetProxyView) })
        // The gate on, but the view opted out of sheets: the same.
        SheetProxyGate.isLive = true
        let rig2 = Rig()
        let coordinator2 = withOSPath(.preferred) { PanCoordinator(state: makeState(.preferred), axes: .vertical) }
        let state2 = ZTronDragPathState()
        _ = hostInSheet(rig2, coordinator2, state2, SheetGateTests.Content(counts: SheetGateTests.Counts()),
                     outer: { AnyView($0.ztronScrollUIKitPan([])) })
        #expect(state2.sheetProxy == nil && coordinator2.dragPath == .swiftUI && ZTronRenderCounters.value("uikit.sheet.made") == 0)
    }

    @Test func theRoutePreferenceAndTheSceneSourceReachTheSelector() {
        #expect(SheetProxyGate.prefersRepresentableRoute(arguments: ["app", "-ZTronSheetProxyRoute", "representable"]))
        #expect(!SheetProxyGate.prefersRepresentableRoute(arguments: ["app", "-ZTronSheetProxyRoute", "hit"]))
        #expect(!SheetProxyGate.prefersRepresentableRoute(arguments: ["app", "-ZTronSheetProxyRoute"]))
        #expect(!SheetProxyGate.prefersRepresentableRoute(arguments: []))
        #expect(!SheetProxyGate.prefersRepresentable, "no run passes the argument")
        let saved = SheetProxyGate.prefersRepresentable
        defer { SheetProxyGate.prefersRepresentable = saved }
        // The fallback route: the hit route builds nothing, so the path stays today's.
        SheetProxyGate.prefersRepresentable = true
        let rig = Rig()
        let coordinator = withOSPath(.preferred) { PanCoordinator(state: makeState(.preferred), axes: .vertical) }
        let state = ZTronDragPathState()
        _ = hostInSheet(rig, coordinator, state, SheetGateTests.Content(counts: SheetGateTests.Counts()))
        let osMajor = ZTronDragPathSelector.osMajor
        #expect(osMajor < SheetProxyRoute.representableMinimumOS ? state.sheetProxy != nil : state.sheetProxy == nil)
        // An app extension without a window has no hit route.
        #expect(SheetSceneWalk.sceneSource(inExtension: true, scenes: { nil }) == .unavailable)
        #expect(SheetSceneWalk.sceneSource(inExtension: true, scenes: { [] }) == .observedKeyWindow)
        #expect(SheetSceneWalk.sceneSource(inExtension: false, scenes: { nil }) == .connectedScenes, "an app never reads the scenes for this")
    }
}
#endif
