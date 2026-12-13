import XCTest
import Darwin

/// d100-ui2 SCRATCH (never committed): T16 cost. `ZS_COST_PLAN` = `label|speed|args;...` (args space-separated), run in
/// the given order (the host rotates configs and speeds per rep). First a calibration launch per distinct `args` reads
/// `short.scroller`'s frame (the only element query of the batch); every measured run then launches the demo with
/// `-ZTronD100Busy 1.5,9 -ZTronCostLabel <label>-t<try> -ZTronCostNoProbe 1`, waits 2 s after launch() returns and drags in
/// SpringBoard's coordinate space (no query into the app around the drag): a press of 0.05 s at (0.5, 0.85) of the scroller,
/// 310 pt up at 300 pt/s (`n`, 1.03 s) or 1000 pt/s (`f`, 0.31 s), held 0.3 s, lifted; 2.2 s later the app is terminated
/// (the meter writes 1.4 s after the lift). The 1-min load is read before and after; a run at >= 30 is retaken (3 tries);
/// before a run the load must fall below 30 (300 s at most). `COSTRUN <label> try <k> load0 <l> load1 <l>` per attempt.
final class ShortCostUITests: XCTestCase {
    private func load1() -> Double {
        var l = [Double](repeating: 0, count: 3)
        return getloadavg(&l, 3) > 0 ? l[0] : -1
    }

    /// `@bid=<id>` in a config's args selects the installed app (side-by-side configs); the token is not a launch argument.
    private func split(_ args: [String]) -> (bid: String?, args: [String]) {
        let t = args.first { $0.hasPrefix("@bid=") }
        return (t.map { String($0.dropFirst(5)) }, args.filter { !$0.hasPrefix("@bid=") })
    }
    private func makeApp(_ bid: String?) -> XCUIApplication {
        bid.map { XCUIApplication(bundleIdentifier: $0) } ?? XCUIApplication()
    }

    func testCost() {
        let env = ProcessInfo.processInfo.environment
        let forced = env["ZS_DEMO_FORCED"] == "1"
        let plan: [(String, String, [String])] = (env["ZS_COST_PLAN"] ?? "").split(separator: ";").compactMap { item in
            let p = item.split(separator: "|", maxSplits: 2).map(String.init)
            return p.count == 3 ? (p[0], p[1], p[2].split(separator: " ").map(String.init)) : nil
        }
        let fallbacks = forced ? ["-ZTronForceAllFallbacks"] : []
        // Calibration: the scroller's frame per configuration.
        var frames: [String: CGRect] = [:]
        for (_, _, args) in plan where frames[args.joined(separator: " ")] == nil {
            let sp = split(args)
            let app = makeApp(sp.bid)
            app.launchArguments = ["-ZTronScreen", "shortContent", "-ZTronCostNoProbe", "1"] + sp.args + fallbacks
            app.launch()
            let s = app.descendants(matching: .any)["short.scroller"].firstMatch
            if s.waitForExistence(timeout: 30), s.frame.height > 100 {
                frames[args.joined(separator: " ")] = s.frame
                print("COSTCAL \(args.joined(separator: " ")) frame \(s.frame)")
            } else {
                print("COSTCAL \(args.joined(separator: " ")) MISSING")
            }
            app.terminate()
        }
        // ZS_COST_COORD=app: the drag in the app's own coordinate space (one frame query at the gesture) instead.
        let useApp = env["ZS_COST_COORD"] == "app"
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for (label, speed, args) in plan {
            guard let f = frames[args.joined(separator: " ")] else { print("COSTRUN \(label) SKIP nocal"); continue }
            let v: CGFloat = speed == "f" ? 1000 : 300
            for attempt in 1...3 {
                var waited = 0.0
                while load1() >= 30 && waited < 300 { Thread.sleep(forTimeInterval: 10); waited += 10 }
                let l0 = load1()
                let sp = split(args)
                let app = makeApp(sp.bid)
                app.launchArguments = ["-ZTronScreen", "shortContent", "-ZTronD100Busy", "1.5,9", "-ZTronCostLabel",
                                       "\(label)-t\(attempt)", "-ZTronCostNoProbe", "1"] + sp.args + fallbacks
                app.launch()
                Thread.sleep(forTimeInterval: 2.0)
                let origin = (useApp ? app : springboard).coordinate(withNormalizedOffset: .zero)
                let start = origin.withOffset(CGVector(dx: f.midX, dy: f.minY + 0.85 * f.height))
                start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -310)),
                            withVelocity: XCUIGestureVelocity(rawValue: v), thenHoldForDuration: 0.3)
                Thread.sleep(forTimeInterval: 2.2)
                app.terminate()
                let l1 = load1()
                print(String(format: "COSTRUN %@ try %d load0 %.2f load1 %.2f waited %.0f", label, attempt, l0, l1, waited))
                if max(l0, l1) < 30 { break }
            }
        }
    }
}
