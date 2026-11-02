import XCTest

/// SHEET-s4 (docs/design/SHEET-parity.md): one case list for D74's parity evaluation, run per lane on the variant in
/// `ZS_SP_VARIANT` (`native`, `ours`, or an option of `SheetParityProbes.swift`: `maskTop`, `uikitPan`, `proxy`) with extra
/// launch args from `ZS_SP_ARGS` (space-separated, e.g. `-ZTronSheetProxyHost window`); `ZS_DEMO_PANMODE` forwards the DEBUG
/// attach switch (option (b)). Characterization, not a contract: a case passes when the harness worked; what moved is printed
/// as one `SHEETP` line per case (`scripts/sheet-parity-table.py` tabulates them). Ours runs with
/// `defaultScrollAnchor(.top, for: .sizeChanges)` unless `ZS_SP_ANCHOR=0`, so the 18.x presentation transient (D46 (b)) does not
/// start the medium cases at 169.
final class SheetParityUITests: XCTestCase {
    private var env: [String: String] { ProcessInfo.processInfo.environment }
    private var variant: String { env["ZS_SP_VARIANT"].flatMap { $0.isEmpty ? nil : $0 } ?? "ours" }
    private var extra: [String] { (env["ZS_SP_ARGS"] ?? "").split(separator: " ").map(String.init) }
    private var forced: Bool { env["ZS_DEMO_FORCED"] == "1" }
    private var uikit: Bool { env["ZS_DEMO_UIKIT"] == "1" }

    override func setUp() { continueAfterFailure = false }

    // MARK: harness

    private struct Setup {
        var detents = "medium,large"
        var start = "medium"
        var interaction = "default"
        var noDismiss = false
        var content = "rows"
        var inline = false
        var refreshable = false
        var presentation = "sheet"
    }

    private func launch(_ s: Setup) throws -> XCUIApplication {
        let app = XCUIApplication()
        var args = ["-ZTronScreen", "sheet", "-ZTronSheetDetents", s.detents, "-ZTronSheetStart", s.start,
                    "-ZTronSheetInteraction", s.interaction, "-ZTronSheetContent", s.content]
        switch variant {
        case "native": args.append("-ZTronSheetNative")
        case "ours": break
        default: args += ["-ZTronSheetOption", variant]
        }
        if variant != "native", env["ZS_SP_ANCHOR"] != "0" { args.append("-ZTronSheetAnchorTop") }
        if s.noDismiss { args.append("-ZTronSheetNoDismiss") }
        if s.inline { args.append("-ZTronSheetInline") }
        if s.refreshable { args.append("-ZTronSheetRefreshable") }
        if s.presentation != "sheet" { args += ["-ZTronSheetPresent", s.presentation] }
        if forced { args.append("-ZTronForceAllFallbacks") }
        if uikit { args.append("-ZTronForceUIKitObserver") }
        if let mode = env["ZS_DEMO_PANMODE"], !mode.isEmpty { args += ["-ZTronPanGestureMode", mode] }
        args += extra
        app.launchArguments = args
        app.launch()
        if !s.inline { app.buttons["sheet.present"].tap() }
        XCTAssertTrue(app.buttons["sheet.snapshot"].waitForExistence(timeout: 10), "the sheet content appeared")
        Thread.sleep(forTimeInterval: 1.5)
        return app
    }

    private var osTag: String {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        return "\(v.majorVersion).\(v.minorVersion)"
    }

