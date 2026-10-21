import XCTest

extension SeqRecord {
    var cx: Int { Int(fields["cx"] ?? "") ?? -1 }
    var zMoved: Bool { fields["zMoved"] == "1" }
    var zAfter: Int { Int(fields["zAfter"] ?? "") ?? -1 }
    /// `z=<begin x,y>><latest x,y>`.
    var z: (begin: CGPoint, last: CGPoint)? {
        let p = (fields["z"] ?? "").split(separator: ">").map { $0.split(separator: ",").compactMap { Double($0) } }
        guard p.count == 2, p[0].count == 2, p[1].count == 2 else { return nil }
        return (CGPoint(x: p[0][0], y: p[0][1]), CGPoint(x: p[1][0], y: p[1][1]))
    }
}

extension SpikeApp {
    func zState() -> String { el("z.state").label }
    /// Waits until the ZTronScrollView page is at rest (no deceleration, no tracking/dragging) and returns the readout.
    @discardableResult func waitZIdle(timeout: Double = 5) -> String {
        let deadline = Date().addingTimeInterval(timeout)
        while !zState().hasSuffix("phase=idle trk=0 drg=0 dec=0") && Date() < deadline { usleep(100_000) }
        return zState()
    }
}

/// Page 3 hosts a real `ZTronScrollView` (two axes, 900 x 1600 content, starts at 0,0) that joins the page arbiter
/// through the library. Below 18 the pager runs its `-q3Rule` (default `cancel`, MC-contract section 6 note E, Q3-s2).
@MainActor
final class ZTronPageUITests: XCTestCase {
    private let s = SpikeApp()
    private let page = 3
    private var is18: Bool { if #available(iOS 18, *) { return true } else { return false } }
    private var q1Applies: Bool { is18 || s.q3 != "off" }

    override func setUp() async throws { continueAfterFailure = true }

    private func launch(_ extra: [String] = []) {
        s.launch(extra: ["-startPage", "\(page)"] + extra)
        XCTAssertEqual(s.pageIndex(), page, "start page")
        XCTAssertTrue(s.waitZIdle().hasPrefix("x=0 y=0 "), "z at rest at 0,0: \(s.zState())")
    }

    /// Press and drag from the page's centre (the Button sits at the content's top-left); waits for the scroller to rest.
    private func drag(_ vector: CGVector, from element: XCUIElement? = nil, _ tag: String) -> SeqRecord {
        let before = s.count()
        if let element {
            s.drag(from: element, vector)
        } else {
            let start = s.pager.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(vector), withVelocity: .fast, thenHoldForDuration: 0.05)
        }
        let r = s.settle(after: before)
        let rest = s.waitZIdle()
        print("SPIKE-Z[\(tag)] \(r.raw) | rest: \(rest)")
        XCTAssertTrue(rest.hasSuffix("phase=idle trk=0 drg=0 dec=0"), "\(tag) z at rest: \(rest)")
        return r
    }

    /// Check 1: the pager owns, pages, and the scroller's offset never moves (nor after the paging pan began).
    private func assertContainer(_ r: SeqRecord, _ tag: String, pages: Bool = true) {
        XCTAssertEqual(r.decided, 1, "\(tag) decided: \(r.raw)")
        XCTAssertEqual(r.owner, "container", "\(tag) owner: \(r.raw)")
        XCTAssertTrue(r.panBegan, "\(tag) pan began: \(r.raw)")
        XCTAssertTrue(r.pagerMoved, "\(tag) pagerMoved: \(r.raw)")
        if pages { XCTAssertEqual(r.pages.1, r.pages.0 - 1, "\(tag) page: \(r.raw)") }
        XCTAssertFalse(r.zMoved, "\(tag) zMoved: \(r.raw)")
        XCTAssertEqual(r.zAfter, 0, "\(tag) zAfter: \(r.raw)")
        XCTAssertEqual(r.button, 0, "\(tag) button: \(r.raw)")
        if !is18, s.q3 == "cancel" { XCTAssertGreaterThan(r.cx, 0, "\(tag) page recognizers cancelled: \(r.raw)") }
    }

