import SwiftUI
import Testing
import ZTronScrollPhysics
@testable import ZTronScrollView

/// Found by `RefreshUITests` (M8b-2): a pull whose action returned while the finger was still down fired a SECOND action at
/// the lift. The lift resets the pull (`firedThisPull`), and a flush inside the release hand-over (the state still tracking)
/// sampled the same pull again. The coordinator masks the tracking flag from the lift to the end of the touch.
@MainActor
@Suite(.serialized)
struct RefreshLiftTests {
    @Test(arguments: OSPath.allCases, [Edge.top, Edge.leading])
    func anActionThatReturnedBeforeTheLiftIsNotStartedAgainByTheLift(path: OSPath, edge: Edge) async {
        let horizontal = edge == .leading
        let r = RefreshRig(path, configs: [edge: ZTronRefreshConfiguration()], axes: horizontal ? .horizontal : .vertical,
                           content: horizontal ? CGSize(width: 3000, height: 800) : CGSize(width: 390, height: 3000))
        r.touchDown()
        for p in stride(from: 20.0, through: 140.0, by: 20) { r.finger(toPull: p, edge: edge) }
        await r.pumpTasks()
        #expect(r.gate.started == 1)
        await r.completeAction()                                   // the action returns while the finger is down
        r.wait(0.7)
        for p in stride(from: 160.0, through: 260.0, by: 20) { r.finger(toPull: p, edge: edge) }
        r.lift()
        r.settle()
        await r.pumpTasks()
        r.wait(1.0); r.fireWakes(); await r.pumpTasks(); r.settle()
        #expect(r.gate.started == 1, "one action per pull, also when it returned before the lift")
        #expect(r.refreshState(edge).mode == .notRefreshing && r.refresh.engines[edge]?.phase == .idle)
        #expect(r.refreshHoldTotal == 0)
    }

    /// The sheet proxy's control triggers (SHEET-parity §5 item 11): our engine tracks no pull on that edge, the control's `begin` waits
    /// for the finger, and the lift fires it: one action, the hold open for the release.
    @Test(arguments: OSPath.allCases) func aBeginThatWaitedForTheFingerFiresAtTheLiftWhenTheControlOwnsThePull(path: OSPath) async {
        let r = RefreshRig(path)
        r.refresh.externallyTriggeredEdges = [.top]
        r.touchDown()
        for p in stride(from: 20.0, through: 260.0, by: 20) { r.finger(toPull: p) }     // far past our own trigger
        await r.pumpTasks()
        #expect(r.gate.started == 0 && r.engine().phase == .idle && r.refreshState().mode == .notRefreshing,
                "the control's edge: our engine tracks no pull")
        r.refresh.begin(.top, runAction: true, decidedElsewhere: true)                   // UIKit's valueChanged, the finger still down
        #expect(r.engine().phase == .idle && r.gate.started == 0, "begin waits for the finger")
        r.lift()
        r.settle()
        await r.pumpTasks()
        #expect(r.gate.started == 1 && r.refreshState().mode == .refreshing && r.refreshHoldTotal > 0, "the lift fired it, the hold is open")
        if case .refreshing = r.engine().phase {} else { Issue.record("the engine is refreshing") }
        // Without the begin, the same pull and lift start nothing.
        let q = RefreshRig(path)
        q.refresh.externallyTriggeredEdges = [.top]
        q.pullAndRelease(to: 260)
        await q.pumpTasks()
        #expect(q.gate.started == 0 && q.engine().phase == .idle)
    }

    /// An accessibility begin (action, trigger not decided elsewhere) during a touch does not fire at the lift: it runs after the
    /// touch as ever.
    @Test(arguments: OSPath.allCases) func anAccessibilityBeginDuringATouchIsNotATriggerAtTheLift(path: OSPath) async {
        let r = RefreshRig(path)
        r.touchDown()
        r.finger(toPull: 30)
        r.refresh.begin(.top, runAction: true)
        r.lift()
        await r.pumpTasks()
        #expect(r.gate.started == 0, "the lift fires nothing: this trigger was not decided elsewhere")
        r.refresh.sequenceEnded(isScrollEnabled: true)                   // the end of the touch
        await r.pumpTasks()
        #expect(r.gate.started == 1, "one action, begun after the touch")
    }

    /// A begin the control decided that is dropped before the lift tells its owner the refresh is over (the control lets go).
    @Test(arguments: OSPath.allCases) func aDroppedDecidedBeginEndsTheOwnersRefresh(path: OSPath) async {
        for drop in 0..<3 {
            let r = RefreshRig(path)
            r.refresh.externallyTriggeredEdges = [.top]
            var changes: [Bool] = []
            r.refresh.onRefreshingChanged = { _, on in changes.append(on) }
            r.touchDown()
            r.refresh.begin(.top, runAction: true, decidedElsewhere: true)
            switch drop {
            case 0: r.refresh.end(.top)
            case 1: r.refresh.cancelAll()
            default: r.refresh.setSpecs([:])
            }
            #expect(changes == [false], "drop \(drop): the owner is told")
            r.refresh.begin(.top, runAction: true)                       // not decided elsewhere: dropping it tells nobody
            r.refresh.end(.top)
            #expect(changes == [false])
        }
    }

    /// An accessibility-style begin without the action keeps waiting for the end of the touch, as before.
    @Test(arguments: OSPath.allCases) func aBeginWithoutTheActionStillWaitsForTheEndOfTheTouch(path: OSPath) async {
        let r = RefreshRig(path)
        r.touchDown()
        r.finger(toPull: 30)
        r.refresh.begin(.top, runAction: false)
        #expect(r.engine().phase == .pulling && r.gate.started == 0)
        r.lift()
        r.settle()
        await r.pumpTasks()
        #expect(r.gate.started == 0, "no action: UIKit's beginRefreshing parity")
    }

    @Test(arguments: OSPath.allCases) func theNextPullAfterThatTouchIsANewPull(path: OSPath) async {
        let r = RefreshRig(path)
        r.touchDown()
        for p in stride(from: 20.0, through: 140.0, by: 20) { r.finger(toPull: p) }
        await r.pumpTasks()
        await r.completeAction()
        r.lift()
        r.settle()
        await r.pumpTasks()
        #expect(r.gate.started == 1)
        r.pullAndRelease(to: 130)
        await r.pumpTasks()
        #expect(r.gate.started == 2, "the mask ends with the touch")
    }
}

extension RefreshRig {
    var refreshHoldTotal: CGFloat { let h = hold; return h.top + h.bottom + h.leading + h.trailing }
}
