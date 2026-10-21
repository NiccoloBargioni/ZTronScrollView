import XCTest

/// BS-s1 (docs/design/BOTTOMSHEET-spike.md): ZTronScrollView vs SwiftUI's ScrollView as the main content of
/// lucaszischka/BottomSheet. Characterization, not a contract: a case passes when the harness worked (the sheet was up,
/// the readout parsed); what moved is printed as `BS ...` lines (grep the full log). The oracle is the app's own readout
/// (`BSProbe`: the main content's top sampled per display frame, content offset, only-sheet / only-content / both counters,
/// the sheet's position path), the XCUIElement frames are the cross-check.
final class BottomSheetUITests: XCTestCase {
    private var forced: Bool { ProcessInfo.processInfo.environment["ZS_DEMO_FORCED"] == "1" }
    private var uikit: Bool { ProcessInfo.processInfo.environment["ZS_DEMO_UIKIT"] == "1" }

    override func setUp() { continueAfterFailure = false }

    enum Kind: String { case ours, native, apple }

    // MARK: harness

    private func launch(_ kind: Kind, start: String = "middle", contentDrag: Bool = false, yield: String = "none",
                        extra: [String] = []) throws -> XCUIApplication {
        try XCTSkipIf(kind == .native && (forced || uikit), "the native variant ignores the fallback switches: preferred run only")
        try XCTSkipIf(kind == .apple && (forced || uikit), "the library's own UIScrollView wrapper ignores the fallback switches: preferred run only")
        let app = XCUIApplication()
        var args = ["-ZTronScreen", "bottomsheet", "-ZTronBSStart", start]
        if kind == .native { args.append("-ZTronBSNative") }
        if kind == .apple { args.append("-ZTronBSApple") }
        if contentDrag { args.append("-ZTronBSContentDrag") }
        if yield != "none" { args += ["-ZTronBSYield", yield] }
        args += extra
        if forced { args.append("-ZTronForceAllFallbacks") }
        if uikit { args.append("-ZTronForceUIKitObserver") }
        app.launchArguments = args
        app.launch()
        XCTAssertTrue(app.buttons["bs.snapshot"].waitForExistence(timeout: 10), "the screen is up")
        XCTAssertTrue(element(app, "bs.header").waitForExistence(timeout: 10), "the sheet is up")
        Thread.sleep(forTimeInterval: 1.5)
        return app
    }

    private var osTag: String {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        return "\(v.majorVersion).\(v.minorVersion)"
    }

    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func parse(_ s: String) -> [String: String] {
        var out: [String: String] = [:]
        for kv in s.split(separator: " ") {
            let p = kv.split(separator: "=", maxSplits: 1).map(String.init)
            if p.count == 2 { out[p[0]] = p[1] }
        }
        return out
    }

    /// Reads the readout and prints one `BS` line.
    @discardableResult
    private func evidence(_ app: XCUIApplication, _ tag: String, wait: TimeInterval = 1.5) -> [String: String] {
        Thread.sleep(forTimeInterval: wait)
        // The scroller is absent from the accessibility tree when the sheet sits at its bottom position (only the header shows).
        let scEl = element(app, "bs.scroller"), hdEl = element(app, "bs.header")
        var xcui = "xcui scroller=gone"
        if hdEl.exists, scEl.exists {
            let sc = scEl.frame, hd = hdEl.frame
            let row0 = app.staticTexts["Row 0"]
            let rowOff = row0.exists ? "\(Int(sc.minY - row0.frame.minY))" : "-"
            xcui = "xcui headerY=\(Int(hd.minY)) scrollerY=\(Int(sc.minY)) scrollerH=\(Int(sc.height)) row0Off=\(rowOff)"
        } else if hdEl.exists {
            xcui = "xcui headerY=\(Int(hdEl.frame.minY)) scroller=gone"
        }
        app.buttons["bs.snapshot"].tap()
        Thread.sleep(forTimeInterval: 0.3)
        let raw = element(app, "bs.info").value as? String ?? ""
        print("BS os=\(osTag) path=\(uikit ? "uikit" : forced ? "forced" : "preferred") \(tag) | \(raw) | \(xcui)")
        XCTAssertFalse(raw.isEmpty, "the readout parsed")
        return parse(raw)
    }

