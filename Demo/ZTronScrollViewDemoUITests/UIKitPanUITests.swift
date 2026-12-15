import XCTest

/// D60 N (docs/design/UIKIT-pan.md §6 C3; U4): `ZTronScrollView`s inside SwiftUI's own vertical `ScrollView` under
/// `.ztronScrollUIKitPan([.inSheet, .inNativeScrollView])` (`-ZTronUIKitPanN`). On iOS 26+ (26 SDK) the UIKit pan declines drags the
/// view cannot take, so the page scrolls under them: DBG-s8's strict test passes opted in (its `XCTExpectFailure` stays in
/// `MixedTopologyUITests` for the row without the opt-in). Below 26 the opt-in builds nothing: today's behaviour, asserted as such.
///
/// Every case prints a `UKPAN …` line (grep the full log): `page` = how far the page scrolled (the carousel's accessibility frame),
/// `cx` / `ly` the carousel's x and the list's y, `taps` the Button cards' taps.
final class UIKitPanUITests: XCTestCase {
    private var forced: Bool { ProcessInfo.processInfo.environment["ZS_DEMO_FORCED"] == "1" }
    private var uikit: Bool { ProcessInfo.processInfo.environment["ZS_DEMO_UIKIT"] == "1" }
    private var on26: Bool {
        ProcessInfo.processInfo.isOperatingSystemAtLeast(OperatingSystemVersion(majorVersion: 26, minorVersion: 0, patchVersion: 0))
    }
    private var on27: Bool {
        ProcessInfo.processInfo.isOperatingSystemAtLeast(OperatingSystemVersion(majorVersion: 27, minorVersion: 0, patchVersion: 0))
    }
    private var lane: String { "\(UIDevice.current.systemVersion) \(forced ? "forced" : uikit ? "uikit" : "preferred")" }

    override func setUp() { continueAfterFailure = false }

    private struct Moved { var page = 0, cx = 0, ly = 0, taps = 0 }

    private func launch(_ extra: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = extra + (forced ? ["-ZTronForceAllFallbacks"] : []) + (uikit ? ["-ZTronForceUIKitObserver"] : [])
        app.launchWithExtraArguments()
        return app
    }

    private func readout(_ app: XCUIApplication) -> [String: Int] {
        for _ in 0..<3 {
            app.buttons["Info"].tap()
            Thread.sleep(forTimeInterval: 0.4)
            if let s = app.staticTexts["mixedInfo"].value as? String, !s.isEmpty {
                return Dictionary(uniqueKeysWithValues: s.split(separator: " ").compactMap { kv -> (String, Int)? in
                    let p = kv.split(separator: "="); return p.count == 2 ? Int(p[1]).map { (String(p[0]), $0) } : nil
                })
            }
        }
        return [:]
    }

