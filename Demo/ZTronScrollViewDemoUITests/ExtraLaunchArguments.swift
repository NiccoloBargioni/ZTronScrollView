import XCTest

// The lanes pass launch arguments to the whole suite through the environment (`ZS_EXTRA_ARGS`, e.g. `-ZTronSheetProxy on` for the
// sheet proxy's gate, SHEET-parity §14): every `XCUIApplication` of the suite is launched through this helper, so the full suite
// runs with the gate on without editing a test. Unset, it is `launch()`.
extension XCUIApplication {
    /// The arguments in `ZS_EXTRA_ARGS`, split at spaces (none when unset).
    static var extraLaunchArguments: [String] {
        (ProcessInfo.processInfo.environment["ZS_EXTRA_ARGS"] ?? "").split(separator: " ").map(String.init)
    }

    /// `launch()` with `ZS_EXTRA_ARGS` appended to the launch arguments.
    func launchWithExtraArguments() {
        launchArguments += Self.extraLaunchArguments
        launch()
    }
}
