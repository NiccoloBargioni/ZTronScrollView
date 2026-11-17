import XCTest

final class ProofUITests: XCTestCase {
    private var forced: Bool { ProcessInfo.processInfo.environment["ZS_DEMO_FORCED"] == "1" }

    override func setUp() { continueAfterFailure = false }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronProof"] + (forced ? ["-ZTronForceAllFallbacks"] : [])
        app.launch()
        return app
    }

    /// Taps Reset and waits until the screen zeroed its counters after a quiet period (`settle`, ProofScreen).
    private func reset(_ app: XCUIApplication) {
        app.buttons["Reset"].tap()
        let settled = app.staticTexts["settle"]
        let deadline = Date().addingTimeInterval(6)
        while Date() < deadline, !((settled.value as? String) ?? "").hasPrefix("settled") {
            Thread.sleep(forTimeInterval: 0.1)
        }
        print("SETTLE \((settled.value as? String) ?? "?")")
        XCTAssertTrue(((settled.value as? String) ?? "").hasPrefix("settled"), "the counters were zeroed")
    }

    private func snapshot(_ app: XCUIApplication) -> [String: Int] {
        app.buttons["Snapshot"].tap()
        Thread.sleep(forTimeInterval: 0.5)
        var out: [String: Int] = [:]
        for key in ["content.body", "transformHost.body", "transform.effect", "clock.tick", "clock.dupTick", "didScroll",
                    "reader.zoom", "reader.offset", "screen.body"] {
            let v = app.staticTexts["counter.\(key)"].value as? String ?? "?"
            out[key] = Int(v) ?? -2
        }
        print("STATE \(app.staticTexts["stateInfo"].value as? String ?? "?")")
        print("COUNTERS \(forced ? "forced" : "preferred") \(out.sorted { $0.key < $1.key })")
        return out
    }

    func testRequestedPathIsActive() {
        let app = launch()
        let v = app.staticTexts["path"].value as? String
        XCTAssertEqual(v, forced ? "forcedFallback" : "preferred")
    }

    func testAnimatedProgrammaticScroll() {
        let app = launch(); reset(app)
        app.buttons["AnimatedScroll"].tap()
        Thread.sleep(forTimeInterval: 2.5)
        let c = snapshot(app)
        XCTAssertEqual(c["content.body"], 0)
        XCTAssertGreaterThanOrEqual(c["clock.tick"]!, 20)
        let ticks = Double(c["clock.tick"]!)
        XCTAssertEqual(Double(c["transformHost.body"]!), ticks, accuracy: ticks * 0.1 + 3, "transform wakes every frame")
        XCTAssertEqual(c["didScroll"], c["clock.tick"])
        XCTAssertEqual(c["clock.dupTick"], 0, "one step per frame")
    }

    func testWithAnimationScroll() {
        let app = launch(); reset(app)
        app.buttons["WithAnimationScroll"].tap()
        Thread.sleep(forTimeInterval: 2.5)
        let c = snapshot(app)
        // No parent update in the counted window: Reset's settle write once re-ran the screen there, and that update re-ran
        // the content's body under host load (SwiftUI, not the scroll; a native ScrollView too). The label is its own leaf.
        XCTAssertEqual(c["screen.body"], 0, "the screen's body never runs in the counted window")
        XCTAssertEqual(c["content.body"], 0)
        XCTAssertGreaterThanOrEqual(c["transform.effect"]!, 20)
        XCTAssertLessThanOrEqual(c["transformHost.body"]!, 4)
        // HT6 (round 6): a transaction-only motion is fed by its drawn frames, not by the frame clock (which runs only for
        // the settle ticks, or when the stall guard hands it a stalled feed), so the per-frame callbacks are what is
        // counted: one didScroll per drawn frame, whichever feeds it.
        XCTAssertGreaterThanOrEqual(c["didScroll"]!, 20, "didScroll every drawn frame")
        XCTAssertEqual(c["clock.dupTick"], 0, "one step per frame")
    }

    func testZoomOnlyReaderSilentDuringPan() {
        let app = launch(); reset(app)
        app.buttons["AnimatedScroll"].tap()
        Thread.sleep(forTimeInterval: 2.0)
        var c = snapshot(app)
        XCTAssertEqual(c["reader.zoom"], 0)
        XCTAssertGreaterThan(c["reader.offset"]!, 3)
        app.buttons["Zoom"].tap()
        Thread.sleep(forTimeInterval: 0.5)
        c = snapshot(app)
        XCTAssertEqual(c["reader.zoom"], 1)
    }

    func testNoClockTicksAtRest() {
        let app = launch(); reset(app)
        Thread.sleep(forTimeInterval: 1.0)
        let c = snapshot(app)
        XCTAssertEqual(c["clock.tick"], 0)
        XCTAssertEqual(c["transform.effect"], 0)
    }

    func testContentStateSurvives() {
        let app = launch(); reset(app)
        app.buttons["content.toggle"].tap()
        XCTAssertEqual(app.buttons["content.toggle"].value as? String, "on")
        app.buttons["Zoom"].tap()
        app.buttons["AnimatedScroll"].tap()
        Thread.sleep(forTimeInterval: 2.0)
        let c = snapshot(app)
        XCTAssertEqual(c["content.body"], 1, "only the toggle's own body run")
    }
}
