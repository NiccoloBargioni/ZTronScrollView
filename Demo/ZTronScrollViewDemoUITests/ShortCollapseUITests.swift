import XCTest

/// D100 (`fittingScroll:`, docs/design/M8b-s8-d100-collapse-fitting.md §6, T1-T20 except the T16 cost run): the short-content
/// page (`-ZTronScreen shortContent`, `.fixed(min: 64, max: 240)`, centred) with `-ZTronShortScroll collapse`. The travel
/// `E` is read from the app (`omax − omin`, the geometry's maximum and minimum content offset), the lift `L` and the stretch
/// at rest from the readout before any gesture. Every test checks `content.body == 0` and `header.builder == 0` after its
/// gestures (S4). `ZS_DEMO_FORCED=1` (scripts/test-demo-ui.sh --forced) adds -ZTronForceAllFallbacks.
final class ShortCollapseUITests: XCTestCase {
    private var forced: Bool { ProcessInfo.processInfo.environment["ZS_DEMO_FORCED"] == "1" }
    private var path: String { forced ? "forced" : "preferred" }

    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() { XCUIDevice.shared.orientation = .portrait }

    // MARK: configurations

    struct Config: CustomStringConvertible {
        var collapse = "compress"            // compress | slide1 | slide0.5
        var fitting = "top"                  // top | pinned | follows
        var pull = "preserve"                // preserve | stretch
        var stretchContent = "magnified"     // magnified | size
        var description: String { "\(collapse)/\(fitting)/\(pull)\(pull == "stretch" ? "/" + stretchContent : "")" }
        var args: [String] {
            ["-ZTronShortCollapse", collapse, "-ZTronShortFitting", fitting, "-ZTronShortPull", pull,
             "-ZTronStretchContent", stretchContent]
        }
        var slides: Bool { collapse.hasPrefix("slide") }
        var follows: Bool { fitting == "follows" }
    }

    /// T1 / T2's 13 cells (§6, skeptic 13: the `.keepTextSize` cell).
    static let matrix: [Config] = {
        var out: [Config] = []
        for f in ["top", "pinned", "follows"] { for p in ["preserve", "stretch"] { out.append(Config(collapse: "compress", fitting: f, pull: p)) } }
        for f in ["top", "follows"] { out.append(Config(collapse: "slide0.5", fitting: f)) }
        for f in ["top", "follows"] { for p in ["preserve", "stretch"] { out.append(Config(collapse: "slide1", fitting: f, pull: p)) } }
        out.append(Config(collapse: "compress", fitting: "follows", pull: "stretch", stretchContent: "size"))
        return out
    }()

    // MARK: harness

    private func launch(_ c: Config, _ extra: [String] = [], scroll: String = "collapse", rows: Int = 2) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronScreen", "shortContent", "-ZTronShortScroll", scroll, "-ZTronShortRows", "\(rows)"]
            + c.args + extra + (forced ? ["-ZTronForceAllFallbacks"] : [])
        app.launch()
        XCTAssertTrue(app.buttons["Reset"].waitForExistence(timeout: 20))
        app.buttons["Reset"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        return app
    }

    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    struct Info {
        var counters: [String: Int]
        var raw: String
        func double(_ n: String) -> Double {
            raw.components(separatedBy: " ").first { $0.hasPrefix(n + "=") }.flatMap { Double($0.dropFirst(n.count + 1)) } ?? -9999
        }
        var p: Double { double("p") }
        var y: Double { double("y") }
        var travel: Double { double("omax") - double("omin") }
    }

    @discardableResult
    private func info(_ app: XCUIApplication, _ tag: String) -> Info {
        app.buttons["Info"].tap()
        Thread.sleep(forTimeInterval: 0.4)
        var counters: [String: Int] = [:]
        for k in ["content.body", "header.builder", "header.frame", "refresh.actions", "header.measure"] {
            counters[k] = Int(app.staticTexts["counter.\(k)"].value as? String ?? "") ?? -2
        }
        let raw = app.staticTexts["stateInfo"].value as? String ?? ""
        print("SHORT \(path) \(tag) \(raw) \(counters.sorted { $0.key < $1.key })")
        return Info(counters: counters, raw: raw)
    }

    private var scroller: (XCUIApplication) -> XCUIElement { { app in app.descendants(matching: .any)["short.scroller"].firstMatch } }