    private func resetProbe(_ app: XCUIApplication) {
        app.buttons["bs.reset"].tap()
        Thread.sleep(forTimeInterval: 0.4)
    }

    private func point(_ app: XCUIApplication, _ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
    }

    /// A vertical drag on the sheet's main content: `dy` > 0 drags the finger down from near the content's top, < 0 drags it
    /// up from near its bottom. `flick` lifts at speed, otherwise the finger holds still before lifting.
    private func dragContent(_ app: XCUIApplication, dy: CGFloat, flick: Bool = false) {
        let f = element(app, "bs.scroller").frame
        let x = f.minX + f.width * 0.5
        let startY = dy > 0 ? f.minY + 24 : f.maxY - 60
        point(app, x, startY).press(forDuration: 0.05, thenDragTo: point(app, x, startY + dy),
                                    withVelocity: flick ? .fast : .slow, thenHoldForDuration: flick ? 0 : 0.3)
    }

    /// A vertical drag that starts on the sheet's header (the drag indicator sits just above it).
    private func dragHeader(_ app: XCUIApplication, dy: CGFloat) {
        let f = element(app, "bs.header").frame
        let x = f.midX, startY = f.midY
        point(app, x, startY).press(forDuration: 0.05, thenDragTo: point(app, x, startY + dy), withVelocity: .slow, thenHoldForDuration: 0.3)
    }

    // MARK: control: the sheet's own header

    func testH1_headerDragUpFromMiddle() throws {
        let app = try launch(.ours)
        resetProbe(app)
        dragHeader(app, dy: -300)
        evidence(app, "case=H1 variant=ours middle headerUp300")
    }

    func testH2_headerDragDownFromTop() throws {
        let app = try launch(.ours, start: "top")
        resetProbe(app)
        dragHeader(app, dy: 300)
        evidence(app, "case=H2 variant=ours top headerDown300")
    }

    // MARK: the sheet without content drag: drags on the content

    private func caseS1(_ kind: Kind) throws {
        let app = try launch(kind)
        resetProbe(app)
        dragContent(app, dy: -250)
        evidence(app, "case=S1 variant=\(kind) middle contentUp250")
    }
    func testS1_ours() throws { try caseS1(.ours) }
    func testS1_native() throws { try caseS1(.native) }
    func testS1_apple() throws { try caseS1(.apple) }

    private func caseS2(_ kind: Kind) throws {
        let app = try launch(kind)
        resetProbe(app)
        dragContent(app, dy: 250)
        evidence(app, "case=S2 variant=\(kind) middle contentDown250")
    }
    func testS2_ours() throws { try caseS2(.ours) }
    func testS2_native() throws { try caseS2(.native) }
    func testS2_apple() throws { try caseS2(.apple) }

    /// At the top position: scroll down the content, then pull back at offset > 0, then at offset 0.
    private func caseS3(_ kind: Kind) throws {
        let app = try launch(kind, start: "top")
        resetProbe(app)
        dragContent(app, dy: -250)
        evidence(app, "case=S3a variant=\(kind) top contentUp250")
        resetProbe(app)
        dragContent(app, dy: 150)
        evidence(app, "case=S3b variant=\(kind) top (scrolled) contentDown150")
        resetProbe(app)
        dragContent(app, dy: 250)
        evidence(app, "case=S3c variant=\(kind) top (offset 0?) contentDown250")
    }
    func testS3_ours() throws { try caseS3(.ours) }
    func testS3_native() throws { try caseS3(.native) }
    func testS3_apple() throws { try caseS3(.apple) }

    // MARK: with enableContentDrag()

