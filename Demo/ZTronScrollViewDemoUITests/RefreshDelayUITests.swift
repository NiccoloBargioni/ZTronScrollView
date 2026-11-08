import XCTest

/// D92: the refresh action delay on the demo's `delayed` section (design REFRESH-action-delay.md §6). XCUI drags are one
/// segment with a final hold, so the pull-backs below the trigger are the unit tests' (`RefreshDelayTests`); here: a lift
/// while the timer runs cancels, a hold past the timer runs the action at the lift, `.immediate` runs it at the crossing,
/// and the custom indicator's parts run their bodies only when their own input changes.
final class RefreshDelayUITests: XCTestCase {
    private var forced: Bool { ProcessInfo.processInfo.environment["ZS_DEMO_FORCED"] == "1" }
    private var path: String { forced ? "forced" : "preferred" }

    override func setUp() { continueAfterFailure = false }

    private func launch(delayMS: Int) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronScreen", "refresh", "-ZTronRefreshSection", "delayed", "-ZTronRefreshDelay", "\(delayMS)"]
            + (forced ? ["-ZTronForceAllFallbacks"] : [])
        app.launch()
        app.buttons["Reset"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        return app
    }

    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func mode(_ app: XCUIApplication) -> String { (element(app, "ztron.refresh.a11y.top").value as? String) ?? "?" }

    private func waitFor(_ timeout: TimeInterval, _ what: String, _ condition: () -> Bool) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.1)
        }
        print("REFDELAY \(path) timeout waiting for \(what)")
        return false
    }

    /// A pull far past the trigger (the whole list height), held `hold` seconds at the end, then released.
    private func pull(_ app: XCUIApplication, hold: TimeInterval) {
        let list = element(app, "refresh.list")
        let a = list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08))
        let b = list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.92))
        a.press(forDuration: 0.05, thenDragTo: b, withVelocity: .default, thenHoldForDuration: hold)
    }

    struct Info {
        var counters: [String: Int]
        var raw: String
        func int(_ n: String) -> Int {
            raw.components(separatedBy: " ").first { $0.hasPrefix(n + "=") }.flatMap { Int($0.dropFirst(n.count + 1)) } ?? -9999
        }
        var events: String { raw.components(separatedBy: " ").first { $0.hasPrefix("events=") }.map { String($0.dropFirst(7)) } ?? "" }
    }

    private func info(_ app: XCUIApplication, _ tag: String) -> Info {
        app.buttons["Info"].tap()
        Thread.sleep(forTimeInterval: 0.4)
        var counters: [String: Int] = [:]
        for k in ["refresh.actions", "content.body", "delay.part.top", "delay.part.pull", "delay.part.timer",
                  "delay.part.trigger", "delay.indicator.inits"] {
            counters[k] = Int(app.staticTexts["counter.\(k)"].value as? String ?? "") ?? -2
        }
        let raw = app.staticTexts["stateInfo"].value as? String ?? ""
        print("REFDELAY \(path) \(tag) \(raw) \(counters.sorted { $0.key < $1.key })")
        return Info(counters: counters, raw: raw)
    }

    /// The finger lifts while the 2 s timer runs: the refresh is cancelled, the action never runs.
    func testALiftWhileTheTimerRunsCancels() {
        let app = launch(delayMS: 2000)
        XCTAssertTrue(element(app, "ztron.refresh.a11y.top").waitForExistence(timeout: 3))
        pull(app, hold: 0.3)
        Thread.sleep(forTimeInterval: 3.0)                         // past the timer's deadline
        XCTAssertEqual(mode(app), "Idle")
        let i = info(app, "lift-cancels")
        XCTAssertEqual(i.int("actions"), 0, "no action after a lift during the timer")
        XCTAssertEqual(i.int("cancels"), 1, "onRefreshCancelled once")
        XCTAssertEqual(i.events, "thresholdCrossed,cancelled")
        XCTAssertEqual(i.counters["content.body"], 0)
    }

    /// The finger holds past the 300 ms timer: `.ready`, then the action runs at the lift.
    func testAHoldPastTheTimerRunsTheActionAtTheLift() {
        let app = launch(delayMS: 300)
        XCTAssertTrue(element(app, "ztron.refresh.a11y.top").waitForExistence(timeout: 3))
        pull(app, hold: 1.5)
        XCTAssertTrue(waitFor(3, "Refreshing") { mode(app) == "Refreshing" }, "the lift after the timer starts the refresh")
        XCTAssertTrue(waitFor(6, "Idle") { mode(app) == "Idle" })
        Thread.sleep(forTimeInterval: 0.8)
        let i = info(app, "hold-fires")
        XCTAssertEqual(i.int("actions"), 1)
        XCTAssertEqual(i.int("cancels"), 0)
        XCTAssertEqual(i.events, "thresholdCrossed,delayElapsed,actionTriggered,completed")
        XCTAssertEqual(i.counters["content.body"], 0)
        // §4.4: each part runs only when its own input changes; one indicator identity from the pull to the end.
        XCTAssertLessThanOrEqual(i.counters["delay.part.timer"] ?? 99, 6, "timer part: start and end (per D80 slot)")
        // The trigger part: its appearance, then per trigger the count change and its own `flash` toggle (per D80 slot).
        XCTAssertLessThanOrEqual(i.counters["delay.part.trigger"] ?? 99, 8, "trigger part: twice per trigger (per D80 slot)")
        XCTAssertLessThanOrEqual(i.counters["delay.indicator.inits"] ?? 99, 2, "one identity per D80 slot")
        let pull = i.counters["delay.part.pull"] ?? 0, top = i.counters["delay.part.top"] ?? 0
        XCTAssertLessThanOrEqual(top, pull + 12, "no top body per frame past the trigger (top \(top), pull \(pull))")
    }

    /// `.immediate`: today's behaviour, the action at the crossing with the finger down.
    func testImmediateRunsTheActionAtTheCrossing() {
        let app = launch(delayMS: 0)
        XCTAssertTrue(element(app, "ztron.refresh.a11y.top").waitForExistence(timeout: 3))
        // The 600 ms action starts at the crossing, so it may end before the drag returns: no `Refreshing` poll here.
        pull(app, hold: 0.6)
        XCTAssertTrue(waitFor(6, "Idle") { mode(app) == "Idle" })
        Thread.sleep(forTimeInterval: 0.8)
        let i = info(app, "immediate")
        XCTAssertEqual(i.int("actions"), 1)
        XCTAssertEqual(i.events, "thresholdCrossed,actionTriggered,completed")
    }
}