    /// One launch, one drag of `by` from the centre of `id` (+ `from`), at `velocity` pt/s.
    @discardableResult
    private func drag(_ label: String, over id: String, from start: CGVector = .zero, by delta: CGVector,
                      velocity: CGFloat = 150, optIn: Bool = true, buttons: Bool = false) -> Moved {
        let app = launch(["-ZTronScreen", "mixed"] + (optIn ? ["-ZTronUIKitPanN"] : []) + (buttons ? ["-ZTronMixedButtons"] : []))
        let carousel = app.descendants(matching: .any)["mixed.carousel"].firstMatch
        let target = app.descendants(matching: .any)[id].firstMatch
        XCTAssertTrue(carousel.waitForExistence(timeout: 8) && target.waitForExistence(timeout: 8), "the mixed page is up")
        Thread.sleep(forTimeInterval: 0.5)                                  // the detector reports after the first layout (R4)
        let before = carousel.frame.minY
        let a = target.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).withOffset(start)
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(delta), withVelocity: XCUIGestureVelocity(velocity), thenHoldForDuration: 0.3)
        Thread.sleep(forTimeInterval: 1.0)
        let frameMoved = Int((before - carousel.frame.minY).rounded())   // before the readout: its text changes the height above
        let r = readout(app)
        let m = Moved(page: frameMoved, cx: r["cx"] ?? -1, ly: r["ly"] ?? -1, taps: r["taps"] ?? -1)
        print("UKPAN \(lane) \(optIn ? "optIn" : "plain") \(label) v=\(Int(velocity)): page=\(m.page) cx=\(m.cx) ly=\(m.ly) taps=\(m.taps)")
        return m
    }

    /// A drag of `length` pt at `degrees` above horizontal, leftward and upward (the carousel scrolls right, the page and the list down).
    private func vector(_ degrees: Double, length: Double = 100) -> CGVector {
        let r = degrees * .pi / 180
        return CGVector(dx: -length * cos(r), dy: -length * sin(r))
    }

    // MARK: Basic rows

    /// DBG-s8's strict row, opted in: the page scrolls under a vertical drag that starts on a horizontal carousel.
    func testVerticalDragOnTheCarouselScrollsThePage() {
        let m = drag("vertical-on-carousel", over: "mixed.carousel", by: CGVector(dx: 0, dy: -60))
        XCTAssertLessThanOrEqual(m.cx, 1, "a horizontal carousel does not follow a vertical drag")
        XCTAssertGreaterThan(m.page, 20, "the page scrolls under the finger (26+: D60 N; below: today's sharing)")
    }

    func testHorizontalDragOnTheCarouselScrollsTheCarousel() {
        let m = drag("horizontal-on-carousel", over: "mixed.carousel", by: CGVector(dx: -80, dy: 0))
        XCTAssertGreaterThan(m.cx, 40, "the carousel follows a horizontal drag")
        XCTAssertLessThanOrEqual(m.page, 2, "the page does not move under a horizontal drag")
    }

    /// A vertical ZTron list takes the vertical drag that starts on it, as a native inner list does on 26+ (U1 Q3e).
    func testVerticalDragOnTheList() {
        let m = drag("vertical-on-list", over: "mixed.list", by: CGVector(dx: 0, dy: -60))
        if on26 {
            XCTAssertGreaterThan(m.ly, 30, "26+: the list takes the drag that starts on it")
            XCTAssertLessThanOrEqual(m.page, 2, "26+: and the page does not move")
        } else {
            XCTAssertGreaterThan(m.page, 20, "below 26 the opt-in builds nothing: the page scrolls under the finger, as today")
        }
    }

    /// The oracle: a drag that starts on a native band scrolls the page (the harness works).
    func testVerticalDragOnANativeBand() {
        let m = drag("vertical-on-native-band", over: "mixed.carousel", from: CGVector(dx: 0, dy: -90), by: CGVector(dx: 0, dy: -60))
        XCTAssertGreaterThan(m.page, 20, "the page scrolls under a drag that starts on a native band")
    }

    /// A fling after the page was scrolled by a declined drag: the page keeps working, and the carousel still takes its axis.
    func testTheCarouselStillTakesHorizontalAfterThePageScrolled() throws {
        try XCTSkipUnless(on26, "N runs on 26+ only")
        let app = launch(["-ZTronScreen", "mixed", "-ZTronUIKitPanN"])
        let carousel = app.descendants(matching: .any)["mixed.carousel"].firstMatch
        XCTAssertTrue(carousel.waitForExistence(timeout: 8))
        Thread.sleep(forTimeInterval: 0.5)
        let y0 = carousel.frame.minY
        let a = carousel.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: -60)), withVelocity: .slow, thenHoldForDuration: 0.3)
        Thread.sleep(forTimeInterval: 0.8)
        let paged = Int((y0 - carousel.frame.minY).rounded())
        let b = carousel.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        b.press(forDuration: 0.05, thenDragTo: b.withOffset(CGVector(dx: -80, dy: 0)), withVelocity: .slow, thenHoldForDuration: 0.3)
        Thread.sleep(forTimeInterval: 0.8)
        let r = readout(app)
        print("UKPAN \(lane) optIn page-then-carousel: page=\(paged) cx=\(r["cx"] ?? -1)")
        XCTAssertGreaterThan(paged, 20, "the first, vertical drag scrolled the page")
        XCTAssertGreaterThan(r["cx"] ?? 0, 40, "the carousel follows the next horizontal drag (M-3: the pan stays enabled)")
    }

    // MARK: Buttons (D86: on 26+ a Button press starves a SwiftUI `.gesture` ancestor; the UIKit pan cancels nothing)

    func testHorizontalDragFromAButtonScrollsTheCarousel() {
        let m = drag("horizontal-from-button", over: "mixed.carousel", by: CGVector(dx: -80, dy: 0), buttons: true)
        XCTAssertGreaterThan(m.cx, 40, "a drag that starts on a Button card scrolls the carousel")
        XCTAssertEqual(m.taps, 0, "and does not fire the Button")
    }

    func testVerticalDragFromAButtonScrollsThePage() {
        let m = drag("vertical-from-button", over: "mixed.carousel", by: CGVector(dx: 0, dy: -60), buttons: true)
        XCTAssertGreaterThan(m.page, 20, "a vertical drag that starts on a Button card scrolls the page")
        XCTAssertEqual(m.taps, 0, "and does not fire the Button")
    }

    func testTapOnAButtonFires() {
        let app = launch(["-ZTronScreen", "mixed", "-ZTronUIKitPanN", "-ZTronMixedButtons"])
        let card = app.buttons["Card 0"]
        XCTAssertTrue(card.waitForExistence(timeout: 8))
        card.tap()
        Thread.sleep(forTimeInterval: 0.4)
        XCTAssertEqual(readout(app)["taps"], 1, "a tap on a Button card fires it once")
    }

    // MARK: Angle sweep (§6 C3: 10–80° above horizontal at 150 and 2500 pt/s; the cones of §2)

    /// The carousel: the horizontal cone is 45° (U1 Q3e: native took 40° and the page 50°). Slow 50° split between runs natively
    /// on 26.5 / 27.0, and fast drags lock to a native carousel at 50–70° (26.x) / 50° (27.0): those cells are printed only.
    func testCarouselSweep() throws {
        try XCTSkipUnless(on26, "N runs on 26+ only")
        continueAfterFailure = true   // every cell prints
        for v: CGFloat in [150, 2500] {
            for deg in stride(from: 10.0, through: 80.0, by: 10.0) {
                let m = drag("sweep-carousel-\(Int(deg))", over: "mixed.carousel", by: vector(deg), velocity: v)
                let printed = deg == 50 || (v == 2500 && deg >= 50 && deg <= (on27 ? 50 : 70))
                if printed { continue }
                if deg < 45 {
                    XCTAssertGreaterThan(m.cx, 5, "\(Int(deg))° at \(Int(v)) pt/s is the carousel's")
                    XCTAssertLessThanOrEqual(m.page, 2, "\(Int(deg))° at \(Int(v)) pt/s does not scroll the page")
                } else {
                    XCTAssertLessThanOrEqual(m.cx, 1, "\(Int(deg))° at \(Int(v)) pt/s is not the carousel's")
                    XCTAssertGreaterThan(m.page, 10, "\(Int(deg))° at \(Int(v)) pt/s scrolls the page")
                }
            }
        }
    }

    /// The list: the vertical cone is 85° on 26.x (a native list took every angle from 10°) and 65° on 27.0 (nothing moved at 20°,
    /// the list took 30°). On 27.0, 10° and 20° and fast 30° are printed only (R11); fast 40° is strict.
    func testListSweep() throws {
        try XCTSkipUnless(on26, "N runs on 26+ only")
        continueAfterFailure = true   // every cell prints
        for v: CGFloat in [150, 2500] {
            for deg in stride(from: 10.0, through: 80.0, by: 10.0) {
                let m = drag("sweep-list-\(Int(deg))", over: "mixed.list", by: vector(deg), velocity: v)
                if on27 && (deg <= 20 || (v == 2500 && deg == 30)) { continue }
                XCTAssertGreaterThan(m.ly, 5, "\(Int(deg))° at \(Int(v)) pt/s is the list's")
                XCTAssertLessThanOrEqual(m.page, 2, "\(Int(deg))° at \(Int(v)) pt/s does not scroll the page")
            }
        }
    }

    // MARK: Controls on the UIKit path (V ctl): `-ZTronControlsTopology nativePage`

    private func launchControls(absorb: Bool = false) -> XCUIApplication {
        launch(["-ZTronScreen", "uikitControls", "-ZTronControlsWheels", "-ZTronControlsTopology", "nativePage", "-ZTronUIKitPanN"]
               + (absorb ? ["-ZTronPickersAbsorb"] : []))
    }

    private func pairs(_ s: String?) -> [String: String] {
        var out: [String: String] = [:]
        for pair in (s ?? "").components(separatedBy: " ") {
            let kv = pair.components(separatedBy: "=")
            if kv.count == 2 { out[kv[0]] = kv[1] }
        }
        return out
    }

    private func info(_ app: XCUIApplication) -> [String: String] {
        for _ in 0..<3 {
            app.buttons["Info"].tap()
            Thread.sleep(forTimeInterval: 0.3)
            let out = pairs(app.staticTexts["stateInfo"].value as? String)
            if out["y"] != nil { print("UKPAN \(lane) controls info \(out.sorted { $0.key < $1.key })"); return out }
        }
        return [:]
    }

    private func values(_ app: XCUIApplication) -> [String: String] { pairs(app.staticTexts["values"].value as? String) }

    /// A native `ScrollView` in a native `ScrollView` moves the slider and nothing scrolls: on 26+ through N, below 26 through
    /// the control claim (open item 47, option B2; it was a strict expected failure there before; `ControlClaimUITests`).
    func testSliderDragMovesOnlyTheSlider() {
        let app = launchControls()
        let s = app.descendants(matching: .any).matching(identifier: "ctl.slider").firstMatch
        XCTAssertTrue(s.waitForExistence(timeout: 5))
        s.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: s.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)), withVelocity: .slow,
                   thenHoldForDuration: 0.2)
        Thread.sleep(forTimeInterval: 0.5)
        XCTAssertGreaterThanOrEqual(Int(values(app)["slider"] ?? "") ?? 0, 40, "the slider follows the drag")
        let i = info(app)
        XCTAssertEqual(i["y"], "0", "a slider drag does not scroll the ZTron view")
        XCTAssertEqual(i["oy"], "0", "a slider drag does not scroll the page")
    }

    /// D88 on the UIKit path: under `ztronScrollPickersAbsorbDrags()` a vertical drag on a wheel turns it, nothing scrolls.
    func testWheelPickerAbsorbsTheDrag() {
        let app = launchControls(absorb: true)
        let wheel = app.descendants(matching: .any).matching(identifier: "ctl.picker.wheel").firstMatch
        XCTAssertTrue(wheel.waitForExistence(timeout: 5))
        let a = wheel.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: -60)), withVelocity: .slow, thenHoldForDuration: 0.3)
        Thread.sleep(forTimeInterval: 0.8)
        XCTAssertGreaterThan(Int(values(app)["pick"] ?? "") ?? 0, 0, "the wheel turns")
        let i = info(app)
        XCTAssertEqual(i["y"], "0", "the ZTron view does not scroll")
        XCTAssertEqual(i["oy"], "0", "the page does not scroll")
    }

    /// Without the modifier the result is printed (D88's default is off; a native ScrollView leaves the wheel its drag).
    func testWheelPickerWithoutAbsorbMeasure() {
        let app = launchControls()
        let wheel = app.descendants(matching: .any).matching(identifier: "ctl.picker.wheel").firstMatch
        XCTAssertTrue(wheel.waitForExistence(timeout: 5))
        let a = wheel.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: -60)), withVelocity: .slow, thenHoldForDuration: 0.3)
        Thread.sleep(forTimeInterval: 0.8)
        let i = info(app)
        print("UKPAN \(lane) wheel-no-absorb: pick=\(values(app)["pick"] ?? "?") y=\(i["y"] ?? "?") oy=\(i["oy"] ?? "?")")
    }

    /// The drag starts on a filler whose centre lies inside the ZTron view. D101's switch row pushed "Filler 1" below the
    /// view's 520 pt (its centre at about 557 pt), so the drag started on the page, which then scrolled as it should.
    func testFillerDragScrollsTheZTronView() {
        let app = launchControls()
        let outer = app.staticTexts["Outer 0"]                               // the page's first filler: the view's bottom edge
        XCTAssertTrue(outer.waitForExistence(timeout: 5))
        let bottom = outer.frame.minY
        guard let f = (0..<3).map({ app.staticTexts["Filler \($0)"] }).last(where: { $0.exists && $0.frame.midY < bottom - 10 })
        else { return XCTFail("no filler centre inside the ZTron view (bottom \(bottom))") }
        let a = f.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: -200)), withVelocity: .slow, thenHoldForDuration: 0.3)
        Thread.sleep(forTimeInterval: 0.5)
        let i = info(app)
        if on26 {
            XCTAssertGreaterThan(Int(i["y"] ?? "") ?? 0, 100, "26+: the vertical ZTron view takes the drag that starts on it")
            XCTAssertEqual(i["oy"], "0", "26+: and the page does not move")
        }
    }

    /// The page offset reader moves (UIKITPAN-s5: it read 0 in `nativePage` before, so the rows' "the page does not scroll"
    /// held by construction): a drag that starts on the page's first filler, below the ZTron view, scrolls the page.
    func testPageDragScrollsThePage() {
        let app = launchControls()
        let f = app.staticTexts["Outer 0"]
        XCTAssertTrue(f.waitForExistence(timeout: 5))
        XCTAssertTrue(f.isHittable, "the page's first filler is on screen")
        let a = f.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: -150)), withVelocity: .slow, thenHoldForDuration: 0.3)
        Thread.sleep(forTimeInterval: 0.5)
        XCTAssertGreaterThan(Int(info(app)["oy"] ?? "") ?? 0, 50, "the page scrolls")
    }
}
