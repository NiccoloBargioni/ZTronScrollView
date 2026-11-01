import SwiftUI
import Testing
import ZTronScrollPhysics
@testable import ZTronScrollView

/// User report (2026-10-28): "Scrolling down -> up and then quickly inverting to pulling up -> down with a .refresher { }
/// modifier causes the refresher view not to show". The lift masks the tracking flag until the release has been handed
/// over (`RefreshLiftTests`), and only a sample ended the mask; a lift that left every edge idle (a drag that pulled
/// nothing, a fling toward the end) stopped the sampling, so the mask outlived the touch and the next pull read as "not
/// tracking": the edge stayed idle, no indicator, no trigger under the finger. One continuous drag that reverses past the
/// top was never affected.
@MainActor
@Suite(.serialized)
struct RefreshReversalTests {
    struct Frame: CustomStringConvertible {
        var pull: CGFloat, progress: CGFloat, mode: ZTronRefreshState.Mode, phase: RefreshEngine.Phase, mounted: Bool
        var description: String { "pull=\(pull) p=\(progress) mode=\(mode) phase=\(phase) mounted=\(mounted)" }
    }

    /// What the indicators host reads to lay out the edge's leaf (`RefreshIndicatorsHost`).
    private func frame(_ r: RefreshRig) -> Frame {
        let st = r.refreshState()
        return Frame(pull: r.pull(), progress: st.dragPosition, mode: st.mode, phase: r.engine().phase,
                     mounted: st.mode != .notRefreshing || st.dragPosition > 0 || r.refresh.retractions[.top] != nil)
    }

    /// Drags down by `step` per frame from the translation `start` until the pull reaches `target` (or `maxFrames`): the
    /// frames with a pull.
    private func pullDown(_ r: RefreshRig, from start: CGFloat, step: CGFloat = 20, to target: CGFloat = 40,
                          maxFrames: Int = 80) -> [Frame] {
        var frames: [Frame] = []
        var t = start
        for _ in 0..<maxFrames {
            t += step
            r.drag(CGSize(width: 0, height: t))
            let f = frame(r)
            if f.pull > 0 { frames.append(f) }
            if f.pull >= target { break }
        }
        return frames
    }

    /// Every frame past the top shows the indicator, revealed with the pull.
    private func expectShown(_ frames: [Frame], _ tag: String) {
        #expect(!frames.isEmpty, "\(tag): the finger pulled past the top")
        for f in frames {
            #expect(f.mounted && f.mode == .pulling, "\(tag): the edge pulls and its indicator is laid out (\(f))")
            #expect(abs(f.progress - min(1, f.pull / 100)) < 1e-6, "\(tag): dragPosition follows the pull (\(f))")
        }
    }

    /// A drag toward the end (the finger moves up 200 pt), released at rest: the pull of the next touch must start from a
    /// clean mask.
    private func scrollTowardTheEndAndLift(_ r: RefreshRig) {
        r.touchDown()
        for t in stride(from: -20.0, through: -200.0, by: -20) { r.drag(CGSize(width: 0, height: t)) }
        r.lift()
        r.settle()
    }

    @Test(arguments: OSPath.allCases) func aPullFromRestShowsTheIndicator(path: OSPath) {
        let r = RefreshRig(path)
        r.touchDown()
        expectShown(pullDown(r, from: 0), "rest")
    }

    /// Two touches: a drag that scrolls toward the end and lifts at rest, then one back down past the top.
    @Test(arguments: OSPath.allCases) func aPullAfterADragThatPulledNothingShowsTheIndicator(path: OSPath) {
        let r = RefreshRig(path)
        scrollTowardTheEndAndLift(r)
        #expect(r.offset.y > 100, "scrolled toward the end (\(r.offset.y))")
        #expect(r.engine().phase == .idle && !r.state.isTracking)
        r.touchDown()
        expectShown(pullDown(r, from: 0), "two touches")
    }

    /// A fling toward the end, caught while it decelerates, then a pull past the top.
    @Test(arguments: OSPath.allCases) func aCaughtFlingThenAPullShowsTheIndicator(path: OSPath) {
        let r = RefreshRig(path)
        r.touchDown()
        for t in stride(from: -30.0, through: -240.0, by: -30) { r.drag(CGSize(width: 0, height: t)) }
        r.pan.handle(.dragEnded(translation: CGSize(width: 0, height: -240), time: r.now, fallbackVelocity: nil))
        r.pan.handle(.touchesEnded(time: r.now))
        r.tick(4)
        #expect(r.state.phase == .decelerating, "the fling decelerates (\(r.state.phase))")
        r.touchDown()
        expectShown(pullDown(r, from: 0, step: 30), "caught fling")
    }

    /// One touch: the finger moves up (content toward the end), then reverses down past the top.
    @Test(arguments: OSPath.allCases) func aDragThatReversesPastTheTopShowsTheIndicator(path: OSPath) {
        let r = RefreshRig(path)
        r.touchDown()
        for t in stride(from: -20.0, through: -200.0, by: -20) { r.drag(CGSize(width: 0, height: t)) }
        expectShown(pullDown(r, from: -200, step: 40), "one drag")
    }

    /// The pull after a drag that pulled nothing is a whole pull: it fires under the finger (`.whilePulling`), once, and the
    /// lift opens the hold, as from rest.
    @Test(arguments: OSPath.allCases) func aPullAfterADragThatPulledNothingFiresUnderTheFinger(path: OSPath) async {
        let r = RefreshRig(path)
        scrollTowardTheEndAndLift(r)
        r.touchDown()
        let frames = pullDown(r, from: 0, to: 130)
        await r.pumpTasks()
        #expect(frames.last.map { $0.pull >= 130 } == true)
        #expect(r.gate.started == 1, "the trigger fired while the finger was down")
        #expect(r.refreshState().mode == .refreshing && r.engine().phase == .triggered)
        r.lift()
        r.settle()
        #expect(r.hold.top == 60, "the lift opened the hold")
        await r.completeAction()
        r.wait(1.0); r.fireWakes(); await r.pumpTasks(); r.settle()
        #expect(r.gate.started == 1, "one action per pull")
        #expect(r.refreshState().mode == .notRefreshing && r.hold.top == 0)
    }
}
