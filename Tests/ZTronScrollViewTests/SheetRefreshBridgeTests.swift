import SwiftUI
import Testing
@testable import ZTronScrollView

/// The refresher on the sheet proxy (D89; design SHEET-parity §5 item 11): the control owns the top pull and its inset,
/// our refresher runs the action, and the inset is mirrored into our state, never written back. Pure.
@Suite struct SheetRefreshBridgeTests {
    typealias Bridge = SheetRefreshBridge

    @Test func theControlOwnsTheTopOfAVerticalViewOnly() {
        #expect(Bridge.owner(of: .top, scrollsVertically: true) == .refreshControl)
        #expect(Bridge.owner(of: .top, scrollsVertically: false) == .ours)
        #expect(Bridge.owner(of: .bottom, scrollsVertically: true) == .ours)
        #expect(Bridge.owner(of: .leading, scrollsVertically: true) == .ours)
        #expect(Bridge.needsRefreshControl(edges: [.top, .bottom], scrollsVertically: true))
        #expect(!Bridge.needsRefreshControl(edges: .bottom, scrollsVertically: true))
        #expect(!Bridge.needsRefreshControl(edges: .top, scrollsVertically: false))
    }

    @Test func theMirroredHoldIsTheControlsShareOfTheAdjustedInset() {
        #expect(Bridge.mirroredHold(adjustedTop: 112, contentInsetTop: 52) == 60)
        #expect(Bridge.mirroredHold(adjustedTop: 52, contentInsetTop: 52) == 0)
        #expect(Bridge.mirroredHold(adjustedTop: 40, contentInsetTop: 52) == 0, "never negative")
    }

    @Test func aPullBeginsOurRefresherAndItsEndEndsTheControl() {
        var b = Bridge()
        let r28 = b.controlValueChanged(isRefreshing: true)
        #expect(r28 == [.beginOurRefresh])
        #expect(b.isControlRefreshing && b.isOurRefreshing)
        let r30 = b.ourRefreshChanged(isRefreshing: true)
        #expect(r30.isEmpty, "our state follows the begin it was asked for")
        let r31 = b.controlValueChanged(isRefreshing: true)
        #expect(r31.isEmpty, "a repeated value change begins nothing")
        let r32 = b.ourRefreshChanged(isRefreshing: false)
        #expect(r32 == [.endControlRefreshing])
        #expect(!b.isControlRefreshing && !b.isOurRefreshing)
        let r34 = b.controlValueChanged(isRefreshing: false)
        #expect(r34.isEmpty)
        let r35 = b.ourRefreshChanged(isRefreshing: false)
        #expect(r35.isEmpty)
    }

    @Test func aRefreshBegunFromCodeBeginsTheControl() {
        var b = Bridge()
        let r40 = b.ourRefreshChanged(isRefreshing: true)
        #expect(r40 == [.beginControlRefreshing])
        #expect(b.isControlRefreshing)
        // The control's own value change for that begin starts nothing more.
        let r43 = b.controlValueChanged(isRefreshing: true)
        #expect(r43.isEmpty)
        let r44 = b.ourRefreshChanged(isRefreshing: false)
        #expect(r44 == [.endControlRefreshing])
    }

    @Test func aControlThatStopsByItselfLeavesOurActionRunning() {
        var b = Bridge()
        _ = b.controlValueChanged(isRefreshing: true)
        let r50 = b.controlValueChanged(isRefreshing: false)
        #expect(r50.isEmpty)
        #expect(b.isOurRefreshing)
        let r52 = b.ourRefreshChanged(isRefreshing: false)
        #expect(r52.isEmpty, "nothing left to end")
        #expect(!b.isOurRefreshing)
    }
}
