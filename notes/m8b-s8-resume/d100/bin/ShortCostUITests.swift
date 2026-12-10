import XCTest

/// d100-ui SCRATCH (never committed): T16 cost. ZS_COST_CONFIGS = `label|args;label|args;...` (args space-separated);
/// each config is launched ZS_COST_RUNS times (default 4) with `-ZTronD100Busy 2.0,5.0`; 3.0 s after launch a 1 s drag up
/// of 300 pt (300 pt/s), held 0.3 s, released; the drag's wall times are printed as `COSTMARK label run start end`.
final class ShortCostUITests: XCTestCase {
    func testCost() {
        let env = ProcessInfo.processInfo.environment
        let runs = Int(env["ZS_COST_RUNS"] ?? "4") ?? 4
        let forced = env["ZS_DEMO_FORCED"] == "1"
        for cfg in (env["ZS_COST_CONFIGS"] ?? "").split(separator: ";") {
            let parts = cfg.split(separator: "|", maxSplits: 1).map(String.init)
            guard parts.count == 2 else { continue }
            for r in 0..<runs {
                let app = XCUIApplication()
                app.launchArguments = ["-ZTronScreen", "shortContent", "-ZTronD100Busy", "2.0,5.0", "-ZTronCostLabel", parts[0]]
                    + parts[1].split(separator: " ").map(String.init) + (forced ? ["-ZTronForceAllFallbacks"] : [])
                let t0 = Date()
                app.launch()
                let scroller = app.descendants(matching: .any)["short.scroller"].firstMatch
                XCTAssertTrue(scroller.waitForExistence(timeout: 20))
                let wait = 3.0 - Date().timeIntervalSince(t0)
                if wait > 0 { Thread.sleep(forTimeInterval: wait) }
                let start = scroller.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
                let a = Date().timeIntervalSince1970
                start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -310)),
                            withVelocity: XCUIGestureVelocity(rawValue: 300), thenHoldForDuration: 0.3)
                let b = Date().timeIntervalSince1970
                print(String(format: "COSTMARK %@ %d %.4f %.4f", parts[0], r, a, b))
                Thread.sleep(forTimeInterval: 4.0)
                app.terminate()
            }
        }
    }
}
