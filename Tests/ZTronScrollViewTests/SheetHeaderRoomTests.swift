import CoreGraphics
import Foundation
import SwiftUI
import Testing
import ZTronScrollPhysics
@testable import ZTronScrollView

/// D94: inside a sheet a scaling header swallows the drag by default (`ztronScrollHeaderSwallowsSheetDrag`). The proxy keeps
/// a room above its top edge, so the sheet never finds it at the top, and past our top edge our offset is what our own pan
/// shows there, the rubber band's displacement.
@MainActor
@Suite(.serialized)
struct SheetHeaderRoomTests {
    /// A medium sheet's header view: 402 × 420 viewport, 3520 pt of content, the header's 240 pt inset, 34 pt at the bottom.
    static var header: SheetMirrorInput {
        var i = SheetMirrorInput()
        i.viewport = CGSize(width: 402, height: 420)
        i.boundsX = AxisBounds(contentLength: 402, viewportLength: 402, insets: AxisInsets())
        i.boundsY = AxisBounds(contentLength: 3520, viewportLength: 420, insets: AxisInsets(start: 240, end: 34))
        i.scrollsHorizontally = false
        i.bouncesX = false
        return i
    }
    static let room = SheetHeaderRoom(edge: -240, viewport: 420)

    // MARK: Mirroring

    @Test func theRoomRaisesOnlyTheTopInset() {
        var i = Self.header
        let plain = SheetProxyMirror.geometry(i)
        i.headerRoom = true
        let g = SheetProxyMirror.geometry(i)
        #expect(g.contentInset.top == plain.contentInset.top + SheetHeaderRoom.length)
        #expect(g.contentSize == plain.contentSize && g.contentInset.bottom == plain.contentInset.bottom)
        let b = SheetProxyMirror.bounds(of: g), p = SheetProxyMirror.bounds(of: plain)
        #expect(b.y.min == -240 - SheetHeaderRoom.length, "the proxy's top edge is out of any finger's reach")
        #expect(b.y.max == p.y.max && b.x == p.x, "the rest of the frame is ours")
    }

    @Test func anAxisThatDoesNotScrollVerticallyGetsNoRoom() {
        var i = Self.header
        i.scrollsVertically = false
        i.scrollsHorizontally = true
        i.headerRoom = true
        #expect(SheetProxyMirror.geometry(i).contentInset.top == 0)
    }