    private func caseC1(_ kind: Kind) throws {
        let app = try launch(kind, contentDrag: true)
        resetProbe(app)
        dragContent(app, dy: -250)
        evidence(app, "case=C1a variant=\(kind) +contentDrag middle contentUp250")
        resetProbe(app)
        dragContent(app, dy: -250)
        evidence(app, "case=C1b variant=\(kind) +contentDrag (then) contentUp250")
        resetProbe(app)
        dragContent(app, dy: 250)
        evidence(app, "case=C1c variant=\(kind) +contentDrag (then) contentDown250")
    }
    func testC1_ours() throws { try caseC1(.ours) }
    func testC1_native() throws { try caseC1(.native) }

    private func caseC2(_ kind: Kind) throws {
        let app = try launch(kind, start: "top", contentDrag: true)
        resetProbe(app)
        dragContent(app, dy: -250)
        evidence(app, "case=C2a variant=\(kind) +contentDrag top contentUp250")
        resetProbe(app)
        dragContent(app, dy: 150)
        evidence(app, "case=C2b variant=\(kind) +contentDrag top (scrolled?) contentDown150")
        resetProbe(app)
        dragContent(app, dy: 250)
        evidence(app, "case=C2c variant=\(kind) +contentDrag top (offset 0?) contentDown250")
    }
    func testC2_ours() throws { try caseC2(.ours) }
    func testC2_native() throws { try caseC2(.native) }

    // MARK: the recipe: scroll view off while the sheet is not at the top (+ content drag)

    private func caseY1(_ kind: Kind, yield: String) throws {
        let app = try launch(kind, contentDrag: true, yield: yield)
        resetProbe(app)
        dragContent(app, dy: -250)
        evidence(app, "case=Y1a variant=\(kind) yield=\(yield) +contentDrag middle contentUp250")
        resetProbe(app)
        dragContent(app, dy: -250)
        evidence(app, "case=Y1b variant=\(kind) yield=\(yield) +contentDrag (top now?) contentUp250")
        resetProbe(app)
        dragContent(app, dy: 120)
        evidence(app, "case=Y1c variant=\(kind) yield=\(yield) +contentDrag (scrolled?) contentDown120")
        resetProbe(app)
        dragContent(app, dy: 300)
        evidence(app, "case=Y1d variant=\(kind) yield=\(yield) +contentDrag (offset 0?) contentDown300")
    }
    func testY1_ours() throws { try caseY1(.ours, yield: "ztronNotTop") }
    func testY1_oursSwiftUIScrollDisabled() throws { try caseY1(.ours, yield: "nativeNotTop") }
    func testY1_native() throws { try caseY1(.native, yield: "nativeNotTop") }

    /// The same yield without content drag: the sheet then only follows the header; the content stays disabled below the top.
    private func caseY2(_ kind: Kind, yield: String) throws {
        let app = try launch(kind, yield: yield)
        resetProbe(app)
        dragContent(app, dy: -250)
        evidence(app, "case=Y2 variant=\(kind) yield=\(yield) middle contentUp250 (no contentDrag)")
    }
    func testY2_ours() throws { try caseY2(.ours, yield: "ztronNotTop") }
    func testY2_native() throws { try caseY2(.native, yield: "nativeNotTop") }

    // MARK: does the library's own pan attachment change the outcome? (DEBUG `-ZTronPanGestureMode`, default `simultaneous`)

    private func caseP(_ mode: String, start: String, name: String) throws {
        let app = try launch(.ours, start: start, contentDrag: true, extra: ["-ZTronPanGestureMode", mode])
        resetProbe(app)
        dragContent(app, dy: -250)
        evidence(app, "case=\(name)a variant=ours panMode=\(mode) +contentDrag \(start) contentUp250")
        resetProbe(app)
        dragContent(app, dy: 150)
        evidence(app, "case=\(name)b variant=ours panMode=\(mode) +contentDrag (then) contentDown150")
    }
    func testP1_oursPanHigh_middle() throws { try caseP("high", start: "middle", name: "P1") }
    func testP2_oursPanHigh_top() throws { try caseP("high", start: "top", name: "P2") }
    func testP3_oursPanGesture_middle() throws { try caseP("gesture", start: "middle", name: "P3") }
    func testP4_oursPanGesture_top() throws { try caseP("gesture", start: "top", name: "P4") }

