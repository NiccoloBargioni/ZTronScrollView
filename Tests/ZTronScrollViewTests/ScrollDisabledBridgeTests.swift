import SwiftUI
import Testing
import UIKit
import ScrollArbitration
@testable import ZTronScrollView

/// DBG-scrolldisabled (SHEET-s1 Open, docs/progress/DBG-scrolldisabled.md): SwiftUI's `.scrollDisabled(_:)` above a
/// `ZTronScrollView` must reach the pan coordinator (`nativeScrollEnabled`), like the twin `.ztronScrollDisabled(_:)`
/// does. The bridge was a `ViewModifier` whose body only called the sink and returned `content`; SwiftUI never evaluated
/// it, so the coordinator stayed enabled whatever the environment said. The probe reads the coordinator the way a nested
/// `ZTronScrollView` finds its container: through the arbiter the content sees in the environment.
@MainActor
final class DisabledProbe {
    var coordinator: PanCoordinator?
    var contentSawEnabled: Bool?
}

@available(iOS 16, *)
private struct DisabledProbeContent: View {
    let probe: DisabledProbe
    @Environment(\.scrollArbiter) private var arbiter
    @Environment(\.isScrollEnabled) private var enabled
    var body: some View {
        probe.coordinator = (arbiter as? NestedScrollArbiter)?.container
        probe.contentSawEnabled = enabled
        return Color.clear.frame(height: 1000)
    }
}

@MainActor
final class DisabledModel: ObservableObject { @Published var off = true }

@MainActor
@Suite(.serialized)
struct ScrollDisabledBridgeTests {
    enum Placement: String, CaseIterable, Sendable {
        case direct, inStack, inGroupWithBackground, twin
    }

    @available(iOS 16, *)
    @ViewBuilder
    private func scene(_ placement: Placement, probe: DisabledProbe, state: ZTronScrollState) -> some View {
        let scroller = ZTronScrollView(.vertical, state: state) { DisabledProbeContent(probe: probe) }
        switch placement {
        case .direct:
            scroller.scrollDisabled(true)
        case .inStack:
            VStack(spacing: 4) { Text("header"); scroller }.scrollDisabled(true)
        case .inGroupWithBackground:
            Group { scroller }.border(Color.gray).accessibilityElement(children: .contain).scrollDisabled(true)
        case .twin:
            scroller.ztronScrollDisabled(true)
        }
    }

    @available(iOS 16, *)
    @Test(arguments: OSPath.allCases, Placement.allCases)
    func scrollDisabledReachesTheCoordinator(path: OSPath, placement: Placement) {
        let s = makeState(path)
        let probe = DisabledProbe()
        let w = withOSPath(path) { host(scene(placement, probe: probe, state: s)) }
        pump(0.3)
        let c = probe.coordinator
        #expect(c != nil)
        #expect(probe.contentSawEnabled == false, "SwiftUI's isScrollEnabled reaches the content")
        #expect(c?.nativeScrollEnabled == false, "the bridge mirrors it into the coordinator")
        #expect(c?.peekEnvironment().isScrollEnabled == false, "the pan environment is disabled")
        unhost(w)
    }

    /// No modifier: the pan stays enabled (the bridge must not turn scrolling off by default).
    @available(iOS 16, *)
    @Test(arguments: OSPath.allCases) func withoutScrollDisabledThePanStaysEnabled(path: OSPath) {
        let s = makeState(path)
        let probe = DisabledProbe()
        let w = withOSPath(path) {
            host(ZTronScrollView(.vertical, state: s) { DisabledProbeContent(probe: probe) })
        }
        pump(0.3)
        let c = probe.coordinator
        #expect(c != nil)
        #expect(probe.contentSawEnabled == true)
        #expect(c?.nativeScrollEnabled == true && c?.peekEnvironment().isScrollEnabled == true)
        unhost(w)
    }

    /// The value follows the modifier while the view is alive: off, on again, off (the gate is read per touch).
    @available(iOS 16, *)
    @Test(arguments: OSPath.allCases) func theMirrorFollowsALiveToggle(path: OSPath) {
        let s = makeState(path)
        let probe = DisabledProbe()
        let model = DisabledModel()
        let w = withOSPath(path) { host(ToggleScene(model: model, probe: probe, state: s)) }
        pump(0.3)
        let c = probe.coordinator
        #expect(c != nil)
        #expect(c?.nativeScrollEnabled == false && c?.peekEnvironment().isScrollEnabled == false, "starts disabled")
        withOSPath(path) { model.off = false; pump(0.2) }
        #expect(c?.nativeScrollEnabled == true && c?.peekEnvironment().isScrollEnabled == true, "enabled again")
        withOSPath(path) { model.off = true; pump(0.2) }
        #expect(c?.nativeScrollEnabled == false && c?.peekEnvironment().isScrollEnabled == false, "disabled again")
        unhost(w)
    }
}

@available(iOS 16, *)
private struct ToggleScene: View {
    @ObservedObject var model: DisabledModel
    let probe: DisabledProbe
    let state: ZTronScrollState
    var body: some View {
        ZTronScrollView(.vertical, state: state) { DisabledProbeContent(probe: probe) }.scrollDisabled(model.off)
    }
}