    /// Checks 2-3: the scroller owns and scrolls, the pager never moves.
    private func assertParticipant(_ r: SeqRecord, _ tag: String, nearHorizontal: Bool) {
        XCTAssertEqual(r.decided, 1, "\(tag) decided: \(r.raw)")
        XCTAssertEqual(r.owner, "participant", "\(tag) owner: \(r.raw)")
        XCTAssertFalse(r.pagerMoved, "\(tag) pagerMoved: \(r.raw)")
        XCTAssertEqual(r.pages.1, r.pages.0, "\(tag) page: \(r.raw)")
        XCTAssertTrue(r.zMoved, "\(tag) zMoved: \(r.raw)")
        XCTAssertEqual(r.button, 0, "\(tag) button: \(r.raw)")
        if q1Applies { XCTAssertFalse(r.panBegan, "\(tag) Q1 pan must not begin: \(r.raw)") }
        if !is18, s.q3 != "off", nearHorizontal {
            XCTAssertTrue(r.shouldBegin.hasPrefix("participant-no"), "\(tag) Q3 shouldBegin reached: \(r.raw)")
        }
    }

    /// 1: finger right at x = 0 (the scroller can't follow) pages to 2; 20 degrees up-right too, where a scroller
    /// that kept following would move its content down.
    func testContainerSwipePages() {
        for (name, dx, dy) in [("0", 120.0, 0.0), ("20", 120.0, -43.7)] {
            launch()
            let r = drag(CGVector(dx: dx, dy: dy), "container\(name)")
            assertContainer(r, "container\(name)")
            XCTAssertEqual(s.pageIndex(), page - 1, "container\(name) page index")
            s.dump(self, "z_container\(name)")
        }
    }

    /// 2: swipes the scroller can follow scroll it and never move the pager: finger left at 0 and 20 degrees, then
    /// finger right once x > 0 (the same swipe pages at x = 0).
    func testFollowSwipeScrolls() {
        launch()
        let r0 = drag(CGVector(dx: -120, dy: 0), "follow0")
        assertParticipant(r0, "follow0", nearHorizontal: true)
        XCTAssertGreaterThan(r0.z?.last.x ?? 0, 0, "follow0 x grows: \(r0.raw)")
        let r20 = drag(CGVector(dx: -120, dy: -43.7), "follow20")
        assertParticipant(r20, "follow20", nearHorizontal: true)
        let back = drag(CGVector(dx: 120, dy: 0), "followBack")
        assertParticipant(back, "followBack", nearHorizontal: true)
        if let z = back.z { XCTAssertLessThan(z.last.x, z.begin.x, "followBack x shrinks: \(back.raw)") }
        XCTAssertEqual(s.pageIndex(), page)
        s.dump(self, "z_follow")
    }

    /// 3: vertical swipes scroll (up, then back down).
    func testVerticalSwipeScrolls() {
        launch()
        let up = drag(CGVector(dx: 0, dy: -120), "vertUp")
        assertParticipant(up, "vertUp", nearHorizontal: false)
        XCTAssertGreaterThan(up.z?.last.y ?? 0, 0, "vertUp y grows: \(up.raw)")
        let down = drag(CGVector(dx: 0, dy: 120), "vertDown")
        assertParticipant(down, "vertDown", nearHorizontal: false)
        if let z = down.z { XCTAssertLessThan(z.last.y, z.begin.y, "vertDown y shrinks: \(down.raw)") }
        XCTAssertEqual(s.pageIndex(), page)
        s.dump(self, "z_vertical")
    }