    /// A drag of `dy` points (negative: up) from the normalized point `from` of the scroll view, at `v` pt/s, held `hold`
    /// seconds, released. `slop`: the pan's start slop, added to the distance so the content moves by `dy`.
    private func drag(_ app: XCUIApplication, dy: CGFloat, from: CGFloat? = nil, v: CGFloat = 400, hold: TimeInterval = 0.3,
                      slop: CGFloat = 10) {
        let start = scroller(app).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: from ?? (dy < 0 ? 0.85 : 0.3)))
        let d = dy < 0 ? dy - slop : dy + slop
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: d)),
                    withVelocity: XCUIGestureVelocity(rawValue: v), thenHoldForDuration: hold)
    }

    private func assertNoBodies(_ i: Info, _ tag: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(i.counters["content.body"], 0, "\(tag): content.body 0", file: file, line: line)
        XCTAssertEqual(i.counters["header.builder"], 0, "\(tag): header.builder 0", file: file, line: line)
    }

    private func assertCollapsed(_ i: Info, _ tag: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(i.p, 1, accuracy: 0.005, "\(tag): collapsed (\(i.raw))", file: file, line: line)
        XCTAssertEqual(i.y, i.double("omax"), accuracy: 0.5, "\(tag): at the collapsed end, no residual overshoot", file: file, line: line)
    }

    private func assertExpanded(_ i: Info, _ tag: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(i.p, 0, accuracy: 0.005, "\(tag): expanded (\(i.raw))", file: file, line: line)
        XCTAssertEqual(i.y, i.double("omin"), accuracy: 0.5, "\(tag): at rest", file: file, line: line)
    }

    /// Header bottom − first row top (points): the seam while the content's top is at the header's bottom edge (a
    /// failure when either element is missing).
    private func seam(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) -> CGFloat? {
        let box = element(app, "header.box"), row = element(app, "header.row.0")
        guard box.exists, row.exists else {
            XCTFail("seam: header.box \(box.exists), header.row.0 \(row.exists)", file: file, line: line)
            return nil
        }
        return box.frame.maxY - row.frame.minY
    }

    private func headerHeight(_ app: XCUIApplication) -> CGFloat {
        let box = element(app, "header.box")
        return box.exists ? box.frame.height : 0
    }

    // MARK: T1 / T2 / T3

    /// T1: a drag up of 300 pt, held, released: collapsed after 2 s and still after 3 s more (no slow drift back).
    func testT1DragUpCollapsesAndStays() {
        for c in Self.matrix {
            let app = launch(c)
            let rest = info(app, "T1 \(c) rest")
            XCTAssertGreaterThan(rest.travel, 1, "\(c): a travel (\(rest.raw))")
            drag(app, dy: -300)
            Thread.sleep(forTimeInterval: 2.0)
            let a = info(app, "T1 \(c) settled")
            assertCollapsed(a, "T1 \(c)")
            if !c.slides { XCTAssertEqual(a.double("h"), 64, accuracy: 0.5, "T1 \(c): min height") }
            Thread.sleep(forTimeInterval: 3.0)
            let b = info(app, "T1 \(c) later")
            assertCollapsed(b, "T1 \(c) later")
            assertNoBodies(b, "T1 \(c)")
            app.terminate()
        }
    }

    /// T2: a drag up of 0.3 E, released: back to expanded; the lift (`.preserve .headerFollows`) or the stretch
    /// (`.stretch .headerFollows`) is L again.
    func testT2ShortDragReturnsToExpanded() {
        for c in Self.matrix {
            let app = launch(c)
            let rest = info(app, "T2 \(c) rest")
            drag(app, dy: -0.3 * CGFloat(rest.travel))
            Thread.sleep(forTimeInterval: 2.0)
            let a = info(app, "T2 \(c) settled")
            assertExpanded(a, "T2 \(c)")
            XCTAssertEqual(a.double("lift"), rest.double("lift"), accuracy: 0.5, "T2 \(c): lift L")
            XCTAssertEqual(a.double("st"), rest.double("st"), accuracy: 0.5, "T2 \(c): stretch at rest")
            if c.follows && c.pull == "preserve" && !c.slides {
                XCTAssertGreaterThan(rest.double("lift"), 1, "T2 \(c): fitting content follows with a lift")
            }
            assertNoBodies(a, "T2 \(c)")
            app.terminate()
        }
    }

    /// T3: a drag up of 0.7 E, released: collapsed (the nearer end).
    func testT3LongerDragCollapses() {
        for c in [Config(collapse: "compress", fitting: "top"), Config(collapse: "compress", fitting: "follows"),
                  Config(collapse: "slide1", fitting: "top")] {
            let app = launch(c)
            let rest = info(app, "T3 \(c) rest")
            drag(app, dy: -0.7 * CGFloat(rest.travel))
            Thread.sleep(forTimeInterval: 2.0)
            let a = info(app, "T3 \(c)")
            assertCollapsed(a, "T3 \(c)")
            assertNoBodies(a, "T3 \(c)")
            app.terminate()
        }
    }

    // MARK: T4 fling, T5 / T6 from collapsed, T7 .bounce

    /// T4: a fling up collapses with no residual overshoot after 1.5 s.
    func testT4FlingCollapses() {
        for c in [Config(collapse: "compress", fitting: "top"),
                  Config(collapse: "slide0.5", fitting: "follows", pull: "stretch")] {
            let app = launch(c)
            drag(app, dy: -80, v: 1500, hold: 0)
            Thread.sleep(forTimeInterval: 1.5)
            let a = info(app, "T4 \(c)")
            assertCollapsed(a, "T4 \(c)")
            assertNoBodies(a, "T4 \(c)")
            app.terminate()
        }
    }

    /// T5: from collapsed, a drag down of 400 pt expands, triggers the refresher, and the hold ends back at rest.
    func testT5PullFromCollapsedRefreshes() {
        for c in [Config(collapse: "compress", fitting: "follows"), Config(collapse: "compress", fitting: "top", pull: "stretch")] {
            let app = launch(c)
            let rest = info(app, "T5 \(c) rest")
            drag(app, dy: -300)
            Thread.sleep(forTimeInterval: 1.5)
            assertCollapsed(info(app, "T5 \(c) collapsed"), "T5 \(c)")
            // From the header's top (the scroll view's top), down by the travel and 280 pt of pull past it (the
            // rubber-banded pull then passes the trigger), kept on the screen.
            let frame = scroller(app).frame, window = app.windows.firstMatch.frame
            let room = window.maxY - (frame.minY + 0.03 * frame.height) - 20
            drag(app, dy: min(CGFloat(rest.travel) + 280, room), from: 0.03, v: 600, hold: 0.3)
            Thread.sleep(forTimeInterval: 3.5)
            let a = info(app, "T5 \(c) after")
            XCTAssertGreaterThanOrEqual(a.counters["refresh.actions"] ?? 0, 1, "T5 \(c): the refresher ran")
            assertExpanded(a, "T5 \(c)")
            XCTAssertEqual(a.double("st"), rest.double("st"), accuracy: 0.5, "T5 \(c): stretch back to rest")
            assertNoBodies(a, "T5 \(c)")
            app.terminate()
        }
    }

    /// T6: from collapsed, a drag down of 0.2 E stays collapsed.
    func testT6SmallPullFromCollapsedStays() {
        let c = Config(collapse: "compress", fitting: "top")
        let app = launch(c)
        let rest = info(app, "T6 rest")
        drag(app, dy: -300)
        Thread.sleep(forTimeInterval: 1.5)
        drag(app, dy: 0.2 * CGFloat(rest.travel))
        Thread.sleep(forTimeInterval: 2.0)
        let a = info(app, "T6")
        assertCollapsed(a, "T6")
        assertNoBodies(a, "T6")
    }

    /// T7 (regression): `.bounce`, a drag up of 300 pt rubber-bands (the header compresses) and comes back to rest.
    func testT7BounceStillRubberBands() {
        for c in [Config(collapse: "compress", fitting: "top"), Config(collapse: "compress", fitting: "follows")] {
            let app = launch(c, scroll: "bounce")
            let rest = info(app, "T7 \(c) rest")
            XCTAssertEqual(rest.travel, 0, accuracy: 0.5, "T7 \(c): no travel with .bounce on fitting content")
            drag(app, dy: -300)
            Thread.sleep(forTimeInterval: 2.0)
            let a = info(app, "T7 \(c)")
            assertExpanded(a, "T7 \(c)")
            XCTAssertLessThan(a.double("hmin"), 239, "T7 \(c): the header compressed with the rubber band")
            assertNoBodies(a, "T7 \(c)")
            app.terminate()
        }
    }

    // MARK: T8 / T9 rows while collapsed

    /// T8: rows added (animated) while collapsed until the content overflows: still collapsed, the seam kept.
    func testT8AddRowsWhileCollapsed() {
        let c = Config(collapse: "compress", fitting: "follows")
        let app = launch(c)
        drag(app, dy: -300)
        Thread.sleep(forTimeInterval: 1.5)
        assertCollapsed(info(app, "T8 collapsed"), "T8")
        let viewport = scroller(app).frame.height
        var rows = 2
        while CGFloat(rows) * 50 < viewport - 240 + 100 {
            app.buttons["short.add"].tap()
            rows += 1
            Thread.sleep(forTimeInterval: 1.0)
            let a = info(app, "T8 rows \(rows)")
            XCTAssertEqual(a.p, 1, accuracy: 0.005, "T8 rows \(rows): still collapsed")
            if let s = seam(app) { XCTAssertEqual(s, 0, accuracy: 0.5, "T8 rows \(rows): seam") }
        }
        // Each tap is a parent rebuild: only the inserted rows' bodies run, and the header's builder runs at most once per
        // rebuild (a new builder closure is applied, R7: 17.5 runs it, 27.0 skips it), never because of the collapse.
        let a = info(app, "T8 end")
        XCTAssertLessThanOrEqual(a.counters["content.body"] ?? 99, rows - 2, "T8: only the inserted rows' bodies")
        XCTAssertLessThanOrEqual(a.counters["header.builder"] ?? 99, rows - 2, "T8: header.builder ≤ 1 per rebuild")
    }

    /// T9: long content scrolled to its end, rows removed until it fits: still collapsed.
    func testT9RemoveRowsAtTheBottom() {
        let c = Config(collapse: "compress", fitting: "top")
        let app = launch(c, rows: 14)
        drag(app, dy: -500, v: 800)
        Thread.sleep(forTimeInterval: 0.5)
        drag(app, dy: -500, v: 800)
        Thread.sleep(forTimeInterval: 2.0)
        let bottom = info(app, "T9 bottom")
        XCTAssertEqual(bottom.y, bottom.double("omax"), accuracy: 0.5, "T9: at the content's end")
        let viewport = scroller(app).frame.height
        var rows = 14
        while CGFloat(rows) * 50 > viewport - 240 - 60 && rows > 1 {
            app.buttons["short.remove"].tap()
            rows -= 1
            Thread.sleep(forTimeInterval: 0.9)
        }
        Thread.sleep(forTimeInterval: 1.0)
        let a = info(app, "T9 fitting (\(rows) rows)")
        assertCollapsed(a, "T9")
        if let s = seam(app) { XCTAssertEqual(s, 0, accuracy: 0.5, "T9: seam") }
    }

    // MARK: T10 rotation

    /// T10: a rotation to landscape and back while collapsed: still collapsed, the content where it was (S7).
    func testT10RotationWhileCollapsed() {
        for c in [Config(collapse: "compress", fitting: "top"), Config(collapse: "slide1", fitting: "follows")] {
            let app = launch(c)
            drag(app, dy: -300)
            Thread.sleep(forTimeInterval: 1.5)
            assertCollapsed(info(app, "T10 \(c) collapsed"), "T10 \(c)")
            let before = element(app, "header.row.0").frame
            XCUIDevice.shared.orientation = .landscapeLeft
            Thread.sleep(forTimeInterval: 2.0)
            let l = info(app, "T10 \(c) landscape")
            XCTAssertEqual(l.p, 1, accuracy: 0.005, "T10 \(c): collapsed in landscape")
            XCUIDevice.shared.orientation = .portrait
            Thread.sleep(forTimeInterval: 2.0)
            let a = info(app, "T10 \(c) portrait")
            assertCollapsed(a, "T10 \(c) back")
            let after = element(app, "header.row.0").frame
            XCTAssertEqual(after.midY, before.midY, accuracy: 0.5, "T10 \(c): row 0 back where it was (\(before) → \(after))")
            assertNoBodies(a, "T10 \(c)")
            app.terminate()
        }
    }

    // MARK: T11 counters

    /// T11: counters over T1's gesture with `.stretch .keepTextSize .headerFollows`.
    func testT11CountersOverACollapse() {
        let c = Config(collapse: "compress", fitting: "follows", pull: "stretch", stretchContent: "size")
        let app = launch(c)
        drag(app, dy: -300)
        Thread.sleep(forTimeInterval: 2.0)
        drag(app, dy: 300)
        Thread.sleep(forTimeInterval: 2.0)
        let a = info(app, "T11")
        assertExpanded(a, "T11 back")
        assertNoBodies(a, "T11")
        XCTAssertGreaterThan(a.counters["header.frame"] ?? 0, 0, "T11: the frame leaf ran")
    }

    // MARK: T12 / T13 snap and bounce settings

    /// T12: `snap: .afterFinishAccelerating()`, a release with velocity mid-travel: rests at an end after the decay.
    func testT12SnapAfterDecelerating() {
        let c = Config(collapse: "compress", fitting: "top")
        let app = launch(c, ["-ZTronShortSnap", "after"])
        let rest = info(app, "T12 rest")
        drag(app, dy: -0.4 * CGFloat(rest.travel), v: 500, hold: 0)
        Thread.sleep(forTimeInterval: 3.0)
        let a = info(app, "T12")
        XCTAssertTrue(abs(a.p) < 0.005 || abs(a.p - 1) < 0.005, "T12: at an end (\(a.raw))")
        assertNoBodies(a, "T12")
    }

    /// T13: `ztronScrollBounceBehavior(.basedOnSize)`: `.bounce` on fitting content does not move; `.collapse` collapses.
    func testT13BasedOnSize() {
        let c = Config(collapse: "compress", fitting: "top")
        // Without the refresher (a refresher bounces at any size, as UIKit's refresh control).
        var app = launch(c, ["-ZTronShortBounce", "basedOnSize", "-ZTronShortRefresher", "0"], scroll: "bounce")
        drag(app, dy: -300)
        Thread.sleep(forTimeInterval: 2.0)
        var a = info(app, "T13 bounce")
        assertExpanded(a, "T13 bounce")
        XCTAssertGreaterThanOrEqual(a.double("hmin"), 239.5, "T13 bounce: no drag (the header never compressed)")
        app.terminate()
        app = launch(c, ["-ZTronShortBounce", "basedOnSize", "-ZTronShortRefresher", "0"])
        drag(app, dy: -300)
        Thread.sleep(forTimeInterval: 2.0)
        a = info(app, "T13 collapse")
        assertCollapsed(a, "T13 collapse")
        assertNoBodies(a, "T13")
    }

    // MARK: T14 accessibility

    /// The `header.` identifiers VoiceOver reaches (the demo's `VoiceOverTree`, read on Info).
    private func voiceOver(_ app: XCUIApplication) -> [String] {
        _ = info(app, "vo")
        let raw = element(app, "vo.header").value as? String ?? ""
        return raw.split(separator: ",").map(String.init)
    }

    /// T14: collapsed to 64 pt the header is in the tree at 64 pt; collapsed to 0 it is absent and not hittable (PA4).
    func testT14AccessibilityCollapsed() {
        let c = Config(collapse: "compress", fitting: "top")
        var app = launch(c)
        drag(app, dy: -300)
        Thread.sleep(forTimeInterval: 1.5)
        assertCollapsed(info(app, "T14 64"), "T14 64")
        XCTAssertEqual(headerHeight(app), 64, accuracy: 0.5, "T14: 64 pt in the tree")
        XCTAssertTrue(voiceOver(app).contains("header.box"), "T14: VoiceOver reaches the 64 pt header")
        app.terminate()
        app = launch(c, ["-ZTronShortMin", "0"])
        drag(app, dy: -300)
        Thread.sleep(forTimeInterval: 1.5)
        let a = info(app, "T14 0")
        assertCollapsed(a, "T14 0")
        let box = element(app, "header.box")
        XCTAssertFalse(box.exists && box.isHittable && box.frame.height > 0.5, "T14: the 0 pt header is not hittable")
        XCTAssertFalse(voiceOver(app).contains("header.box"), "T14: VoiceOver does not reach the 0 pt header")
        assertNoBodies(a, "T14")
    }

    // MARK: T15 zoom

    /// T15: zoomable, pinched to 2×, then a drag up: collapses, the seam kept.
    func testT15PinchThenCollapse() {
        let c = Config(collapse: "compress", fitting: "follows")
        let app = launch(c, ["-ZTronShortZoomable", "1"])
        element(app, "header.row.0").pinch(withScale: 2, velocity: 2)
        Thread.sleep(forTimeInterval: 2.0)
        let z = info(app, "T15 zoomed")
        XCTAssertGreaterThan(z.double("z"), 1.3, "T15: zoomed in")
        let rest = z
        drag(app, dy: -CGFloat(max(300, rest.travel + 60)))
        Thread.sleep(forTimeInterval: 2.0)
        let a = info(app, "T15 collapsed")
        assertCollapsed(a, "T15")
        if let s = seam(app) { XCTAssertEqual(s, 0, accuracy: 0.5, "T15: seam") }
        assertNoBodies(a, "T15")
    }

    // MARK: T17 backdrop tail

    private struct Pixels {
        let width: Int, height: Int, scale: CGFloat, bytes: [UInt8]
        func rgb(_ x: CGFloat, _ y: CGFloat) -> (r: CGFloat, g: CGFloat, b: CGFloat) {
            let c = min(width - 1, max(0, Int(x * scale))), r = min(height - 1, max(0, Int(y * scale)))
            let i = (r * width + c) * 4
            return (CGFloat(bytes[i]) / 255, CGFloat(bytes[i + 1]) / 255, CGFloat(bytes[i + 2]) / 255)
        }
        func isOrange(_ x: CGFloat, _ y: CGFloat) -> Bool {
            let p = rgb(x, y); return p.r > 0.9 && p.g > 0.35 && p.g < 0.65 && p.b < 0.15
        }
        /// The header's gradient (indigo to teal, faded to black): saturated or dark, and not the backdrop.
        func isHeader(_ x: CGFloat, _ y: CGFloat) -> Bool {
            let p = rgb(x, y)
            if isOrange(x, y) { return false }
            return max(p.r, p.g, p.b) - min(p.r, p.g, p.b) > 0.25 || (p.r + p.g + p.b) / 3 < 0.5
        }
    }

    private func pixels(_ app: XCUIApplication) -> Pixels? {
        guard let cg = XCUIScreen.main.screenshot().image.cgImage,
              let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let w = cg.width, h = cg.height
        var px = [UInt8](repeating: 0, count: w * h * 4)
        guard let ctx = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        return Pixels(width: w, height: h, scale: CGFloat(w) / app.windows.firstMatch.frame.width, bytes: px)
    }

    /// T17 (Q8 b): `.slideBehind(0.5)` with a backdrop over one row: at rest no backdrop pixel below the content; collapsed
    /// no header pixel below the content (the tail covers it).
    func testT17BackdropTail() {
        let c = Config(collapse: "slide0.5", fitting: "top")
        let app = launch(c, ["-ZTronShortBackdrop", "1"], rows: 1)
        let frame = scroller(app).frame
        let x = frame.midX + 40
        var row = element(app, "header.row.0").frame
        guard let rest = pixels(app) else { return XCTFail("T17: no screenshot") }
        let restOrange = stride(from: row.maxY + 2, to: frame.maxY - 2, by: 2).filter { rest.isOrange(x, $0) }.count
        XCTAssertEqual(restOrange, 0, "T17 rest: no backdrop below the content (row \(row), scroller \(frame))")
        drag(app, dy: -300)
        Thread.sleep(forTimeInterval: 1.5)
        let a = info(app, "T17 collapsed")
        assertCollapsed(a, "T17")
        row = element(app, "header.row.0").frame
        guard let col = pixels(app) else { return XCTFail("T17: no screenshot") }
        let bottom = min(frame.maxY - 2, frame.minY + 240)
        let ys = stride(from: row.maxY + 2, to: bottom, by: 2).filter { col.isHeader(x, $0) }
        XCTAssertTrue(ys.isEmpty, "T17 collapsed: header pixels below the content at y \(ys.prefix(6)) (row \(row))")
        assertNoBodies(a, "T17")
    }

    // MARK: T18 partial fit

    /// T18: content that overflows by less than the travel (0 < N < 176): a long drag collapses fully; a release at 0.35 /
    /// 0.65 of the travel rests at the nearer end.
    func testT18PartialFit() {
        let c = Config(collapse: "compress", fitting: "top")
        var app = launch(c)
        let viewport = scroller(app).frame.height
        app.terminate()
        let rows = Int(((viewport - 240) / 50).rounded(.down)) + 2   // N in (50, 100]
        app = launch(c, rows: rows)
        let rest = info(app, "T18 rest (\(rows) rows, viewport \(viewport))")
        XCTAssertEqual(rest.travel, 176, accuracy: 0.5, "T18: the travel is the band")
        drag(app, dy: -300)
        Thread.sleep(forTimeInterval: 1.5)
        assertCollapsed(info(app, "T18 long"), "T18 long")
        app.buttons["header.expand"].tap()
        Thread.sleep(forTimeInterval: 1.5)
        drag(app, dy: -0.35 * 176)
        Thread.sleep(forTimeInterval: 1.5)
        assertExpanded(info(app, "T18 0.35"), "T18 0.35")
        drag(app, dy: -0.65 * 176)
        Thread.sleep(forTimeInterval: 1.5)
        let a = info(app, "T18 0.65")
        assertCollapsed(a, "T18 0.65")
        assertNoBodies(a, "T18")
    }

    // MARK: T19 endRefreshing while collapsed

    /// T19 (skeptic 4): `.compress .headerFollows .preserve` with the refresher: a refresh begun at rest, the header
    /// collapsed by a drag during the hold, then `endRefreshing()`: still collapsed, the seam kept through the retraction.
    func testT19EndRefreshingWhileCollapsed() {
        let c = Config(collapse: "compress", fitting: "follows")
        let app = launch(c)
        app.buttons["short.refresh"].tap()
        Thread.sleep(forTimeInterval: 1.2)
        drag(app, dy: -400)
        Thread.sleep(forTimeInterval: 1.5)
        let held = info(app, "T19 held collapsed")
        assertCollapsed(held, "T19 held")
        app.buttons["short.endRefresh"].tap()
        var worst: CGFloat = 0
        for _ in 0..<6 {
            if let s = seam(app) { worst = max(worst, abs(s)) }
            Thread.sleep(forTimeInterval: 0.15)
        }
        Thread.sleep(forTimeInterval: 1.0)
        let a = info(app, "T19 after")
        assertCollapsed(a, "T19 after")
        if let s = seam(app) { worst = max(worst, abs(s)) }
        XCTAssertLessThanOrEqual(worst, 0.5, "T19: seam through the retraction")
        assertNoBodies(a, "T19")
    }

    /// T19b (d100-ui, the seam lab's held refresh begun collapsed): `beginRefreshing()` while collapsed, then
    /// `endRefreshing()`: the hold enters and leaves the slack away from the edge; the header stays collapsed and the
    /// content stays at its bottom edge (`.headerFollows`: `L` shrinks and grows by `a · hold`).
    func testT19bBeginRefreshingWhileCollapsed() {
        let c = Config(collapse: "compress", fitting: "follows")
        let app = launch(c)
        drag(app, dy: -300)
        Thread.sleep(forTimeInterval: 1.5)
        assertCollapsed(info(app, "T19b collapsed"), "T19b")
        for (button, tag) in [("short.refresh", "begin"), ("short.endRefresh", "end")] {
            app.buttons[button].tap()
            var worst: CGFloat = 0
            for _ in 0..<5 {
                if let s = seam(app) { worst = max(worst, abs(s)) }
                Thread.sleep(forTimeInterval: 0.15)
            }
            Thread.sleep(forTimeInterval: 1.0)
            let a = info(app, "T19b \(tag)")
            assertCollapsed(a, "T19b \(tag)")
            if let s = seam(app) { worst = max(worst, abs(s)) }
            XCTAssertLessThanOrEqual(worst, 0.5, "T19b \(tag): seam")
            assertNoBodies(a, "T19b \(tag)")
        }
    }

    // MARK: T20 scrollTo(edge: .bottom)

    /// T20 (skeptic 10, Q7 b): `ZTronScrollPosition.scrollTo(edge: .bottom)` on fitting content goes to the collapsed end.
    func testT20ScrollToBottomCollapses() {
        let c = Config(collapse: "compress", fitting: "top")
        let app = launch(c, ["-ZTronShortPosition", "1"])
        app.buttons["short.bottom"].tap()
        Thread.sleep(forTimeInterval: 1.5)
        let a = info(app, "T20 bottom")
        assertCollapsed(a, "T20")
        app.buttons["short.top"].tap()
        Thread.sleep(forTimeInterval: 1.5)
        let b = info(app, "T20 top")
        assertExpanded(b, "T20 top")
        // Each tap writes the position binding (@State): a parent rebuild, so the header's builder may run once per tap (R7).
        XCTAssertEqual(b.counters["content.body"], 0, "T20: content.body 0")
        XCTAssertLessThanOrEqual(b.counters["header.builder"] ?? 99, 2, "T20: header.builder ≤ 1 per rebuild")
    }

    // MARK: G0 (Q11, docs only)

    /// G0: UIKit's large title over a 3-row table (its range is 0). Gestures from 0.8 of the table, 2 s apart: a drag up
    /// of 300 pt held 0.3 s (T1 / T7's drag), a drag up of 30 pt held 0.3 s (inside the title's 52 pt), a drag up of 50 pt
    /// lifted at once, a fling up. After each: the bar height and the offset at rest (`top` = the rest), the largest
    /// offset during the gesture (`ymax`, the rubber band's peak), the smallest bar height (`barmin`, the large title's
    /// transient collapse), the content and bounds heights, the offset and pan velocity at the lift (`lift`). Asserts
    /// nothing (for the docs).
    func testG0UIKitLargeTitleReference() {
        let app = XCUIApplication()
        app.launchArguments = ["-ZTronScreen", "shortContent", "-ZTronShortHost", "uikit"]
        app.launch()
        let infoButton = app.buttons["g0.info"]
        XCTAssertTrue(infoButton.waitForExistence(timeout: 20))
        func read(_ tag: String) {
            infoButton.tap()
            Thread.sleep(forTimeInterval: 0.3)
            print("SHORT G0 \(tag) \(app.staticTexts["g0.state"].value as? String ?? "?")")
        }
        Thread.sleep(forTimeInterval: 1.0)
        read("rest")
        let table = app.tables.firstMatch
        let start = table.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
        func drag(_ dy: CGFloat, _ v: XCUIGestureVelocity, hold: TimeInterval, _ tag: String) {
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -dy)), withVelocity: v,
                        thenHoldForDuration: hold)
            Thread.sleep(forTimeInterval: 2.0)
            read(tag)
        }
        drag(310, XCUIGestureVelocity(rawValue: 400), hold: 0.3, "after drag up 300 held")
        drag(40, XCUIGestureVelocity(rawValue: 400), hold: 0.3, "after drag up 30 held")
        drag(60, XCUIGestureVelocity(rawValue: 400), hold: 0, "after drag up 50 lifted")
        drag(250, .fast, hold: 0, "after fling up")
    }

    // MARK: G0b (D108, item 68): UIKit's large title by content length

    /// G0b: UIKit's large title (`-ZTronShortHost uikit`, `-ZTronG0Overflow <pt>` = the content's own range after the first
    /// layout) for content that fits (3 rows), that overflows by about 20 and 45 pt (less than the title's 52 pt range),
    /// and long content (40 rows). Gestures from 0.8 of the table, 2.5 s apart (the table first dragged back to the top): a
    /// drag up of 300 pt held 0.3 s, of 30 pt held 0.3 s, of 50 pt lifted at once, a fling up, and a partial collapse (26 pt)
    /// held still 1.0 s before the lift. After each, `g0.state` prints the bar height and offset at rest, the peak and the
    /// smallest bar, the lift's offset and velocity and `curve=` (per frame since the lift: time, offset, bar height).
    /// Asserts nothing (the table of rest-expanded's design).
    func testG0bUIKitLargeTitleByLength() {
        // "plain": the same table without the large title (`-ZTronG0Large 0`, alwaysBounceVertical): is the quick settle of a
        // slow small release the title's or UIScrollView's own?
        for (name, rows, overflow) in [("fits", 3, ""), ("n20", 3, "20"), ("n45", 3, "45"), ("long", 40, ""), ("plain", 3, "")] {
            let app = XCUIApplication()
            app.launchArguments = ["-ZTronScreen", "shortContent", "-ZTronShortHost", "uikit", "-ZTronShortRows", "\(rows)"]
                + (overflow.isEmpty ? [] : ["-ZTronG0Overflow", overflow]) + (name == "plain" ? ["-ZTronG0Large", "0"] : [])
            app.launch()
            let infoButton = app.buttons["g0.info"]
            XCTAssertTrue(infoButton.waitForExistence(timeout: 20))
            func read(_ tag: String) {
                infoButton.tap()
                Thread.sleep(forTimeInterval: 0.3)
                print("SHORT G0B \(name) \(tag) \(app.staticTexts["g0.state"].value as? String ?? "?")")
            }
            Thread.sleep(forTimeInterval: 1.5)
            read("rest")
            let table = app.tables.firstMatch
            let start = table.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
            func toTop() {
                for _ in 0..<2 {
                    let top = table.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
                    top.press(forDuration: 0.05, thenDragTo: top.withOffset(CGVector(dx: 0, dy: 500)), withVelocity: .fast,
                              thenHoldForDuration: 0)
                    Thread.sleep(forTimeInterval: 2.0)
                }
            }
            func drag(_ dy: CGFloat, _ v: XCUIGestureVelocity, hold: TimeInterval, _ tag: String) {
                toTop()
                infoButton.tap()                       // reset the trackers (peak, smallest bar, lift, curve)
                Thread.sleep(forTimeInterval: 0.3)
                start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -dy)), withVelocity: v,
                            thenHoldForDuration: hold)
                Thread.sleep(forTimeInterval: 3.0)
                read(tag)
            }
            drag(310, XCUIGestureVelocity(rawValue: 400), hold: 0.3, "drag300held")
            drag(40, XCUIGestureVelocity(rawValue: 400), hold: 0.3, "drag30held")
            drag(60, XCUIGestureVelocity(rawValue: 400), hold: 0, "drag50lifted")
            drag(250, .fast, hold: 0, "fling")
            drag(36, XCUIGestureVelocity(rawValue: 400), hold: 1.0, "partial26held1s")
            // slow lifts (below UIKit's 250 pt/s gate: no fling): a partial collapse of 20 and of 40 pt
            drag(30, XCUIGestureVelocity(rawValue: 60), hold: 0, "slow20")
            drag(50, XCUIGestureVelocity(rawValue: 60), hold: 0, "slow40")
            app.terminate()
        }
    }

    // MARK: D108 `.collapse(rest: .expanded)` next to UIKit's large title (G0)

    /// D108: the large title over content that fits (G0's table, 3 rows of 44 pt, a 52 pt range) and the ZTron page with
    /// `.collapse(rest: .expanded)`, `.fixed(min: 188, max: 240)` (a 52 pt band), no lift, 3 rows of 44 pt, in the same run:
    /// the same seven gestures from 0.8 of the view, the table dragged back first. Per gesture: the smallest header
    /// (UIKit's bar, ZTron's drawn height) as the collapse reached, the height and offset at rest, and the release's
    /// settle time (the last frame more than 0.5 pt from the final offset: UIKit `CADisplayLink` on the table, ZTron
    /// `ShortCurveRecorder`). Tolerances: the collapse reached within 8 pt (the pans' own slop and the first-move
    /// hysteresis differ: G0b's drag30 varies 25.3 / 24.3 pt between iOS 27 and 17.5), the rest exact (0.5 pt), the settle
    /// time within 0.25 s (G0b's fixed-content settles spread 0.563-0.657 s over five gestures and two systems, the
    /// slow lifts 0.15-0.34 s).
    func testExpandedMatchesTheLargeTitleOverContentThatFits() {
        struct Gesture { var name: String; var dy: CGFloat; var v: CGFloat; var hold: TimeInterval }
        let gestures = [Gesture(name: "drag300held", dy: 310, v: 400, hold: 0.3), Gesture(name: "drag30held", dy: 40, v: 400, hold: 0.3),
                        Gesture(name: "drag50lifted", dy: 60, v: 400, hold: 0), Gesture(name: "fling", dy: 250, v: 1500, hold: 0),
                        Gesture(name: "partial26held1s", dy: 36, v: 400, hold: 1.0), Gesture(name: "slow20", dy: 30, v: 60, hold: 0),
                        Gesture(name: "slow40", dy: 50, v: 60, hold: 0)]
        func token(_ raw: String, _ name: String) -> Double {
            raw.components(separatedBy: " ").first { $0.hasPrefix(name + "=") }.flatMap { Double($0.dropFirst(name.count + 1)) } ?? -9999
        }
        // UIKit
        struct Result { var collapse: Double; var rest: Double; var restOffset: Double; var settle: Double }
        var uikit: [String: Result] = [:]
        var ztron: [String: Result] = [:]
        do {
            let app = XCUIApplication()
            app.launchArguments = ["-ZTronScreen", "shortContent", "-ZTronShortHost", "uikit", "-ZTronShortRows", "3"]
            app.launch()
            let infoButton = app.buttons["g0.info"]
            XCTAssertTrue(infoButton.waitForExistence(timeout: 20))
            func read() -> String {
                infoButton.tap()
                Thread.sleep(forTimeInterval: 0.3)
                return app.staticTexts["g0.state"].value as? String ?? ""
            }
            Thread.sleep(forTimeInterval: 1.5)
            _ = read()
            let table = app.tables.firstMatch
            let start = table.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
            for g in gestures {
                let top = table.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
                top.press(forDuration: 0.05, thenDragTo: top.withOffset(CGVector(dx: 0, dy: 500)), withVelocity: .fast, thenHoldForDuration: 0)
                Thread.sleep(forTimeInterval: 2.0)
                _ = read()
                start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -g.dy)),
                            withVelocity: XCUIGestureVelocity(rawValue: g.v), thenHoldForDuration: g.hold)
                Thread.sleep(forTimeInterval: 3.0)
                let raw = read()
                print("SHORT D108 uikit \(g.name) \(raw)")
                let bar = token(raw, "bar")
                uikit[g.name] = Result(collapse: bar - token(raw, "barmin"), rest: bar, restOffset: token(raw, "y"),
                                       settle: token(raw, "curve=settle"))
            }
            app.terminate()
        }
        do {
            let c = Config(collapse: "compress", fitting: "top", pull: "preserve")
            let app = launch(c, ["-ZTronShortMin", "188", "-ZTronShortRowHeight", "44", "-ZTronShortCurve", "1"], scroll: "expanded",
                             rows: 3)
            let rest = info(app, "rest")
            XCTAssertEqual(rest.double("h"), 240, accuracy: 0.5, "the header's resting height")
            for g in gestures {
                app.buttons["Reset"].tap()
                Thread.sleep(forTimeInterval: 1.0)
                let start = scroller(app).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
                start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -g.dy)),
                            withVelocity: XCUIGestureVelocity(rawValue: g.v), thenHoldForDuration: g.hold)
                Thread.sleep(forTimeInterval: 3.0)
                let i = info(app, g.name)
                assertNoBodies(i, g.name)
                ztron[g.name] = Result(collapse: 240 - i.double("hmin"), rest: i.double("h"), restOffset: i.y - rest.y,
                                       settle: i.double("curve=settle"))
            }
        }
        for g in gestures {
            guard let u = uikit[g.name], let z = ztron[g.name] else { XCTFail("\(g.name): no result"); continue }
            print("SHORT D108 \(path) \(g.name): uikit collapse \(u.collapse) rest \(u.rest) settle \(u.settle); ztron collapse \(z.collapse) rest \(z.rest) off \(z.restOffset) settle \(z.settle)")
            XCTAssertEqual(z.collapse, u.collapse, accuracy: 8, "\(g.name): the collapse reached")
            XCTAssertEqual(z.rest, 240, accuracy: 0.5, "\(g.name): rests expanded")
            XCTAssertEqual(z.restOffset, 0, accuracy: 0.5, "\(g.name): rests at the offset it started at")
            // A slow lift (no velocity) settles in 0.13-0.34 s in UIKit and 0.41 s here: the bounce's own return (item 93),
            // reported, not asserted; the lifts with a velocity settle alike.
            if g.v > 100 { XCTAssertEqual(z.settle, u.settle, accuracy: 0.25, "\(g.name): the release's settle time") }
        }
    }

    // MARK: G0c (D113, item 94): UIKit's large title over LONG content, and `.collapse(rest: .expanded)` next to it

    /// One gesture of G0c. `from` is the normalized start y in the view (0.8: a drag up; 0.3: a drag down), `dy` the distance
    /// (up from 0.8, down from 0.3; the pan's 10 pt start slop is part of it, see `slow(_:)`), `v` the drag speed in pt/s (below
    /// UIKit's 250 pt/s gate nothing decelerates), `hold` the seconds held before the lift. `prelude` runs first (settled
    /// 2.5 s) from the top.
    struct G0c {
        var name: String
        var dy: CGFloat
        var v: CGFloat
        var hold: TimeInterval
        var from: CGFloat = 0.8
        var prelude: (dy: CGFloat, v: CGFloat, hold: TimeInterval)? = nil
        /// The drag's signed distance: up (negative) from 0.8 of the view, down from 0.3.
        var travel: CGFloat { from < 0.5 ? dy : -dy }
        /// A slow lift `pt` points into the title's 52 pt range.
        static func slow(_ pt: CGFloat) -> G0c { G0c(name: "slow\(Int(pt))", dy: pt + 10, v: 60, hold: 0) }
    }

    /// The gestures: slow lifts at 10 / 20 / 26 / 30 / 40 / 48 pt of the 52 pt range, held 26 and 40, flicks up (a fast
    /// one, one at 300 and one at 600 pt/s over a short drag), flicks and slow drags down from collapsed, and drags that end
    /// in the top rubber band.
    static let g0c: [G0c] = [
        .slow(10), .slow(20), .slow(26), .slow(30), .slow(40), .slow(48),
        // the gate: the same 20 pt lift at 100 / 200 / 300 / 400 pt/s
        G0c(name: "v100", dy: 30, v: 100, hold: 0), G0c(name: "v200", dy: 30, v: 200, hold: 0),
        G0c(name: "v300", dy: 30, v: 300, hold: 0), G0c(name: "v400", dy: 30, v: 400, hold: 0),
        G0c(name: "held26", dy: 36, v: 400, hold: 1.0), G0c(name: "held40", dy: 50, v: 400, hold: 1.0),
        G0c(name: "flickUpFast", dy: 250, v: 1500, hold: 0), G0c(name: "flickUp300", dy: 60, v: 300, hold: 0),
        G0c(name: "flickUp600", dy: 60, v: 600, hold: 0),
        G0c(name: "flickDownFromCollapsed", dy: 40, v: 500, hold: 0, from: 0.3, prelude: (80, 60, 0)),
        G0c(name: "slowDown20FromCollapsed", dy: 30, v: 60, hold: 0, from: 0.3, prelude: (80, 60, 0)),
        G0c(name: "slowDown40FromCollapsed", dy: 50, v: 60, hold: 0, from: 0.3, prelude: (80, 60, 0)),
        G0c(name: "rubberBand100held", dy: 100, v: 400, hold: 0.3, from: 0.3),
        G0c(name: "rubberBandFlick", dy: 200, v: 1500, hold: 0, from: 0.3),
        G0c(name: "pullToRefresh", dy: 300, v: 400, hold: 0.3, from: 0.2),
        G0c(name: "pullFromTravel", dy: 120, v: 400, hold: 0.3, from: 0.3, prelude: (40, 60, 1.0)),
    ]

    private func g0cToken(_ raw: String, _ name: String) -> Double {
        raw.components(separatedBy: " ").first { $0.hasPrefix(name + "=") }.flatMap { Double($0.dropFirst(name.count + 1)) } ?? -9999
    }

    /// G0c reference: UIKit's large title over 40 rows (and, `refresh`, with a `UIRefreshControl`). Prints one row per gesture:
    /// `SHORT G0C uikit <name> <state> <curve>` (bar, offset, smallest bar, lift, settle, per-frame curve). Asserts nothing.
    func testG0cUIKitLargeTitleOverLongContent() {
        for refresh in [false, true] {
            let app = XCUIApplication()
            app.launchArguments = ["-ZTronScreen", "shortContent", "-ZTronShortHost", "uikit", "-ZTronShortRows", "40"]
                + (refresh ? ["-ZTronG0Refresh", "1"] : [])
            app.launch()
            let infoButton = app.buttons["g0.info"]
            XCTAssertTrue(infoButton.waitForExistence(timeout: 20))
            func read(_ tag: String) -> String {
                infoButton.tap()
                Thread.sleep(forTimeInterval: 0.3)
                let raw = app.staticTexts["g0.state"].value as? String ?? "?"
                print("SHORT G0C uikit\(refresh ? "+refresh" : "") \(tag) \(raw)")
                return raw
            }
            Thread.sleep(forTimeInterval: 1.5)
            _ = read("rest")
            let table = app.tables.firstMatch
            func toTop() {
                for _ in 0..<2 {
                    let top = table.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
                    top.press(forDuration: 0.05, thenDragTo: top.withOffset(CGVector(dx: 0, dy: 600)), withVelocity: .fast, thenHoldForDuration: 0)
                    Thread.sleep(forTimeInterval: 2.5)
                }
            }
            for g in Self.g0c {
                toTop()
                if let pre = g.prelude {
                    let a = table.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
                    a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: -pre.dy)),
                            withVelocity: XCUIGestureVelocity(rawValue: pre.v), thenHoldForDuration: pre.hold)
                    Thread.sleep(forTimeInterval: 2.5)
                }
                infoButton.tap()
                Thread.sleep(forTimeInterval: 0.3)
                let start = table.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: g.from))
                start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: g.travel)),
                            withVelocity: XCUIGestureVelocity(rawValue: g.v), thenHoldForDuration: g.hold)
                Thread.sleep(forTimeInterval: 3.0)
                _ = read(g.name)
            }
            app.terminate()
        }
    }

    /// G0c, ZTron: the same gestures on the page with `.collapse(rest: .expanded)` over 40 rows of 44 pt, `.fixed(min: 188,
    /// max: 240)` (a 52 pt band), with the refresher on, and the large title's own reference run in the same test (UIKit
    /// first). Per gesture: where the header rests (expanded 240 / collapsed 188, the offset past the start) and the settle
    /// time. Asserts the end the header rests at (expanded or collapsed, or scrolled on past the travel, which both show as
    /// collapsed) equals the large title's, and that the settle time is within 0.35 s of UIKit's for the velocity gestures
    /// (the slow ones are reported: item 93's curve).
    func testExpandedSettlesLikeTheLargeTitleOverLongContent() {
        struct R { var collapsed: Bool; var off: Double; var settle: Double }
        func cls(_ bar: Double, _ barMax: Double) -> Bool { bar < barMax - 26 }
        var uikit: [String: R] = [:]
        var ztron: [String: R] = [:]
        do {
            let app = XCUIApplication()
            app.launchArguments = ["-ZTronScreen", "shortContent", "-ZTronShortHost", "uikit", "-ZTronShortRows", "40"]
            app.launch()
            let infoButton = app.buttons["g0.info"]
            XCTAssertTrue(infoButton.waitForExistence(timeout: 20))
            func read() -> String {
                infoButton.tap()
                Thread.sleep(forTimeInterval: 0.3)
                return app.staticTexts["g0.state"].value as? String ?? ""
            }
            Thread.sleep(forTimeInterval: 1.5)
            let rest = read()
            let barMax = g0cToken(rest, "bar"), y0 = g0cToken(rest, "y")
            let table = app.tables.firstMatch
            for g in Self.g0c {
                for _ in 0..<2 {
                    let top = table.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
                    top.press(forDuration: 0.05, thenDragTo: top.withOffset(CGVector(dx: 0, dy: 600)), withVelocity: .fast, thenHoldForDuration: 0)
                    Thread.sleep(forTimeInterval: 2.5)
                }
                if let pre = g.prelude {
                    let a = table.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
                    a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: -pre.dy)),
                            withVelocity: XCUIGestureVelocity(rawValue: pre.v), thenHoldForDuration: pre.hold)
                    Thread.sleep(forTimeInterval: 2.5)
                }
                _ = read()
                let start = table.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: g.from))
                start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: g.travel)),
                            withVelocity: XCUIGestureVelocity(rawValue: g.v), thenHoldForDuration: g.hold)
                Thread.sleep(forTimeInterval: 3.0)
                let raw = read()
                print("SHORT G0C uikit \(g.name) \(raw)")
                uikit[g.name] = R(collapsed: cls(g0cToken(raw, "bar"), barMax), off: g0cToken(raw, "y") - y0, settle: g0cToken(raw, "curve=settle"))
            }
            app.terminate()
        }
        do {
            let c = Config(collapse: "compress", fitting: "top", pull: "preserve")
            let app = launch(c, ["-ZTronShortMin", "188", "-ZTronShortRowHeight", "44", "-ZTronShortCurve", "1"], scroll: "expanded", rows: 40)
            let rest = info(app, "rest")
            XCTAssertEqual(rest.double("h"), 240, accuracy: 0.5, "the header's resting height")
            for g in Self.g0c {
                app.buttons["Reset"].tap()
                Thread.sleep(forTimeInterval: 1.0)
                if let pre = g.prelude {
                    let a = scroller(app).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
                    a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: -pre.dy)),
                            withVelocity: XCUIGestureVelocity(rawValue: pre.v), thenHoldForDuration: pre.hold)
                    Thread.sleep(forTimeInterval: 2.5)
                }
                let start = scroller(app).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: g.from))
                start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: g.travel)),
                            withVelocity: XCUIGestureVelocity(rawValue: g.v), thenHoldForDuration: g.hold)
                Thread.sleep(forTimeInterval: 3.0)
                let i = info(app, g.name)
                assertNoBodies(i, g.name)
                ztron[g.name] = R(collapsed: i.double("h") < 240 - 26, off: i.y - rest.y, settle: i.double("curve=settle"))
            }
        }
        for g in Self.g0c {
            guard let u = uikit[g.name], let z = ztron[g.name] else { XCTFail("\(g.name): no result"); continue }
            print("SHORT G0C \(path) \(g.name): uikit collapsed \(u.collapsed) off \(u.off) settle \(u.settle); ztron collapsed \(z.collapsed) off \(z.off) settle \(z.settle)")
            // A hold before the lift is an event-free pause for XCUI: UIKit flings with the pan's last velocity, the library
            // rests (D49), so the held rows are reported, not compared.
            if g.hold > 0.5 { continue }
            // flickUp300: UIKit's pan reads -244 pt/s at the lift (under its 250 gate: snaps collapsed, off 52), this library's
            // tracker reads the same synthetic drag above the gate and scrolls on; reported (v300 and v200 bracket the gate).
            if g.name == "flickUp300" { continue }
            // slow26: the lift sits on the middle of the 52 pt range: UIKit's tie goes to expanded on 27.0 and to collapsed on
            // 17.5 (G0c), this library's tie to expanded (as `.immediately`); reported.
            if g.name == "slow26" { continue }
            XCTAssertEqual(z.collapsed, u.collapsed, "\(g.name): rests at the large title's end")
            if u.off <= 52.5 { XCTAssertEqual(z.off, u.off, accuracy: 1.5, "\(g.name): rests AT an end, not inside the travel") }
            if u.off.magnitude < 60, z.off.magnitude < 60 {
                // Not from outside the band (a prelude): that release keeps the projected decay's tail (item 127).
                if g.prelude == nil { XCTAssertLessThan(z.settle, 0.8, "\(g.name): the settle is a spring from rest, not a creeping decay") }
                if g.v > 100 { XCTAssertEqual(z.settle, u.settle, accuracy: 0.35, "\(g.name): the release's settle time") }
            }
        }
    }
}
