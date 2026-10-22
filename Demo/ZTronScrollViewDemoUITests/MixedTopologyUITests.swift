import XCTest

/// DBG-s5 (D40, open item 12): `ZTronScrollView`s inside SwiftUI's own vertical `ScrollView` (`-ZTronScreen mixed`). Characterization
/// (like `SheetUITests`) with the few facts D47 keeps on purpose asserted per OS: a case passes when the harness worked and, for those,
/// when the attach rule held; what moved is printed as `MIXED ...` lines (grep the full log). Four slow drags, one test (one launch) each: vertical over the horizontal ZTron carousel, horizontal over it, vertical
/// over the ZTron list, vertical over a native band. `page` is how far the native page scrolled (the carousel's accessibility frame
/// moved), `cx` / `ly` the carousel's x offset and the list's y offset. `ZS_PAN_MODE=simultaneous|adaptive|...` picks the pan attach
/// (`-ZTronPanGestureMode`), none = the OS default. Numbers: `docs/progress/DBG-s5.md`.
final class MixedTopologyUITests: XCTestCase {
    private var forced: Bool { ProcessInfo.processInfo.environment["ZS_DEMO_FORCED"] == "1" }
    private var mode: String? { ProcessInfo.processInfo.environment["ZS_PAN_MODE"] }

    override func setUp() { continueAfterFailure = false }

    private func readout(_ app: XCUIApplication) -> String {
        for _ in 0..<3 {
            app.buttons["Info"].tap()
            Thread.sleep(forTimeInterval: 0.4)
            if let s = app.staticTexts["mixedInfo"].value as? String, !s.isEmpty { return s }
        }
        return "cx=? ly=?"
    }

    private var osMajor: Int { ProcessInfo.processInfo.operatingSystemVersion.majorVersion }

    private func number(_ info: String, _ key: String) -> Int {
        Int(info.components(separatedBy: " ").first { $0.hasPrefix(key + "=") }.map { String($0.dropFirst(key.count + 1)) } ?? "") ?? Int.min
    }

