import SwiftUI
import ZTronScrollView
import QuartzCore
import UIKit

@main
struct DemoApp: App {
    init() {
        // Must run before any view is created (design §10).
        if ProcessInfo.processInfo.arguments.contains("-ZTronForceAllFallbacks") {
            ZTronAvailability.forceAllFallbacks(true)
        }
        // D76 section 4.8: the pure-SwiftUI (D69) rendering of the magnified header, for A/B runs. DEBUG only.
        if ProcessInfo.processInfo.arguments.contains("-ZTronForceRasterDensityOff") {
            ZTronAvailability.forceHeaderRasterDensityOff(true)
        }
        // SPIKE (claude/spike-async-engine): the crisp header's engine on SwiftUI's asynchronous renderer.
        if let i = ProcessInfo.processInfo.arguments.firstIndex(of: "-ZTronSpikeAsyncEngine"), i + 1 < ProcessInfo.processInfo.arguments.count,
           ProcessInfo.processInfo.arguments[i + 1] == "1" {
            ZTronAvailability.spikeAsyncEngine(true, observeResets: ProcessInfo.processInfo.arguments.contains("-ZTronSpikeAsyncKVO"), noProbes: ProcessInfo.processInfo.arguments.contains("-ZTronSpikeNoProbes"), recorded: ProcessInfo.processInfo.arguments.contains("-ZTronSpikeAsyncRecorded"), keep: ProcessInfo.processInfo.arguments.contains("-ZTronSpikeAsyncKeep"))
        }
        // SPIKE: a deliberate data race, to prove the Thread Sanitizer is live in this process (`-ZTronSpikeTsanSelfTest 1`).
        if ProcessInfo.processInfo.arguments.contains("-ZTronSpikeTsanSelfTest") {
            final class Box: @unchecked Sendable { var n = 0 }
            let box = Box()
            for _ in 0..<2 { DispatchQueue.global().async { for _ in 0..<1000 { box.n += 1 } } }
        }
        // SPIKE: a UIKit call off the main thread, to prove the Main Thread Checker is live (`-ZTronSpikeMtcSelfTest 1`).
        if ProcessInfo.processInfo.arguments.contains("-ZTronSpikeMtcSelfTest") {
            DispatchQueue.global().asyncAfter(deadline: .now() + 2) { let v = UIView(); v.backgroundColor = .red; v.setNeedsLayout() }
        }
        // The iOS 15-16 UIKit touch observer (D31) on a 17+ simulator: spatial events off, observer on. With
        // -ZTronForceAllFallbacks it is the shipped 15-16 shape.
        if ProcessInfo.processInfo.arguments.contains("-ZTronForceUIKitObserver") {
            ZTronAvailability.forceFallback(.spatialEvents, true)
            ZTronAvailability.forceUIKitTouchObserver(true)
        }
    }

    static var screenName: String {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-ZTronScreen"), i + 1 < a.count { return a[i + 1] }
        return "proof"
    }

    var body: some Scene {
        WindowGroup {
            CostScreenDelay { screen }
        }
    }

    @ViewBuilder var screen: some View {
            switch DemoApp.screenName {
            case "pan": PanScreen()
            case "controls": ControlsScreen()
            case "pager": PagerScreen()
            case "nestedPager": NestedPagerScreen()
            case "targets": TargetsScreen()
            case "eventLog": EventLogScreen()
            case "refresh": RefreshScreen()
            case "profile": ProfileScreen()
            case "banner": BannerScreen()
            case "appbanner": AppBannerScreen()
            case "zoom": ZoomScreen()
            case "image": ImageScreen()
            case "calibrate": CalibrateScreen()
            case "resize": ResizeScreen()
            case "sheet": SheetScreen()
            case "scrollDisabled": ScrollDisabledScreen()
            case "seamlab": SeamLabScreen()
            case "shortContent": ShortContentScreen()
            case "gvnative": GapVNativeScreen()   // gap-V scratch: native counterparts
            case "costnative": CostNativeScreen()   // cost-K scratch: native cost references
            case "s2vec": S2VecScreen()   // cost2-S scratch
            default: ProofScreen()
            }
    }
}

/// cost-K (scratch): `-ZTronScreenDelay <s>`: a plain white screen for s seconds, then the screen (its first appearance and
/// first pull happen s seconds after launch, so a profiler attached after launch sees them).
struct CostScreenDelay<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @State private var shown = CostScreenDelay.delay == nil
    static var delay: Double? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-ZTronScreenDelay"), i + 1 < a.count else { return nil }
        return Double(a[i + 1])
    }
    var body: some View {
        if shown { content() } else {
            Color.white.ignoresSafeArea().task {
                // cost2-S `-ZTronS2MeterEarly <dur>`: the busy meter from the white screen on (covers the screen's appear).
                if let d = Spike28Lab.arg("-ZTronS2MeterEarly").flatMap(Double.init) { GapCBusyMeter.shared.start(after: 0, for: d) }
                try? await Task.sleep(nanoseconds: UInt64((CostScreenDelay.delay ?? 0) * 1_000_000_000))
                print(String(format: "S2APPEAR t=%.4f", CACurrentMediaTime()))
                shown = true
            }
        }
    }
}
