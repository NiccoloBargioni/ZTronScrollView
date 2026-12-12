import XCTest

/// D108: the default path is unchanged. For `.bounce`, `.collapse` and `.collapse(rest: .anywhere)` the short-content
/// page's scroller (header and rows, not the controls, which gained a segment) is saved as a PNG at rest, after a drag up
/// of 100 pt, after `Bottom` and after `Top`, with the S4 counters printed; the run is repeated on the previous tree and
/// the PNGs compared byte for byte (0 px). `TEST_RUNNER_ZS_SHOT_DIR` = the output folder (a label per tree).
final class D108DefaultPathUITests: XCTestCase {
    func testSnapshots() throws {
        let dir = ProcessInfo.processInfo.environment["ZS_SHOT_DIR"] ?? ""
        try XCTSkipIf(dir.isEmpty, "ZS_SHOT_DIR not set")
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        for opt in ["bounce", "collapse", "anywhere", "none"] {
            let app = XCUIApplication()
            app.launchArguments = ["-ZTronScreen", "shortContent", "-ZTronShortScroll", opt == "none" ? "bounce" : opt,
                                   "-ZTronShortRows", "2", "-ZTronShortFitting", "follows", "-ZTronShortPosition", "1"]
                + (opt == "none" ? ["-ZTronShortNoHeader", "1"] : [])
            app.launch()
            XCTAssertTrue(app.buttons["Reset"].waitForExistence(timeout: 20))
            app.buttons["Reset"].tap()
            Thread.sleep(forTimeInterval: 1.5)
            let scroller = app.descendants(matching: .any)["short.scroller"].firstMatch
            func shot(_ step: String) {
                Thread.sleep(forTimeInterval: 1.5)
                let png = scroller.screenshot().pngRepresentation
                try? png.write(to: URL(fileURLWithPath: "\(dir)/\(opt)-\(step).png"))
                app.buttons["Info"].tap()
                Thread.sleep(forTimeInterval: 0.4)
                var c: [String] = []
                for k in ["content.body", "header.builder", "header.frame", "refresh.actions", "header.measure"] {
                    c.append("\(k)=\(app.staticTexts["counter.\(k)"].value as? String ?? "?")")
                }
                print("D108SHOT \(opt) \(step) bytes \(png.count) \(c.joined(separator: " "))")
            }
            shot("rest")
            let start = scroller.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -110)),
                        withVelocity: XCUIGestureVelocity(rawValue: 300), thenHoldForDuration: 0.3)
            shot("drag100")
            app.buttons["short.bottom"].tap()
            shot("bottom")
            app.buttons["short.top"].tap()
            shot("top")
            app.terminate()
        }
    }
}
