import SwiftUI
import ZTronScrollView

@main
struct DemoApp: App {
    init() {
        // Must run before any view is created (design §10).
        if ProcessInfo.processInfo.arguments.contains("-ZTronForceAllFallbacks") {
            ZTronAvailability.forceAllFallbacks(true)
        }
        // The iOS 15-16 UIKit touch observer (D31) on a 17+ simulator: spatial events off, observer on. With
        // -ZTronForceAllFallbacks it is the shipped 15-16 shape.
        if ProcessInfo.processInfo.arguments.contains("-ZTronForceUIKitObserver") {
            ZTronAvailability.forceFallback(.spatialEvents, true)
            ZTronAvailability.forceUIKitTouchObserver(true)
        }
        // D93: the refresher's iOS 15-16 feedback (UIKit generators, `UIAccessibility.post`) on a 17+ simulator.
        if ProcessInfo.processInfo.arguments.contains("-ZTronForceUIKitFeedback") {
            ZTronAvailability.forceFallback(.sensoryFeedback, true)
        }
    }

    static var screenName: String {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-ZTronScreen"), i + 1 < a.count { return a[i + 1] }
        return "proof"
    }

    var body: some Scene {
        WindowGroup {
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
            default: ProofScreen()
            }
        }
    }
}
