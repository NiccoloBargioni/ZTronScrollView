import XCTest

/// Touch-based UIKit controls behind SwiftUI, inside the scroll view (DBG-s4, handoff Open 2 of DBG-s3): `Stepper`,
/// `Picker(.segmented)`, `DatePicker` (compact and wheel), `Menu`, `ColorPicker` on `-ZTronScreen uikitControls`. Each test
/// drives the control the way a user does and asserts that its value changed and, for taps, holds and horizontal drags,
/// that the scroll view stayed at y = 0 (the controls own those touches; the scroll view only observes them).
///
/// `ZS_NATIVE=1` (`TEST_RUNNER_ZS_NATIVE=1`) is the baseline lane: the same screen with SwiftUI's own `ScrollView`. A test that
/// fails there is a test or OS problem, not the library's.
final class UIKitControlsUITests: XCTestCase {
    private var forced: Bool { ProcessInfo.processInfo.environment["ZS_DEMO_FORCED"] == "1" }
    private var uikit: Bool { ProcessInfo.processInfo.environment["ZS_DEMO_UIKIT"] == "1" }
    private var native: Bool { ProcessInfo.processInfo.environment["ZS_NATIVE"] == "1" }
    /// `-ZTronPanGestureMode` (DEBUG): `ZS_PAN_MODE=gesture|high` runs the lane with another attach style, as in `PanUITests`.
    private var mode: String? { ProcessInfo.processInfo.environment["ZS_PAN_MODE"] }
    /// `ZS_PICKER=1` (`scripts/test-demo-ui.sh --picker`): every demo screen runs under `ztronScrollPickersAbsorbDrags()`
    /// (spike PICKER-s1), so the required fixes of open items 37-39 are asserted, not expected to fail.
    private var picker: Bool { ProcessInfo.processInfo.environment["ZS_PICKER"] == "1" }
    /// This launch runs under `ztronScrollPickersAbsorbDrags(true)` in any lane (`launchWheels(_:absorb: true)`, PICKER-s4 S0), so
    /// its required fixes are asserted. Set per launch: XCTestCase instances are per test, so it never leaks into another row.
    private var absorbing = false

    override func setUp() { continueAfterFailure = false }

