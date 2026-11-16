import Foundation
import SwiftUI
import Testing
import ZTronScrollPhysics
@testable import ZTronScrollView

/// Item 47 (D101): the control claim gives a drag that starts on a slider or a switch to the control at 4 pt, before the
/// views' pans recognize (10 pt). `PanCoordinator.controlClaimed(under:)` makes the view and the views nested in it under the
/// touch-down point drop that sequence's drag samples (the D88 picker rule), until its `.dragEnded` or the claim's end
/// (`controlClaimEnded()`). Real coordinators and nested arbiter on `PickerDeclineTests`' rigs; the UIKit side is
/// `ControlClaimShellTests`'.
@MainActor
@Suite(.serialized)
struct ControlClaimDeclineTests {
    typealias Clock = PickerDeclineTests.Clock
    let h = PickerDeclineTests()
    var start: CGPoint { h.start }
    /// A 30° drag (the measured `sD30` row): mostly horizontal, so a vertical view would move on its vertical part.
    let diagonal = CGSize(width: 15, height: -9)

    // MARK: One view

    /// Baseline: the same diagonal drag without a claim scrolls the vertical view.
    @Test(arguments: OSPath.allCases) func withoutAClaimTheDiagonalDragScrolls(path: OSPath) {
        let clock = Clock()
        let v = h.vertical(path, clock)
        h.drag([v], clock, step: diagonal)
        #expect(v.offset.y > 300 && v.dragCallbacks.first == "willBeginDragging")
    }

    /// The control's drag: nothing moves, no drag callback, the sequence closes, nothing is left latched; the next sequence
    /// scrolls again.
    @Test(arguments: OSPath.allCases) func aClaimedSequenceNeverScrollsTheView(path: OSPath) {
        let clock = Clock()
        let v = h.vertical(path, clock)
        v.coord.controlClaimed(under: start)
        #expect(v.coord.declinedForControl)
        h.drag([v], clock, step: diagonal)
        h.tick(clock, v, frames: 30)
        #expect(v.offset == CGPoint(x: 0, y: 300) && v.dragCallbacks.isEmpty, "\(v.delegate.log)")
        #expect(!v.coord.declinedForControl && !v.coord.isSequenceActive && v.state.phase == .idle)
        v.coord.controlClaimEnded()
        h.drag([v], clock, step: CGSize(width: 0, height: -20))
        #expect(v.offset.y > 300)
    }

    /// A claimed sequence whose pan never recognized (lifted before 10 pt) has no `.dragEnded`: the claim's end clears it.
    @Test func theClaimsEndClearsASequenceWithoutADrag() {
        let clock = Clock()
        let v = h.vertical(.preferred, clock)
        v.coord.controlClaimed(under: start)
        v.coord.controlClaimEnded()
        #expect(!v.coord.declinedForControl)
        v.coord.controlClaimEnded()                                                // nothing left to clear
        h.drag([v], clock, step: CGSize(width: 0, height: -20))
        #expect(v.offset.y > 300 && v.dragCallbacks.first == "willBeginDragging")
    }

    /// A touch on the control catches a deceleration (the observer's touch-down), then the claim takes the drag: the catch
    /// settles where it stopped the content, no drag callback fires.
    @Test(arguments: OSPath.allCases) func aCaughtMotionSettlesWithoutDragCallbacks(path: OSPath) {
        let clock = Clock()
        let v = h.vertical(path, clock)
        v.state.beginDeceleration(x: .rest(position: 0), y: .spring(CriticalSpring(origin: 300, target: 500), start: clock.t),
                                  at: clock.t)
        v.delegate.log.removeAll()
        v.coord.handle(.touchDown(location: start, time: clock.t, touchCount: 1))
        #expect(v.coord.caughtUndecided && v.offset.y == 300)
        v.coord.controlClaimed(under: start)
        h.drag([v], clock, step: diagonal)
        h.tick(clock, v, frames: 60)
        #expect(abs(v.offset.y - 300) < 0.5, "rests at \(v.offset.y)")
        #expect(v.dragCallbacks.isEmpty, "\(v.delegate.log)")
        #expect(!v.coord.isSequenceActive && v.state.phase == .idle)
    }

    /// The pan recognized in the claim's own move (one sample past 10 pt): its drag ends like a cancelled touch where the
    /// sample left it (the rest position snaps to the pixel grid), the rest is dropped, nothing stays mid-drag, and the next
    /// sequence scrolls from there.
    @Test(arguments: OSPath.allCases) func aPanThatRecognizedFirstEndsLikeACancelledTouch(path: OSPath) {
        let clock = Clock()
        let v = h.vertical(path, clock)
        clock.t += 0.016
        v.coord.handle(.dragChanged(translation: CGSize(width: 18, height: -11), startLocation: start, time: clock.t))
        let moved = v.offset.y
        v.coord.controlClaimed(under: start)
        h.drag([v], clock, step: diagonal)
        h.tick(clock, v, frames: 60)
        #expect(abs(v.offset.y - moved) <= 0.5, "rests at \(v.offset.y), the sample left it at \(moved)")
        #expect(!v.coord.isSequenceActive && !v.coord.declinedForControl)
        v.coord.controlClaimEnded()
        h.drag([v], clock, step: CGSize(width: 0, height: -20))
        #expect(v.offset.y > moved)
    }