    @discardableResult
    private func drag(_ label: String, over id: String, from start: CGVector = .zero, by delta: CGVector)
        -> (page: Int, cx: Int, ly: Int) {
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronScreen", "mixed"] + (forced ? ["-ZTronForceAllFallbacks"] : [])
            + (mode.map { ["-ZTronPanGestureMode", $0] } ?? [])
        app.launch()
        let carousel = app.descendants(matching: .any)["mixed.carousel"].firstMatch
        let target = app.descendants(matching: .any)[id].firstMatch
        XCTAssertTrue(carousel.waitForExistence(timeout: 8) && target.waitForExistence(timeout: 8), "the mixed page is up")
        let before = carousel.frame.minY
        let a = target.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).withOffset(start)
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(delta), withVelocity: .slow, thenHoldForDuration: 0.3)
        Thread.sleep(forTimeInterval: 1.0)
        let page = Int((before - carousel.frame.minY).rounded())
        let info = readout(app)
        print("MIXED \(UIDevice.current.systemVersion) \(forced ? "forced" : "preferred") mode=\(mode ?? "default") \(label): page=\(page) \(info)")
        return (page, number(info, "cx"), number(info, "ly"))
    }

    /// D47: a view without a vertical axis keeps the simultaneous attach on 17.x and 18.x, so the native page scrolls under a vertical drag that starts on
    /// the carousel (50 pt for a 60 pt drag). From 26 either attach blocks the page (open item 12, characterization only).
    func testVerticalDragOverTheCarousel() {
        let r = drag("vertical-on-carousel", over: "mixed.carousel", by: CGVector(dx: 0, dy: -60))
        if osMajor < 26 && (mode == nil || mode == "simultaneous") { XCTAssertGreaterThan(r.page, 20, "the page scrolls under a vertical drag over a horizontal carousel (it shares the drag)") }
    }

    func testHorizontalDragOverTheCarousel() {
        let r = drag("horizontal-on-carousel", over: "mixed.carousel", by: CGVector(dx: -80, dy: 0))
        XCTAssertGreaterThan(r.cx, 30, "the carousel follows a horizontal drag")
    }

    /// D47: a view with a vertical axis that shares its drags with no other scroller takes the drag that starts on it from iOS 18 (26 before), like a nested
    /// native `ScrollView`: the list scrolls and the page stays (it was page 50, list 0 on 18.x with the simultaneous attach). 17.x keeps the old numbers.
    func testVerticalDragOverTheList() {
        let r = drag("vertical-on-list", over: "mixed.list", by: CGVector(dx: 0, dy: -60))
        if osMajor >= 18 && mode == nil {
            XCTAssertGreaterThan(r.ly, 30, "the list scrolls under a vertical drag that starts on it")
            XCTAssertLessThan(r.page, 5, "and the page around it does not")
        }
    }

    /// SHEET-s3 (D47): a vertical ZTron list inside SwiftUI's own horizontal pager (`-ZTronMixedPager`): does a horizontal swipe that starts on the list
    /// turn the page? The attach decides: `.simultaneous` shares the swipe with the pager (17.x; 18.x before D47: tab 1), the exclusive pan starves it
    /// (26+ with either attach, 18.x since D47: tab 0). That is the cost of D47 for native pagers, recorded as a known limitation, not a contract.
    @discardableResult
    func swipeOverTheListInAPager() -> Int {
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronScreen", "mixed", "-ZTronMixedPager"] + (forced ? ["-ZTronForceAllFallbacks"] : [])
            + (mode.map { ["-ZTronPanGestureMode", $0] } ?? [])
        app.launch()
        let list = app.descendants(matching: .any)["mixed.list"].firstMatch
        XCTAssertTrue(list.waitForExistence(timeout: 8), "the pager page is up")
        let a = list.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: -240, dy: 0)), withVelocity: .slow, thenHoldForDuration: 0.3)
        Thread.sleep(forTimeInterval: 1.0)
        let info = readout(app)
        let tab = Int(info.components(separatedBy: " ").first { $0.hasPrefix("tab=") }.map { String($0.dropFirst(4)) } ?? "") ?? -1
        print("MIXED \(UIDevice.current.systemVersion) \(forced ? "forced" : "preferred") mode=\(mode ?? "default") horizontal-on-list-in-pager: \(info)")
        return tab
    }

    func testHorizontalSwipeOverAVerticalListInANativePager() {
        let tab = swipeOverTheListInAPager()
        if osMajor < 18 || mode == "simultaneous" {
            XCTAssertEqual(tab, 1, "the pager turns under a horizontal swipe that starts on a list that shares the drag")
        } else {
            XCTExpectFailure("an exclusive vertical pan starves the native horizontal pager (D47; 26+ with either attach)", strict: false) {
                XCTAssertEqual(tab, 1, "the pager turns")
            }
        }
    }

    /// SHEET-s3 (D47): the interactive back swipe of a navigation stack starts at the left edge, over a full-screen vertical ZTron list on the pushed
    /// screen. Printed (`MIXED ... edge-back: popped=`), not asserted until measured on every OS.
    @discardableResult
    func edgeBackSwipeOverAFullScreenList(native: Bool = false) -> Bool {
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronScreen", "mixed", native ? "-ZTronMixedNativeNav" : "-ZTronMixedNav"] + (forced ? ["-ZTronForceAllFallbacks"] : [])
            + (mode.map { ["-ZTronPanGestureMode", $0] } ?? [])
        app.launch()
        let push = app.descendants(matching: .any)["mixed.push"].firstMatch
        XCTAssertTrue(push.waitForExistence(timeout: 8), "the navigation root is up")
        push.tap()
        let list = app.descendants(matching: .any)["mixed.list"].firstMatch
        XCTAssertTrue(list.waitForExistence(timeout: 8), "the pushed screen is up")
        Thread.sleep(forTimeInterval: 1.0)
        // The pop recognizer is a screen-edge pan: it needs a touch that starts a few points inside the left edge and some speed.
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.5))
        from.press(forDuration: 0.02, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)), withVelocity: .fast, thenHoldForDuration: 0)
        Thread.sleep(forTimeInterval: 1.0)
        let popped = push.waitForExistence(timeout: 3) && push.isHittable
        print("MIXED \(UIDevice.current.systemVersion) \(forced ? "forced" : "preferred") mode=\(mode ?? "default") edge-back\(native ? "-native" : ""): popped=\(popped)")
        return popped
    }

    func testEdgeBackSwipeOverAFullScreenVerticalList() { edgeBackSwipeOverAFullScreenList() }

    /// The baseline of the test above: SwiftUI's own `ScrollView` on the pushed screen (does the harness pop at all?).
    func testEdgeBackSwipeOverANativeScrollView() { edgeBackSwipeOverAFullScreenList(native: true) }

    /// The oracle: a drag that starts on a native band (above the carousel) scrolls the page, on every OS and attach.
    func testVerticalDragOverANativeBand() {
        let page = drag("vertical-on-native-band", over: "mixed.carousel", from: CGVector(dx: 0, dy: -90), by: CGVector(dx: 0, dy: -60)).page
        XCTAssertGreaterThan(page, 20, "the page scrolls under a drag that starts on a native band (the harness works)")
    }
}
