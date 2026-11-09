import XCTest

/// M8-6 (design M8 §7, open question Q4): swipe actions and reorder, SwiftUI's own (`List`; on 27+ also a native
/// `ScrollView` and the native modifiers inside a `ZTronScrollView`) beside ours. Each probe prints one `SR` line: what a
/// partial swipe reveals (the action buttons' frames), whether a full swipe fires the first action, and what a long press +
/// drag does to the order.
final class SwipeReorderUITests: XCTestCase {
    private var forced: Bool { ProcessInfo.processInfo.environment["ZS_DEMO_FORCED"] == "1" }
    private var osTag: String {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        return "\(v.majorVersion).\(v.minorVersion)"
    }

    override func setUp() { continueAfterFailure = true }

    private func launch(_ mode: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronScreen", "swipeReorder", "-ZTronSRMode", mode] + (forced ? ["-ZTronForceAllFallbacks"] : [])
        app.launch()
        XCTAssertTrue(app.buttons["sr.snapshot"].waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1)
        return app
    }

    private func info(_ app: XCUIApplication) -> String {
        app.buttons["sr.snapshot"].tap()
        Thread.sleep(forTimeInterval: 0.3)
        return app.descendants(matching: .any)["sr.info"].firstMatch.value as? String ?? "?"
    }

    private func frames(_ app: XCUIApplication) -> String {
        ["Delete", "Flag"].map { name in
            let b = app.buttons[name].firstMatch
            return b.exists ? "\(name)=\(Int(b.frame.minX))..\(Int(b.frame.maxX))x\(Int(b.frame.minY))..\(Int(b.frame.maxY))" : "\(name)=none"
        }.joined(separator: " ")
    }

    private func row(_ app: XCUIApplication, _ i: Int) -> XCUIElement { app.descendants(matching: .any)["sr.row.\(i)"].firstMatch }

    private func drag(_ e: XCUIElement, from: CGFloat, to: CGFloat, hold: TimeInterval = 0.05, dy: CGFloat = 0) {
        let a = e.coordinate(withNormalizedOffset: CGVector(dx: from, dy: 0.5))
        let b = e.coordinate(withNormalizedOffset: CGVector(dx: to, dy: 0.5 + dy))
        a.press(forDuration: hold, thenDragTo: b, withVelocity: .slow, thenHoldForDuration: 0.1)
    }

    func probe(_ mode: String) throws {
        let app = launch(mode)
        guard row(app, 3).waitForExistence(timeout: 5) else { print("SR os=\(osTag) mode=\(mode) NO ROWS"); return }
        let r = row(app, 3).frame
        drag(row(app, 3), from: 0.85, to: 0.55)
        Thread.sleep(forTimeInterval: 0.8)
        print("SR os=\(osTag) mode=\(mode) row=\(Int(r.minX))..\(Int(r.maxX)) partial30%: \(frames(app)) | \(info(app))")
        // What a tap on the revealed area performs: near the edge (the first action) and just inside the reveal.
        let origin = app.coordinate(withNormalizedOffset: .zero)
        origin.withOffset(CGVector(dx: r.minX + 0.97 * r.width, dy: r.midY)).tap()
        Thread.sleep(forTimeInterval: 0.8)
        print("SR os=\(osTag) mode=\(mode) tapEdge: \(info(app))")
        app.buttons["sr.reset"].tap()
        drag(row(app, 3), from: 0.85, to: 0.55)
        Thread.sleep(forTimeInterval: 0.8)
        origin.withOffset(CGVector(dx: r.minX + 0.66 * r.width, dy: r.midY)).tap()
        Thread.sleep(forTimeInterval: 0.8)
        print("SR os=\(osTag) mode=\(mode) tapInner: \(info(app))")
        origin.withOffset(CGVector(dx: r.minX + 0.2 * r.width, dy: r.midY)).tap()
        Thread.sleep(forTimeInterval: 0.8)
        app.buttons["sr.reset"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        drag(row(app, 3), from: 0.85, to: 0.35)
        Thread.sleep(forTimeInterval: 0.8)
        print("SR os=\(osTag) mode=\(mode) partial50%: \(frames(app)) | \(info(app))")
        app.buttons["sr.reset"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        drag(row(app, 4), from: 0.95, to: 0.02)
        Thread.sleep(forTimeInterval: 1.0)
        print("SR os=\(osTag) mode=\(mode) full: \(frames(app)) | \(info(app))")
        app.buttons["sr.reset"].tap()
        Thread.sleep(forTimeInterval: 0.8)
        drag(row(app, 3), from: 0.85, to: 0.35)
        Thread.sleep(forTimeInterval: 0.5)
        let a = row(app, 7).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: -150)), withVelocity: .slow, thenHoldForDuration: 0.1)
        Thread.sleep(forTimeInterval: 1.0)
        print("SR os=\(osTag) mode=\(mode) openThenScroll: \(frames(app)) | \(info(app))")
        app.terminate()
        let app2 = launch(mode)
        drag(row(app2, 1), from: 0.5, to: 0.5, hold: 1.2, dy: 3.6)
        Thread.sleep(forTimeInterval: 1.0)
        print("SR os=\(osTag) mode=\(mode) reorder: \(info(app2))")
    }

    func testProbeList() throws { try probe("list") }
    func testProbeOurs() throws { try probe("ours") }
    func testProbeNativeScroll() throws {
        try XCTSkipIf(ProcessInfo.processInfo.operatingSystemVersion.majorVersion < 27, "27+")
        try probe("nativeScroll")
    }
    func testProbeZTronNative() throws {
        try XCTSkipIf(ProcessInfo.processInfo.operatingSystemVersion.majorVersion < 27, "27+")
        try probe("ztronNative")
    }
}