    @Test func onlyASwallowingHeaderThatBouncesWithoutARefresherGetsTheRoom() {
        #expect(SheetHeaderRoom.applies(hasHeader: true, swallows: true, scrollsVertically: true, bouncesY: true,
                                        hasRefresher: false))
        #expect(!SheetHeaderRoom.applies(hasHeader: false, swallows: true, scrollsVertically: true, bouncesY: true,
                                         hasRefresher: false), "a view without a header is native (D87)")
        #expect(!SheetHeaderRoom.applies(hasHeader: true, swallows: false, scrollsVertically: true, bouncesY: true,
                                         hasRefresher: false), "ztronScrollHeaderSwallowsSheetDrag(false)")
        #expect(!SheetHeaderRoom.applies(hasHeader: true, swallows: true, scrollsVertically: false, bouncesY: true,
                                         hasRefresher: false))
        #expect(!SheetHeaderRoom.applies(hasHeader: true, swallows: true, scrollsVertically: true, bouncesY: false,
                                         hasRefresher: false), "nothing to pull: the sheet keeps it")
        #expect(!SheetHeaderRoom.applies(hasHeader: true, swallows: true, scrollsVertically: true, bouncesY: true,
                                         hasRefresher: true), "the refresh control owns the pull (§5 item 11)")
    }

    // MARK: The offset through the room

    @Test func atAndBelowTheEdgeTheOffsetIsTheProxys() {
        for y: CGFloat in [-240, -100, 0, 1500] {
            #expect(Self.room.ours(fromProxy: y) == y && Self.room.proxy(fromOurs: y) == y)
        }
    }

    @Test func pastTheEdgeWeShowWhatOurOwnPanShows() {
        var env = PanEnvironment()
        env.axes = .vertical
        env.boundsY = AxisBounds(min: -240, max: 3134)
        env.viewport = CGSize(width: 402, height: 420)
        // A 250 pt pull from rest: the proxy moves with the finger to -490.
        let pan = PanSession.offset(baseline: CGPoint(x: 0, y: -240), translation: CGSize(width: 0, height: 250),
                                    lock: nil, env: env)
        let ours = Self.room.ours(fromProxy: -490)
        #expect(abs(ours - pan.y) < 1e-9)
        #expect(ours > -490 && ours < -240, "banded: the header stretches less than the finger travels")
    }

    @Test func theBandRoundTrips() {
        for y: CGFloat in [-241, -300, -490, -900, -5000] {
            #expect(abs(Self.room.proxy(fromOurs: Self.room.ours(fromProxy: y)) - y) < 1e-6)
        }
    }

    // MARK: Sync

    @Test func didScrollWritesUsTheBandedOffset() {
        let p = CGPoint(x: 3, y: -490)
        #expect(SheetProxySync.ourOffset(fromProxy: p, room: Self.room) == CGPoint(x: 3, y: Self.room.ours(fromProxy: -490)))
        #expect(SheetProxySync.ourOffset(fromProxy: p, room: nil) == p)
    }

    @Test func anIdleProxyIsWrittenOurStretchInItsOwnTerms() {
        var i = Self.header
        i.headerRoom = true
        let g = SheetProxyMirror.geometry(i)
        // Our spring-back is at -300 (60 pt of stretch) and the proxy, idle, still holds rest.
        let w = SheetProxySync.write(wanted: g, ourOffset: CGPoint(x: 0, y: -300), current: g,
                                     proxyOffset: CGPoint(x: 0, y: -240), phase: SheetProxyPhase(), room: Self.room)
        let want = Self.room.proxy(fromOurs: -300)
        #expect(w.geometry == nil)
        #expect(w.offset == CGPoint(x: 0, y: want) && want < -300, "where the finger would have left it")
        let there = SheetProxySync.write(wanted: g, ourOffset: CGPoint(x: 0, y: -300), current: g,
                                         proxyOffset: CGPoint(x: 0, y: want), phase: SheetProxyPhase(), room: Self.room)
        #expect(there.isEmpty)
    }

    // MARK: The modifier (hosted)

    @MainActor final class Seen { var values: [String: Bool] = [:] }
    struct EnvProbe: View {
        let seen: Seen
        let tag: String
        @Environment(\.ztronHeaderSwallowsSheetDrag) private var swallows
        var body: some View {
            seen.values[tag] = swallows
            return Color.clear.frame(width: 1, height: 1)
        }
    }

    @Test func theHeaderSwallowsByDefaultAndTheNearestModifierWins() {
        let seen = Seen()
        let w = host(VStack {
            EnvProbe(seen: seen, tag: "none")
            VStack { EnvProbe(seen: seen, tag: "child"); VStack { EnvProbe(seen: seen, tag: "grandchild") } }
                .ztronScrollHeaderSwallowsSheetDrag(false)
            VStack { EnvProbe(seen: seen, tag: "plain") }.ztronScrollHeaderSwallowsSheetDrag()
            VStack { EnvProbe(seen: seen, tag: "nearestTrue") }
                .ztronScrollHeaderSwallowsSheetDrag(true).ztronScrollHeaderSwallowsSheetDrag(false)
        })
        #expect(seen.values["none"] == true, "the default: the header swallows")
        #expect(seen.values["child"] == false && seen.values["grandchild"] == false, "propagates")
        #expect(seen.values["plain"] == true)
        #expect(seen.values["nearestTrue"] == true)
        unhost(w)
    }
}
