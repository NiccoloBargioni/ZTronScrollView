import SwiftUI
import Testing
import UIKit
import ScrollArbitration
@testable import ZTronScrollView

/// M8-6 (design M8 §7): `ztronSwipeActions` / `ztronSwipeActionsContainer` and `ztronReorderable` /
/// `ztronReorderContainer`. The math and the row / host objects are tested directly; the strip is hosted to check which
/// action a full swipe performs.
@MainActor
@Suite(.serialized)
struct SwipeReorderTests {
    // MARK: math

    @Test func offsetFollowsTheFingerTowardTheEdgeOnly() {
        let t = { (dx: CGFloat, full: Bool) in
            SwipeMath.offset(start: 0, dx: dx, edge: .trailing, actionsWidth: 148, rowWidth: 390, allowsFullSwipe: full)
        }
        #expect(t(-60, true) == -60)
        #expect(t(40, true) == 0, "a trailing row does not move right from rest")
        #expect(t(-500, true) == -390, "clamped to the row's width")
        let rubber = t(-300, false)
        #expect(rubber < -148 && rubber > -300, "past the actions without a full swipe it resists: \(rubber)")
        #expect(SwipeMath.offset(start: 0, dx: 60, edge: .leading, actionsWidth: 74, rowWidth: 390, allowsFullSwipe: true) == 60)
        #expect(SwipeMath.offset(start: -148, dx: 100, edge: .trailing, actionsWidth: 148, rowWidth: 390, allowsFullSwipe: true) == -48,
                "an open row follows the finger back from its offset")
    }

    @Test func releaseOpensClosesOrPerforms() {
        let r = { (o: CGFloat, v: CGFloat, full: Bool) in
            SwipeMath.release(offset: o, velocity: v, edge: .trailing, actionsWidth: 148, rowWidth: 390, allowsFullSwipe: full)
        }
        #expect(r(-80, 0, true) == .open)
        #expect(r(-60, 0, true) == .close)
        #expect(r(-30, -400, true) == .open, "a fling toward the edge opens")
        #expect(r(-120, 400, true) == .close, "a fling back closes")
        #expect(r(-240, 0, true) == .fullSwipe)
        #expect(r(-240, 0, false) == .open, "no full swipe when it is not allowed")
    }

    // MARK: row and host

    @Test func aRowFollowsOnlyItsHorizontalSide() {
        let row = SwipeRow(edge: .trailing)
        #expect(row.canFollow(.left) && !row.canFollow(.right) && !row.canFollow(.up) && !row.canFollow(.down))
        row.setOffset(-148, animated: false)
        #expect(row.canFollow(.right), "an open row can be pushed back")
        #expect(!row.isMovingWithoutFinger && !row.isZoomEnabled)
    }

    @Test func theContainerKeepsOneRowOpenAndReportsPresentation() {
        let host = SwipeHost()
        let a = SwipeRow(edge: .trailing), b = SwipeRow(edge: .trailing)
        var log: [String] = []
        a.host = host; b.host = host
        a.onPresentationChanged = { log.append("a=\($0)") }
        b.onPresentationChanged = { log.append("b=\($0)") }
        a.setOffset(-148, animated: false)
        a.setOffset(-140, animated: false)
        b.setOffset(-148, animated: false)
        #expect(a.offset == 0 && b.offset == -148)
        #expect(log == ["a=true", "b=true", "a=false"] || log == ["a=true", "a=false", "b=true"], "\(log)")
        host.closeAll()
        #expect(b.offset == 0 && log.last == "b=false")
    }

    // MARK: hosted strip

    /// The first declared action is the outermost one, for both edges, and a full swipe performs it.
    @Test(arguments: [HorizontalEdge.trailing, .leading])
    func theFirstActionIsTheOutermostAndAFullSwipePerformsIt(_ edge: HorizontalEdge) {
        let row = SwipeRow(edge: edge)
        var fired: [String] = []
        row.setOffset(edge == .trailing ? -200 : 200, animated: false)
        let w = host(
            SwipeStrip(row: row, edge: edge, actions: Group {
                Button(role: .destructive) { fired.append("delete") } label: { Text("Delete") }
                Button { fired.append("flag") } label: { Text("Flag") }
            })
            .frame(width: 390, height: 60)
        )
        pump(0.3)
        #expect(row.triggers.count == 2)
        #expect(row.actionsWidth >= 148, "\(row.actionsWidth)")
        row.firstTrigger?()
        #expect(fired == ["delete"])
        unhost(w)
    }

    // MARK: reorder

    @Test func theTargetFollowsTheLiftedEdgePastEachNeighboursMiddle() {
        let mids: [CGFloat?] = (0..<8).map { CGFloat($0) * 60 + 30 }
        // Row 1 (60...120) dragged 216 pt: its bottom (336) passes row 5's middle (330), as `List` (move [1] > 6).
        #expect(ReorderMath.target(source: 1, liftMinY: 276, liftMaxY: 336, midYs: mids) == 5)
        #expect(ReorderMath.destination(source: 1, target: 5) == 6)
        #expect(ReorderMath.target(source: 1, liftMinY: 80, liftMaxY: 140, midYs: mids) == 1, "short of row 2's middle")
        #expect(ReorderMath.target(source: 5, liftMinY: 80, liftMaxY: 140, midYs: mids) == 1, "upward by the top edge")
        #expect(ReorderMath.destination(source: 5, target: 1) == 1)
        var lazy = mids
        lazy[4] = nil
        #expect(ReorderMath.target(source: 1, liftMinY: 276, liftMaxY: 336, midYs: lazy) == 3, "an unmeasured row stops the walk")
        #expect(ReorderMath.target(source: 7, liftMinY: 500, liftMaxY: 900, midYs: mids) == 7)
    }

    @Test func rowsBetweenMakeRoomAndTheEdgesAutoScroll() {
        #expect(ReorderMath.shift(index: 3, source: 1, target: 5, liftHeight: 60) == -60)
        #expect(ReorderMath.shift(index: 6, source: 1, target: 5, liftHeight: 60) == 0)
        #expect(ReorderMath.shift(index: 2, source: 5, target: 1, liftHeight: 60) == 60)
        #expect(ReorderMath.shift(index: 5, source: 5, target: 1, liftHeight: 60) == 0)
        let v = { (top: CGFloat) in ReorderMath.autoScrollVelocity(top: top, bottom: top + 60, visibleTop: 100, visibleBottom: 800) }
        #expect(v(400) == 0)
        #expect(v(100) == -600 && v(122) == -300, "toward the top inside the 44 pt band")
        #expect(v(740) == 600 && abs(v(718) - 300) < 0.001)
    }

    @Test func aDropMovesWithOnMoveIndicesAndRestoresScrolling() {
        let host = ReorderHost()
        let state = ZTronScrollState()
        var moves: [String] = []
        host.ids = (0..<8).map { AnyHashable($0) }
        for i in 0..<8 { host.frames[AnyHashable(i)] = CGRect(x: 0, y: CGFloat(i) * 60, width: 390, height: 60) }
        host.move = { moves.append("\(Array($0))>\($1)") }
        host.state = state
        #expect(host.lift(AnyHashable(1)))
        #expect(!state.isScrollEnabled, "a lifted row holds the scroll view")
        #expect(!host.lift(AnyHashable(2)), "one lift at a time")
        host.drag(216)
        #expect(host.target == 5 && host.liftOffset == 216)
        #expect(host.shift(for: AnyHashable(3)) == -60 && host.shift(for: AnyHashable(6)) == 0)
        host.drop()
        #expect(moves == ["[1]>6"] && state.isScrollEnabled && host.lifted == nil)
        host.isEnabled = false
        #expect(!host.lift(AnyHashable(1)))
    }
}
