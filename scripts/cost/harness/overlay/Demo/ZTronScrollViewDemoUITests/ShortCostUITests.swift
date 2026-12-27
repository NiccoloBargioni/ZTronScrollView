import XCTest
import Darwin

/// d100-ui2 SCRATCH (never committed): T16 cost. `ZS_COST_PLAN` = `label|program|args;...` (args space-separated), run in
/// the given order (the host rotates the cells per rep). First a calibration launch per distinct `args` reads
/// `short.scroller`'s frame (the only element query of the batch); every measured run then launches the demo with
/// `-ZTronD100Busy 1.5,24,<tail>,<gestures> -ZTronCostLabel <label>-t<try> -ZTronCostNoProbe 1`, waits 2 s after launch() returns and
/// runs its program in SpringBoard's coordinate space (no query into the app around the gestures). A program is the gesture
/// script of one launch, its steps 2 s apart, all from (0.5, 0.85) of the scroller:
///   n   a press of 0.05 s, 310 pt up at 300 pt/s (1.03 s), held 0.3 s, lifted (item 108's run; `f`: at 1000 pt/s, 0.31 s)
///   n3  n held 0.6 s, the same drag back down, n again: the first and the second pull of a launch from the same position,
///       and a finger held still for half a second
///   n2  n held 0.6 s, twice (pages whose pull ends in the rubber band and springs back by itself)
///   fl  310 pt up at 1000 pt/s and lifted without a hold: both pages decelerate (with a hold the native page flings from
///       the velocity before the pause and the ZTron page rests, D49)
///   t   a press of 0.05 s (the floor pages B4 to B6 start their motion at its lift)
/// The app is terminated <tail> + 0.8 s after the last lift (the meter writes <tail> s after it: 1.4 s, `fl` 2.8 s, `t`
/// 1.8 s). The 1-min load is read before and after; a run at >= 30 is retaken (3 tries). After a loaded reading, and before
/// the first run, the test waits for a calm Mac: two readings 6 s apart below 30 (300 s at most; one reading is not enough,
/// a load average that wraps at about 1000 reads low for some seconds). Three waits in a row that run out end the batch
/// (`COSTABORT loaded`): the Mac is not calm, and every further run would be void. `COSTRUN <label> try <k> load0 <l>
/// load1 <l>` per attempt. `ZS_COST_LOADMAX` replaces the 30 (lane.sh's COST_LOADMAX: a smoke run of the kit on a busy Mac).
///
/// A launch that times out (a loaded host, 2026-12-23: one launch in five to twenty) ends the test: XCTest interrupts it
/// there, also where the failure is declared expected (tried: the test then ends at the same place, as passed). lane.sh
/// starts the test again with the runs that are left and with `ZS_COST_FRAMES` = `args|x,y,w,h;...`, the frames the
/// earlier runs calibrated (no second calibration launch for them).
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

    private enum Step { case pull(CGFloat, TimeInterval), back, tap }
    private func steps(_ program: String) -> (steps: [Step], tail: Double) {
        switch program {
        case "f": return ([.pull(1000, 0.3)], 1.4)
        case "n3": return ([.pull(300, 0.6), .back, .pull(300, 0.6)], 1.4)
        case "n2": return ([.pull(300, 0.6), .pull(300, 0.6)], 1.4)
        case "fl": return ([.pull(1000, 0)], 2.8)
        // Two flings in one launch, the second after the first has come to rest: what of a fling is first use.
        case "fl2": return ([.pull(1000, 0), .pull(1000, 0)], 2.8)
        case "t": return ([.tap], 1.8)
        default: return ([.pull(300, 0.3)], 1.4)
        }
    }

    func testCost() {
        let env = ProcessInfo.processInfo.environment
        let forced = env["ZS_DEMO_FORCED"] == "1"
        let plan: [(String, String, [String])] = (env["ZS_COST_PLAN"] ?? "").split(separator: ";").compactMap { item in
            let p = item.split(separator: "|", maxSplits: 2).map(String.init)
            return p.count == 3 ? (p[0], p[1], p[2].split(separator: " ").map(String.init)) : nil
        }
        let fallbacks = forced ? ["-ZTronForceAllFallbacks"] : []
        let loadMax = Double(env["ZS_COST_LOADMAX"] ?? "") ?? 30
        // Calibration: the scroller's frame per configuration.
        var frames: [String: CGRect] = [:]
        for item in (env["ZS_COST_FRAMES"] ?? "").split(separator: ";") {
            let p = item.split(separator: "|", maxSplits: 1).map(String.init)
            let v = p.count == 2 ? p[1].split(separator: ",").compactMap { Double($0) } : []
            if v.count == 4, v[3] > 100 { frames[p[0]] = CGRect(x: v[0], y: v[1], width: v[2], height: v[3]) }
        }
        for (_, _, args) in plan where frames[args.joined(separator: " ")] == nil {
            let sp = split(args)
            let app = makeApp(sp.bid)
            app.launchArguments = ["-ZTronScreen", "shortContent", "-ZTronCostNoProbe", "1"] + sp.args + fallbacks
            app.launch()
            let s = app.descendants(matching: .any)["short.scroller"].firstMatch
            if s.waitForExistence(timeout: 60), s.frame.height > 100 {
                frames[args.joined(separator: " ")] = s.frame
                print("COSTCAL \(args.joined(separator: " ")) frame \(s.frame)")
            } else {
                print("COSTCAL \(args.joined(separator: " ")) MISSING")
            }
            app.terminate()
        }
        // ZS_COST_COORD=app: the gestures in the app's own coordinate space (one frame query at each gesture) instead.
        let useApp = env["ZS_COST_COORD"] == "app"
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        var suspect = true     // the last readings were at or above the limit (and before the first run): wait for a calm Mac
        var exhausted = 0      // waits in a row that ran out
        for (label, program, args) in plan {
            guard let f = frames[args.joined(separator: " ")] else { print("COSTRUN \(label) SKIP nocal"); continue }
            let script = steps(program)
            for attempt in 1...3 {
                var waited = 0.0
                if suspect || load1() >= loadMax {
                    // Calm = two readings 6 s apart below the limit: one reading of a wrapped load average reads low.
                    while waited < 300 {
                        if load1() < loadMax {
                            Thread.sleep(forTimeInterval: 6); waited += 6
                            if load1() < loadMax { break }
                        } else {
                            Thread.sleep(forTimeInterval: 10); waited += 10
                        }
                    }
                    exhausted = waited >= 300 ? exhausted + 1 : 0
                    if exhausted >= 3 {
                        print("COSTABORT loaded: the load stayed at or above \(loadMax) for three waits of 300 s, at \(label)")
                        return
                    }
                }
                let l0 = load1()
                let sp = split(args)
                let app = makeApp(sp.bid)
                app.launchArguments = ["-ZTronScreen", "shortContent", "-ZTronD100Busy", "1.5,24,\(script.tail),\(script.steps.count)", "-ZTronCostLabel",
                                       "\(label)-t\(attempt)", "-ZTronCostNoProbe", "1"] + sp.args + fallbacks
                app.launch()
                Thread.sleep(forTimeInterval: 2.0)
                let origin = (useApp ? app : springboard).coordinate(withNormalizedOffset: .zero)
                let start = origin.withOffset(CGVector(dx: f.midX, dy: f.minY + 0.85 * f.height))
                let end = start.withOffset(CGVector(dx: 0, dy: -310))
                for (i, step) in script.steps.enumerated() {
                    if i > 0 {
                        // A step lifted without a hold flings: wait out its deceleration (about 2.3 s from 1000 pt/s).
                        var pause: TimeInterval = 2.0
                        if case let .pull(_, hold) = script.steps[i - 1], hold == 0 { pause = 3.5 }
                        Thread.sleep(forTimeInterval: pause)
                    }
                    switch step {
                    case let .pull(v, hold):
                        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: XCUIGestureVelocity(rawValue: v),
                                    thenHoldForDuration: hold)
                    case .back:
                        end.press(forDuration: 0.05, thenDragTo: start, withVelocity: XCUIGestureVelocity(rawValue: 300),
                                  thenHoldForDuration: 0.6)
                    case .tap:
                        start.press(forDuration: 0.05)
                    }
                }
                Thread.sleep(forTimeInterval: script.tail + 0.8)
                app.terminate()
                let l1 = load1()
                print(String(format: "COSTRUN %@ try %d load0 %.2f load1 %.2f waited %.0f", label, attempt, l0, l1, waited))
                suspect = max(l0, l1) >= loadMax
                if !suspect { break }
            }
        }
    }
}
