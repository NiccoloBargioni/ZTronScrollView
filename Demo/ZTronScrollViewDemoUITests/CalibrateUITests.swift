import XCTest

/// Physics calibration runs (docs/design/PHYSICS-calibration.md). Not assertions: each test drives identical gestures
/// on one variant and the app writes the trajectories to Documents/cal/*.json; scripts/compare-calibration.py reads
/// them. Opt-in via TEST_RUNNER_ZS_CALIBRATE=1.
final class CalibrateUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = true
        // Opt-in (slow, no assertions): TEST_RUNNER_ZS_CALIBRATE=1 scripts/test-demo-ui.sh <dest> -only-testing:…
        try XCTSkipUnless(ProcessInfo.processInfo.environment["ZS_CALIBRATE"] == "1", "set TEST_RUNNER_ZS_CALIBRATE=1")
    }

    private func launch(native: Bool, short: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronScreen", "calibrate"] + (native ? ["-ZTronCalibrateNative"] : [])
            + (short ? ["-ZTronCalibrateShort"] : [])
        app.launch()
        return app
    }

    private func point(_ app: XCUIApplication, _ f: CGRect, _ ny: CGFloat) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.minY + f.height * ny))
    }

    private func drag(_ app: XCUIApplication, _ f: CGRect, from a: CGFloat, to b: CGFloat, velocity: CGFloat, hold: TimeInterval) {
        point(app, f, a).press(forDuration: 0.05, thenDragTo: point(app, f, b),
                               withVelocity: XCUIGestureVelocity(rawValue: velocity), thenHoldForDuration: hold)
    }

    private func run(_ app: XCUIApplication, _ gesture: String, settle: TimeInterval, _ body: (CGRect) -> Void) {
        app.buttons["cal.prep.\(gesture)"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        let f = app.descendants(matching: .any)["cal.scroller"].firstMatch.frame
        body(f)
        Thread.sleep(forTimeInterval: settle)
        app.buttons["cal.save"].tap()
        let info = app.staticTexts["cal.info"]
        _ = info.waitForExistence(timeout: 2)
        Thread.sleep(forTimeInterval: 0.3)
        print("CAL \(gesture): \(info.value as? String ?? "?")")
    }

    private func tall(native: Bool) {
        let app = launch(native: native, short: false)
        let h: CGFloat = 600
        run(app, "slow", settle: 2) { f in drag(app, f, from: 0.75, to: 0.25, velocity: 300, hold: 0.5) }
        run(app, "medium", settle: 4) { f in drag(app, f, from: 0.85, to: 0.35, velocity: 1500, hold: 0) }
        run(app, "fast", settle: 6) { f in drag(app, f, from: 0.9, to: 0.1, velocity: 4000, hold: 0) }
        run(app, "edge", settle: 4) { f in drag(app, f, from: 0.85, to: 0.35, velocity: 1500, hold: 0) }
        run(app, "top", settle: 3) { f in drag(app, f, from: 0.2, to: 0.2 + 200 / h, velocity: 400, hold: 0.3) }
        run(app, "topv1000", settle: 3) { f in drag(app, f, from: 0.2, to: 0.2 + 200 / h, velocity: 1000, hold: 0.3) }
        run(app, "topv150", settle: 3) { f in drag(app, f, from: 0.2, to: 0.2 + 200 / h, velocity: 150, hold: 0.3) }
        run(app, "topnohold", settle: 3) { f in drag(app, f, from: 0.2, to: 0.2 + 200 / h, velocity: 400, hold: 0) }
        run(app, "top15", settle: 3) { f in drag(app, f, from: 0.2, to: 0.2 + 15 / h, velocity: 400, hold: 0.3) }
        run(app, "top25", settle: 3) { f in drag(app, f, from: 0.2, to: 0.2 + 25 / h, velocity: 400, hold: 0.3) }
        run(app, "top40", settle: 3) { f in drag(app, f, from: 0.2, to: 0.2 + 40 / h, velocity: 400, hold: 0.3) }
        run(app, "top100", settle: 3) { f in drag(app, f, from: 0.2, to: 0.2 + 100 / h, velocity: 400, hold: 0.3) }
        run(app, "top300", settle: 3) { f in drag(app, f, from: 0.2, to: 0.2 + 300 / h, velocity: 400, hold: 0.3) }
        run(app, "catch", settle: 3) { f in
            drag(app, f, from: 0.9, to: 0.1, velocity: 4000, hold: 0)
            Thread.sleep(forTimeInterval: 0.35)
            point(app, f, 0.5).press(forDuration: 0.1)
        }
    }

    private func short(native: Bool) {
        let app = launch(native: native, short: true)
        let h: CGFloat = 600
        run(app, "top", settle: 3) { f in drag(app, f, from: 0.2, to: 0.2 + 200 / h, velocity: 400, hold: 0.3) }
        run(app, "bottom", settle: 3) { f in drag(app, f, from: 0.6, to: 0.6 - 200 / h, velocity: 400, hold: 0.3) }
    }

    /// Pulls past the top from rest (DBG-s11: rubber band vs finger travel, and the refresh trigger): one slow 520 pt pull,
    /// then pulls of 60–300 pt, each held 1 s before the lift, at three viewport heights. Files `<variant>-pull*.json`.
    private func pulls(native: Bool, refresh: Bool) {
        // Before 18 the finger observer stops the native scroll view from scrolling (17.5: no offset change, no refresh):
        // there the travel is the commanded one (on 27.0 the logged travel equals it to 0.1 pt at the hold).
        let noFinger = native && ProcessInfo.processInfo.operatingSystemVersion.majorVersion < 18
        // TEST_RUNNER_ZS_VIEWPORTS="240,480" overrides the viewport heights.
        let custom = ProcessInfo.processInfo.environment["ZS_VIEWPORTS"]?.split(separator: ",").compactMap { Int($0) } ?? []
        for viewport in custom.isEmpty ? [360, 600, 680] : custom {
            let app = XCUIApplication()
            app.launchArguments = ["-ZTronScreen", "calibrate", "-ZTronCalibrateViewport", "\(viewport)"]
                + (native ? ["-ZTronCalibrateNative"] : []) + (refresh ? ["-ZTronCalibrateRefresh"] : [])
                + (noFinger ? ["-ZTronCalibrateNoFinger"] : [])
            app.launch()
            let settle: TimeInterval = refresh ? 3.0 : 2.0
            let gestures = [("pullslow", 520), ("pull60", 60), ("pull100", 100), ("pull150", 150), ("pull200", 200), ("pull300", 300)]
            // TEST_RUNNER_ZS_SLOW_ONLY=1: only the slow pull (enough for the trigger point).
            for (gesture, travel) in ProcessInfo.processInfo.environment["ZS_SLOW_ONLY"] == "1" ? Array(gestures.prefix(1)) : gestures {
                run(app, gesture, settle: settle) { f in
                    drag(app, f, from: 0.05, to: 0.05 + CGFloat(travel) / f.height, velocity: 250, hold: 1.0)
                }
            }
            app.terminate()
        }
    }

    /// Where the content rests while it refreshes, read from the accessibility frame of "Row 0" (UIKit's own geometry for
    /// the native scroll view, not SwiftUI's): a 300 pt pull at a 600 pt viewport, lifted 0.3 s after it ends, with a 4 s
    /// action. Prints the row's offset from its rest position at rest, while refreshing, and after the action.
    private func held(native: Bool) {
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronScreen", "calibrate", "-ZTronCalibrateRefresh", "-ZTronCalibrateActionSeconds", "4"]
            + (native ? ["-ZTronCalibrateNative"] : [])
            + (native && ProcessInfo.processInfo.operatingSystemVersion.majorVersion < 18 ? ["-ZTronCalibrateNoFinger"] : [])
        app.launch()
        let row = app.staticTexts["Row 0"].firstMatch
        var y: [CGFloat] = []
        run(app, "pullheld", settle: 0) { f in
            y.append(row.frame.minY)
            drag(app, f, from: 0.05, to: 0.05 + 300 / f.height, velocity: 250, hold: 0.3)
            Thread.sleep(forTimeInterval: 1.2)
            y.append(row.frame.minY)
            Thread.sleep(forTimeInterval: 4.0)
            y.append(row.frame.minY)
        }
        print("CAL held \(native ? "native" : "ztron"): row 0 offset from rest while refreshing \(y[1] - y[0]), after \(y[2] - y[0])")
    }

    /// Hit-testing while refreshing (the accessibility frame and SwiftUI's global frame read the same SwiftUI geometry):
    /// a 300 pt pull at a 600 pt viewport with an 8 s action and tappable rows, then taps at the rest centres of rows 0
    /// and 1 while refreshing and once more after the action. The app logs which row each tap hit (`events` ≥ 100).
    private func hits(native: Bool) {
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronScreen", "calibrate", "-ZTronCalibrateRefresh", "-ZTronCalibrateActionSeconds", "8",
                               "-ZTronCalibrateTaps"] + (native ? ["-ZTronCalibrateNative"] : [])
            + (native && ProcessInfo.processInfo.operatingSystemVersion.majorVersion < 18 ? ["-ZTronCalibrateNoFinger"] : [])
        app.launch()
        var t: [Double] = []
        run(app, "pullhit", settle: 0) { f in
            drag(app, f, from: 0.05, to: 0.05 + 300 / f.height, velocity: 250, hold: 0.3)
            Thread.sleep(forTimeInterval: 1.5)
            t.append(ProcessInfo.processInfo.systemUptime); point(app, f, 30 / f.height).tap()
            Thread.sleep(forTimeInterval: 0.5)
            t.append(ProcessInfo.processInfo.systemUptime); point(app, f, 90 / f.height).tap()
            Thread.sleep(forTimeInterval: 8.0)
            t.append(ProcessInfo.processInfo.systemUptime); point(app, f, 30 / f.height).tap()
            Thread.sleep(forTimeInterval: 0.5)
        }
        print("CAL hits \(native ? "native" : "ztron"): taps sent at \(t) (rest centres of rows 0, 1 while refreshing; row 0 after)")
    }

    func testRefreshHitNative() { hits(native: true) }
    func testRefreshHitZTron() { hits(native: false) }

    func testRefreshHoldNative() { held(native: true) }
    func testRefreshHoldZTron() { held(native: false) }

    func testPullsNative() { pulls(native: true, refresh: false) }
    func testPullsNativeRefreshable() { pulls(native: true, refresh: true) }
    func testPullsZTron() { pulls(native: false, refresh: false) }
    func testPullsZTronRefresher() { pulls(native: false, refresh: true) }

    func testCalibrateNative() { tall(native: true) }
    func testCalibrateZTron() { tall(native: false) }
    func testCalibrateNativeShort() { short(native: true) }
    func testCalibrateZTronShort() { short(native: false) }
}