    // MARK: Nested

    /// The claim's point is in the vertical inner list (a slider in it): the outer and the inner drop the sequence,
    /// whichever pan reports first, and the arbiter's sequence ends with the touch; the next vertical drag is the inner's.
    @Test(arguments: OSPath.allCases, [true, false]) func aClaimInANestedInnerMovesNeitherView(path: OSPath, innerFirst: Bool) {
        let r = h.make(path, pager: false)
        r.outer.coord.handle(.touchDown(location: start, time: r.clock.t, touchCount: 1))
        r.inner.coord.handle(.touchDown(location: start, time: r.clock.t, touchCount: 1))
        r.outer.coord.controlClaimed(under: start)
        #expect(r.outer.coord.declinedForControl && r.inner.coord.declinedForControl)
        h.drag(innerFirst ? [r.inner, r.outer] : [r.outer, r.inner], r.clock, step: diagonal)
        h.tick(r.clock, r.outer, r.inner, frames: 30)
        #expect(r.outer.offset.y == 300 && r.inner.offset.y == 300)
        #expect(r.outer.dragCallbacks.isEmpty && r.inner.dragCallbacks.isEmpty)
        #expect(!r.arbiter.isSequenceActive && !r.outer.coord.isSequenceActive && !r.inner.coord.isSequenceActive)
        r.outer.coord.controlClaimEnded()
        r.outer.coord.handle(.touchDown(location: start, time: r.clock.t, touchCount: 1))
        r.inner.coord.handle(.touchDown(location: start, time: r.clock.t, touchCount: 1))
        h.drag([r.outer, r.inner], r.clock, step: CGSize(width: 0, height: -20))
        #expect(r.inner.offset.y > 300 && r.outer.offset.y == 300)
    }

    /// The claim's end clears every view it marked, the nested ones included (a sequence whose pans never recognized).
    @Test func theClaimsEndClearsTheNestedViewsToo() {
        let r = h.make(.preferred, pager: false)
        r.outer.coord.controlClaimed(under: start)
        #expect(r.inner.coord.declinedForControl && !r.arbiter.isSequenceActive)
        r.outer.coord.controlClaimEnded()
        #expect(!r.outer.coord.declinedForControl && !r.inner.coord.declinedForControl)
    }

    /// Off the inner's frame (the outer scrolled back to the top: the inner sits below the viewport) only the outer drops it.
    @Test func aClaimOffTheInnerMarksOnlyTheOuter() {
        let r = h.make(.preferred, pager: false)
        r.outer.state.track(offset: .zero, zoom: 1)
        r.outer.coord.controlClaimed(under: start)
        #expect(r.outer.coord.declinedForControl && !r.inner.coord.declinedForControl)
        r.outer.coord.controlClaimEnded()
    }

    /// Both pans recognized in the claim's move (the arbiter already decided): both end like a cancelled touch, neither stays
    /// mid-drag or moves on, and the arbiter's sequence ends with the touch.
    @Test(arguments: OSPath.allCases) func nestedPansThatRecognizedFirstBothEnd(path: OSPath) {
        let r = h.make(path, pager: false)
        r.outer.coord.handle(.touchDown(location: start, time: r.clock.t, touchCount: 1))
        r.inner.coord.handle(.touchDown(location: start, time: r.clock.t, touchCount: 1))
        r.clock.t += 0.016
        let first = PanEvent.dragChanged(translation: CGSize(width: 18, height: -11), startLocation: start, time: r.clock.t)
        r.outer.coord.handle(first)
        r.inner.coord.handle(first)
        let o = r.outer.offset.y, i = r.inner.offset.y
        r.outer.coord.controlClaimed(under: start)
        h.drag([r.outer, r.inner], r.clock, step: diagonal)
        h.tick(r.clock, r.outer, r.inner, frames: 60)
        #expect(abs(r.outer.offset.y - o) <= 0.5 && abs(r.inner.offset.y - i) <= 0.5,
                "outer \(r.outer.offset.y) from \(o), inner \(r.inner.offset.y) from \(i)")
        #expect(!r.arbiter.isSequenceActive && !r.outer.coord.isSequenceActive && !r.inner.coord.isSequenceActive)
        r.outer.coord.controlClaimEnded()
    }
}
