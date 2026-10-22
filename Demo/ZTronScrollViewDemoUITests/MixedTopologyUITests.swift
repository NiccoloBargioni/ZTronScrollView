import XCTest

/// DBG-s5 (D40, open item 12): `ZTronScrollView`s inside SwiftUI's own vertical `ScrollView` (`-ZTronScreen mixed`). Characterization,
/// not a contract (like `SheetUITests`): a case passes when the harness worked; what moved is printed as `MIXED ...` lines (grep the
/// full log). Four slow drags, one test (one launch) each: vertical over the horizontal ZTron carousel, horizontal over it, vertical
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

    @discardableResult
    private func drag(_ label: String, over id: String, from start: CGVector = .zero, by delta: CGVector) -> Int {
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
        print("MIXED \(UIDevice.current.systemVersion) \(forced ? "forced" : "preferred") mode=\(mode ?? "default") \(label): page=\(page) \(readout(app))")
        return page
    }

    func testVerticalDragOverTheCarousel() { drag("vertical-on-carousel", over: "mixed.carousel", by: CGVector(dx: 0, dy: -60)) }

    func testHorizontalDragOverTheCarousel() { drag("horizontal-on-carousel", over: "mixed.carousel", by: CGVector(dx: -80, dy: 0)) }

    func testVerticalDragOverTheList() { drag("vertical-on-list", over: "mixed.list", by: CGVector(dx: 0, dy: -60)) }

    /// SHEET-s3 (D47): a vertical ZTron list inside SwiftUI's own horizontal pager (`-ZTronMixedPager`): does a horizontal swipe that starts on the list
    /// turn the page? Printed (`MIXED ... tab=`), not asserted: the attach decides (`.simultaneous` shares the swipe with the pager, `.gesture` starves it).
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

    func testHorizontalSwipeOverAVerticalListInANativePager() { swipeOverTheListInAPager() }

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
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5))
        from.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.5)), withVelocity: .slow, thenHoldForDuration: 0.1)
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
        let page = drag("vertical-on-native-band", over: "mixed.carousel", from: CGVector(dx: 0, dy: -90), by: CGVector(dx: 0, dy: -60))
        XCTAssertGreaterThan(page, 20, "the page scrolls under a drag that starts on a native band (the harness works)")
    }
}