    // MARK: the sheet resizing under the content: visible centre (default) vs top anchor

    func testH3_headerDragDownFromTop_sizeAnchorTop() throws {
        let app = try launch(.ours, start: "top", extra: ["-ZTronBSSizeAnchor", "top"])
        resetProbe(app)
        dragHeader(app, dy: 300)
        evidence(app, "case=H3 variant=ours sizeAnchor=top top headerDown300")
    }

    // MARK: the app-level recipe: content drag and scroll switched by the sheet's position (below top: sheet, at top: scroll)

    private func caseR1(_ kind: Kind, yield: String, panMode: String? = nil) throws {
        let app = try launch(kind, yield: yield, extra: ["-ZTronBSContentDragNotTop"] + (panMode.map { ["-ZTronPanGestureMode", $0] } ?? []))
        resetProbe(app)
        dragContent(app, dy: -250)
        evidence(app, "case=R1a variant=\(kind) panMode=\(panMode ?? "default") yield=\(yield) contentDragBelowTop middle contentUp250")
        resetProbe(app)
        dragContent(app, dy: -250)
        evidence(app, "case=R1b variant=\(kind) panMode=\(panMode ?? "default") yield=\(yield) contentDragBelowTop (top now?) contentUp250")
        resetProbe(app)
        dragContent(app, dy: 120)
        evidence(app, "case=R1c variant=\(kind) panMode=\(panMode ?? "default") yield=\(yield) contentDragBelowTop (scrolled?) contentDown120")
        resetProbe(app)
        dragContent(app, dy: 300)
        evidence(app, "case=R1d variant=\(kind) panMode=\(panMode ?? "default") yield=\(yield) contentDragBelowTop (offset 0?) contentDown300")
    }
    func testR1_ours() throws { try caseR1(.ours, yield: "ztronNotTop") }
    func testR1_native() throws { try caseR1(.native, yield: "nativeNotTop") }
    func testR2_oursPanHigh() throws { try caseR1(.ours, yield: "ztronNotTop", panMode: "high") }
    func testR3_oursPanGesture() throws { try caseR1(.ours, yield: "ztronNotTop", panMode: "gesture") }

    // MARK: assertions (they hold on 27.0 and 17.5, preferred and forced; the rest of this file only prints)

    /// Without `enableContentDrag` the view is a drop-in for the native `ScrollView` inside the sheet: a drag on it scrolls
    /// it and never moves the sheet (the header does that, H1/H2).
    func testA1_withoutContentDragTheViewScrollsAndTheSheetStays() throws {
        let app = try launch(.ours)
        resetProbe(app)
        dragContent(app, dy: -250)
        let r = evidence(app, "case=A1 variant=ours middle contentUp250 (assert)")
        XCTAssertEqual(r["pos"], "middle")
        XCTAssertEqual(r["topMin"], r["topMax"], "the sheet did not move")
        XCTAssertEqual(r["dragBegan"], "1", "the pan began a drag")
        XCTAssertGreaterThan(Int(r["offMax"] ?? "") ?? 0, 200, "the content scrolled")
    }

    /// DBG-scrolldisabled in a third-party sheet: SwiftUI's `.scrollDisabled(true)` (the recipe of the library's "apple scroll
    /// behaviour") stops the pan like `.ztronScrollDisabled` does; the sheet stays too (no content drag here).
    func testA2_swiftUIScrollDisabledBelowTopStopsThePan() throws {
        let app = try launch(.ours, yield: "nativeNotTop")
        resetProbe(app)
        dragContent(app, dy: -250)
        let r = evidence(app, "case=A2 variant=ours yield=nativeNotTop middle contentUp250 (assert)")
        XCTAssertEqual(r["dragBegan"], "0", "the pan never began a drag")
        XCTAssertEqual(r["offMax"], "0", "the content did not move")
        XCTAssertEqual(r["topMin"], r["topMax"], "the sheet did not move")
    }
}
