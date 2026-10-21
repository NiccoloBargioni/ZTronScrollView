import XCTest

/// SHEET-s3 (D47): `EnvironmentValues.isPresented` in the contexts a bottom sheet can live in (`-ZTronScreen presentation`). Characterization: the values are
/// printed as `PRES ... tag: isPresented=` lines (grep the full log); the test passes when each context came up.
final class PresentationUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func value(_ app: XCUIApplication, _ tag: String) -> String {
        let label = app.descendants(matching: .any)["pres.\(tag)"].firstMatch
        XCTAssertTrue(label.waitForExistence(timeout: 8), "\(tag) is up")
        return label.label
    }

    func testIsPresentedInEachContext() {
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronScreen", "presentation"]
        app.launch()
        let os = UIDevice.current.systemVersion
        print("PRES \(os) \(value(app, "root"))")
        print("PRES \(os) \(value(app, "tabPage"))")
        app.buttons["pres.push"].tap()
        print("PRES \(os) \(value(app, "push"))")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["pres.sheet"].tap()
        print("PRES \(os) \(value(app, "sheet"))")
        app.swipeDown(velocity: .fast)
        Thread.sleep(forTimeInterval: 1.0)
        app.buttons["pres.sheetNav"].tap()
        print("PRES \(os) \(value(app, "sheetNavRoot"))")
        print("PRES \(os) \(value(app, "sheetTabPage"))")
        app.buttons["pres.sheetNavPush"].tap()
        print("PRES \(os) \(value(app, "sheetNavPush"))")
    }

    func testIsPresentedInCoverAndPopover() {
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronScreen", "presentation"]
        app.launch()
        let os = UIDevice.current.systemVersion
        app.buttons["pres.cover"].tap()
        print("PRES \(os) \(value(app, "cover"))")
        app.buttons["Close"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        app.buttons["pres.popover"].tap()
        print("PRES \(os) \(value(app, "popover"))")
    }
}
