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
@Suite(.serialized, .claimHooks, .sheetGate)
struct SheetProxyBindingTests {
    init() {
        ControlClaimRoutePolicy.override = .sheetCheck
        ViewWindowFinder.sceneSource = { [] }
        ZTronRenderCounters.reset()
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
        ZTronRenderCounters.reset()
        for _ in 0..<5 {
            rig.route.note(Self.frame)
            rig.route.noteIdentity(nil)
        }
        pump(0.05)
        #expect(walks == settled, "no walk per frame report outside a sheet")
        #expect(ZTronRenderCounters.value("claim.route.action") == 0, "and the settled leaf's reports are only stored")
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
        // Per-frame cost (review fix 4): nothing is written per tick of our own motion; the proxy follows at the next touch and
        // when the motion ends.
        #expect(proxy.contentOffset.y == before, "our motion does not carry the proxy per tick")
        rig.tick(600)
        #expect(rig.state.phase == .idle)
        #expect(abs(proxy.contentOffset.y - rig.offset.y) < 0.5, "the end of the motion syncs: \(proxy.contentOffset.y) vs \(rig.offset.y)")
    }

    /// No per-tick work during our own motion (a DEBUG counter), and the first touch writes the offset before UIKit's pan reads it.
    @Test func aRunningDecelerationCostsNoSyncAndTheFirstTouchWritesTheOffset() {
        let rig = Rig()
        rig.place()
        let shell = try! #require(rig.shell)
        let proxy = shell.view
        rig.startMotion()
        ZTronRenderCounters.reset()
        rig.tick(20)
        #expect(rig.state.phase == .decelerating || rig.state.phase == .animating)
        #expect(ZTronRenderCounters.value("uikit.sheet.sync") == 0, "no sync per tick")
        #expect(proxy.contentOffset.y == 100)
        // A touch arrives: the stamp's hook runs before the first touch is read.
        proxy.beforeFirstTouch?()
        #expect(abs(proxy.contentOffset.y - rig.offset.y) < 0.5, "the touch finds the proxy where our motion is")
        #expect(ZTronRenderCounters.value("uikit.sheet.sync") == 1)
        proxy.beforeFirstTouch?()
        #expect(ZTronRenderCounters.value("uikit.sheet.sync") == 1, "once per motion")
        proxy.onTouchDown?(CGPoint(x: 100, y: 100))                         // the catch still works from there
        #expect(rig.coord.isSequenceActive && rig.state.isTracking)
        proxy.onTouchEnd?()
    }

    // MARK: Regression fixes (S3 step 6, gate on)

    /// A control's action writes our offset while the proxy still tracks the tap that fired it (17.5, SheetUITests M3): UIKit owns the
    /// offset then, so the sync is skipped; the touch's end repeats it once UIKit let go, and the proxy follows (it used to stay at the
    /// top, and the next drag took the sheet while our content sat at 660).
    @Test func aWriteDuringATapThatUIKitStillTracksReachesTheProxyAtTheTouchEnd() async {
        let rig = Rig()
        rig.place()
        let shell = try! #require(rig.shell)
        let proxy = shell.view
        shell.phaseOverride = SheetProxyPhase(isTracking: true)
        rig.state.track(offset: CGPoint(x: 0, y: 400), zoom: 1)
        #expect(proxy.contentOffset.y == 100, "skipped: UIKit owns the offset")
        shell.phaseOverride = nil
        proxy.onTouchEnd?()
        pump(0.05)
        #expect(proxy.contentOffset.y == 400, "the touch's end synced the proxy")
        let syncs = ZTronRenderCounters.value("uikit.sheet.sync")
        proxy.onTouchEnd?()
        pump(0.05)
        #expect(ZTronRenderCounters.value("uikit.sheet.sync") == syncs, "nothing pending: no more sync")
    }