    private func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronScreen", "uikitControls"] + (forced ? ["-ZTronForceAllFallbacks"] : [])
            + (uikit ? ["-ZTronForceUIKitObserver"] : []) + (native ? ["-ZTronNativeScroll"] : [])
            + (mode.map { ["-ZTronPanGestureMode", $0] } ?? []) + extra
        app.launchWithExtraArguments()
        return app
    }

    private typealias Values = [String: String]

    /// The live readout above the scroll view: `stepper=0 segment=0 compact=2026-03-15 wheel=2026-03-15 menu=none ...`.
    private func values(_ app: XCUIApplication) -> Values {
        var out: Values = [:]
        for pair in (app.staticTexts["values"].value as? String ?? "").components(separatedBy: " ") {
            let kv = pair.components(separatedBy: "=")
            if kv.count == 2 { out[kv[0]] = kv[1] }
        }
        return out
    }

    /// Polls the readout (a render lags the touch under load) until `done` holds or `timeout` passes; returns the last reading.
    @discardableResult
    private func waitValues(_ app: XCUIApplication, timeout: TimeInterval = 3, _ done: (Values) -> Bool) -> Values {
        var v = values(app)
        let end = Date().addingTimeInterval(timeout)
        while !done(v), Date() < end {
            Thread.sleep(forTimeInterval: 0.2)
            v = values(app)
        }
        print("UICTL \(native ? "native" : forced ? "forced" : "preferred") \(v.sorted { $0.key < $1.key })")
        return v
    }

    /// The scroll offset (`Info` prints it; a popover or sheet still open swallows the first tap, hence the retries).
    private func offsetY(_ app: XCUIApplication) -> Int? { info(app)["y"].flatMap { Int($0) } }

    /// Every `key=value` of the `Info` line (`y`, the outer `ox` / `oy`, the picker probe's `hit` / `miss` / `decl`).
    private func info(_ app: XCUIApplication) -> Values {
        for _ in 0..<3 {
            app.buttons["Info"].tap()
            Thread.sleep(forTimeInterval: 0.3)
            let s = app.staticTexts["stateInfo"].value as? String ?? ""
            var out: Values = [:]
            for pair in s.components(separatedBy: " ") {
                let kv = pair.components(separatedBy: "=")
                if kv.count == 2 { out[kv[0]] = kv[1] }
            }
            if out["y"] != nil {
                let chain = app.staticTexts["pickerChain"].value as? String
                print("UICTL info \(s) | \(chain ?? "")")
                return out
            }
        }
        return [:]
    }

    private func assertStayedAtTop(_ app: XCUIApplication, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        let y = offsetY(app)
        XCTAssertEqual(y, 0, "\(what) did not scroll the content (y=\(y.map(String.init) ?? "?"))", file: file, line: line)
    }

    /// A limitation of the pure-SwiftUI scroller that the baseline lane does not have (docs/progress/DBG-s4.md): it is asserted
    /// like everything else on the native baseline, and recorded as an expected failure on the ZTron lanes, so the suite stays
    /// green and a fix shows up (`strict`: an assertion that starts passing fails the test until this wrapper is removed).
    private func knownLimitation(_ reason: String, strict: Bool = true, _ assertion: () -> Void) {
        if native { assertion() } else { XCTExpectFailure(reason, strict: strict, failingBlock: assertion) }
    }

    /// A required fix that has not landed yet (D84: not a limitation): asserted on the native baseline and wherever the launch runs
    /// under `ztronScrollPickersAbsorbDrags` (the `--picker` lane, or a row launched with `absorb: true`), an expected failure
    /// elsewhere that names its open item, until that item is fixed. Keyed by the launch, not by the lane (PICKER-s4 S0): a
    /// modifier-on row in the default lane must fail loudly, not turn into an expected failure.
    private func requiredFix(_ item: String, strict: Bool = true, _ assertion: () -> Void) {
        if native || picker || absorbing { assertion() } else { XCTExpectFailure("required fix, \(item)", strict: strict, failingBlock: assertion) }
    }

    private func steps(_ v: Values) -> Int { Int(v["stepper"] ?? "") ?? -1 }

    // MARK: Stepper

    /// A tap on "+" then "−" changes the value by one each. The two buttons are UIKit (`UIStepper`) touch targets.
    func testStepperTapIncrementsAndDecrements() {
        let app = launch()
        let inc = app.buttons["ctl.stepper-Increment"], dec = app.buttons["ctl.stepper-Decrement"]
        inc.tap()
        XCTAssertEqual(steps(waitValues(app) { steps($0) == 1 }), 1, "a tap on + increments")
        inc.tap()
        XCTAssertEqual(steps(waitValues(app) { steps($0) == 2 }), 2, "a second tap on + increments again")
        dec.tap()
        XCTAssertEqual(steps(waitValues(app) { steps($0) == 1 }), 1, "a tap on - decrements")
        assertStayedAtTop(app, "stepper taps")
    }

    /// Press and hold on "+": the stepper auto-repeats (about +3 in two seconds on the native baseline).
    func testStepperPressAndHoldAutoRepeats() {
        let app = launch()
        app.buttons["ctl.stepper-Increment"].press(forDuration: 2.0)
        let v = waitValues(app) { steps($0) >= 2 }
        XCTAssertGreaterThanOrEqual(steps(v), 2, "holding + auto-repeats (a tap alone would give 1)")
        assertStayedAtTop(app, "stepper hold")
    }

    // MARK: Segmented Picker

    /// A tap on the second segment selects it.
    func testSegmentedPickerTapSelectsSegment() {
        let app = launch()
        app.segmentedControls["ctl.segmented"].buttons["Two"].tap()
        XCTAssertEqual(waitValues(app) { $0["segment"] == "1" }["segment"], "1", "tap on Two selects segment 1")
        app.segmentedControls["ctl.segmented"].buttons["Three"].tap()
        XCTAssertEqual(waitValues(app) { $0["segment"] == "2" }["segment"], "2", "tap on Three selects segment 2")
        assertStayedAtTop(app, "segment taps")
    }

    /// A horizontal drag across the segments (press on the first, lift on the third) selects the third; the drag is the
    /// control's, so the content must not scroll. Known limitation on every OS (DBG-s4): the scroll view's pan recognizer
    /// begins after 10 pt of movement and cancels the touch of the touch-based `UISegmentedControl`; taps are not affected.
    func testSegmentedPickerDragBetweenSegments() {
        let app = launch()
        let f = app.segmentedControls["ctl.segmented"].frame
        func at(_ x: CGFloat) -> XCUICoordinate {
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.minX + f.width * x, dy: f.midY))
        }
        at(1.0 / 6).press(forDuration: 0.05, thenDragTo: at(5.0 / 6))
        knownLimitation("the pan cancels the UISegmentedControl's touch (DBG-s4 Open 2)") {
            XCTAssertEqual(waitValues(app) { $0["segment"] == "2" }["segment"], "2", "dragging from segment One to Three selects Three")
        }
        assertStayedAtTop(app, "a segment drag")
    }

    // MARK: DatePicker

    /// Measurement (PICKER-s1), not a parity assertion yet: a vertical drag that starts on the compact date picker. 27.0
    /// native stays at y = 0; ZTron scrolls (the decline covers wheels only). The lane logs record `y` per OS and lane.
    func testCompactDatePickerDragMeasure() {
        let app = launch()
        let compact = app.datePickers["ctl.date.compact"]
        XCTAssertTrue(compact.waitForExistence(timeout: 5))
        let a = compact.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: -120)), withVelocity: .slow, thenHoldForDuration: 0.3)
        let y = offsetY(app) ?? -1
        print("UICTL measure compactDrag y=\(y)")
        XCTAssertEqual(values(app)["compact"], "2026-03-15", "the drag did not change the date")
    }

    /// Compact style: a tap opens the calendar popover, a tap on a day sets the date.
    func testCompactDatePickerPicksADay() {
        let app = launch()
        app.datePickers["ctl.date.compact"].tap()
        let day = app.buttons.matching(NSPredicate(format: "label MATCHES %@", ".*\\b20\\b.*")).firstMatch
        XCTAssertTrue(day.waitForExistence(timeout: 8), "a tap on the compact date picker opens the calendar")
        day.tap()
        XCTAssertEqual(waitValues(app) { $0["compact"] == "2026-03-20" }["compact"], "2026-03-20", "the day tapped in the calendar is the date")
        assertStayedAtTop(app, "compact date picker")
    }

    /// Wheel style: a vertical drag on the month wheel turns it. The wheel is a UIKit scroll view, so the drag is its own: a native
    /// `ScrollView` stays put, the ZTron scroll view follows the finger too (y = 50 on 18+, 1 on 17.5; DBG-s4 Open 3). The wheel
    /// must absorb the drag (D84), so this is a required fix, not a limitation: open item 39 on 26+ (D86 keeps the pan simultaneous
    /// there), open item 37 on 18.x and below; not strict, as before, so the expectation holds on every lane until the fix lands.
    func testWheelDatePickerTurnsTheMonthWheel() {
        let app = launch()
        // The month is the one wheel whose value is not a number (the wheel order and the month names follow the locale).
        let month = app.datePickers["ctl.date.wheel"].pickerWheels.matching(NSPredicate(format: "NOT (value MATCHES %@)", "[0-9]+")).firstMatch
        XCTAssertTrue(month.waitForExistence(timeout: 5), "the date picker has a month wheel")
        let a = month.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: -60)), withVelocity: .slow, thenHoldForDuration: 0.3)
        let v = waitValues(app) { $0["wheel"] != "2026-03-15" }
        XCTAssertNotEqual(v["wheel"], "2026-03-15", "dragging the month wheel up changes the date")
        XCTAssertGreaterThan(v["wheel"] ?? "", "2026-03-15", "up is later")
        let item = ProcessInfo.processInfo.isOperatingSystemAtLeast(OperatingSystemVersion(majorVersion: 26, minorVersion: 0, patchVersion: 0))
            ? "open item 39 (D84, D86): on 26+ a drag that starts on the wheel also scrolls the content (y = 50)"
            : "open item 37 (D84): below 26 a drag that starts on the wheel also scrolls the content (y = 50 on 18.x, 1 on 17.5)"
        requiredFix(item + "; the wheel must absorb it as in a native ScrollView", strict: false) {
            assertStayedAtTop(app, "a wheel drag")
        }
    }

    // MARK: Wheels in every topology (PICKER-s1, open items 37-39; PICKER-s4 S0)

    // One 60 pt drag up (`dragUp`) gives, natively on every OS and topology: Picker(.wheel) pick 2, the date wheel 2026-05-15,
    // y = ox = oy = 0. Those are the oracles, with the modifier on and off. With `ztronScrollPickersAbsorbDrags` off, 18.5 / 26.5 /
    // 27.0 lose the pick (0, P1) and scroll the content (y = 50, P2); 17.5 keeps the pick (2) and scrolls by 1. R0 (PICKER-s4,
    // `PickerGateCauseTests`) found P1's cause: the content gate's `.disabled` re-selects the Picker's bound row, and the harmful
    // flip is the gate's open at the lift, during the wheel's snap, before UIPickerView commits. The date wheel keeps its value
    // under the gate.
    // Every row prints `UICTL wheels topo=... absorb=... kind=... pick=... date=... y=... ox=... oy=...` before it asserts.
    // The `...Absorbing` rows launch with `-ZTronPickersAbsorb` (the modifier on the outermost ZTron view): hard in every lane.

    private enum Topology: String { case plain, nested, pager }

    private func launchWheels(_ t: Topology, absorb: Bool = false) -> XCUIApplication {
        absorbing = absorb
        return launch(["-ZTronControlsWheels", "-ZTronControlsTopology", t.rawValue] + (absorb ? ["-ZTronPickersAbsorb"] : []))
    }

    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func atLeast(_ major: Int) -> Bool {
        ProcessInfo.processInfo.isOperatingSystemAtLeast(OperatingSystemVersion(majorVersion: major, minorVersion: 0, patchVersion: 0))
    }

    /// The open item a wheel row's required fix names: 38 nested / paged, 39 on 26+, 37 below 26.
    private func wheelItem(_ t: Topology) -> String {
        t != .plain ? "open item 38 (D84)" : atLeast(26) ? "open item 39 (D84, D86)" : "open item 37 (D84)"
    }

    /// One line per wheel row with the readout and the offsets, read before any assertion so a failing row still records them.
    private func record(_ t: Topology, _ kind: String, _ v: Values, _ i: Values) {
        print("UICTL wheels topo=\(t.rawValue) absorb=\(picker || absorbing ? 1 : 0) kind=\(kind) pick=\(v["pick"] ?? "?") "
              + "date=\(v["wheel"] ?? "?") slider=\(v["slider"] ?? "?") edits=\(v["edits"] ?? "?") y=\(i["y"] ?? "?") "
              + "ox=\(i["ox"] ?? "?") oy=\(i["oy"] ?? "?")")
    }

    /// The drag is the wheel's: neither the scroll view nor its outer moved (open item 37 below 26, 39 on 26+, 38 nested / paged).
    /// `i` is the `Info` reading the row took before its first assertion.
    private func assertNothingScrolled(_ i: Values, _ t: Topology, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        requiredFix(wheelItem(t) + ": \(what) in the \(t.rawValue) topology must not scroll (as in a native ScrollView)", strict: false) {
            XCTAssertEqual(i["y"], "0", "\(what) did not scroll the content", file: file, line: line)
            XCTAssertEqual(i["ox"], "0", "\(what) did not move the outer along x", file: file, line: line)
            XCTAssertEqual(i["oy"], "0", "\(what) did not move the outer along y", file: file, line: line)
        }
    }

    private func dragUp(_ el: XCUIElement) {
        let a = el.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: -60)), withVelocity: .slow, thenHoldForDuration: 0.3)
    }

    /// The month wheel turns two months (2026-05-15), natively and on every lane and OS, modifier on or off: a hard assertion.
    private func wheelDate(_ t: Topology, absorb: Bool = false) {
        let app = launchWheels(t, absorb: absorb)
        let month = app.datePickers["ctl.date.wheel"].pickerWheels.matching(NSPredicate(format: "NOT (value MATCHES %@)", "[0-9]+")).firstMatch
        XCTAssertTrue(month.waitForExistence(timeout: 5), "the date picker has a month wheel")
        dragUp(month)
        let v = waitValues(app) { $0["wheel"] == "2026-05-15" }
        let i = info(app)
        record(t, "date", v, i)
        XCTAssertEqual(v["wheel"], "2026-05-15", "dragging the month wheel up 60 pt turns it to May, as natively")
        assertNothingScrolled(i, t, "a month wheel drag")
    }

    /// The pick must equal native's (2), not only move. With the modifier off, 18+ lose it (pick 0, P1: the content gate's
    /// `.disabled` re-selects the bound row at the gate's open during the snap, R0): a strict required fix there, so the fix
    /// announces itself as an unexpected pass. Not strict in the `ZS_PAN_MODE` attach lanes (gesture / high), where the gate may
    /// never flip. 17.5 keeps it (2): a hard assertion below 18.
    private func wheelPicker(_ t: Topology, absorb: Bool = false) {
        let app = launchWheels(t, absorb: absorb)
        let wheel = element(app, "ctl.picker.wheel")
        XCTAssertTrue(wheel.waitForExistence(timeout: 5), "the wheel picker exists")
        dragUp(wheel)
        let v = waitValues(app) { $0["pick"] == "2" }
        let i = info(app)
        record(t, "picker", v, i)
        let pick = { XCTAssertEqual(v["pick"], "2", "dragging the wheel picker up 60 pt picks item 2, as natively") }
        if atLeast(18) {
            requiredFix(wheelItem(t) + ": the content gate re-selects the Picker's bound row at its open during the snap (R0, "
                        + "PICKER-s4), so a wheel picker drag in the \(t.rawValue) topology loses its pick",
                        strict: mode == nil, pick)
        } else {
            pick()
        }
        assertNothingScrolled(i, t, "a wheel picker drag")
    }

    /// The decline is per sequence and only for picker touches: a slider drag still moves the slider, never the content.
    /// In the pager, native's outcome depends on the OS (PICKER-s4 / ITEM128-s1, 4 OSes): below 26 the pager takes a horizontal
    /// drag that starts on the slider (it rubber-bands, the slider is never touched: slider 0, no editing), from 26 the slider's
    /// own pan does (71, the pager stays). Open item 128 was the inverse on every ZTron lane; D118's slider route fixed it. Open item
    /// 129: the slider reports one `onEditingChanged` begin and one end per drag, as natively (27.0 reported one per value change,
    /// 26.5 an end before the begin); from 26 the end arrives about 385 ms after the lift, natively too, hence the wait.
    private func slider(_ t: Topology, absorb: Bool = false) {
        let app = launchWheels(t, absorb: absorb)
        let s = element(app, "ctl.slider")
        XCTAssertTrue(s.waitForExistence(timeout: 5))
        s.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: s.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)), withVelocity: .slow,
                   thenHoldForDuration: 0.2)
        let pagerTakesIt = t == .pager && !atLeast(26)
        let edits = pagerTakesIt ? "0.0" : "1.1"
        // The end of editing arrives up to ~400 ms after the lift: settle first, so a late callback is not missed where none is
        // expected (the pager below 26 reads its final "0.0" at once).
        Thread.sleep(forTimeInterval: 0.8)
        let v = waitValues(app) { $0["edits"] == edits && (pagerTakesIt || (Int($0["slider"] ?? "") ?? 0) >= 40) }
        let i = info(app)
        record(t, "slider", v, i)
        let slider = Int(v["slider"] ?? "") ?? 0
        if pagerTakesIt {
            XCTAssertLessThan(slider, 40, "below 26 the pager takes a horizontal drag that starts on the slider, as natively")
        } else {
            XCTAssertGreaterThanOrEqual(slider, 40, "the slider follows the drag")
        }
        XCTAssertEqual(v["edits"], edits, "the slider's onEditingChanged begins and ends once per drag, as natively (open item 129)")
        XCTAssertEqual(i["y"], "0", "a slider drag does not scroll the content")
        XCTAssertEqual(i["oy"], "0", "a slider drag does not move the outer")
    }

    // Open item 130 (D119): drags that start on the slider in other directions, slow, as `slider`. Native, the same in plain,
    // nested and pager (ITEM128-s1 cont., 17.5 / 18.5 / 26.5 / 27.0; docs/design/ITEM128-slider-route.md §8):
    // - below 26 the scroll views take a drag along an axis they scroll (their pan begins while the touch is held back): a
    //   vertical or mostly vertical drag scrolls (y 50) and the slider is never touched;
    // - from 26 a drag from the thumb is the slider's own pan's in any direction (nothing scrolls), and a drag from the bare track
    //   never reaches the slider: it is the scroll views' (y 50 when vertical, the pager pages);
    // - after a press longer than UIScrollView's 150 ms the touch is the slider's, whatever the drag does next: nothing scrolls;
    // - a vertical drag from the thumb moves no value, so the slider reports no begin; 26.5 still reports one end, 27.0 none.
    // Mostly horizontal diagonals are not asserted: at 60 right / 40 up UIKit's outcome is a race between its pan and the 150 ms
    // delay (18.5 nested scrolls, the other rows give it to the slider), and in the pager below 26 ZTron's nested arbitration
    // gives it to page 0 (open item 131).

    private struct SliderDrag {
        let v: Values
        let i: Values
        var slider: Int { Int(v["slider"] ?? "") ?? -1 }
    }

    /// One drag from the slider at `x` of its width, by `d`, after a `press`, then the readout once `done` holds or after 3 s
    /// (the end of editing arrives up to ~400 ms after the lift from 26, so the row settles first).
    private func sliderDrag(_ t: Topology, x: CGFloat, press: TimeInterval = 0.05, by d: CGVector, kind: String,
                            _ done: (Values) -> Bool) -> SliderDrag {
        let app = launchWheels(t)
        let s = element(app, "ctl.slider")
        XCTAssertTrue(s.waitForExistence(timeout: 5))
        let a = s.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.5))
        a.press(forDuration: press, thenDragTo: a.withOffset(d), withVelocity: .slow, thenHoldForDuration: 0.2)
        Thread.sleep(forTimeInterval: 0.8)
        let v = waitValues(app, done)
        let i = info(app)
        record(t, kind, v, i)
        return SliderDrag(v: v, i: i)
    }

    /// 60 pt up from the thumb: below 26 the content scrolls (y 50), from 26 nothing moves.
    private func sliderVertical(_ t: Topology) {
        let below26 = !atLeast(26)
        let edits = below26 || atLeast(27) ? "0.0" : "0.1"
        let r = sliderDrag(t, x: 0.1, by: CGVector(dx: 0, dy: -60), kind: "sliderV") { $0["edits"] == edits }
        XCTAssertEqual(r.i["y"], below26 ? "50" : "0", below26 ? "below 26 the content takes a vertical drag from the slider"
                       : "from 26 the slider's own pan takes a vertical drag from its thumb (open item 130)")
        XCTAssertEqual(r.slider, 0, "a vertical drag moves no value")
        XCTAssertEqual(r.v["edits"], edits, "the slider's editing reports, as natively")
        XCTAssertEqual(r.i["ox"], "0", "the outer stays along x")
        XCTAssertEqual(r.i["oy"], "0", "the outer stays along y")
    }

    /// 40 pt right and 60 up from the thumb: below 26 the content scrolls 50 (the vertical travel minus UIKit's 10 pt: item 132,
    /// D121; ZTron scrolled 52 before, its pan's 10 pt taken along the drag), from 26 the slider follows (~10) and nothing scrolls.
    private func sliderMostlyVertical(_ t: Topology) {
        let below26 = !atLeast(26)
        let edits = below26 ? "0.0" : "1.1"
        let r = sliderDrag(t, x: 0.1, by: CGVector(dx: 40, dy: -60), kind: "sliderDV") { $0["edits"] == edits }
        if below26 {
            XCTAssertEqual(r.i["y"], "50", "below 26 a mostly vertical drag from the thumb scrolls 50, as natively (item 132)")
        } else {
            XCTAssertEqual(r.i["y"], "0", "from 26 a mostly vertical drag from the thumb is the slider's, as natively")
        }
        if below26 {
            XCTAssertEqual(r.slider, 0, "below 26 the slider never gets the touch")
        } else {
            XCTAssertGreaterThan(r.slider, 0, "from 26 the slider follows the drag's x")
        }
        XCTAssertEqual(r.v["edits"], edits, "the slider's editing reports, as natively")
        XCTAssertEqual(r.i["oy"], "0", "the outer stays along y")
    }

    /// 60 pt up from the bare track (the middle; the thumb rests at the start): the content scrolls on every OS, the slider is
    /// never touched.
    private func sliderTrackVertical(_ t: Topology) {
        let r = sliderDrag(t, x: 0.5, by: CGVector(dx: 0, dy: -60), kind: "sliderTV") { _ in false }
        XCTAssertEqual(r.i["y"], "50", "a vertical drag from the slider's bare track scrolls the content")
        XCTAssertEqual(r.slider, 0, "the slider is never touched")
        XCTAssertEqual(r.v["edits"], "0.0", "no editing")
        XCTAssertEqual(r.i["oy"], "0", "the outer stays along y")
    }

    /// A 0.4 s press, then 60 pt up: the touch reached the slider at 150 ms and stays its, from the thumb or the bare track: nothing
    /// scrolls on any OS. The thumb's slider tracks without a value change, so it reports a lone end, except on 27.0; the bare
    /// track's never tracks.
    private func sliderPressThenVertical(_ t: Topology, x: CGFloat) {
        let edits = x < 0.3 && !atLeast(27) ? "0.1" : "0.0"
        let r = sliderDrag(t, x: x, press: 0.4, by: CGVector(dx: 0, dy: -60), kind: "sliderPV") { $0["edits"] == edits }
        XCTAssertEqual(r.i["y"], "0", "after a press the drag is the slider's: the content stays")
        XCTAssertEqual(r.slider, 0, "a vertical drag moves no value")
        XCTAssertEqual(r.v["edits"], edits, "the slider's editing reports, as natively")
        XCTAssertEqual(r.i["oy"], "0", "the outer stays along y")
    }

    func testWheelsPlainSliderPressThenVertical() { sliderPressThenVertical(.plain, x: 0.1) }
    func testWheelsPlainSliderTrackPressThenVertical() { sliderPressThenVertical(.plain, x: 0.5) }
    func testWheelsPlainSliderVertical() { sliderVertical(.plain) }
    func testWheelsNestedSliderVertical() { sliderVertical(.nested) }
    func testWheelsPagerSliderVertical() { sliderVertical(.pager) }
    func testWheelsPlainSliderMostlyVertical() { sliderMostlyVertical(.plain) }
    func testWheelsNestedSliderMostlyVertical() { sliderMostlyVertical(.nested) }
    func testWheelsPagerSliderMostlyVertical() { sliderMostlyVertical(.pager) }
    func testWheelsPlainSliderTrackVertical() { sliderTrackVertical(.plain) }
    func testWheelsNestedSliderTrackVertical() { sliderTrackVertical(.nested) }
    func testWheelsPagerSliderTrackVertical() { sliderTrackVertical(.pager) }

    /// A swipe left from the slider's bare track pages, on every OS (D118 kept it from 26: its block took any horizontal drag
    /// from a slider; item 130's fix leaves a drag the slider's own recognizers never see to the pager).
    func testWheelsPagerSliderTrackSwipePages() {
        let app = launchWheels(.pager)
        let s = element(app, "ctl.slider")
        XCTAssertTrue(s.waitForExistence(timeout: 5))
        let a = s.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: -220, dy: 0)), withVelocity: .fast, thenHoldForDuration: 0)
        Thread.sleep(forTimeInterval: 1.0)
        let v = waitValues(app, timeout: 1) { _ in false }
        let i = info(app)
        record(.pager, "sliderTrackSwipe", v, i)
        XCTAssertGreaterThan(Int(i["ox"] ?? "") ?? 0, 100, "a swipe from the slider's bare track pages, as natively")
        XCTAssertEqual(v["slider"], "0", "the slider is never touched")
        XCTAssertEqual(v["edits"], "0.0", "no editing")
    }

    // MARK: Diagonal drags (open item 132, D121)

    // Slow drags held 0.3 s before the lift (no fling), from a filler or a cell, natively on 17.5 / 18.5 / 26.5 / 27.0
    // (ITEM132-s1, docs/design/ITEM132-diagonal-drags.md): a one-axis view begins when the travel along its axis reaches 10 pt
    // and then lags exactly 10 pt on that axis, whatever the angle, up to the OS's cutoff, beyond which it does not scroll at
    // all; a two-axis view begins when either axis reaches 10 pt and each axis lags by its travel at that sample. ZTron began
    // 10 pt along the drag and so scrolled 2-4 pt more (34 for 60 right / 40 up, 52 for 40 / 60). Every row prints a
    // `UICTL diagonal` line before it asserts.

    private func diagonal(_ topo: String, _ tag: String, from anchor: String, by d: CGVector,
                          velocity: XCUIGestureVelocity = .slow, hold: TimeInterval = 0.3) -> Values {
        let app = launch(["-ZTronControlsWheels", "-ZTronControlsTopology", topo])
        let e = app.staticTexts[anchor]
        XCTAssertTrue(e.waitForExistence(timeout: 5), "\(anchor) is on screen")
        let a = e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(d), withVelocity: velocity, thenHoldForDuration: hold)
        Thread.sleep(forTimeInterval: 0.8)
        let i = info(app)
        print("UICTL diagonal \(native ? "native" : "ztron") tag=\(tag) topo=\(topo) dx=\(Int(d.dx)) dy=\(Int(d.dy)) "
              + "y=\(i["y"] ?? "?") x=\(i["x"] ?? "?") ox=\(i["ox"] ?? "?") oy=\(i["oy"] ?? "?")")
        return i
    }

    private func vertical(_ tag: String, _ dx: CGFloat, _ dy: CGFloat, velocity: XCUIGestureVelocity = .slow,
                          hold: TimeInterval = 0.3) -> Values {
        diagonal("plain", tag, from: "Filler 1", by: CGVector(dx: dx, dy: dy), velocity: velocity, hold: hold)
    }

    private func horizontal(_ tag: String, _ dx: CGFloat, _ dy: CGFloat) -> Values {
        diagonal("hplain", tag, from: "Cell 0.4", by: CGVector(dx: dx, dy: dy))
    }

    private func twoAxis(_ tag: String, _ dx: CGFloat, _ dy: CGFloat) -> Values {
        diagonal("both", tag, from: "Cell 0.6", by: CGVector(dx: dx, dy: dy))
    }

    func testDiagonalVerticalMostlyVertical() {
        XCTAssertEqual(vertical("v56", 40, -60)["y"], "50", "40 right / 60 up scrolls the vertical travel minus 10 pt")
    }

    func testDiagonalVertical45Degrees() {
        XCTAssertEqual(vertical("v45", 50, -50)["y"], "40", "50 right / 50 up scrolls 40")
    }

    func testDiagonalVerticalMostlyHorizontal() {
        XCTAssertEqual(vertical("v34", 60, -40)["y"], "30", "60 right / 40 up scrolls 30 (ZTron scrolled 34)")
    }

    func testDiagonalVerticalMostlyHorizontalAt600() {
        XCTAssertEqual(vertical("v34m", 60, -40, velocity: XCUIGestureVelocity(rawValue: 600))["y"], "30",
                       "at 600 pt/s too: the 10 pt are UIKit's per axis, not a first sample's")
    }

    func testDiagonalVerticalNeverReachesTheHysteresis() {
        XCTAssertEqual(vertical("v9", 60, -10)["y"], "0", "60 right / 10 up never travels 10 pt along y: nothing scrolls")
    }

    func testDiagonalHorizontalMostlyHorizontal() {
        let i = horizontal("h34", -60, -40)
        XCTAssertEqual(i["x"], "50", "60 left / 40 up scrolls a horizontal view 50")
    }

    func testDiagonalHorizontalMostlyVertical() {
        XCTAssertEqual(horizontal("h56", -40, -60)["x"], "30", "40 left / 60 up scrolls a horizontal view 30 (ZTron 35)")
    }

    func testDiagonalCarouselInAVerticalView() {
        let i = diagonal("hnested", "c34", from: "Cell 0.2", by: CGVector(dx: -60, dy: -40))
        XCTAssertEqual(i["x"], "50", "the carousel takes 60 left / 40 up and scrolls 50")
        XCTAssertEqual(i["oy"], "0", "the vertical outer stays")
    }

    func testDiagonalPagerPageMostlyVertical() {
        let i = diagonal("pager", "p56", from: "Filler 1", by: CGVector(dx: 40, dy: -60))
        XCTAssertEqual(i["y"], "50", "page 0 takes 40 right / 60 up and scrolls 50 (ZTron 52)")
        XCTAssertEqual(i["ox"], "0", "the pager stays on page 0")
    }

    func testDiagonalTwoAxis45Degrees() {
        let i = twoAxis("b45", -50, -50)
        XCTAssertEqual(i["x"], "40", "both axes reach 10 pt at once and lag 10 (ZTron 43)")
        XCTAssertEqual(i["y"], "40", "both axes reach 10 pt at once and lag 10 (ZTron 43)")
    }

    func testDiagonalTwoAxisMostlyHorizontal() {
        let i = twoAxis("b34", -60, -40)
        XCTAssertEqual(i["x"], "50", "x reaches 10 pt first and lags 10 (ZTron 52)")
        XCTAssertEqual(i["y"], "32", "y lags by its travel when x reached 10 pt (ZTron 35)")
    }

    func testDiagonalTwoAxisShallow() {
        let i = twoAxis("b9", -60, -10)
        XCTAssertEqual(i["x"], "50", "x lags 10")
        XCTAssertEqual(i["y"], "8", "y lags by its travel when x reached 10 pt (ZTron 9)")
    }

    func testDiagonalTwoAxis18Degrees() {
        let i = twoAxis("b18", -60, -20)
        XCTAssertEqual(i["x"], "50", "x lags 10")
        XCTAssertEqual(i["y"], "17", "y lags by its travel when x reached 10 pt")
    }

    func testDiagonalVerticalInAVerticalView() {
        let i = diagonal("vnested", "vn34", from: "Cell 0.2", by: CGVector(dx: 60, dy: -40))
        XCTAssertEqual(i["y"], "30", "the inner takes 60 right / 40 up and scrolls 30")
        XCTAssertEqual(i["oy"], "0", "the outer stays")
    }

    /// A shallow flick never travels 10 pt along y: natively the pan never begins and nothing moves; ZTron recognized it 10 pt
    /// along the drag, moved ~8 and flung. Lifted at speed (no hold).
    func testDiagonalVerticalShallowFlickDoesNotScroll() {
        let i = vertical("v9flick", 60, -10, velocity: XCUIGestureVelocity(rawValue: 2500), hold: 0)
        XCTAssertEqual(i["y"], "0", "a flick 60 right / 10 up scrolls nothing")
    }

    // The off-axis cutoff (27.0): a one-axis view fails a drag more than 60° off its axis (it scrolls at 56° and fails from 62°;
    // 60° itself split), as `UIScrollView`'s pan; 17.5 / 18.5 / 26.5 scroll at every angle measured (to 80°).

    func testDiagonalVertical65DegreesOffItsAxis() {
        XCTAssertEqual(vertical("v65", 85.78, -40)["y"], atLeast(27) ? "0" : "30",
                       atLeast(27) ? "27.0 fails a drag 65° off the axis" : "below 27 a drag 65° off the axis scrolls 30")
    }

    func testDiagonalVertical72DegreesOffItsAxis() {
        XCTAssertEqual(vertical("v72", 60, -20)["y"], atLeast(27) ? "0" : "10",
                       atLeast(27) ? "27.0 fails a drag 72° off the axis" : "below 27 60 right / 20 up scrolls 10 (ZTron 17)")
    }

    func testDiagonalHorizontal72DegreesOffItsAxis() {
        XCTAssertEqual(horizontal("h72", -20, -60)["x"], atLeast(27) ? "0" : "10",
                       atLeast(27) ? "27.0 fails a drag 72° off the axis" : "below 27 20 left / 60 up scrolls 10 (ZTron 17)")
    }

    func testWheelsPlainDatePicker() { wheelDate(.plain) }
    func testWheelsPlainPicker() { wheelPicker(.plain) }
    func testWheelsPlainSlider() { slider(.plain) }
    func testWheelsNestedDatePicker() { wheelDate(.nested) }
    func testWheelsNestedPicker() { wheelPicker(.nested) }
    func testWheelsNestedSlider() { slider(.nested) }
    func testWheelsPagerDatePicker() { wheelDate(.pager) }
    func testWheelsPagerPicker() { wheelPicker(.pager) }
    func testWheelsPagerSlider() { slider(.pager) }

    // Modifier on in the default lane (PICKER-s4 S0): hard rows, every required fix asserted. Breaking the decline turns them red.
    func testWheelsPlainPickerAbsorbing() { wheelPicker(.plain, absorb: true) }
    func testWheelsPlainDatePickerAbsorbing() { wheelDate(.plain, absorb: true) }
    func testWheelsPlainSliderAbsorbing() { slider(.plain, absorb: true) }
    func testWheelsNestedPickerAbsorbing() { wheelPicker(.nested, absorb: true) }
    func testWheelsNestedDatePickerAbsorbing() { wheelDate(.nested, absorb: true) }
    func testWheelsNestedSliderAbsorbing() { slider(.nested, absorb: true) }
    func testWheelsPagerPickerAbsorbing() { wheelPicker(.pager, absorb: true) }
    func testWheelsPagerDatePickerAbsorbing() { wheelDate(.pager, absorb: true) }
    func testWheelsPagerSliderAbsorbing() { slider(.pager, absorb: true) }

    /// Sanity of the readouts (native ones included): a drag on the fillers scrolls, a swipe on page 0's fillers pages.
    func testWheelsPlainFillerDragScrolls() {
        let app = launchWheels(.plain)
        let f = app.staticTexts["Filler 1"]
        XCTAssertTrue(f.waitForExistence(timeout: 5))
        let a = f.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: -250)), withVelocity: .slow, thenHoldForDuration: 0.3)
        XCTAssertGreaterThan(Int(info(app)["y"] ?? "") ?? 0, 100, "a filler drag scrolls the content")
    }

    func testWheelsPagerFillerSwipePages() {
        let app = launchWheels(.pager)
        let f = app.staticTexts["Filler 1"]
        XCTAssertTrue(f.waitForExistence(timeout: 5))
        let a = f.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: -220, dy: 0)), withVelocity: .fast, thenHoldForDuration: 0)
        Thread.sleep(forTimeInterval: 1.0)
        XCTAssertGreaterThan(Int(info(app)["ox"] ?? "") ?? 0, 100, "a filler swipe pages")
    }

    /// Measurement (PICKER-s1): a horizontal swipe that starts on page 0's wheel picker. 27.0 native neither pages nor turns
    /// the wheel (ox = 0, pick = 0); ZTron's 45° cone pages. The lane logs record `ox` and `pick` per OS and lane.
    func testWheelsPagerHorizontalSwipeOnTheWheelMeasure() {
        let app = launchWheels(.pager)
        let wheel = element(app, "ctl.picker.wheel")
        XCTAssertTrue(wheel.waitForExistence(timeout: 5))
        let a = wheel.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: -220, dy: 0)), withVelocity: .fast, thenHoldForDuration: 0)
        Thread.sleep(forTimeInterval: 1.0)
        let i = info(app)
        print("UICTL measure wheelSwipe ox=\(i["ox"] ?? "?") pick=\(values(app)["pick"] ?? "?")")
    }

    // MARK: Menu

    /// A tap opens the menu, a tap on an item chooses it.
    func testMenuTapPicksAnItem() {
        let app = launch()
        app.buttons["ctl.menu"].tap()
        let beta = app.buttons["Beta"]
        XCTAssertTrue(beta.waitForExistence(timeout: 8), "a tap on the Menu opens it")
        beta.tap()
        XCTAssertEqual(waitValues(app) { $0["menu"] == "beta" }["menu"], "beta", "the tapped item is chosen")
        assertStayedAtTop(app, "menu")
    }

    /// Press, drag onto an item and lift in one gesture chooses the item under the finger.
    func testMenuPressDragReleasePicksAnItem() {
        let app = launch()
        let a = app.buttons["ctl.menu"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        a.press(forDuration: 0.6, thenDragTo: a.withOffset(CGVector(dx: 0, dy: 60)), withVelocity: .slow, thenHoldForDuration: 0.4)
        let v = waitValues(app) { $0["menu"] != "none" }
        XCTAssertNotEqual(v["menu"], "none", "press, drag and release chooses an item")
        assertStayedAtTop(app, "menu drag")
    }

    // MARK: ColorPicker

    /// A tap on the row opens the system colour picker (a sheet); a tap on its first favourite (black) reports a colour through
    /// the binding. Where the first tap has to land differs per OS: the whole row on 27 and 18, the small colour well at its
    /// right end on 17 (the row's accessibility activation point misses it), so the activation point is tried first, then the well.
    func testColorPickerOpensAndReportsAColor() {
        let app = launch()
        let row = app.descendants(matching: .any).matching(identifier: "ctl.color").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        let picker = app.otherElements["UIColorPicker"]
        row.tap()
        if !picker.waitForExistence(timeout: 4) { row.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.5)).tap() }
        XCTAssertTrue(picker.waitForExistence(timeout: 12), "a tap on the ColorPicker opens the picker")
        let favorite = picker.collectionViews.firstMatch.cells.element(boundBy: 0)
        XCTAssertTrue(favorite.waitForExistence(timeout: 5), "the picker shows its favourites")
        favorite.tap()
        let v = waitValues(app) { (Int($0["colorChanges"] ?? "") ?? 0) >= 1 }
        XCTAssertGreaterThanOrEqual(Int(v["colorChanges"] ?? "") ?? 0, 1, "the picker reported a new colour")
        let bar = app.navigationBars["Color"]
        if bar.exists { bar.buttons.element(boundBy: bar.buttons.count - 1).tap() }
        assertStayedAtTop(app, "colour picker")
    }
}
