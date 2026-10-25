import XCTest

/// TEMPORARY seam-mechanics probe (probe branch only): rotation + app-driven resize on `-ZTronScreen seam`; the app
/// writes its event log to Documents/seam-<tag>.tsv (read from the host with `simctl get_app_container`).
final class SeamProbeUITests: XCTestCase {
    private var forced: Bool { ProcessInfo.processInfo.environment["ZS_DEMO_FORCED"] == "1" }

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() { XCUIDevice.shared.orientation = .portrait }

    private func run(_ size: String, _ mode: String) {
        let tag = "\(forced ? "forced" : "preferred")-\(size)-\(mode)"
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronScreen", "seam", "-ZTronHeaderSize", size, "-ZTronSeamMode", mode, "-SeamTag", tag]
            + (forced ? ["-ZTronForceAllFallbacks"] : [])
        app.launch()
        Thread.sleep(forTimeInterval: 2.5)
        app.buttons["seam.mark"].tap()
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 3.0)
        app.buttons["seam.mark"].tap()
        XCUIDevice.shared.orientation = .portrait
        Thread.sleep(forTimeInterval: 3.0)
        app.buttons["seam.resize"].tap()
        Thread.sleep(forTimeInterval: 3.0)
        app.buttons["seam.resize"].tap()
        Thread.sleep(forTimeInterval: 3.0)
        app.buttons["seam.inset"].tap()
        Thread.sleep(forTimeInterval: 3.0)
        app.buttons["seam.inset"].tap()
        Thread.sleep(forTimeInterval: 3.0)
        app.buttons["seam.dump"].tap()
        Thread.sleep(forTimeInterval: 0.5)
        let done = app.staticTexts["seam.done"]
        print("SEAM \(tag) \(done.exists ? done.label : "missing")")
        XCTAssertTrue(done.exists && done.label.hasPrefix("n="), "dumped: \(tag)")
    }

    func test01AspectBaseline() { run("aspect", "baseline") }
    func test02FixedBaseline() { run("fixed", "baseline") }
    func test03FitBaseline() { run("fit", "baseline") }
    func test04AspectAnimated() { run("aspect", "animated") }
    func test05FitAnimated() { run("fit", "animated") }
    func test06AspectMixed() { run("aspect", "mixed") }
    func test07AspectMixedBefore() { run("aspect", "mixedBefore") }
    func test08AspectSafeArea() { run("aspect", "safeArea") }
    func test09FixedSafeArea() { run("fixed", "safeArea") }
    func test10AspectLayout() { run("aspect", "layout") }
    func test11FitLayout() { run("fit", "layout") }
    func test12AspectReplay() { run("aspect", "replay") }
    func test13FixedReplay() { run("fixed", "replay") }
    func test14AspectLayoutReplay() { run("aspect", "layoutReplay") }
    func test15FitReplay() { run("fit", "replay") }
    func test16AspectMixedReplay() { run("aspect", "mixedReplay") }
    func test17AspectMixedReplayBefore() { run("aspect", "mixedReplayBefore") }
    func test18AspectLayoutModifiers() { run("aspect", "layoutModifiers") }
    func test19FitLayoutModifiers() { run("fit", "layoutModifiers") }
}