    private var variantTag: String {
        var t = variant
        if !extra.isEmpty { t += "[" + extra.joined(separator: "_") + "]" }
        if let mode = env["ZS_DEMO_PANMODE"], !mode.isEmpty { t += "{pan=\(mode)}" }
        if forced { t += "{forced}" }
        if uikit { t += "{uikit}" }
        if variant != "native", env["ZS_SP_ANCHOR"] == "0" { t += "{noAnchor}" }
        return t
    }

    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    /// Reads the readout (from the sheet if it is still up, else from the presenting screen) and prints one `SHEETP` line.
    private func evidence(_ app: XCUIApplication, _ tag: String, wait: TimeInterval = 1.5) {
        Thread.sleep(forTimeInterval: wait)
        var raw = ""
        var xcui = ""
        if app.buttons["sheet.snapshot"].exists {
            let sc = element(app, "sheet.scroller").frame
            xcui = "xcui scrollerY=\(Int(sc.minY)) scrollerH=\(Int(sc.height))"
            app.buttons["sheet.snapshot"].tap()
            Thread.sleep(forTimeInterval: 0.3)
            raw = element(app, "sheet.info").value as? String ?? ""
        } else {
            XCTAssertTrue(app.buttons["sheet.present"].waitForExistence(timeout: 5), "the presenting screen is back")
            app.buttons["sheet.baseSnapshot"].tap()
            Thread.sleep(forTimeInterval: 0.3)
            raw = element(app, "sheet.baseInfo").value as? String ?? ""
            xcui = "xcui sheet-gone"
        }
        print("SHEETP os=\(osTag) v=\(variantTag) case=\(tag) | \(raw) | \(xcui)")
        XCTAssertFalse(raw.isEmpty, "the readout parsed")
    }

    private func resetProbe(_ app: XCUIApplication) {
        app.buttons["sheet.reset"].tap()
        Thread.sleep(forTimeInterval: 0.4)
    }

    private func tapButton(_ app: XCUIApplication, _ id: String) {
        app.buttons[id].tap()
        Thread.sleep(forTimeInterval: 0.6)
    }

    private func point(_ app: XCUIApplication, _ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
    }

    /// A vertical drag inside the scroller: `dy` > 0 drags the finger down from near its top, < 0 up from near its bottom.
    /// `flick` lifts at speed, otherwise the finger holds still for 0.3 s before lifting. A navigation bar over the scroller
    /// (SwiftUI's `ScrollView` extends under it, ours starts below it) moves the start below the bar, so both start on content.
    private func drag(_ app: XCUIApplication, dy: CGFloat, flick: Bool = false) {
        let f = element(app, "sheet.scroller").frame
        let x = f.minX + f.width * 0.5
        var top = f.minY
        let bar = app.navigationBars.firstMatch
        if bar.exists, bar.frame.maxY > top, bar.frame.minY < f.maxY { top = bar.frame.maxY }
        let startY = dy > 0 ? top + 24 : f.maxY - 60
        point(app, x, startY).press(forDuration: 0.05, thenDragTo: point(app, x, startY + dy),
                                    withVelocity: flick ? .fast : .slow, thenHoldForDuration: flick ? 0 : 0.3)
    }

    /// A horizontal swipe across the middle of the scroller, right to left (the next page).
    private func swipeLeft(_ app: XCUIApplication) {
        let f = element(app, "sheet.scroller").frame
        let y = f.minY + min(160, f.height * 0.4)
        point(app, f.maxX - 60, y).press(forDuration: 0.05, thenDragTo: point(app, f.maxX - 60 - 240, y),
                                         withVelocity: .default, thenHoldForDuration: 0)
    }

    private func run(_ tag: String, _ setup: Setup, mid: String? = nil, _ gesture: (XCUIApplication) -> Void) throws {
        let app = try launch(setup)
        if let mid { tapButton(app, mid) }
        resetProbe(app)
        gesture(app)
        evidence(app, tag)
    }

    // MARK: top edge, drag down (the sheet's in native)

    func testA1_mediumTopDown() throws { try run("A1", Setup()) { drag($0, dy: 250) } }
    func testA2_mediumTopFlickDown() throws { try run("A2", Setup()) { drag($0, dy: 250, flick: true) } }
    func testA3_largeTopDown() throws { try run("A3", Setup(start: "large")) { drag($0, dy: 250) } }
    func testA4_largeOnlyTopDown() throws { try run("A4", Setup(detents: "large", start: "large")) { drag($0, dy: 250) } }
    func testE1_mediumNoDismissDown() throws { try run("E1", Setup(noDismiss: true)) { drag($0, dy: 300) } }
    func testE2_largeOnlyNoDismissDown() throws {
        try run("E2", Setup(detents: "large", start: "large", noDismiss: true)) { drag($0, dy: 250) }
    }