    /// A caught motion's tap ends in the touch's end, and the cancel's own end sync is skipped while UIKit still tracks: the hop is
    /// scheduled after the cancel, not before it (S3 fix round).
    @Test func aSyncSkippedByTheCancelAtTheTouchEndIsRepeated() async {
        let rig = Rig()
        rig.place()
        let shell = try! #require(rig.shell)
        let proxy = shell.view
        rig.startMotion()
        proxy.onTouchDown?(CGPoint(x: 100, y: 100))
        #expect(rig.coord.isSequenceActive, "the catch began the sequence")
        shell.phaseOverride = SheetProxyPhase(isTracking: true)
        pump(0.05)
        let syncs = ZTronRenderCounters.value("uikit.sheet.sync")
        proxy.onTouchEnd?()                                                 // the cancel's sync is skipped (tracking)
        shell.phaseOverride = nil
        pump(0.05)
        #expect(!rig.coord.isSequenceActive)
        #expect(ZTronRenderCounters.value("uikit.sheet.sync") > syncs, "the hop ran once UIKit let go")
    }

    /// The same skipped write, and the next touch arrives before any sync could run: the stamp's hook writes the offset first.
    @Test func aSkippedSyncIsRepeatedWhenTheNextTouchArrives() {
        let rig = Rig()
        rig.place()
        let shell = try! #require(rig.shell)
        let proxy = shell.view
        shell.phaseOverride = SheetProxyPhase(isTracking: true)
        rig.state.track(offset: CGPoint(x: 0, y: 300), zoom: 1)
        #expect(proxy.contentOffset.y == 100)
        proxy.beforeFirstTouch?()
        #expect(proxy.contentOffset.y == 300, "the touch finds the proxy where our content is")
        shell.phaseOverride = nil
    }

    /// A touch-down sync can still write nothing (the proxy decelerates: UIKit owns the offset without a touch): the skip stays
    /// pending, and the touch's end repeats it once UIKit let go (S3 fix round: the flag cleared at the guard before).
    @Test func aTouchDownSyncThatWritesNothingWhileUIKitDeceleratesKeepsTheSkipPending() async {
        let rig = Rig()
        rig.place()
        let shell = try! #require(rig.shell)
        let proxy = shell.view
        shell.phaseOverride = SheetProxyPhase(isTracking: true)
        rig.state.track(offset: CGPoint(x: 0, y: 300), zoom: 1)
        #expect(proxy.contentOffset.y == 100, "skipped: UIKit owns the offset")
        shell.phaseOverride = SheetProxyPhase(isDecelerating: true)
        proxy.beforeFirstTouch?()
        #expect(proxy.contentOffset.y == 100, "the touch-down sync wrote nothing: the proxy still decelerates")
        shell.phaseOverride = nil
        proxy.onTouchEnd?()
        pump(0.05)
        #expect(proxy.contentOffset.y == 300, "the skip was still pending at the touch's end")
        // A write that was applied clears it: nothing more to repeat.
        let syncs = ZTronRenderCounters.value("uikit.sheet.sync")
        proxy.onTouchEnd?()
        pump(0.05)
        #expect(ZTronRenderCounters.value("uikit.sheet.sync") == syncs)
    }

    // MARK: Review fixes (S3 step 6)