    /// 4: after the pager took a drag from the scroller (cancelling its gestures), the next touches on the same
    /// scroller decide afresh and scroll; no tracking/dragging state is left over. Both a snap-back drag (the pager
    /// owns but stays on page 3) and a full page out and back.
    func testNoStuckStateAfterContainerSwipe() {
        launch(["-canFollow2", "0"])
        // Snap back: slow, short, held still before lifting.
        let before = s.count()
        let start = s.pager.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.6))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 80, dy: 0)), withVelocity: .slow,
                    thenHoldForDuration: 0.5)
        let snap = s.settle(after: before)
        print("SPIKE-Z[snapBack] \(snap.raw) | rest: \(s.waitZIdle())")
        assertContainer(snap, "snapBack", pages: false)
        if s.pageIndex() != page {
            print("SPIKE-NOTE snapBack paged to \(s.pageIndex()), swiping back")
            _ = drag(CGVector(dx: -120, dy: 0), from: s.el("page.2.box"), "snapBackReturn")
        }
        XCTAssertEqual(s.pageIndex(), page, "snapBack stays on page 3")
        assertParticipant(drag(CGVector(dx: 0, dy: -120), "afterSnapVert"), "afterSnapVert", nearHorizontal: false)
        assertParticipant(drag(CGVector(dx: -120, dy: 0), "afterSnapHoriz"), "afterSnapHoriz", nearHorizontal: true)

        // Page out and back (a fresh launch starts at x = 0, so finger right is the pager's).
        launch(["-canFollow2", "0"])
        let out = drag(CGVector(dx: 120, dy: 0), "pageOut")
        assertContainer(out, "pageOut")
        let rest = s.waitZIdle()
        XCTAssertTrue(rest.hasPrefix("x=0 y=0 "), "pageOut offset unchanged: \(rest)")
        let back = drag(CGVector(dx: -120, dy: 0), from: s.el("page.2.box"), "pageBack")
        XCTAssertEqual(back.owner, "container", "pageBack owner: \(back.raw)")
        XCTAssertEqual(s.pageIndex(), page, "pageBack page: \(back.raw)")
        assertParticipant(drag(CGVector(dx: 0, dy: -120), "afterBackVert"), "afterBackVert", nearHorizontal: false)
        assertParticipant(drag(CGVector(dx: -120, dy: 0), "afterBackHoriz"), "afterBackHoriz", nearHorizontal: true)
        s.dump(self, "z_noStuck")
    }

    /// 5: the Button inside the scroller fires on tap; a drag starting on it never fires it, whether the pager owns
    /// (finger right at x = 0, pages) or the scroller does (finger left, scrolls).
    func testButtonInsideScroller() {
        launch(["-canFollow2", "0"])
        let button = s.app.buttons["page.\(page).button"]
        for i in 1...3 {
            let before = s.count()
            button.tap()
            let r = s.settle(after: before)
            print("SPIKE-Z[tap\(i)] \(r.raw)")
            XCTAssertEqual(r.button, 1, "tap \(i): \(r.raw)")
            XCTAssertEqual(s.el("page.\(page).buttonCount").label, "\(i)", "tap \(i) count")
        }
        XCTAssertEqual(s.pageIndex(), page)
        let owned = drag(CGVector(dx: 120, dy: 0), from: button, "buttonContainer")
        assertContainer(owned, "buttonContainer")
        // Page 3 is off screen (out of the AX tree) on page 2: page back to read its counter.
        let back = drag(CGVector(dx: -120, dy: 0), from: s.el("page.2.box"), "buttonContainerBack")
        XCTAssertEqual(back.owner, "container", "buttonContainerBack owner: \(back.raw)")
        XCTAssertEqual(s.pageIndex(), page, "buttonContainerBack page")
        XCTAssertEqual(s.el("page.\(page).buttonCount").label, "3", "buttonContainer count: \(owned.raw)")
        s.dump(self, "z_buttonContainer")

        launch()
        let followed = drag(CGVector(dx: -120, dy: 0), from: s.app.buttons["page.\(page).button"], "buttonFollow")
        assertParticipant(followed, "buttonFollow", nearHorizontal: true)
        XCTAssertEqual(s.el("page.\(page).buttonCount").label, "0", "buttonFollow count: \(followed.raw)")
        s.dump(self, "z_buttonFollow")
    }
}
