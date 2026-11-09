import SwiftUI
import Testing
@testable import ZTronScrollView

/// M8-7 (design M8 §7): `onZTronScrollChromeChange`'s tracker: `isAtTop` with 1 pt hysteresis, direction flips only,
/// the pull past the top.
@MainActor
struct SystemHooksTests {
    @Test func isAtTopLeavesAtOnePointAndReturnsAtZero() {
        var t = ChromeHookTracker()
        #expect(t.update(distance: 0) == nil, "at rest nothing changes")
        let one = t.update(distance: 1)
        #expect(one?.isAtTop == true && one?.scrollDirection == .down, "1 pt is still at the top, and a move down")
        #expect(t.update(distance: 2)?.isAtTop == false)
        #expect(t.update(distance: 0.5) != nil && t.hooks.isAtTop == false && t.hooks.scrollDirection == .up)
        #expect(t.update(distance: 0)?.isAtTop == true)
    }

    @Test func directionChangesOnlyOnAFlipOfOnePoint() {
        var t = ChromeHookTracker()
        _ = t.update(distance: 100)
        _ = t.update(distance: 101)
        #expect(t.hooks.scrollDirection == .down)
        #expect(t.update(distance: 150) == nil, "along the direction: no call")
        #expect(t.update(distance: 149.5) == nil, "less than 1 pt back")
        #expect(t.update(distance: 149)?.scrollDirection == .up)
        #expect(t.update(distance: 120) == nil)
        #expect(t.update(distance: 121)?.scrollDirection == .down)
    }

    @Test func thePullPastTheTopIsReportedEachPoint() {
        var t = ChromeHookTracker()
        #expect(t.update(distance: -10)?.topOvershoot == 10)
        #expect(t.update(distance: -20)?.topOvershoot == 20)
        #expect(t.update(distance: 0)?.topOvershoot == 0)
    }
}
