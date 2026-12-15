import XCTest

/// Item 47 (option B2, SPEC S2 amendment 2026-11-16; design docs/design/UIKIT-control-claim.md §3, §4): the control claim below
/// D60's N. A ZTron view inside SwiftUI's vertical `ScrollView` (`-ZTronControlsTopology nativePage`), opted in with
/// `-ZTronUIKitPanN`, leaves a mostly horizontal drag that starts on a `Slider` or a `Toggle` to the control, as a native nested
/// `ScrollView` does. Page rows assert the design's measured native cells (§3.2–§3.5, 17.5 and 18.5); the nested, carousel and
/// app-gesture rows launch their native baseline first and compare (D74). On 26+ N runs instead (`UIKitPanUITests`): skipped.
/// Every launch prints a `CLAIM …` line (grep the full log).
final class ControlClaimUITests: XCTestCase {
    private var forced: Bool { ProcessInfo.processInfo.environment["ZS_DEMO_FORCED"] == "1" }
    private var uikit: Bool { ProcessInfo.processInfo.environment["ZS_DEMO_UIKIT"] == "1" }
    private var on26: Bool {
        ProcessInfo.processInfo.isOperatingSystemAtLeast(OperatingSystemVersion(majorVersion: 26, minorVersion: 0, patchVersion: 0))
    }
    private var lane: String { "\(UIDevice.current.systemVersion) \(forced ? "forced" : uikit ? "uikit" : "preferred")" }

    override func setUpWithError() throws {
        continueAfterFailure = false
        try XCTSkipIf(on26, "D60's N runs on 26+ (UIKitPanUITests); the control claim runs below")
    }

    private struct Reading {
        var slider = 0, toggle = 0, y = 0, x = 0, oy = 0, zo = 0, claims = 0, claimed = 0, anc = 0, ancEnd = 0
        /// D102's sheet check on 17.x: placed in a sheet (route A), switched to the anchor, waited.
        var rs = 0, ra = 0, rw = 0
    }
    private var on17: Bool { UIDevice.current.systemVersion.hasPrefix("17.") }

    /// The layouts: `-ZTronControlsTopology` values (plain = none); the native baseline uses the same value.
    private enum Layout: String { case page = "nativePage", plain, nested = "nativePageNested", carousel = "nativePageCarousel" }

    private func pairs(_ s: String?) -> [String: Int] {
        var out: [String: Int] = [:]
        for pair in (s ?? "").components(separatedBy: " ") {
            let kv = pair.components(separatedBy: "=")
            if kv.count == 2, let v = Int(kv[1]) { out[kv[0]] = v }
        }
        return out
    }

    /// One launch, one gesture on `id`, then the readouts. `native` swaps in SwiftUI's own scroll views (the `page` layout's
    /// native counterpart is a native `ScrollView` nested in the page, as in the design's tables).
    private func run(_ label: String, _ layout: Layout, native: Bool = false, optOut: Bool = false, ancestor: Bool = false,
                     sheet: Bool = false, cover: Bool = false, overlay: Bool = false, on id: String,
                     _ gesture: (XCUIElement) -> Void) -> Reading {
        let topology = native && layout == .page ? "nested" : layout.rawValue
        var args = ["-ZTronScreen", "uikitControls", "-ZTronControlsWheels"]
        if layout != .plain { args += ["-ZTronControlsTopology", topology] }
        args += native ? ["-ZTronNativeScroll"] : ["-ZTronUIKitPanN"]
        if optOut { args.append("-ZTronControlsClaimOptOut") }
        if ancestor { args.append("-ZTronControlsAncestorDrag") }
        if sheet { args.append("-ZTronControlsInSheet") }
        if cover { args.append("-ZTronControlsCoverOnSheet") }
        if overlay { args.append("-ZTronOverlayWindow") }
        if forced { args.append("-ZTronForceAllFallbacks") }
        if uikit { args.append("-ZTronForceUIKitObserver") }
        let app = XCUIApplication()
        app.launchArguments = args
        app.launchWithExtraArguments()
        let e = app.descendants(matching: .any).matching(identifier: id).firstMatch
        XCTAssertTrue(e.waitForExistence(timeout: 8), "\(id) is on screen")
        Thread.sleep(forTimeInterval: 0.3)
        gesture(e)
        Thread.sleep(forTimeInterval: 0.8)
        let v = pairs(app.staticTexts["values"].value as? String)
        var i: [String: Int] = [:]
        for _ in 0..<3 {
            app.buttons["Info"].tap()
            Thread.sleep(forTimeInterval: 0.3)
            i = pairs(app.staticTexts["stateInfo"].value as? String)
            if i["y"] != nil { break }
        }
        let r = Reading(slider: v["slider"] ?? -1, toggle: v["toggle"] ?? -1, y: i["y"] ?? -1, x: i["x"] ?? -1, oy: i["oy"] ?? -1,
                        zo: i["zo"] ?? -1, claims: i["claims"] ?? -1, claimed: i["claimed"] ?? -1, anc: v["anc"] ?? -1,
                        ancEnd: v["ancEnd"] ?? -1, rs: i["rs"] ?? -1, ra: i["ra"] ?? -1, rw: i["rw"] ?? -1)
        print("CLAIM \(lane) \(native ? "native" : optOut ? "optOut" : "claim") \(layout.rawValue)\(ancestor ? "+ancestor" : "")"
              + "\(sheet ? "+sheet" : "")\(cover ? "+cover" : "")\(overlay ? "+overlay" : "") \(label): slider=\(r.slider) toggle=\(r.toggle) y=\(r.y) x=\(r.x) oy=\(r.oy) zo=\(r.zo) "
              + "claims=\(r.claims) claimed=\(r.claimed) anc=\(r.anc) ancEnd=\(r.ancEnd) rs=\(r.rs) ra=\(r.ra) rw=\(r.rw)")
        app.terminate()
        return r
    }