    /// Inputs that change outside a batch reach the proxy, with no offset write.
    @Test func anInputChangedOutsideABatchSyncsTheProxyWithoutAnOffsetWrite() {
        let rig = Rig()
        rig.place()
        let proxy = try! #require(rig.shell?.view)
        let offset = proxy.contentOffset
        rig.state.isScrollEnabled = false
        pump(0.05)
        #expect(!proxy.isScrollEnabled && proxy.contentOffset == offset, "isScrollEnabled")
        rig.state.isScrollEnabled = true
        pump(0.05)
        #expect(proxy.isScrollEnabled)
        rig.coord.nativeScrollEnabled = false
        pump(0.05)
        #expect(!proxy.isScrollEnabled, "SwiftUI's own isScrollEnabled")
        rig.coord.nativeScrollEnabled = true
        pump(0.05)
        // 17.4+ reads `bounces` true only when both axes bounce: the vertical axis is the one that scrolls here.
        func bouncesY() -> Bool {
            if #available(iOS 17.4, *), SheetProxyShell.supportsPerAxisBounce { return proxy.bouncesVertically }
            return proxy.bounces
        }
        #expect(bouncesY())
        rig.state.bounces = false
        pump(0.05)
        #expect(!bouncesY(), "bounce")
        rig.state.bounces = true
        pump(0.05)
        #expect(bouncesY())
        rig.state.isDirectionalLockEnabled = true
        pump(0.05)
        #expect(proxy.isDirectionalLockEnabled, "directional lock")
        rig.state.isDirectionalLockEnabled = false
        pump(0.05)
        #expect(!proxy.isDirectionalLockEnabled)
        rig.coord.axes = .horizontal
        pump(0.05)
        #expect(proxy.contentSize.height == 200, "axes: the vertical axis no longer scrolls")
        rig.coord.axes = .vertical
        pump(0.05)
        #expect(proxy.contentSize.height == 1000)
        var settings = rig.coord.settings
        settings.isScrollEnabled = false
        rig.coord.settings = settings
        pump(0.05)
        #expect(!proxy.isScrollEnabled, "the adapter's merged settings")
        settings.isScrollEnabled = true
        rig.coord.settings = settings
        pump(0.05)
        #expect(proxy.isScrollEnabled)
        #expect(proxy.contentOffset == offset, "no offset write came with any of them")
        // Coalesced: several changes in one hop are one sync; an unchanged write is none.
        ZTronRenderCounters.reset()
        rig.state.isScrollEnabled = false
        rig.state.isScrollEnabled = false
        rig.state.bounces = false
        pump(0.05)
        #expect(ZTronRenderCounters.value("uikit.sheet.sync") == 1)
        // Zoom enabled: a range that enables zoom limits the proxy's pan to one touch.
        rig.state.isScrollEnabled = true
        #expect(proxy.panGestureRecognizer.maximumNumberOfTouches > 1)
        rig.state.zoomLimits = ZoomLimits(min: .absolute(1), max: .absolute(3))
        pump(0.05)
        #expect(proxy.panGestureRecognizer.maximumNumberOfTouches == 1, "zoom enabled")
    }

    /// A sequence the container took (ignored) or that was cancelled leaves UIKit's offset behind: the proxy follows ours again, so the
    /// next drag starts where the content is.
    @Test func anIgnoredOrCancelledSequenceSyncsTheProxyBack() {
        let rig = Rig()
        rig.place()
        let shell = try! #require(rig.shell)
        let proxy = shell.view
        // UIKit moved the proxy; nothing of ours did, and its drag ended.
        proxy.contentOffset.y = 260
        shell.scrollViewDidEndDragging(proxy, willDecelerate: false)
        #expect(proxy.contentOffset.y == 100 && rig.offset.y == 100, "didEndDragging: the proxy is back at ours")
        proxy.contentOffset.y = 330
        shell.scrollViewDidEndDecelerating(proxy)
        #expect(proxy.contentOffset.y == 100, "UIKit's deceleration ended")
        // A cancelled pan (the sheet's) moved the proxy and our entries heard no didScroll.
        proxy.onTouchDown?(CGPoint(x: 100, y: 100))
        shell.scrollViewWillBeginDragging(proxy)
        proxy.contentOffset.y = 240
        proxy.onPanState?(.cancelled)
        #expect(proxy.contentOffset.y == 100, "proxyCancel syncs through the binding")
        // The next drag is continuous: the first didScroll's delta is taken from where the content is.
        proxy.onTouchDown?(CGPoint(x: 100, y: 100))
        shell.scrollViewWillBeginDragging(proxy)
        proxy.contentOffset.y = 130
        shell.onDidScroll?(CGPoint(x: 0, y: 130))
        #expect(rig.offset.y == 130, "continuous: \(rig.offset.y)")
        shell.onWillEndDragging?(.zero, CGPoint(x: 0, y: 130))
    }

    /// A `.cancelled` event under the proxy path ends the proxy's sequence (the observer's cancel is the only signal a sequence of the
    /// 15-16 observer or a nested arbiter ends with).
    @Test func aCancelledEventOnTheProxyPathEndsTheProxysSequence() {
        let rig = Rig()
        rig.place()
        let shell = try! #require(rig.shell)
        rig.coord.dragPath = .sheetProxy(.hit)
        shell.view.onTouchDown?(CGPoint(x: 100, y: 100))
        shell.scrollViewWillBeginDragging(shell.view)
        #expect(rig.coord.isSequenceActive)
        rig.coord.handle(.cancelled)
        #expect(!rig.coord.isSequenceActive && !rig.state.isTracking)
        rig.coord.handle(.touchesEnded(time: rig.clock.t))                  // any other event stays ignored
        #expect(!rig.coord.isSequenceActive)
    }

