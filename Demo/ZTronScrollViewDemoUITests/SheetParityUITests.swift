import XCTest

/// SHEET-s4 (docs/design/SHEET-parity.md): one case list for D74's parity evaluation, run per lane on the variant in
/// `ZS_SP_VARIANT` (`native`, `ours`, or an option of `SheetParityProbes.swift`: `maskTop`, `uikitPan`, `proxy`) with extra
/// launch args from `ZS_SP_ARGS` (space-separated, e.g. `-ZTronSheetProxyHost window`); `ZS_DEMO_PANMODE` forwards the DEBUG
/// attach switch (option (b)). Characterization, not a contract: a case passes when the harness worked; what moved is printed
/// as one `SHEETP` line per case (`scripts/sheet-parity-table.py` tabulates them). Ours runs with
/// `defaultScrollAnchor(.top, for: .sizeChanges)` unless `ZS_SP_ANCHOR=0`, so the 18.x presentation transient (D46 (b)) does not
/// start the medium cases at 169.
/// SHEET-s5: the harness both case lists share (no test methods of its own).
class SheetUIHarness: XCTestCase {
    var env: [String: String] { ProcessInfo.processInfo.environment }
    var variant: String { env["ZS_SP_VARIANT"].flatMap { $0.isEmpty ? nil : $0 } ?? "ours" }
    var extra: [String] { (env["ZS_SP_ARGS"] ?? "").split(separator: " ").map(String.init) }
    var forced: Bool { env["ZS_DEMO_FORCED"] == "1" }
    var uikit: Bool { env["ZS_DEMO_UIKIT"] == "1" }

    override func setUp() { continueAfterFailure = false }

    // MARK: harness

    struct Setup {
        var detents = "medium,large"
        var start = "medium"
        var interaction = "default"
        var noDismiss = false
        var content = "rows"
        var inline = false
        var refreshable = false
        var presentation = "sheet"
        /// SHEET-s5: extra launch arguments of the case (before `ZS_SP_ARGS`).
        var args: [String] = []
    }

    func launch(_ s: Setup) throws -> XCUIApplication {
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
        args += s.args
        args += extra
        app.launchArguments = args
        app.launchWithExtraArguments()
        if !s.inline { app.buttons["sheet.present"].tap() }
        XCTAssertTrue(app.buttons["sheet.snapshot"].waitForExistence(timeout: 10), "the sheet content appeared")
        Thread.sleep(forTimeInterval: 1.5)
        return app
    }

    var osTag: String {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        return "\(v.majorVersion).\(v.minorVersion)"
    }

    var variantTag: String {
        var t = variant
        if !extra.isEmpty { t += "[" + extra.joined(separator: "_") + "]" }
        if let mode = env["ZS_DEMO_PANMODE"], !mode.isEmpty { t += "{pan=\(mode)}" }
        if forced { t += "{forced}" }
        if uikit { t += "{uikit}" }
        if variant != "native", env["ZS_SP_ANCHOR"] == "0" { t += "{noAnchor}" }
        return t
    }

