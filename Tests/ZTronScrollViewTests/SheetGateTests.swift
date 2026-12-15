import Combine
import SwiftUI
import Testing
import UIKit
import ZTronScrollPhysics
@testable import ZTronScrollView

/// S3 step 1 (design docs/design/SHEET-parity.md §14.2): the switch, the header latch, the published attribution box, and
/// the proof that a flip re-runs the adapter only. The gate is process-wide, so the suite is serialized and restores it.
@MainActor
@Suite(.serialized, .claimHooks)
struct SheetGateTests {
    init() { ViewWindowFinder.sceneSource = { [] } }

    // MARK: The switch

    @Test func theLaunchArgumentTurnsTheGateOn() {
        #expect(SheetProxyGate.launchValue(arguments: ["app", "-ZTronSheetProxy", "on"]))
        #expect(!SheetProxyGate.launchValue(arguments: ["app", "-ZTronSheetProxy", "off"]))
        #expect(!SheetProxyGate.launchValue(arguments: ["app", "-ZTronSheetProxy"]))
        #expect(!SheetProxyGate.launchValue(arguments: ["app"]))
    }

    @Test func theGateIsOffByDefault() {
        #expect(!SheetProxyGate.isLive, "no test or shipped run passes -ZTronSheetProxy on")
        #expect(!SheetPathInput().gateOpen, "a constructor that forgets the gate must not bypass it")
    }

    static func selected(live: Bool, attribution: SheetAttribution.Outcome, scenarios: ZTronUIKitPan = [.inSheet]) -> ZTronDragPath {
        var i = ZTronDragPathInput()
        i.sheet.gateOpen = live
        i.sheet.attribution = attribution
        i.sheet.scenarios = scenarios
        return ZTronDragPathSelector.select(i)
    }

    /// The selector never looks at the axes: a horizontal-only, a vertical-only and a non-scrolling view all follow the
    /// same two inputs, the gate and the attribution.
    @Test func everyAxisSelectsTheProxyOnlyWhileLiveAndInASheet() {
        #expect(Self.selected(live: true, attribution: .sheet) == .sheetProxy(.hit))
        #expect(Self.selected(live: false, attribution: .sheet) == .swiftUI)
        for outcome in [SheetAttribution.Outcome.outside, .dismissing, .unresolved] {
            #expect(Self.selected(live: true, attribution: outcome) == .swiftUI)
        }
        #expect(Self.selected(live: true, attribution: .sheet, scenarios: []) == .swiftUI)
    }

    @Test func theYieldWinsWhileTheGateIsOff() {
        var i = ZTronDragPathInput()
        i.sheet.gateOpen = false
        i.sheet.yieldsToSheet = true
        #expect(ZTronDragPathSelector.select(i) == .yielding)
    }

    // MARK: The latch and the box

    @Test func theHeaderLatchTakesTheFirstBody() {
        let s = ZTronDragPathState()
        #expect(s.latchedHeaderSwallows == nil)
        #expect(s.latchHeaderSwallows(false) == false)
        #expect(s.latchHeaderSwallows(true) == false)
        #expect(s.latchedHeaderSwallows == false)
        let t = ZTronDragPathState()
        #expect(t.latchHeaderSwallows(true))
        #expect(t.latchHeaderSwallows(false))
    }

    @Test func theAttributionBoxPublishesOnlyFlips() {
        let s = ZTronDragPathState()
        var sends = 0
        let sub = s.objectWillChange.sink { sends += 1 }
        #expect(s.sheetAttribution == .unresolved)
        s.setSheetAttribution(.unresolved)
        #expect(sends == 0)
        s.setSheetAttribution(.sheet)
        s.setSheetAttribution(.sheet)
        #expect(sends == 1 && s.sheetAttribution == .sheet)
        s.setSheetAttribution(.dismissing)
        #expect(sends == 2 && s.sheetAttribution == .dismissing)
        sub.cancel()
    }

    // MARK: A flip through the real adapter

    final class Counts: @unchecked Sendable { var content = 0 }

    struct Content: View {
        let counts: Counts
        var body: some View {
            counts.content += 1
            return Color.clear.frame(width: 100, height: 100)
        }
    }

    func host(_ coordinator: PanCoordinator, _ state: ZTronDragPathState, _ counts: Counts) -> UIWindow {
        let view = Content(counts: counts)
            .modifier(PanGestureAdapter(coordinator: coordinator, axes: .vertical, pathState: state))
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 300))
        w.rootViewController = UIHostingController(rootView: view)
        HostingViews.track(w)
        w.makeKeyAndVisible()
        pump(0.3)
        return w
    }

    /// While the gate is off a flip re-runs the adapter and the path stays today's; while it is on the same flip selects the
    /// proxy. The content's body runs once either way (C-8).
    @Test func aFlipReRunsTheAdapterAndNeverTheContent() {
        for live in [false, true] {
            SheetProxyGate.$testOverride.withValue(live) {
                let coordinator = PanCoordinator(state: makeState(.preferred), axes: .vertical)
                let state = ZTronDragPathState()
                let counts = Counts()
                let w = host(coordinator, state, counts)
                #expect(coordinator.dragPath == .swiftUI)
                #expect(state.latchedHeaderSwallows == true, "the adapter latched the environment's default")
                let before = counts.content
                #expect(before >= 1)
                state.setSheetAttribution(.sheet)
                pump(0.3)
                #expect(coordinator.dragPath == (live ? .sheetProxy(.hit) : .swiftUI))
                state.setSheetAttribution(.dismissing)
                pump(0.3)
                #expect(coordinator.dragPath == .swiftUI)
                #expect(counts.content == before, "the content body did not re-run across the flips (live: \(live))")
                unhost(w)
            }
        }
    }
}