    // MARK: scrolled content

    func testB1_largeScrolledDown() throws { try run("B1", Setup(start: "large"), mid: "sheet.mid") { drag($0, dy: 150) } }
    func testB2_largeScrolledUp() throws { try run("B2", Setup(start: "large"), mid: "sheet.mid") { drag($0, dy: -150) } }
    func testB3_largeScrolledFlickDown() throws {
        try run("B3", Setup(start: "large"), mid: "sheet.mid") { drag($0, dy: 300, flick: true) }
    }
    func testM1_mediumScrolledDown() throws { try run("M1", Setup(), mid: "sheet.mid") { drag($0, dy: 150) } }
    func testM2_mediumScrolledUp() throws { try run("M2", Setup(), mid: "sheet.mid") { drag($0, dy: -150) } }
    func testD1_largeScrolledDownPastTheTop() throws {
        try run("D1", Setup(start: "large"), mid: "sheet.mid") { drag($0, dy: 700) }
    }
    func testD2_largeNearTopOneLongDrag() throws {
        try run("D2", Setup(start: "large"), mid: "sheet.near") { drag($0, dy: 520) }
    }

    // MARK: top edge, drag up

    func testC1_mediumTopUp() throws { try run("C1", Setup()) { drag($0, dy: -250) } }
    func testC2_mediumTopUpScrolls() throws { try run("C2", Setup(interaction: "scrolls")) { drag($0, dy: -250) } }
    func testC4_mediumTopLongUp() throws { try run("C4", Setup()) { drag($0, dy: -520) } }
    func testC5_largeTopUp() throws { try run("C5", Setup(start: "large")) { drag($0, dy: -250) } }

    // MARK: a navigation stack inside the sheet

    func testN1_navMediumTopDown() throws { try run("N1", Setup(content: "nav")) { drag($0, dy: 250) } }
    func testN2_navLargeScrolledDown() throws {
        try run("N2", Setup(start: "large", content: "nav"), mid: "sheet.mid") { drag($0, dy: 150) }
    }
    func testN3_navMediumTopUp() throws { try run("N3", Setup(content: "nav")) { drag($0, dy: -250) } }

    // MARK: a TabView page pager, in the sheet and inline (target 2)

    func testP1_pagerInSheetSwipe() throws { try run("P1", Setup(start: "large", content: "pager")) { swipeLeft($0) } }
    func testP2_pagerInSheetMediumTopUp() throws { try run("P2", Setup(content: "pager")) { drag($0, dy: -250) } }
    func testP3_pagerInSheetScrolledDown() throws {
        try run("P3", Setup(start: "large", content: "pager"), mid: "sheet.mid") { drag($0, dy: 150) }
    }
    func testI1_pagerInlineSwipe() throws { try run("I1", Setup(content: "pager", inline: true)) { swipeLeft($0) } }
    func testI2_pagerInlineUp() throws { try run("I2", Setup(content: "pager", inline: true)) { drag($0, dy: -200) } }

    // MARK: refresher (target 3) and other presentations (detection rows)

    func testR1_refreshableMediumTopDown() throws { try run("R1", Setup(refreshable: true)) { drag($0, dy: 250) } }
    func testR2_refreshableLargeTopDown() throws { try run("R2", Setup(start: "large", refreshable: true)) { drag($0, dy: 250) } }
    func testX1_fullScreenCoverTopDown() throws { try run("X1", Setup(presentation: "cover")) { drag($0, dy: 250) } }
    func testX2_popoverTopDown() throws { try run("X2", Setup(presentation: "popover")) { drag($0, dy: 250) } }
    func testX3_popoverAtRest() throws { try run("X3", Setup(presentation: "popover")) { _ in } }
}