    func element(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    /// Reads the readout (from the sheet if it is still up, else from the presenting screen) and prints one `SHEETP` line.
    /// Returns the readout (HDRSHEET-s1's strict rows parse it).
    @discardableResult
    func evidence(_ app: XCUIApplication, _ tag: String, wait: TimeInterval = 1.5) -> String {
        Thread.sleep(forTimeInterval: wait)
        var raw = ""
        var xcui = ""
        if app.buttons["sheet.snapshot"].exists {
            // A pop (Q2) leaves the sheet up without the scroller.
            let scroller = element(app, "sheet.scroller")
            if scroller.exists {
                let sc = scroller.frame
                xcui = "xcui scrollerY=\(Int(sc.minY)) scrollerH=\(Int(sc.height))"
            } else {
                xcui = "xcui scroller-gone"
            }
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
        return raw
    }

    func resetProbe(_ app: XCUIApplication) {
        app.buttons["sheet.reset"].tap()
        Thread.sleep(forTimeInterval: 0.4)
    }

    func tapButton(_ app: XCUIApplication, _ id: String) {
        app.buttons[id].tap()
        Thread.sleep(forTimeInterval: 0.6)
    }

    func point(_ app: XCUIApplication, _ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
    }

    /// A vertical drag inside the scroller: `dy` > 0 drags the finger down from near its top, < 0 up from near its bottom.
    /// `flick` lifts at speed, otherwise the finger holds still for 0.3 s before lifting. A navigation bar over the scroller
    /// (SwiftUI's `ScrollView` extends under it, ours starts below it) moves the start below the bar, so both start on content.
    func drag(_ app: XCUIApplication, dy: CGFloat, flick: Bool = false) {
        let f = element(app, "sheet.scroller").frame
        let x = f.minX + f.width * 0.5
        var top = f.minY
        let bar = app.navigationBars.firstMatch
        if bar.exists, bar.frame.maxY > top, bar.frame.minY < f.maxY { top = bar.frame.maxY }
        let startY = dy > 0 ? top + 24 : f.maxY - 60
        point(app, x, startY).press(forDuration: 0.05, thenDragTo: point(app, x, startY + dy),
                                    withVelocity: flick ? .fast : .slow, thenHoldForDuration: flick ? 0 : 0.3)
    }

    /// SHEET-s5: a vertical drag from the strip between the sheet's top and the readout's buttons (no control, no scroller).
    func dragStrip(_ app: XCUIApplication, dy: CGFloat) {
        let b = app.buttons["sheet.snapshot"].frame
        let x = app.frame.midX, y = b.minY - 5
        point(app, x, y).press(forDuration: 0.05, thenDragTo: point(app, x, y + dy), withVelocity: .slow, thenHoldForDuration: 0.3)
    }

    /// A horizontal swipe across the middle of the scroller, right to left (the next page).
    func swipeLeft(_ app: XCUIApplication) {
        let f = element(app, "sheet.scroller").frame
        let y = f.minY + min(160, f.height * 0.4)
        point(app, f.maxX - 60, y).press(forDuration: 0.05, thenDragTo: point(app, f.maxX - 60 - 240, y),
                                         withVelocity: .default, thenHoldForDuration: 0)
    }

    func run(_ tag: String, _ setup: Setup, mid: String? = nil, _ gesture: (XCUIApplication) -> Void) throws {
        let app = try launch(setup)
        if let mid { tapButton(app, mid) }
        resetProbe(app)
        gesture(app)
        evidence(app, tag)
    }

    // MARK: SHEET-s5 primitives

    /// The frame of an element by identifier.
    func frame(_ app: XCUIApplication, _ id: String) -> CGRect {
        let e = element(app, id)
        XCTAssertTrue(e.waitForExistence(timeout: 5), "\(id) exists")
        return e.frame
    }

    /// A drag that starts at a unit point of an element (`ux`, `uy` in 0...1), or `fromMaxX` points left of its right edge.
    func dragOn(_ app: XCUIApplication, _ id: String, ux: CGFloat = 0.5, uy: CGFloat = 0.5, fromMaxX: CGFloat? = nil,
                dx: CGFloat = 0, dy: CGFloat = 0, flick: Bool = false) {
        let f = frame(app, id)
        let x = fromMaxX.map { f.maxX - $0 } ?? f.minX + f.width * ux, y = f.minY + f.height * uy
        point(app, x, y).press(forDuration: 0.05, thenDragTo: point(app, x + dx, y + dy),
                               withVelocity: flick ? .fast : .slow, thenHoldForDuration: flick ? 0 : 0.3)
    }

    func tapOn(_ app: XCUIApplication, _ id: String, ux: CGFloat = 0.5, fromMaxX: CGFloat? = nil) {
        let f = frame(app, id)
        let x = fromMaxX.map { f.maxX - $0 } ?? f.minX + f.width * ux
        point(app, x, f.midY).tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    /// An interactive pop: from the screen's left edge to the right.
    func edgeSwipe(_ app: XCUIApplication) {
        let f = frame(app, "sheet.scroller")
        let y = f.minY + f.height * 0.4
        point(app, 1, y).press(forDuration: 0.05, thenDragTo: point(app, 280, y), withVelocity: .default, thenHoldForDuration: 0)
    }

}

/// SHEET-s4's 30 cases (and SHEET-s5's P4 / P5).
final class SheetParityUITests: SheetUIHarness {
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
    /// SHEET-s5: a drag on the sheet's top strip (above the readout), so the app's detent binding is exercised.
    func testP4_pagerInSheetMediumStripUp() throws { try run("P4", Setup(content: "pager")) { dragStrip($0, dy: -250) } }
    func testP5_pagerInSheetLargeStripDown() throws { try run("P5", Setup(start: "large", content: "pager")) { dragStrip($0, dy: 200) } }
    /// SHEET-s5: which scroll view the sheet tracks in a pager (the content at the top, a drag down; scrolled, a drag down).
    func testP6_pagerInSheetLargeTopDown() throws { try run("P6", Setup(start: "large", content: "pager")) { drag($0, dy: 250) } }
    func testP7_pagerInSheetMediumTopDown() throws { try run("P7", Setup(content: "pager")) { drag($0, dy: 250) } }
    func testP8_pagerInSheetMediumScrolledDown() throws {
        try run("P8", Setup(content: "pager"), mid: "sheet.mid") { drag($0, dy: 150) }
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

/// SHEET-s5 (design §5 "Not covered", D87's S1): controls (K), nesting (G), zoom (Z), the scaling header (H), a pushed screen
/// (Q), an overlay above the viewport (O) and flick releases (F), each compared with SwiftUI's ScrollView in the same lane.
final class SheetRowsUITests: SheetUIHarness {
    private func controls(_ start: String = "large") -> Setup { Setup(start: start, content: "controls") }

    // MARK: controls in the sheet (D34 / D37 / D84)

    func testK1_sliderThumbRight() throws { try run("K1", controls()) { dragOn($0, "k.slider", dx: 100) } }
    func testK2_sliderThumbUp() throws { try run("K2", controls()) { dragOn($0, "k.slider", dy: -200) } }
    func testK3_sliderTrackUp() throws { try run("K3", controls()) { dragOn($0, "k.slider", ux: 0.06, dy: -200) } }
    func testK4_stepperTap() throws { try run("K4", controls()) { tapOn($0, "k.stepper", fromMaxX: 23) } }
    func testK5_stepperUp() throws { try run("K5", controls()) { dragOn($0, "k.stepper", fromMaxX: 23, dy: -200) } }
    func testK6_wheelPickerUp() throws { try run("K6", controls()) { dragOn($0, "k.wheel", dy: -60) } }
    func testK7_datePickerUp() throws { try run("K7", controls()) { dragOn($0, "k.date", dy: -60) } }
    func testK8_colorWellUp() throws { try run("K8", controls()) { dragOn($0, "k.color", fromMaxX: 20, dy: -200) } }
    func testK9_textFieldUp() throws { try run("K9", controls()) { dragOn($0, "k.text", dy: -200) } }
    func testK10_textFieldTapLarge() throws { try run("K10", controls()) { tapOn($0, "k.text") } }
    func testK11_textFieldTapMedium() throws { try run("K11", controls("medium")) { tapOn($0, "k.text") } }
    func testK12_buttonTap() throws { try run("K12", controls()) { tapOn($0, "k.button") } }
    func testK13_buttonUp() throws { try run("K13", controls()) { dragOn($0, "k.button", dy: -200) } }
    func testK14_buttonDownMedium() throws { try run("K14", controls("medium")) { dragOn($0, "k.button", dy: 250) } }
    func testK15_keyboardThenUp() throws {
        try run("K15", controls()) { app in
            tapOn(app, "k.text")
            dragOn(app, "sheet.scroller", uy: 0.4, dy: -200)
        }
    }
    func testK16_keyboardThenDown() throws {
        try run("K16", controls()) { app in
            tapOn(app, "k.text")
            dragOn(app, "sheet.scroller", uy: 0.15, dy: 150)
        }
    }

    // MARK: nesting (`-ZTronSheetNest` from the lane's ZS_SP_ARGS; the axis per case)

    private func nest(_ start: String = "large", _ axis: String = "v") -> Setup {
        Setup(start: start, content: "nest", args: ["-ZTronSheetNestAxis", axis])
    }
    func testG1_innerUp() throws { try run("G1", nest()) { dragOn($0, "sheet.inner", uy: 0.75, dy: -150) } }
    func testG2_innerDown() throws { try run("G2", nest()) { dragOn($0, "sheet.inner", uy: 0.25, dy: 150) } }
    func testG3_outerUp() throws { try run("G3", nest()) { drag($0, dy: -150) } }
    func testG4_innerUpMedium() throws { try run("G4", nest("medium")) { dragOn($0, "sheet.inner", uy: 0.75, dy: -150) } }
    func testG5_innerDownMedium() throws { try run("G5", nest("medium")) { dragOn($0, "sheet.inner", uy: 0.25, dy: 200) } }
    func testG6_innerSwipeLeftH() throws { try run("G6", nest("large", "h")) { dragOn($0, "sheet.inner", ux: 0.8, dx: -150) } }
    func testG7_innerUpH() throws { try run("G7", nest("large", "h")) { dragOn($0, "sheet.inner", uy: 0.75, dy: -150) } }
    func testG8_innerDownMediumH() throws { try run("G8", nest("medium", "h")) { dragOn($0, "sheet.inner", uy: 0.25, dy: 200) } }

    // MARK: zoom (ours only: SwiftUI's ScrollView does not zoom)

    private func zoom(_ start: String = "large") -> Setup { Setup(start: start, content: "zoom") }
    func testZ1_pinch() throws { try run("Z1", zoom()) { self.element($0, "sheet.scroller").pinch(withScale: 2, velocity: 1) } }
    func testZ2_doubleTap() throws { try run("Z2", zoom()) { self.element($0, "sheet.scroller").doubleTap() } }
    func testZ3_doubleTapThenPanLeft() throws {
        try run("Z3", zoom()) { app in
            self.element(app, "sheet.scroller").doubleTap()
            Thread.sleep(forTimeInterval: 1)
            dragOn(app, "sheet.scroller", ux: 0.7, dx: -120)
        }
    }
    func testZ4_mediumTopDown() throws { try run("Z4", zoom("medium")) { drag($0, dy: 250) } }
    func testZ5_pinchMedium() throws { try run("Z5", zoom("medium")) { self.element($0, "sheet.scroller").pinch(withScale: 2, velocity: 1) } }
    func testZ6_doubleTapThenDown() throws {
        try run("Z6", zoom()) { app in
            self.element(app, "sheet.scroller").doubleTap()
            Thread.sleep(forTimeInterval: 1)
            dragOn(app, "sheet.scroller", uy: 0.3, dy: 200)
        }
    }

    // MARK: scaling header (native: a 240 pt block at the top of the content)

    func testH1_headerMediumTopDown() throws { try run("H1", Setup(content: "header")) { drag($0, dy: 250) } }
    func testH2_headerLargeTopUp() throws { try run("H2", Setup(start: "large", content: "header")) { drag($0, dy: -250) } }
    func testH3_headerLargeOnlyNoDismissDown() throws {
        try run("H3", Setup(detents: "large", start: "large", noDismiss: true, content: "header")) { drag($0, dy: 250) }
    }
    func testH4_headerLargeMidDown() throws {
        try run("H4", Setup(start: "large", content: "header"), mid: "sheet.mid") { drag($0, dy: 150) }
    }
    /// FIRSTLAYOUT-s2 (D90), strict: our header opens at rest (offset −240, height 240); on 17.5 it opened collapsed (0 / 64).
    func testH5_headerMediumStartsAtRest() throws { try headerStartsAtRest("H5", Setup(content: "header")) }
    func testH6_headerLargeStartsAtRest() throws { try headerStartsAtRest("H6", Setup(start: "large", content: "header")) }

    private func headerStartsAtRest(_ tag: String, _ setup: Setup) throws {
        try XCTSkipIf(variant == "native", "SwiftUI's ScrollView has no scaling header")
        let app = try launch(setup)
        app.buttons["sheet.snapshot"].tap()
        Thread.sleep(forTimeInterval: 0.3)
        let raw = element(app, "sheet.info").value as? String ?? ""
        print("SHEETP os=\(osTag) v=\(variantTag) case=\(tag) | \(raw) | xcui at-rest")
        XCTAssertTrue(raw.contains(" off=-240 "), "the content starts at rest: \(raw.prefix(160))")
        XCTAssertTrue(raw.contains(" hdr=240 "), "the header starts expanded: \(raw.suffix(260))")
    }

    /// HDRSHEET-s1 (D94): a push up at medium from rest. The header's swallow keeps the sheet medium and collapses the
    /// header; the sheet's way (`-ZTronSheetHeaderSwallow 0`, and native) expands the sheet first.
    func testH7_headerMediumTopUp() throws { try run("H7", Setup(content: "header")) { drag($0, dy: -250) } }

    // MARK: HDRSHEET-s1 (D94), strict: who takes the header's drag in a sheet, the same on every OS

    /// The header swallows (the default): the sheet never moves and the header takes the drag. With
    /// `-ZTronSheetHeaderSwallow 0` the sheet takes it as with SwiftUI's `ScrollView` (native H1: dismissed).
    func testW1_headerMediumPullDown() throws {
        let kv = try headerDrag("W1", Setup(content: "header"), dy: 250)
        if headerSwallows {
            XCTAssertNotEqual(kv["dismissed"], "1", "the sheet stays")
            XCTAssertLessThanOrEqual(num(kv, "topMax") - num(kv, "topMin"), 2, "the sheet never moved")
            XCTAssertGreaterThanOrEqual(num(kv, "hdrMax"), 260, "the header stretched")
        } else {
            XCTAssertEqual(kv["dismissed"], "1", "the sheet took the pull and dismissed, as native H1")
        }
    }

    /// Native H3: a large-only sheet that cannot be dismissed rubber-bands under the pull.
    func testW2_headerLargeOnlyPullDown() throws {
        let kv = try headerDrag("W2", Setup(detents: "large", start: "large", noDismiss: true, content: "header"), dy: 250)
        if headerSwallows {
            XCTAssertLessThanOrEqual(num(kv, "topMax") - num(kv, "topMin"), 2, "the sheet never moved")
            XCTAssertGreaterThanOrEqual(num(kv, "hdrMax"), 260, "the header stretched")
        } else {
            XCTAssertGreaterThanOrEqual(num(kv, "topMax") - num(kv, "topMin"), 20, "the sheet took the pull, as native H3")
            XCTAssertLessThanOrEqual(num(kv, "hdrMax"), 241, "the header did not stretch")
        }
    }

    /// H7, strict: the swallow keeps the medium sheet and collapses the header; the sheet's way expands it first.
    func testW3_headerMediumPushUp() throws {
        let kv = try headerDrag("W3", Setup(content: "header"), dy: -250)
        if headerSwallows {
            XCTAssertEqual(kv["det"], "medium", "the sheet stays medium")
            XCTAssertLessThanOrEqual(num(kv, "topMax") - num(kv, "topMin"), 2, "the sheet never moved")
            XCTAssertLessThanOrEqual(num(kv, "hdrMin"), 200, "the header collapsed")
        } else {
            XCTAssertEqual(kv["det"], "large", "the sheet expanded first, as SwiftUI's ScrollView")
        }
    }

    /// D94 as the user amended it: once the header is collapsed, a push up expands the medium sheet. The first push collapses
    /// the header (W3); the second one expands the sheet, as SwiftUI's ScrollView expands it from its top. The sheet's way:
    /// the first push already expanded the sheet, so the second one scrolls the content at large.
    func testW4_headerCollapsedMediumPushUp() throws {
        let kv = try headerDrag("W4", Setup(content: "header"), first: -250, dy: -250)
        XCTAssertEqual(kv["det"], "large", "the sheet is large after the second push")
        if headerSwallows {
            XCTAssertGreaterThanOrEqual(num(kv, "topMax") - num(kv, "topMin"), 100, "the second push expanded the sheet")
            XCTAssertEqual(kv["px.pg"], "1", "the push gate opened once")
        }
    }

    /// The pull never moves the sheet, collapsed header or not: the content comes back and the header expands. The sheet's
    /// way: the first push expanded the sheet with the content at its top, so the pull moves the sheet.
    func testW5_headerCollapsedMediumPullDown() throws {
        let kv = try headerDrag("W5", Setup(content: "header"), first: -250, dy: 250)
        if headerSwallows {
            XCTAssertNotEqual(kv["dismissed"], "1", "the sheet stays")
            XCTAssertEqual(kv["det"], "medium", "the sheet stays medium")
            XCTAssertLessThanOrEqual(num(kv, "topMax") - num(kv, "topMin"), 2, "the sheet never moved")
            XCTAssertGreaterThanOrEqual(num(kv, "hdrMax"), 240, "the header expanded again")
            XCTAssertEqual(kv["px.pg"], "0", "a pull never opens the push gate")
        } else {
            XCTAssertGreaterThanOrEqual(num(kv, "topMax") - num(kv, "topMin"), 20, "the sheet took the pull")
        }
    }

    /// `-ZTronSheetHeaderSwallow 0` in `ZS_SP_ARGS` hands the drag to the sheet.
    private var headerSwallows: Bool {
        guard let i = extra.firstIndex(of: "-ZTronSheetHeaderSwallow"), i + 1 < extra.count else { return true }
        return extra[i + 1] != "0"
    }

    /// `first`: a drag before the measured one (its travel is not in the readout's min / max).
    private func headerDrag(_ tag: String, _ setup: Setup, first: CGFloat? = nil, dy: CGFloat) throws -> [String: String] {
        try XCTSkipIf(variant != "proxy", "the header's room is a rule of the sheet drag source (D87's proxy)")
        let app = try launch(setup)
        if let first {
            drag(app, dy: first)
            Thread.sleep(forTimeInterval: 1.0)
        }
        resetProbe(app)
        drag(app, dy: dy)
        var kv: [String: String] = [:]
        for token in evidence(app, tag).split(separator: " ") {
            let pair = token.split(separator: "=", maxSplits: 1)
            if pair.count == 2, kv[String(pair[0])] == nil { kv[String(pair[0])] = String(pair[1]) }
        }
        return kv
    }

    private func num(_ kv: [String: String], _ key: String) -> Double { Double(kv[key] ?? "") ?? .nan }

    // MARK: a pushed screen in the sheet

    private func pushed(_ app: XCUIApplication) {
        app.buttons["sheet.push"].tap()
        XCTAssertTrue(element(app, "sheet.scroller").waitForExistence(timeout: 5), "pushed")
        Thread.sleep(forTimeInterval: 1)
    }
    func testQ1_pushThenUp() throws {
        try run("Q1", Setup(start: "large", content: "push")) { app in pushed(app); resetProbe(app); drag(app, dy: -200) }
    }
    func testQ2_pushThenEdgeBack() throws {
        try run("Q2", Setup(start: "large", content: "push")) { app in pushed(app); resetProbe(app); edgeSwipe(app) }
    }
    func testQ3_pushMediumTopDown() throws {
        try run("Q3", Setup(content: "push")) { app in pushed(app); resetProbe(app); drag(app, dy: 250) }
    }
    func testQ4_pushMidDown() throws {
        try run("Q4", Setup(start: "large", content: "push")) { app in
            pushed(app)
            tapButton(app, "sheet.mid")
            resetProbe(app)
            drag(app, dy: 150)
        }
    }

    // MARK: an overlay above the viewport (design §5 item 9); O5 / O6 drag beside it

    /// S3 step 7's counters (DEBUG readout `sp.made`, `mk.made`, `c.uikit.sheet.mark`): the proxy shell exists only with the gate on, the
    /// mark recognizer only where the OS has the mark (18+) and a touch reached the viewport; a touch is marked only where it reaches the
    /// viewport. `touchOnViewport`: the case's drag started on the viewport (true) or on the overlay above it (false).
    private func assertMark(_ raw: String, touchOnViewport: Bool) {
        func field(_ key: String) -> Int? {
            raw.components(separatedBy: " ").first { $0.hasPrefix(key + "=") }.flatMap { Int($0.dropFirst(key.count + 1)) }
        }
        guard variant == "ours" else { return }   // the native baseline lane carries no library counters
        guard let shells = field("sp.made"), let marks = field("mk.made"), let marked = field("c.uikit.sheet.mark") else {
            return XCTFail("the readout carries the sheet counters: \(raw)")
        }
        if forced { return XCTAssertEqual(marks + marked, 0, "a forced fallback attaches no mark") }
        if uikit { return }
        let gate = XCUIApplication.sheetProxyGateOn
        let hasMark = ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 18
        XCTAssertEqual(shells > 0, gate, "the proxy exists exactly with the gate on (sp.made=\(shells))")
        // SwiftUI vends the recognizer with the first touch that reaches the viewport (measured on 27.0: O5 reads mk.made=1, O1, whose
        // only touch lands on the overlay, reads 0), so its existence is itself the occlusion's positive / negative control.
        XCTAssertEqual(marks > 0, gate && hasMark && touchOnViewport,
                       "the mark recognizer exists exactly with the gate on from 18 and a touch on the viewport (mk.made=\(marks))")
        XCTAssertEqual(marked > 0, gate && hasMark && touchOnViewport,
                       "a touch is marked only where the mark exists and the touch reaches the viewport (mark=\(marked))")
    }

    func testO1_overlayUpLarge() throws {
        let app = try launch(Setup(start: "large", content: "overlay"))
        resetProbe(app)
        dragOn(app, "sheet.overlay", dy: -200)
        assertMark(evidence(app, "O1"), touchOnViewport: false)
    }
    func testO2_overlayUpMedium() throws { try run("O2", Setup(content: "overlay")) { dragOn($0, "sheet.overlay", dy: -200) } }
    func testO3_overlayDownLarge() throws { try run("O3", Setup(start: "large", content: "overlay")) { dragOn($0, "sheet.overlay", dy: 200) } }
    func testO4_overlayMidDown() throws {
        try run("O4", Setup(start: "large", content: "overlay"), mid: "sheet.mid") { dragOn($0, "sheet.overlay", dy: 150) }
    }
    func testO5_besideOverlayUpLarge() throws {
        let app = try launch(Setup(start: "large", content: "overlay"))
        resetProbe(app)
        drag(app, dy: -250)
        assertMark(evidence(app, "O5"), touchOnViewport: true)
    }
    func testO6_besideOverlayMediumTopDown() throws { try run("O6", Setup(content: "overlay")) { drag($0, dy: 250) } }

    // MARK: flick releases (R1 / R2)

    func testF1_largeTopFlickUp() throws { try run("F1", Setup(start: "large")) { drag($0, dy: -300, flick: true) } }
    func testF2_largeMidFlickUp() throws {
        try run("F2", Setup(start: "large"), mid: "sheet.mid") { drag($0, dy: -300, flick: true) }
    }
    func testF3_mediumMidFlickDown() throws { try run("F3", Setup(), mid: "sheet.mid") { drag($0, dy: 300, flick: true) } }
}
