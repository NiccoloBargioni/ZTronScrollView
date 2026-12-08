import XCTest

/// SPIKE (claude/spike-async-engine): a finger drag on the seam lab's stretch header with the async engine. The app's frame
/// checker (`-ZTronVerifyFrames`) and tallies (`-ZTronGapASummary`, written to gapa.log with `-ZTronGapADumpFile 1`) are read
/// by scripts after the run; launch arguments come from `ZS_SEAM_ARGS`.
final class SpikeAsyncUITests: XCTestCase {
    private var env: [String: String] { ProcessInfo.processInfo.environment }
    private var forced: Bool { env["ZS_DEMO_FORCED"] == "1" }
    private var seamArgs: [String] { (env["ZS_SEAM_ARGS"] ?? "").split(separator: " ").map(String.init).filter { !$0.isEmpty } }

    override func setUp() { continueAfterFailure = false; XCUIDevice.shared.orientation = .portrait }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronScreen", "seamlab", "-ZTronHeaderBehavior", "stretch", "-ZTronSeamHeaderText", "1"] + seamArgs
            + (forced ? ["-ZTronForceAllFallbacks"] : [])
        app.launch()
        print("SPIKEUI args=\(app.launchArguments.joined(separator: " "))")
        return app
    }

    private func drag(_ app: XCUIApplication, from: Double, to: Double, velocity: XCUIGestureVelocity, hold: TimeInterval) {
        let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: from))
        let b = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: to))
        a.press(forDuration: 0.05, thenDragTo: b, withVelocity: velocity, thenHoldForDuration: hold)
    }

    /// Slow drags, a held drag and fast flicks, from the header down.
    func testFingerPulls() {
        let app = launch()
        XCTAssertTrue(app.buttons["seam.width"].waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1.0)
        for (to, v, hold) in [(0.30, XCUIGestureVelocity.slow, 1.5), (0.40, .default, 0.8), (0.34, .fast, 0.5), (0.45, .slow, 2.0)] {
            print("SPIKEUI drag to \(to) \(v.rawValue) hold \(hold) t=\(Date().timeIntervalSince1970)")
            drag(app, from: 0.12, to: to, velocity: v, hold: hold)
            Thread.sleep(forTimeInterval: 1.2)
        }
        Thread.sleep(forTimeInterval: 1.0)
    }
}
