import UIKit
import ScrollArbitration

/// One touch sequence as seen by both sides. Derived arbiter facts (`first`, `owner`, `decided`) are computed
/// from the page arbiter's log slice on demand.
struct SequenceRecord {
    var id: Int
    var page: Int
    var arbiterLogStart: Int
    var open = true
    var panStates: [String] = ["possible"]
    var pagerMoved = false
    var pageBefore: Int
    var pageAfter: Int
    var boxMoved = false
    var buttonTaps = 0
    var uikitStart: CGPoint?
    var swiftuiStart: CGPoint?
    var observerStarted = false
    var observerEnded = false
    var panStarted = false
    var panEnded = false
    var foreignNames: Set<String> = []
    var shouldBegin: [String] = []
    var pagerBegan = false
    var participantChangesAfterPager = 0  // SwiftUI pan onChanged calls after the paging pan began
    var simultaneousInPage = 0            // q3Rule: simultaneity granted to recognizers inside the page (< 18)
    var cancelledInPage = 0               // q3Rule cancel: page recognizers reset when the pan began
    var zBegin: CGPoint?                  // ZTronScrollView page: content offset at touch-down
    var zLast: CGPoint?                   // latest offset from onZTronScrollDidScroll (deceleration included)
    var zAfterPager = 0                   // offset changes after the paging pan began
}

/// Fed by the pager (UIKit side), the stand-in pages (SwiftUI side) and the arbiters' logs.
@MainActor final class SequenceRecorder {
    private(set) var records: [SequenceRecord] = []
    var arbiters: [ReferenceScrollArbiter] = []
    var onChange: (() -> Void)?
    /// The ZTronScrollView page and its offset, read at touch-down.
    var ztronPage: Int?
    var ztronOffset: (() -> CGPoint)?
    private var nextID = 1

    var latest: SequenceRecord? { records.last }

    func clear() { records.removeAll(); onChange?() }

    func begin(page: Int, uikitPoint: CGPoint, pageIndex: Int) {
        var r = SequenceRecord(id: nextID, page: page, arbiterLogStart: arbiters[page].log.count,
                               pageBefore: pageIndex, pageAfter: pageIndex, uikitStart: uikitPoint)
        if page == ztronPage, let o = ztronOffset?() { r.zBegin = o; r.zLast = o }
        records.append(r)
        nextID += 1
        onChange?()
    }

    func mutate(_ body: (inout SequenceRecord) -> Void) {
        guard !records.isEmpty else { return }
        body(&records[records.count - 1])
        onChange?()
    }

    func panState(_ name: String) {
        mutate { if $0.panStates.last != name { $0.panStates.append(name) }; if name == "began" { $0.pagerMoved = false; $0.pagerBegan = true } }
    }

    // MARK: derived

    private func owners(_ r: SequenceRecord) -> (first: String, owner: String, decided: Int, dt: String) {
        let log = arbiters[r.page].log
        // The slice ends where the next sequence on the same page starts (dumps of earlier records stay their own).
        let end = min(log.count, records.first { $0.id > r.id && $0.page == r.page }?.arbiterLogStart ?? log.count)
        guard r.arbiterLogStart <= end else { return ("none", "none", 0, "na") }
        var first = "none", owner = "none", decided = 0, dt = "na"
        for entry in log[r.arbiterLogStart..<end] {
            if case let .owner(_, askedBy, _, tr, _, _, _, _, didDecide, result) = entry {
                if first == "none" { first = askedBy == .container ? "container" : "participant" }
                if didDecide { decided += 1; dt = String(format: "%.0f,%.0f", tr.width, tr.height); owner = result == .container ? "container" : "participant" }
            }
        }
        return (first, owner, decided, dt)
    }

    func line(_ r: SequenceRecord) -> String {
        let o = owners(r)
        var delta = "na"
        if let a = r.uikitStart, let b = r.swiftuiStart { delta = String(format: "%.2f", hypot(a.x - b.x, a.y - b.y)) }
        let pEnd = r.observerEnded && (!r.panStarted || r.panEnded) ? 1 : 0
        let foreign = r.foreignNames.isEmpty ? "" : " fn=" + r.foreignNames.sorted().joined(separator: ",")
        return "seq=\(r.id) first=\(o.first) owner=\(o.owner) decided=\(o.decided) pan=\(r.panStates.joined(separator: ">")) "
            + "pagerMoved=\(r.pagerMoved ? 1 : 0) page=\(r.pageBefore)>\(r.pageAfter) box=\(r.boxMoved ? 1 : 0) "
            + "button=\(r.buttonTaps) delta=\(delta) sb=\(r.shouldBegin.isEmpty ? "-" : r.shouldBegin.joined(separator: ",")) pEnd=\(pEnd) pAfter=\(r.participantChangesAfterPager) "
            + "sim=\(r.simultaneousInPage) cx=\(r.cancelledInPage) dt=\(o.dt) foreign=\(r.foreignNames.isEmpty ? 0 : 1)\(foreign)"
            + ztronFields(r)
    }

    /// ZTronScrollView page only: `z=<begin>><latest>` (rounded points), `zMoved` (> 0.5 pt), `zAfter` (offset
    /// changes after the paging pan began).
    private func ztronFields(_ r: SequenceRecord) -> String {
        guard r.page == ztronPage, let a = r.zBegin, let b = r.zLast else { return "" }
        let moved = hypot(a.x - b.x, a.y - b.y) > 0.5
        return String(format: " z=%.0f,%.0f>%.0f,%.0f", a.x, a.y, b.x, b.y) + " zMoved=\(moved ? 1 : 0) zAfter=\(r.zAfterPager)"
    }

    // MARK: SwiftUI side

    func swiftuiStart(_ p: CGPoint, fromPan: Bool) {
        mutate { r in if r.swiftuiStart == nil || fromPan { r.swiftuiStart = p } }
    }
    func observerStarted() { mutate { $0.observerStarted = true } }
    func observerEnded() { mutate { $0.observerEnded = true } }
    func panStartedSwiftUI() { mutate { $0.panStarted = true } }
    func panEndedSwiftUI() { mutate { $0.panEnded = true } }
    func boxMoved() { mutate { $0.boxMoved = true } }
    func participantChanged() { if records.last?.pagerBegan == true { mutate { $0.participantChangesAfterPager += 1 } } }
    func buttonTapped() { mutate { $0.buttonTaps += 1 } }
    func ztronScrolled(_ offset: CGPoint) {
        guard let last = records.last, last.page == ztronPage, last.zLast != offset else { return }
        mutate { r in
            if r.pagerBegan { r.zAfterPager += 1 }
            r.zLast = offset
        }
    }
}
