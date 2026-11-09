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
    }

    static var screenName: String {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-ZTronScreen"), i + 1 < a.count { return a[i + 1] }
        return "proof"
    }

    var body: some Scene {
        WindowGroup {
            // `scripts/test-demo-ui.sh --picker` (spike PICKER-s1): every screen with `ztronScrollPickersAbsorbDrags()`.
            #if ZTRON_DEMO_PICKERS_ABSORB
            screen.ztronScrollPickersAbsorbDrags()
            #else
            screen
            #endif
        }
    }

    @ViewBuilder private var screen: some View {
        switch DemoApp.screenName {
        case "pan": PanScreen()
        case "controls": ControlsScreen()
        case "uikitControls": UIKitControlsScreen()
        case "pager": PagerScreen()
        case "nestedPager": NestedPagerScreen()
        case "targets": TargetsScreen()
        case "positionParity": PositionParityScreen()
        case "eventLog": EventLogScreen()
        case "refresh": RefreshScreen()
        case "profile": ProfileScreen()
        case "banner": BannerScreen()
        case "zoom": ZoomScreen()
        case "image": ImageScreen()
        case "calibrate": CalibrateScreen()
        case "resize": ResizeScreen()
        case "sheet": SheetScreen()
        case "mixed": MixedTopologyScreen()
        case "mixedProbe": MixedProbeScreen()
        case "scrollDisabled": ScrollDisabledScreen()
        case "buttonDrag": ButtonDragScreen()
        case "uikitPanPage": UIKitPanPageScreen()
        case "uikitPanPager": UIKitPanPagerScreen()
        case "uikitPanDetect": UIKitPanDetectScreen()
        case "swipeReorder": SwipeReorderScreen()
        case "chrome": ChromeScreen()
        default: ProofScreen()
        }
    }
}
