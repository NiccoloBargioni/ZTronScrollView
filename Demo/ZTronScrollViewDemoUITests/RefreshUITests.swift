import XCTest

/// M8b-2: the refresher gallery (docs/design/M8b-refresh-header.md §3): pull → spinner → done → rest with one action per
/// pull and no content body, the named accessibility elements, a custom indicator, load more, a horizontal leading refresh,
/// `.refreshable` and the programmatic begin / end. Sections are chosen with `-ZTronRefreshSection`.
final class RefreshUITests: XCTestCase {
    private var forced: Bool { ProcessInfo.processInfo.environment["ZS_DEMO_FORCED"] == "1" }
    private var path: String { forced ? "forced" : "preferred" }

    override func setUp() { continueAfterFailure = false }

    private func launch(_ section: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronScreen", "refresh", "-ZTronRefreshSection", section] + (forced ? ["-ZTronForceAllFallbacks"] : [])
        app.launch()
        app.buttons["Reset"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        return app
    }

    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func a11y(_ app: XCUIApplication, _ edge: String = "top") -> XCUIElement {
        element(app, "ztron.refresh.a11y.\(edge)")
    }

    private func mode(_ app: XCUIApplication, _ edge: String = "top") -> String {
        (a11y(app, edge).value as? String) ?? "?"
    }

    private func waitFor(_ timeout: TimeInterval, _ what: String, _ condition: () -> Bool) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.1)
        }
        print("REFRESH \(path) timeout waiting for \(what)")
        return false
    }

    /// Press at `from`, drag to `to` (normalized in the list), hold, release. At the default speed the crossing of the
    /// trigger comes late in the drag, so `Refreshing` is still visible after the lift whatever the machine load.
    private func drag(_ app: XCUIApplication, from: (CGFloat, CGFloat), to: (CGFloat, CGFloat), hold: TimeInterval = 0.4) {
        let list = element(app, "refresh.list")
        let a = list.coordinate(withNormalizedOffset: CGVector(dx: from.0, dy: from.1))
        let b = list.coordinate(withNormalizedOffset: CGVector(dx: to.0, dy: to.1))
        a.press(forDuration: 0.05, thenDragTo: b, withVelocity: .default, thenHoldForDuration: hold)
    }

    private func pullDown(_ app: XCUIApplication, hold: TimeInterval = 0.4) {
        drag(app, from: (0.5, 0.08), to: (0.5, 0.92), hold: hold)
    }

    struct Info {
        var counters: [String: Int]
        var raw: String
        func double(_ n: String) -> Double {
            raw.components(separatedBy: " ").first { $0.hasPrefix(n + "=") }.flatMap { Double($0.dropFirst(n.count + 1)) } ?? -9999
        }
    }

    private func info(_ app: XCUIApplication, _ tag: String = "") -> Info {
        app.buttons["Info"].tap()
        Thread.sleep(forTimeInterval: 0.4)
        var counters: [String: Int] = [:]
        for k in ["refresh.actions", "content.body", "refresh.host.body", "chromeLeaf.body"] {
            counters[k] = Int(app.staticTexts["counter.\(k)"].value as? String ?? "") ?? -2
        }
        let raw = app.staticTexts["stateInfo"].value as? String ?? ""
        print("REFRESH \(path) \(tag) \(raw) \(counters.sorted { $0.key < $1.key })")
        return Info(counters: counters, raw: raw)
    }

    // MARK: pull → spinner → done → rest

    private func pullCycle(_ section: String) {
        let app = launch(section)
        XCTAssertTrue(a11y(app).waitForExistence(timeout: 3), "\(section): the refresher's accessibility element exists")
        XCTAssertEqual(mode(app), "Idle")
        pullDown(app)
        XCTAssertTrue(waitFor(3, "Refreshing") { mode(app) == "Refreshing" }, "\(section): the pull starts the refresh")
        XCTAssertTrue(waitFor(6, "Idle again") { mode(app) == "Idle" }, "\(section): the refresh ends and the indicator rests")
        Thread.sleep(forTimeInterval: 1.0)
        let i = info(app, section)
        XCTAssertEqual(i.counters["refresh.actions"], 1, "\(section): one action per pull")
        XCTAssertEqual(i.counters["content.body"], 0, "\(section): refreshing never re-evaluates a content body")
        XCTAssertEqual(i.double("y"), 0, accuracy: 2, "\(section): back at rest")
    }

    func testSystemPullSpinsAndRests() { pullCycle("system") }
    func testDefaultLoaderShapePullSpinsAndRests() { pullCycle("default") }
    func testOverlayPullSpinsAndRests() { pullCycle("overlay") }
    func testCompletionHandlerPullSpinsAndRests() { pullCycle("completion") }
    func testRefreshableMapsToTheSystemRefresher() { pullCycle("refreshable") }

    func testAPullDuringARefreshNeverFiresTheAction() {
        let app = launch("system")
        app.buttons["refresh.begin"].tap()                      // a refresh that stays until `End`
        XCTAssertTrue(waitFor(3, "Refreshing") { mode(app) == "Refreshing" })
        pullDown(app, hold: 0.2)
        Thread.sleep(forTimeInterval: 1.0)
        XCTAssertEqual(mode(app), "Refreshing")
        XCTAssertEqual(info(app, "pull while refreshing").counters["refresh.actions"], 0, "one refresh at a time")
        app.buttons["refresh.end"].tap()
        XCTAssertTrue(waitFor(4, "Idle again") { mode(app) == "Idle" })
    }

    // MARK: the custom indicator

    func testCustomIndicatorFollowsTheModes() {
        let app = launch("custom")
        let custom = element(app, "refresh.custom.mode")
        // A short pull below the trigger (the call returns after the lift): rests, nothing ran.
        drag(app, from: (0.5, 0.08), to: (0.5, 0.32), hold: 0.3)
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertFalse(custom.exists, "the indicator is gone at rest")
        XCTAssertEqual(info(app, "short pull").counters["refresh.actions"], 0, "below the trigger nothing runs")
        // A full pull: the view reads `refreshing`, then leaves.
        pullDown(app)
        XCTAssertTrue(waitFor(3, "custom refreshing") { (custom.value as? String) == "refreshing" })
        XCTAssertTrue(waitFor(6, "custom gone") { !custom.exists })
        let i = info(app, "full pull")
        XCTAssertEqual(i.counters["refresh.actions"], 1)
        XCTAssertEqual(i.counters["content.body"], 0)
    }

    // MARK: load more and the leading edge

    func testLoadMoreAppendsRowsAtTheBottomEdge() {
        let app = launch("loadMore")
        XCTAssertEqual(a11y(app, "bottom").label, "Load more")
        XCTAssertEqual(a11y(app, "top").label, "Refresh")
        for _ in 0..<2 { drag(app, from: (0.5, 0.9), to: (0.5, 0.05), hold: 0.0) ; Thread.sleep(forTimeInterval: 1.0) }
        print("REFRESH \(path) before bottom pull \(info(app, "at bottom").raw)")
        drag(app, from: (0.5, 0.92), to: (0.5, 0.08), hold: 0.4)
        XCTAssertTrue(waitFor(3, "Refreshing") { mode(app, "bottom") == "Refreshing" }, "the bottom pull is a load more")
        XCTAssertTrue(waitFor(6, "Idle again") { mode(app, "bottom") == "Idle" })
        Thread.sleep(forTimeInterval: 1.0)
        let i = info(app, "load more")
        XCTAssertEqual(i.counters["refresh.actions"], 1)
        XCTAssertEqual(i.double("rows"), 30, "ten rows were appended")
    }

    /// A list shorter than the viewport (DBG-s12): the bottom edge holds its whole indicator open while it refreshes, as the
    /// top does. Before the fix the end bounds ignored the hold there: the release sprang back to rest and the bottom
    /// indicator went on refreshing out of sight (its last refreshing frame drew nothing).
    func testAShortListHoldsTheIndicatorAtBothEdges() {
        for (edge, from, to) in [("top", 0.08, 0.92), ("bottom", 0.92, 0.08)] as [(String, CGFloat, CGFloat)] {
            let app = launch("short")
            XCTAssertTrue(a11y(app, edge).waitForExistence(timeout: 3), "\(edge): the refresher's element exists")
            drag(app, from: (0.5, from), to: (0.5, to), hold: 0.0)
            XCTAssertTrue(waitFor(8, "Idle again") { mode(app, edge) == "Idle" }, "\(edge): the refresh ends")
            Thread.sleep(forTimeInterval: 1.0)
            let t = readTrace(app, edge)
            guard let hold = t.index("fx \(edge) hold(") else { XCTFail("\(edge): the lift opened no hold"); continue }
            guard let clear = t.index("fx \(edge) clearHold(", after: hold) else { XCTFail("\(edge): the hold never cleared"); continue }
            // The leaf logs a frame only when what it draws changes: the last refreshing frame is what stayed on screen.
            let held = t.lines[..<clear].filter { $0.contains("rf leaf \(edge) ") && $0.contains("mode=refreshing") }.map(Trace.leaf)
            XCTAssertGreaterThanOrEqual(held.last?.vis ?? 0, 59, "\(edge): whole until the refresh ended (\(held.map { Int($0.vis) }))")
            XCTAssertGreaterThanOrEqual(Trace.number("pull", in: t.lines[clear]), 59,
                                        "\(edge): the content held the indicator's height away until the end")
            let i = info(app, "short \(edge)")
            XCTAssertEqual(i.counters["refresh.actions"], 1, "\(edge): one action")
            XCTAssertEqual(i.counters["content.body"], 0, "\(edge): no content body")
            XCTAssertEqual(i.double("y"), 0, accuracy: 2, "\(edge): back at rest")
            app.terminate()
        }
    }

    func testHorizontalViewRefreshesOnTheLeadingEdge() {
        let app = launch("horizontal")
        XCTAssertTrue(a11y(app, "leading").waitForExistence(timeout: 3))
        XCTAssertFalse(a11y(app, "top").exists, "a horizontal view answers its leading edge only")
        let list = element(app, "refresh.list")
        let a = list.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.5))
        let b = list.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5))
        // The action may return before the lift of a slow drag (then the hold never opens): only the outcome is asserted.
        a.press(forDuration: 0.05, thenDragTo: b, withVelocity: .default, thenHoldForDuration: 0.1)
        XCTAssertTrue(waitFor(6, "Idle again") { mode(app, "leading") == "Idle" })
        Thread.sleep(forTimeInterval: 1.0)
        let i = info(app, "horizontal")
        XCTAssertEqual(i.counters["refresh.actions"], 1)
        XCTAssertEqual(i.counters["content.body"], 0)
        XCTAssertEqual(i.double("x"), 0, accuracy: 2)
    }

    // MARK: the speed of the pull (user report 2026-10-21: "I pull down slowly, the refresh triggers but only the final part of the view shows")

    /// What the refresher drew and when its state machine moved, from the app's own DEBUG trace (the UI cannot be read while
    /// a finger is down): `leaf` lines are renders of the indicator (pull, progress, mode, visible thickness), `fx` the
    /// engine's effects, `ev` the events it handled.
    private struct Trace {
        let lines: [String]
        func index(_ needle: String, after: Int = -1) -> Int? {
            lines.indices.first { $0 > after && lines[$0].contains(needle) }
        }
        func leaves(_ range: Range<Int>) -> [(pull: Double, vis: Double, mode: String)] {
            lines[range].filter { $0.contains("rf leaf") }.map { Trace.leaf($0) }
        }
        static func number(_ key: String, in line: String) -> Double {
            line.components(separatedBy: " ").first { $0.hasPrefix(key + "=") }.flatMap { Double($0.dropFirst(key.count + 1)) } ?? -9999
        }
        static func leaf(_ line: String) -> (pull: Double, vis: Double, mode: String) {
            let mode = line.components(separatedBy: " ").first { $0.hasPrefix("mode=") }.map { String($0.dropFirst(5)) } ?? "?"
            return (number("pull", in: line), number("vis", in: line), mode)
        }
        /// A leaf line with everything it carries: `p` is the progress the edge reported (printed to 0.1), `look` the retraction look.
        static func detail(_ line: String) -> (pull: Double, vis: Double, mode: String, look: String, p: Double) {
            func text(_ key: String) -> String {
                line.components(separatedBy: " ").first { $0.hasPrefix(key + "=") }.map { String($0.dropFirst(key.count + 1)) } ?? "?"
            }
            return (number("pull", in: line), number("vis", in: line), text("mode"), text("look"), number("p", in: line))
        }
    }

    private func pull(_ app: XCUIApplication, _ velocity: XCUIGestureVelocity, hold: TimeInterval) {
        let list = element(app, "refresh.list")
        let a = list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08))
        let b = list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.92))
        a.press(forDuration: 0.05, thenDragTo: b, withVelocity: velocity, thenHoldForDuration: hold)
    }

    private func readTrace(_ app: XCUIApplication, _ tag: String) -> Trace {
        app.buttons["Info"].tap()
        Thread.sleep(forTimeInterval: 0.5)
        let raw = element(app, "refresh.trace").value as? String ?? ""
        let t = Trace(lines: raw.components(separatedBy: "\n").filter { !$0.isEmpty })
        print("REFRESH \(path) trace \(tag) (\(t.lines.count) lines)\n" + t.lines.joined(separator: "\n"))
        return t
    }

    /// One pull at `velocity` on `section`, finger held `hold` seconds at the end (the 0.6 s action returns before the lift of
    /// a slow pull, after the lift of a fast one), then the trace once the refresher rests.
    private func tracedPull(_ section: String, _ velocity: XCUIGestureVelocity, hold: TimeInterval, tag: String) -> (Trace, XCUIApplication) {
        let app = launch(section)
        XCTAssertTrue(a11y(app).waitForExistence(timeout: 3))
        pull(app, velocity, hold: hold)
        XCTAssertTrue(waitFor(8, "Idle again") { mode(app) == "Idle" }, "\(tag): the refresher rests")
        Thread.sleep(forTimeInterval: 1.0)
        return (readTrace(app, tag), app)
    }

    /// The display must not depend on the speed of the pull: revealed in proportion to the pull, whole when the trigger fires,
    /// and still the refreshing look until the finger lifts (a slow pull outlives the 0.6 s action).
    private func assertTheWholeIndicatorShows(_ t: Trace, _ tag: String, indicator: Double = 60) {
        guard let trigger = t.index("fx top trigger") else { return XCTFail("\(tag): the pull never triggered") }
        guard let lift = t.index("ev top lift", after: trigger) else { return XCTFail("\(tag): no lift after the trigger") }
        // 1. Before the trigger the indicator is revealed in proportion to the pull: visible = min(pull, its thickness).
        for l in t.leaves(0..<trigger) where l.mode == "pulling" {
            XCTAssertEqual(l.vis, min(l.pull, indicator), accuracy: 1.0, "\(tag): revealed with the pull (pull \(l.pull))")
        }
        // 2. When the trigger fires it is whole and spinning.
        guard let spin = t.lines.indices.first(where: { $0 >= trigger && t.lines[$0].contains("rf leaf") && t.lines[$0].contains("mode=refreshing") }) else {
            return XCTFail("\(tag): the refreshing look never drew")
        }
        let atTrigger = Trace.leaf(t.lines[spin])
        XCTAssertEqual(atTrigger.vis, min(atTrigger.pull, indicator), accuracy: 1.0, "\(tag): whole when the trigger fires (pull \(atTrigger.pull))")
        XCTAssertGreaterThanOrEqual(atTrigger.vis, indicator - 1, "\(tag): the whole indicator, \(indicator) pt")
        // 3. Until the finger lifts it keeps the refreshing look (no fall back to the pull look under the finger).
        for l in t.leaves(trigger..<lift) {
            XCTAssertEqual(l.mode, "refreshing", "\(tag): still refreshing under the finger (pull \(l.pull))")
            XCTAssertGreaterThanOrEqual(l.vis, min(l.pull, indicator) - 1, "\(tag): still whole under the finger")
        }
    }

    /// The indicator goes back with the content (USER-s6, D39): from the effect that starts the retraction to the one that ends
    /// it, the leaf draws a visible thickness that only shrinks, over several frames, down to (almost) nothing, with the look
    /// that was asked for, while the edge reads `notRefreshing` and `dragPosition` only falls. Before this the leaf was removed on
    /// the frame the progress reset, while the content was still sliding back.
    private func assertTheIndicatorRetracts(_ t: Trace, look: String, _ tag: String) {
        guard let begin = t.lines.indices.first(where: { t.lines[$0].contains("fx top retract(") && !t.lines[$0].contains("retract(nil)") })
        else { return XCTFail("\(tag): the indicator never started to retract") }
        guard let end = t.index("fx top retract(nil)", after: begin) else { return XCTFail("\(tag): the retraction never ended") }
        // The leaf's last frame can land just after the engine saw the content at rest.
        let frames = t.lines[begin..<min(t.lines.count, end + 4)].filter { $0.contains("rf leaf") }.map(Trace.detail)
        let thickness = frames.map { Int($0.vis) }
        XCTAssertGreaterThanOrEqual(frames.count, 4, "\(tag): it thins out over several frames, not at once (\(thickness))")
        for f in frames {
            XCTAssertEqual(f.mode, "notRefreshing", "\(tag): custom views read an idle edge (pull \(f.pull))")
            XCTAssertEqual(f.look, look, "\(tag): the look it keeps (pull \(f.pull))")
        }
        for (a, c) in zip(frames, frames.dropFirst()) {
            XCTAssertLessThanOrEqual(c.vis, a.vis + 0.6, "\(tag): never grows back (\(thickness))")
            XCTAssertLessThanOrEqual(c.p, a.p + 0.11, "\(tag): dragPosition only falls (\(a.p) → \(c.p))")
        }
        XCTAssertLessThanOrEqual(frames.last?.vis ?? 99, 4, "\(tag): down to (almost) nothing before it goes (\(thickness))")
        let whole = frames.first?.vis ?? 0
        XCTAssertGreaterThanOrEqual(frames.filter { $0.vis > 1 && $0.vis < whole - 1 }.count, 3,
                                    "\(tag): seen thinner than whole on the way (\(thickness))")
    }

    func testASlowPullShowsTheWholeIndicatorUntilTheLift() {
        continueAfterFailure = true                              // every section reports, not only the first to fail
        for section in ["default", "custom", "system"] {
            let (t, app) = tracedPull(section, .slow, hold: 1.5, tag: "slow \(section)")
            assertTheWholeIndicatorShows(t, "slow \(section)")
            assertTheIndicatorRetracts(t, look: "spinner", "slow \(section)")
            let i = info(app, "slow \(section)")
            XCTAssertEqual(i.counters["refresh.actions"], 1, "slow \(section): one action per pull")
            XCTAssertEqual(i.counters["content.body"], 0)
            XCTAssertEqual(i.double("y"), 0, accuracy: 2, "slow \(section): back at rest")
            app.terminate()
        }
    }

    func testAFastPullShowsTheSameIndicator() {
        let (t, app) = tracedPull("default", .fast, hold: 0.3, tag: "fast default")
        assertTheWholeIndicatorShows(t, "fast default")
        assertTheIndicatorRetracts(t, look: "spinner", "fast default")
        XCTAssertEqual(info(app, "fast").counters["refresh.actions"], 1)
    }

    /// A release below the trigger: the ring / arrow goes back with the content instead of disappearing at the lift, and no
    /// action runs.
    func testAPullLetGoBelowTheTriggerRetractsWithTheContent() {
        continueAfterFailure = true
        for section in ["default", "system", "custom"] {
            let app = launch(section)
            XCTAssertTrue(a11y(app).waitForExistence(timeout: 3))
            drag(app, from: (0.5, 0.08), to: (0.5, 0.36), hold: 0.2)          // about 45 pt of pull, under the 100 pt trigger
            Thread.sleep(forTimeInterval: 1.5)
            let t = readTrace(app, "short \(section)")
            assertTheIndicatorRetracts(t, look: "pull", "short \(section)")
            let i = info(app, "short \(section)")
            XCTAssertEqual(i.counters["refresh.actions"], 0, "short \(section): below the trigger nothing runs")
            XCTAssertEqual(i.counters["content.body"], 0)
            XCTAssertEqual(i.double("y"), 0, accuracy: 2, "short \(section): back at rest")
            app.terminate()
        }
    }

    // MARK: a pull after a scroll (user report 2026-10-28: "Scrolling down -> up and then quickly inverting to pulling up -> down … causes the refresher view not to show")

    /// The user's gesture: a short drag toward the end released at rest, then a pull back down past the top, held 1.5 s. The
    /// pull ends below the list (the touch stays with the scroll view) so that the native one crosses its trigger too: on 27.0
    /// a pull to 0.98 of the list reached 60 pt of native overscroll after the scroll, with the same curve as from rest, and
    /// native triggers between 64 and 74 pt. Returns the system uptime once the finger is up.
    private func scrollThenPull(_ app: XCUIApplication) -> TimeInterval {
        drag(app, from: (0.5, 0.6), to: (0.5, 0.5), hold: 0.3)              // about 26 pt toward the end, no fling
        Thread.sleep(forTimeInterval: 1.0)
        drag(app, from: (0.5, 0.02), to: (0.5, 1.4), hold: 1.5)
        return ProcessInfo.processInfo.systemUptime
    }

    /// Native reference: SwiftUI's ScrollView with `.refreshable` starts the refresh while the finger still pulls (its spinner
    /// is on screen under the finger), whatever the touch before it did.
    func testNativeRefreshableAfterAScrollStartsUnderTheFinger() {
        let app = launch("native")
        let lifted = scrollThenPull(app)
        Thread.sleep(forTimeInterval: 2.0)
        let t = readTrace(app, "native")
        let starts = t.lines.filter { $0.contains("rf native action") }.map { Trace.number("t", in: $0) }
        let deepest = t.lines.filter { $0.contains("rf native pull=") }.map { Trace.number("pull", in: $0) }.max() ?? -1
        print("REFRESH native after a scroll: deepest pull before / around the trigger \(deepest) (iOS 18+ only), starts \(starts), lift \(lifted)")
        XCTAssertEqual(starts.count, 1, "native: one action for the pull")
        XCTAssertLessThan(starts.first ?? .infinity, lifted - 1.0, "native: the refresh began with the finger down (lift at \(lifted))")
    }

    /// Ours after the same gesture: drawn with the pull, whole and refreshing at the trigger, still under the finger. Before
    /// the fix the first touch's lift left the coordinator's lift mask set: the pull read as "not tracking", nothing was drawn
    /// and the action only started at the lift.
    func testAPullAfterAScrollShowsTheIndicator() {
        continueAfterFailure = true
        for section in ["default", "custom"] {
            let tag = "after a scroll \(section)"
            let app = launch(section)
            XCTAssertTrue(a11y(app).waitForExistence(timeout: 3))
            _ = scrollThenPull(app)
            XCTAssertTrue(waitFor(8, "Idle again") { mode(app) == "Idle" }, "\(tag): the refresher rests")
            Thread.sleep(forTimeInterval: 1.0)
            let t = readTrace(app, tag)
            if let trigger = t.index("fx top trigger") {
                let drawn = t.leaves(0..<trigger).filter { $0.mode == "pulling" && $0.vis > 1 }
                XCTAssertGreaterThanOrEqual(drawn.count, 3, "\(tag): drawn while the finger pulls, before the trigger")
            }
            assertTheWholeIndicatorShows(t, tag)
            let i = info(app, tag)
            XCTAssertEqual(i.counters["refresh.actions"], 1, "\(tag): one action per pull")
            XCTAssertEqual(i.counters["content.body"], 0, "\(tag): no content body")
            XCTAssertEqual(i.double("y"), 0, accuracy: 2, "\(tag): back at rest")
            app.terminate()
        }
    }

    /// Centred short content (`-ZTronRefreshSection shortCentred`, DBG-s12): a refresh holds the drawn content the hold away
    /// from rest at both edges, as SwiftUI's centred `ScrollView` does at the top (`nativeCentred`, 27.0: 60 pt for its
    /// 60 pt refresh inset). Before, the hold narrowed the space the content is centred in: 30 pt at the top, 90 at the bottom.
    /// Read from the content probe (`rf probe y=`): the last position before the hold clears against the final rest.
    func testCentredShortContentMovesByTheHoldAtBothEdges() {
        for (edge, from, to, sign) in [("top", 0.08, 0.92, 1.0), ("bottom", 0.92, 0.08, -1.0)] as [(String, CGFloat, CGFloat, Double)] {
            let app = launch("shortCentred")
            XCTAssertTrue(a11y(app, edge).waitForExistence(timeout: 3), "\(edge): the refresher's element exists")
            drag(app, from: (0.5, from), to: (0.5, to), hold: 0.0)
            XCTAssertTrue(waitFor(10, "Idle again") { mode(app, edge) == "Idle" }, "\(edge): the refresh ends")
            Thread.sleep(forTimeInterval: 1.5)
            let t = readTrace(app, "centred \(edge)")
            guard let clear = t.index("fx \(edge) clearHold(") else { XCTFail("\(edge): the hold never cleared"); continue }
            let ys = { (r: ArraySlice<String>) in r.filter { $0.contains("rf probe y=") }.map { Trace.number("y", in: $0) } }
            guard let held = ys(t.lines[..<clear]).last, let rest = ys(t.lines[clear...]).last else {
                XCTFail("\(edge): no probe positions"); continue
            }
            XCTAssertEqual((held - rest) * sign, 60, accuracy: 2, "\(edge): held \(held), rest \(rest)")
            app.terminate()
        }
    }

    // MARK: programmatic and accessibility

    func testBeginAndEndRefreshingRunNoActionAndHoldTheIndicator() {
        let app = launch("system")
        app.buttons["refresh.begin"].tap()
        XCTAssertTrue(waitFor(3, "Refreshing") { mode(app) == "Refreshing" })
        Thread.sleep(forTimeInterval: 1.0)
        let held = info(app, "begin")
        XCTAssertEqual(held.counters["refresh.actions"], 0, "beginRefreshing runs no action (UIKit parity)")
        XCTAssertLessThan(held.double("y"), -30, "the indicator is revealed: the content holds below the top")
        app.buttons["refresh.end"].tap()
        XCTAssertTrue(waitFor(4, "Idle again") { mode(app) == "Idle" })
        Thread.sleep(forTimeInterval: 1.0)
        XCTAssertEqual(info(app, "end").double("y"), 0, accuracy: 2)
    }

    func testTheNamedAccessibilityElementsExist() {
        let app = launch("system")
        let e = a11y(app)
        XCTAssertTrue(e.waitForExistence(timeout: 3))
        XCTAssertEqual(e.label, "Refresh")
        XCTAssertEqual(e.value as? String, "Idle")
        XCTAssertFalse(a11y(app, "bottom").exists, "no load more without a bottom refresher")
    }
}