    // The design's cells (§3.2): drags start on the slider's thumb (0.1 of its width) or on the switch's left quarter.
    private func drag(_ e: XCUIElement, from: CGVector = CGVector(dx: 0.1, dy: 0.5), by: CGVector,
                      velocity: XCUIGestureVelocity = .slow) {
        let a = e.coordinate(withNormalizedOffset: from)
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(by), withVelocity: velocity, thenHoldForDuration: 0.2)
    }
    private func sH(_ s: XCUIElement) {
        s.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: s.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)), withVelocity: .slow,
                   thenHoldForDuration: 0.2)
    }
    private func tH(_ t: XCUIElement) { drag(t, from: CGVector(dx: 0.25, dy: 0.5), by: CGVector(dx: 60, dy: 0)) }
    private func tHfast(_ t: XCUIElement) { drag(t, from: CGVector(dx: 0.25, dy: 0.5), by: CGVector(dx: 60, dy: 0), velocity: .fast) }

    /// The slider follows, nothing scrolls, the claim recognized (through D102's route, `assertRoute`).
    private func assertSliderKept(_ r: Reading, atLeast: Int, inSheet: Bool = false, file: StaticString = #filePath,
                                  line: UInt = #line) {
        XCTAssertGreaterThanOrEqual(r.slider, atLeast, "the slider follows the drag", file: file, line: line)
        XCTAssertEqual(r.y, 0, "the ZTron view does not scroll", file: file, line: line)
        XCTAssertEqual(r.oy, 0, "the page does not scroll", file: file, line: line)
        XCTAssertEqual(r.claims, 1, "one claim, in the outermost view", file: file, line: line)
        XCTAssertGreaterThanOrEqual(r.claimed, 1, "the claim recognized", file: file, line: line)
        assertRoute(r, inSheet: inSheet, file: file, line: line)
    }

    /// D102: on 17.x a view outside any sheet switches to the anchor once, and one in a sheet keeps route A; 18+ builds the
    /// anchor from the start, with no check.
    private func assertRoute(_ r: Reading, inSheet: Bool, file: StaticString = #filePath, line: UInt = #line) {
        if on17 {
            XCTAssertEqual(r.ra, inSheet ? 0 : 1, "17.x: the anchor only outside a sheet", file: file, line: line)
            XCTAssertEqual(r.rs >= 1, inSheet, "17.x: route A placed only in a sheet", file: file, line: line)
        } else {
            XCTAssertEqual(r.rs + r.ra + r.rw, 0, "the anchor from the start, no sheet check", file: file, line: line)
        }
    }

    // MARK: In the page (native: §3.2 / §3.5)

    func testPageSliderDrag() { assertSliderKept(run("sH", .page, on: "ctl.slider", sH), atLeast: 40) }          // native S 76

    func testPageSliderFastDrag() {                                                                                  // native S 66 / 67
        assertSliderKept(run("sHfast", .page, on: "ctl.slider") { drag($0, by: CGVector(dx: 220, dy: 0), velocity: .fast) },
                         atLeast: 40)
    }

    func testPageSlider30DegreeDrag() {                                                                              // native S 39 / 40
        let n = run("sD30", .page, native: true, on: "ctl.slider") { drag($0, by: CGVector(dx: 130, dy: -75)) }
        let z = run("sD30", .page, on: "ctl.slider") { drag($0, by: CGVector(dx: 130, dy: -75)) }
        XCTAssertGreaterThanOrEqual(n.slider, 20, "native moves the slider")
        assertSliderKept(z, atLeast: 20)
    }

    /// Native scrolls (y 120) and leaves the slider; so does the claim, which steps aside.
    func testPageSlider60DegreeDragScrolls() {
        let r = run("sD60", .page, on: "ctl.slider") { drag($0, by: CGVector(dx: 75, dy: -130)) }
        XCTAssertLessThanOrEqual(r.slider, 5, "the slider stays")
        XCTAssertGreaterThanOrEqual(r.y + r.oy, 60, "the drag scrolls")
        XCTAssertEqual(r.claimed, 0, "the claim steps aside")
    }

    /// Native scrolls (y 140); below 26 the page takes it (parity row 64), with or without the claim.
    func testPageVerticalDragFromTheSliderScrolls() {
        let r = run("sV", .page, on: "ctl.slider") { drag($0, by: CGVector(dx: 0, dy: -150)) }
        XCTAssertLessThanOrEqual(r.slider, 2, "the slider stays")
        XCTAssertGreaterThanOrEqual(r.y + r.oy, 100, "the drag scrolls")
        XCTAssertEqual(r.claimed, 0, "the claim steps aside")
    }

    func testPageToggleTap() { XCTAssertEqual(run("tTap", .page, on: "ctl.toggle") { $0.tap() }.toggle, 1, "a tap switches it on") }

    func testPageToggleDrag() {                                                                                      // native T 1
        let r = run("tH", .page, on: "ctl.toggle", tH)
        XCTAssertEqual(r.toggle, 1, "a drag switches it on")
        XCTAssertEqual(r.oy, 0, "the page does not scroll")
    }

    /// The 17.5 fast flick needs B2's host stop (§3.4).
    func testPageToggleFlick() {                                                                                     // native T 1
        let r = run("tHfast", .page, on: "ctl.toggle", tHfast)
        XCTAssertEqual(r.toggle, 1, "a flick switches it on")
        XCTAssertEqual(r.oy, 0, "the page does not scroll")
    }

    // MARK: In a sheet (D102: route A on 17.x, no UIKit view in the sheet's content)

    /// The page in a sheet: the slider keeps a horizontal drag, as in a native nested page in the same sheet.
    func testSheetSliderDragMatchesNative() {
        let n = run("sH", .page, native: true, sheet: true, on: "ctl.slider", sH)
        let z = run("sH", .page, sheet: true, on: "ctl.slider", sH)
        XCTAssertGreaterThanOrEqual(n.slider, 40, "native baseline: the slider follows the drag")
        XCTAssertEqual(n.oy, 0, "native baseline: the page stays")
        assertSliderKept(z, atLeast: 40, inSheet: true)
    }

    /// The 17.5 flick needs B2's host stop, which route A finds through the touch's tip.
    func testSheetToggleFlickMatchesNative() {
        let n = run("tHfast", .page, native: true, sheet: true, on: "ctl.toggle", tHfast)
        let z = run("tHfast", .page, sheet: true, on: "ctl.toggle", tHfast)
        XCTAssertEqual(z.toggle, n.toggle, "the switch as native")
        XCTAssertEqual(z.oy, n.oy, "the page as native")
        XCTAssertEqual(z.claims, 1, "one claim")
        assertRoute(z, inSheet: true)
    }

    /// D103 (design §10 (c)): a key pass-through overlay window above the app's. Route A finds the view's own window by its
    /// undo manager, so the overlay's root view, which hit-tests the centre, no longer sends the view to the anchor (17.x).
    func testSheetSliderDragWithAKeyOverlayWindow() {
        assertSliderKept(run("sH", .page, sheet: true, overlay: true, on: "ctl.slider", sH), atLeast: 40, inSheet: true)
    }

    /// D103 (design §10.1): the screen in a cover presented from the sheet keeps route A (17.x): a sheet below the cover.
    func testCoverOnASheetSliderDragKeepsRouteA() {
        assertSliderKept(run("sH", .page, sheet: true, cover: true, on: "ctl.slider", sH), atLeast: 40, inSheet: true)
    }

    // MARK: Plain (no page): as today (§3.2, §3.4)

    func testPlainControlsAsToday() {
        let flick = run("tHfast", .plain, on: "ctl.toggle", tHfast)
        XCTAssertEqual(flick.toggle, 1, "a flick switches it on")
        XCTAssertEqual(flick.claims, 1, "the plain opted-in view builds its claim")
        let slide = run("sH", .plain, on: "ctl.slider", sH)
        XCTAssertGreaterThanOrEqual(slide.slider, 40, "the slider follows the drag")
        XCTAssertEqual(slide.y, 0, "the ZTron view does not scroll")
    }

    // MARK: Nested ZTron views in the page: one claim, in the outermost view

    func testNestedControlsMatchNative() {
        let n = run("sH", .nested, native: true, on: "ctl.slider", sH)
        XCTAssertGreaterThanOrEqual(n.slider, 40, "native baseline: the slider follows the drag")
        assertSliderKept(run("sH", .nested, on: "ctl.slider", sH), atLeast: 40)
        let nt = run("tH", .nested, native: true, on: "ctl.toggle", tH)
        let zt = run("tH", .nested, on: "ctl.toggle", tH)
        XCTAssertEqual(zt.toggle, nt.toggle, "the switch as native")
        XCTAssertEqual(zt.zo, 0, "the outer ZTron view does not scroll")
        XCTAssertEqual(zt.oy, nt.oy, "the page as native")
    }

    /// The controls on page 0 of a horizontal ZTron carousel inside the outermost (vertical) view: the claim reads the
    /// outermost view's axes (design §4 risk), so this row compares with a native carousel in a native page.
    func testCarouselSliderDragMatchesNative() {
        for native in [true, false] {                                   // the readers move: a swipe on page 0 pages the carousel
            let swipe = run("cH", .carousel, native: native, on: "carousel.1") { drag($0, from: CGVector(dx: 0.8, dy: 0.5),
                                                                                   by: CGVector(dx: -200, dy: 0)) }
            XCTAssertGreaterThan(abs(swipe.x), 50, "\(native ? "native" : "ZTron"): a swipe on page 0 moves the carousel")
        }
        let n = run("sH", .carousel, native: true, on: "ctl.slider", sH)
        let z = run("sH", .carousel, on: "ctl.slider", sH)
        XCTAssertEqual(z.slider >= 20, n.slider >= 20, "the slider moves as native (native \(n.slider), ZTron \(z.slider))")
        XCTAssertEqual(abs(z.x) > 20, abs(n.x) > 20, "the carousel moves as native (native x \(n.x), ZTron x \(z.x))")
        XCTAssertEqual(z.oy, n.oy, "the page as native")
    }

    // MARK: An app drag gesture above the page (§3.6)

    /// With `controlDrags: .ancestorGestures` the app's gesture takes the drag and the control stays, as native.
    func testAncestorGestureWithTheOptOutMatchesNative() {
        let n = run("sH", .page, native: true, ancestor: true, on: "ctl.slider", sH)
        let z = run("sH", .page, optOut: true, ancestor: true, on: "ctl.slider", sH)
        XCTAssertEqual(z.claims, 0, "the opt-out builds no claim")
        XCTAssertEqual(z.slider <= 2, n.slider <= 2, "the slider as native (native \(n.slider), ZTron \(z.slider))")
        XCTAssertEqual(z.anc, n.anc, "the app's gesture changes as native")
        XCTAssertEqual(z.ancEnd, n.ancEnd, "the app's gesture ends as native")
        let nt = run("tH", .page, native: true, ancestor: true, on: "ctl.toggle", tH)
        let zt = run("tH", .page, optOut: true, ancestor: true, on: "ctl.toggle", tH)
        XCTAssertEqual(zt.toggle, nt.toggle, "the switch as native")
        XCTAssertEqual(zt.anc, nt.anc, "the app's gesture changes as native")
        XCTAssertEqual(zt.ancEnd, nt.ancEnd, "the app's gesture ends as native")
    }

    /// Without the opt-out the claim gives the drag to the control: the documented divergence (§3.6, §7).
    func testAncestorGestureWithoutTheOptOutGoesToTheControl() {
        let r = run("sH", .page, ancestor: true, on: "ctl.slider", sH)
        XCTAssertGreaterThanOrEqual(r.slider, 40, "the slider follows the drag")
        XCTAssertEqual(r.oy, 0, "the page does not scroll")
    }
}
