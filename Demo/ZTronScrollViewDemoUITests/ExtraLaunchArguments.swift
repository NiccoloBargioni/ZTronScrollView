import XCTest

// The lanes pass launch arguments to the whole suite through the environment (`ZS_EXTRA_ARGS`, e.g. `-ZTronSheetProxy on` for the
// sheet proxy's gate, SHEET-parity §14): every `XCUIApplication` of the suite is launched through this helper, so the full suite
// runs with the gate on without editing a test. Unset, it is `launch()`.
extension XCUIApplication {
    /// The arguments in `ZS_EXTRA_ARGS`, split at spaces (none when unset).
    static var extraLaunchArguments: [String] {
        (ProcessInfo.processInfo.environment["ZS_EXTRA_ARGS"] ?? "").split(separator: " ").map(String.init)
    }

    /// The sheet proxy's gate (`-ZTronSheetProxy on`, SHEET-parity section 14) is on for this run: the sheet takes a drag that starts on
    /// our content like it takes one on SwiftUI's own ScrollView (D87), so the rows that recorded the gate-off behaviour assert the
    /// native measurement instead.
    static var sheetProxyGateOn: Bool {
        let a = extraLaunchArguments
        guard let i = a.firstIndex(of: "-ZTronSheetProxy"), i + 1 < a.count else { return false }
        return a[i + 1] == "on"
    }

    /// `launch()` with `ZS_EXTRA_ARGS` appended to the launch arguments.
    func launchWithExtraArguments() {
        launchArguments += Self.extraLaunchArguments
        launch()
    }
}