    /// A control claim (a Slider or a Button drag in the sheet) stops the proxy's own pan for the sequence, so the sheet does not move
    /// with it; the claim's end releases it.
    @Test func aControlClaimStopsTheProxysPanForTheSequence() {
        let rig = Rig()
        rig.place()
        let shell = try! #require(rig.shell)
        let proxy = shell.view
        rig.coord.dragPath = .sheetProxy(.hit)
        proxy.onTouchDown?(CGPoint(x: 100, y: 100))
        rig.coord.controlClaimed(under: CGPoint(x: 100, y: 100))
        #expect(proxy.isClaimedByControl)
        #expect(!proxy.gestureRecognizerShouldBegin(proxy.panGestureRecognizer), "the proxy's pan cannot begin")
        rig.coord.controlClaimEnded()
        #expect(!proxy.isClaimedByControl)
        _ = proxy.receive(touchDownAt: rig.clock.t + 1, location: CGPoint(x: 100, y: 100), isFirstTouch: true)
        proxy.mark(touchDownAt: rig.clock.t + 1)                           // from 18 the viewport's mark recognizer reports this touch
        #expect(proxy.gestureRecognizerShouldBegin(proxy.panGestureRecognizer))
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
        let state = coord!.state
        coord = nil
        state.onBatchEnd?()                                                  // a batch of a state whose coordinator is gone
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

    /// A resize the proxy's drag causes keeps our offset (S3 fix round, SHEET-parity 14.3b): the flag follows the drag, stays when the
    /// sheet moved and ends with the next touch; a release that left the sheet where it was clears it at once.
    @Test func theViewKeepsItsOffsetForAResizeASheetDragCausesUntilTheNextTouch() {
        let rig = Rig()
        rig.place()
        let shell = try! #require(rig.shell)
        #expect(!rig.state.sheetKeepsOffset)
        shell.view.onTouchDown?(CGPoint(x: 100, y: 100))
        shell.scrollViewWillBeginDragging(shell.view)
        #expect(rig.state.sheetKeepsOffset, "the drag begins: a resize it causes keeps the offset")
        shell.onDidScroll?(CGPoint(x: 0, y: 140))
        shell.onWillEndDragging?(CGPoint(x: 0, y: 0), CGPoint(x: 0, y: 140))
        #expect(!rig.state.sheetKeepsOffset, "the sheet never moved: the centre rule again")
        shell.view.onTouchDown?(CGPoint(x: 100, y: 100))
        shell.scrollViewWillBeginDragging(shell.view)
        rig.scene.sheet.view.frame.origin.y += 30
        shell.onDidScroll?(CGPoint(x: 0, y: 150))
        shell.onWillEndDragging?(CGPoint(x: 0, y: 0), CGPoint(x: 0, y: 150))
        #expect(rig.state.sheetKeepsOffset, "the sheet moved: the flag outlives the release (its settle resizes too)")
        shell.view.beforeFirstTouch?()
        #expect(!rig.state.sheetKeepsOffset, "the next touch ends it")
    }

    /// A control claim's sequence starts like every other: the stamp's first-touch hook (`touchWillStart`) runs before the claim lands
    /// (4 pt, the pan needs 10), so the flag a sheet drag left is gone when the claim takes the sequence and stays gone while it runs.
    @Test func aControlClaimsSequenceClearsTheKeptOffsetAtItsFirstTouch() {
        let rig = Rig()
        rig.place()
        let shell = try! #require(rig.shell)
        shell.view.onTouchDown?(CGPoint(x: 100, y: 100))
        shell.scrollViewWillBeginDragging(shell.view)
        rig.scene.sheet.view.frame.origin.y += 30
        shell.onDidScroll?(CGPoint(x: 0, y: 150))
        shell.onWillEndDragging?(CGPoint(x: 0, y: 0), CGPoint(x: 0, y: 150))
        #expect(rig.state.sheetKeepsOffset, "the drag left the flag set")
        shell.view.beforeFirstTouch?()                                      // the claim sequence's first touch (the stamp)
        rig.coord.onControlClaim?(true)                                     // the claim lands
        #expect(!rig.state.sheetKeepsOffset && shell.view.isClaimedByControl)
        rig.coord.onControlClaim?(false)
        #expect(!rig.state.sheetKeepsOffset)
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

    @MainActor final class ShowModel: ObservableObject { @Published var on = true }
    struct ShowWrap: View {
        @ObservedObject var model: ShowModel
        let shared: ControlClaimRoute
        var body: some View {
            if model.on { ControlClaimSheetHost(owner: FakeClaimOwner(), shared: shared) }
        }
    }
    @MainActor struct ToggledSheetHost {
        let model = ShowModel()
        let shared: ControlClaimRoute
        var view: ShowWrap { ShowWrap(model: model, shared: shared) }
    }

    @Test func theClaimJoinsTheProxysRouteAndDecidesOnTheSameWalk() {
        let rig = Rig()
        #expect(!rig.route.claims)
        // The host joins when it appears, not in its initializer.
        let sharedRoute = ControlClaimRoute(placesProxy: false, claims: false)
        let sheetHost = ControlClaimSheetHost(owner: FakeClaimOwner(), shared: sharedRoute)
        #expect(!sharedRoute.claims, "init has no side effect")
        _ = host(sheetHost)
        pump(0.05)
        #expect(sharedRoute.claims && ZTronRenderCounters.value("claim.made") == 1)
        // The join precedes the first decision: the hop that the leaf's appearance scheduled decided as a claim (a decision counter
        // moved), and it found the claim pending.
        let decisions = ["claim.route.wait", "claim.route.sheet", "claim.route.anchor"].map { ZTronRenderCounters.value($0) }.reduce(0, +)
        #expect(decisions >= 1, "the first hop decided: the claim had joined before it")
        // A second appearance of a host on the same route (a re-shown host) joins nothing again.
        let toggled = ToggledSheetHost(shared: sharedRoute)
        let window = host(toggled.view)
        toggled.model.on = false
        pump(0.05)
        toggled.model.on = true
        pump(0.05)
        _ = window
        #expect(ZTronRenderCounters.value("claim.made") == 1, "a second onAppear does not count the claim again")
        ZTronRenderCounters.reset()
        rig.route.joinClaim()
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
        let coordinator = withOSPath(.preferred) { PanCoordinator(state: makeState(.preferred), axes: .vertical) }
        let state = ZTronDragPathState()
        SheetProxyGate.$testOverride.withValue(false) {
            _ = hostInSheet(rig, coordinator, state, SheetGateTests.Content(counts: SheetGateTests.Counts()))
        }
        #expect(state.sheetProxy == nil && coordinator.dragPath == .swiftUI && ZTronRenderCounters.value("uikit.sheet.made") == 0)
        #expect(rig.content.subviews.allSatisfy { !($0 is SheetProxyView) })
        // The gate on, but the view opted out of sheets: the same.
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

    // MARK: The refresher (step 8)

    private func topRefresher() -> RefresherSpec { RefresherSpec(action: { _ in }) }

    @Test func aTopRefresherGetsTheControlAndOurEngineTracksNoPullThere() {
        let rig = Rig()
        let refresh = RefreshCoordinator(state: rig.state)
        rig.coord.refresh = refresh
        rig.place()
        let host = try! #require(rig.binding.refreshHost)
        #expect(!host.hasControl && refresh.externallyTriggeredEdges.isEmpty, "no refresher: no control")
        refresh.setSpecs([.top: topRefresher()])
        #expect(refresh.refresherEdges == .top && refresh.hasTopRefresher)
        rig.shell?.view.beforeFirstTouch?()                                  // the stamp's hook: the first touch finds the refresher
        ScrollViewWindows.keepIfScrolling(rig.scene.window)
        #expect(host.hasControl && rig.shell?.view.refreshControl != nil)
        #expect(refresh.externallyTriggeredEdges == [.top] && refresh.onRefreshingChanged != nil)
        // Our engine tracks no pull on the control's edge: a pull past its trigger starts nothing.
        rig.state.beginTracking()
        rig.state.writeDragOffset(CGPoint(x: 0, y: -400))
        refresh.sample(isScrollEnabled: true)
        #expect(refresh.engines[.top]?.phase == .idle && refresh.states[.top]?.mode == .notRefreshing)
        // The refresher goes: the control goes at the next idle sync, and the coordinator is ours again.
        refresh.setSpecs([:])
        rig.binding.sync()
        #expect(!host.hasControl && refresh.externallyTriggeredEdges.isEmpty && refresh.onRefreshingChanged == nil)
        // A horizontal-only view has no use for it.
        refresh.setSpecs([.top: topRefresher()])
        rig.binding.sync()
        #expect(host.hasControl)
        let lateTouch = rig.shell?.view.beforeFirstTouch
        rig.route.disappear()
        #expect(rig.shell == nil && rig.binding.refreshHost == nil && refresh.externallyTriggeredEdges.isEmpty)
        #expect(refresh.onRefreshingChanged == nil)
        lateTouch?()                                                         // a touch hook that outlived the proxy finds no host
        #expect(refresh.externallyTriggeredEdges.isEmpty && rig.binding.refreshHost == nil)
    }

    /// A refresh that began before the control existed (beginRefreshing in onAppear, placed one hop later) is the control's too.
    @Test func aRefreshBegunBeforeTheControlWasInstalledBeginsTheControl() {
        let rig = Rig()
        rig.state.setMetrics(ScrollMetrics(viewportSize: CGSize(width: 400, height: 200), contentSize: CGSize(width: 400, height: 1000),
                                           displayScale: 2))
        let refresh = RefreshCoordinator(state: rig.state)
        refresh.schedule = { _, _ in }
        rig.coord.refresh = refresh
        refresh.setSpecs([.top: topRefresher()])
        refresh.begin(.top, runAction: false)
        #expect(refresh.states[.top]?.mode == .refreshing)
        rig.place()
        let host = try! #require(rig.binding.refreshHost)
        rig.scene.window.isHidden = false
        rig.scene.window.layoutIfNeeded()
        ScrollViewWindows.keepIfScrolling(rig.scene.window)
        rig.binding.sync()
        pump(0.05)
        #expect(host.hasControl && host.control?.isRefreshing == true, "the control holds the inset we already subtract")
    }

    @Test func uiKitsTriggerRunsOurActionAndTheEndOfItEndsTheControl() async {
        let rig = Rig()
        rig.state.setMetrics(ScrollMetrics(viewportSize: CGSize(width: 400, height: 200), contentSize: CGSize(width: 400, height: 1000),
                                           displayScale: 2))
        let refresh = RefreshCoordinator(state: rig.state)
        var wakes: [@MainActor () -> Void] = []
        refresh.schedule = { _, fire in wakes.append(fire) }
        rig.coord.refresh = refresh
        var runs = 0
        refresh.setSpecs([.top: RefresherSpec(action: { _ in runs += 1 })])
        rig.place()
        let host = try! #require(rig.binding.refreshHost)
        let rc = try! #require(host.control)
        rig.scene.window.isHidden = false
        rig.scene.window.layoutIfNeeded()
        ScrollViewWindows.keepIfScrolling(rig.scene.window)
        // UIKit's trigger, finger up: our refresher begins and runs its action; the control stays refreshing.
        rc.beginRefreshing()
        rc.sendActions(for: .valueChanged)
        pump(0.05)
        #expect(refresh.states[.top]?.mode == .refreshing && rc.isRefreshing)
        try? await Task.sleep(nanoseconds: 100_000_000)
        #expect(runs == 1, "begin(.top, runAction: true)")
        // The action returned: after the minimum visible time and a settled content our state leaves refreshing, and the control ends.
        rig.clock.t += 10
        rig.tick(240)
        for wake in wakes { wake() }
        refresh.sample(isScrollEnabled: true)
        pump(0.05)
        #expect(refresh.states[.top]?.mode == .notRefreshing)
        #expect(!rc.isRefreshing, "our refresher's end ended the control")
        try? await Task.sleep(nanoseconds: UInt64((SheetRefreshHost.insetAnimationTime + 0.2) * 1_000_000_000))
        #expect(rig.shell?.isAnimatingRefreshInset == false)
    }
}
#endif
