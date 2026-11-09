import XCTest

/// M8-7 (design M8 §7): system chrome over a `ZTronScrollView` beside a native `ScrollView` (`ChromeScreen`). Each test
/// prints a `CHROME` line per mode: the navigation bar's height (large-title collapse) and the tab bar's frame
/// (`tabBarMinimizeBehavior`, 26+) at rest, scrolled and back at the top, plus the `onZTronScrollChromeChange` hooks.
/// The hooks are asserted for both modes; the bars are measured, ours beside native.
final class ChromeUITests: XCTestCase {
    private var osTag: String {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        return "\(v.majorVersion).\(v.minorVersion)"
    }

    override func setUp() { continueAfterFailure = true }

    private func launch(_ mode: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronScreen", "chrome", "-ZTronChromeMode", mode]
        app.launch()
        XCTAssertTrue(app.buttons["chrome.snapshot"].waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1)
        return app
    }

    private func info(_ app: XCUIApplication) -> String {
        app.buttons["chrome.snapshot"].tap()
        Thread.sleep(forTimeInterval: 0.3)
        return app.descendants(matching: .any)["chrome.info"].firstMatch.value as? String ?? "?"
    }

    private func bars(_ app: XCUIApplication) -> String {
        let nav = app.navigationBars.firstMatch.frame, tab = app.tabBars.firstMatch
        let t = tab.exists ? "\(Int(tab.frame.minX))..\(Int(tab.frame.maxX))x\(Int(tab.frame.minY))..\(Int(tab.frame.maxY))" : "none"
        return "nav=\(Int(nav.minY))..\(Int(nav.maxY)) tab=\(t)"
    }

    private func scroll(_ app: XCUIApplication, dy: CGFloat) {
        // From the screen's middle: our rows' accessibility frames do not follow the render-time offset.
        let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: dy)), withVelocity: .slow, thenHoldForDuration: 0.3)
        Thread.sleep(forTimeInterval: 1.2)
    }

    func probe(_ mode: String) {
        let app = launch(mode)
        let rest = bars(app), i0 = info(app)
        scroll(app, dy: -60)
        let small = bars(app), i1 = info(app)
        scroll(app, dy: -300)
        let far = bars(app), i2 = info(app)
        scroll(app, dy: 80)
        let back = info(app)
        // The status-bar tap: UIKit scrolls the window's scroll-to-top scroll view (ours has none: matrix gap).
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.01)).tap()
        Thread.sleep(forTimeInterval: 1.5)
        let status = bars(app), iS = info(app)
        scroll(app, dy: -300)
        app.buttons["chrome.top"].tap()
        Thread.sleep(forTimeInterval: 1.2)
        let top = bars(app), i3 = info(app)
        print("CHROME os=\(osTag) mode=\(mode) rest: \(rest) | \(i0)")
        print("CHROME os=\(osTag) mode=\(mode) scrolled60: \(small) | \(i1)")
        print("CHROME os=\(osTag) mode=\(mode) scrolled360: \(far) | \(i2)")
        print("CHROME os=\(osTag) mode=\(mode) back80: \(back)")
        print("CHROME os=\(osTag) mode=\(mode) statusTap: \(status) | \(iS)")
        print("CHROME os=\(osTag) mode=\(mode) top: \(top) | \(i3)")
        // The hook reads a native `ScrollView` through `onScrollGeometryChange` (18+); `chrome.top` drives our state only.
        guard mode == "ours" || ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 18 else { return }
        XCTAssertTrue(i0.contains("atTop=true"), i0)
        XCTAssertTrue(i2.contains("atTop=false") && i2.contains("dir=down"), i2)
        XCTAssertTrue(back.contains("dir=up"), back)
        if mode == "ours" { XCTAssertTrue(i3.contains("atTop=true"), i3) }
    }

    func testChromeNative() { probe("native") }
    func testChromeOurs() { probe("ours") }
}
