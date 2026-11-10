import Foundation
import SwiftUI
import Testing
import ZTronScrollPhysics
@testable import ZTronScrollView

@MainActor
final class RecordingDelegate: ZTronScrollViewDelegate {
    var didScroll = 0
    var didEnd = 0
    func scrollViewDidScroll(_ state: ZTronScrollState) { didScroll += 1 }
    func scrollViewDidEndScrollingAnimation(_ state: ZTronScrollState) { didEnd += 1 }
}

@MainActor
@Suite(.serialized)
struct TargetPresentationTests {
    private func make(_ path: OSPath) -> (ZTronScrollState, RecordingDelegate) {
        let s = makeState(path)
        let d = RecordingDelegate()
        s.delegate = d
        s.now = { 100 }
        s.setMetrics(ScrollMetrics(viewportSize: CGSize(width: 100, height: 200), contentSize: CGSize(width: 300, height: 900)))
        return (s, d)
    }
    private func date(_ t: TimeInterval) -> Date { Date(timeIntervalSinceReferenceDate: t) }

    @Test(arguments: OSPath.allCases) func clockStepWritesBoth(path: OSPath) {
        let (s, d) = make(path)
        s.setContentOffset(CGPoint(x: 0, y: 400), animated: true)
        #expect(s.phase == .animating && s.isScrollAnimating && s.isClockRunning)
        #expect(s.peek.targetOffset == CGPoint(x: 0, y: 400))
        s.step(to: date(100.2))
        let p = s.peek
        #expect(p.presentationOffset.y > 0 && p.presentationOffset.y < 400)
        #expect(p.targetOffset == p.presentationOffset)
        #expect(d.didScroll == 1)
    }

    @Test(arguments: OSPath.allCases) func transactionWriteTouchesOnlyTarget(path: OSPath) {
        let (s, d) = make(path)
        s.scroll(to: CGPoint(x: 0, y: 300))
        let p = s.peek
        #expect(p.targetOffset == CGPoint(x: 0, y: 300))
        #expect(p.presentationOffset == .zero)
        // cost5-C HT6: a transaction-only motion runs on its drawn frames; the frame clock is not started.
        #expect(s.phase == .animating && !s.isClockRunning)
        #expect(d.didScroll == 0)
    }

    @Test(arguments: OSPath.allCases) func interruptSetsTargetToPresentation(path: OSPath) {
        let (s, _) = make(path)
        s.scroll(to: CGPoint(x: 0, y: 300))
        s.probe.record(CGPoint(x: 0, y: 120), 1)
        pump(0.01)          // cost5-C HT6: the drawn feed delivers the frame (no clock tick)
        s.interrupt()
        let p = s.peek
        #expect(p.targetOffset == CGPoint(x: 0, y: 120) && p.presentationOffset == p.targetOffset)
        #expect(p.phase == .idle && !p.isClockRunning && !p.isScrollAnimating)
    }

    @Test(arguments: OSPath.allCases) func stepWhileIdleIsNoop(path: OSPath) {
        let (s, d) = make(path)
        let before = s.peek
        s.step(to: date(101))
        #expect(s.peek == before && d.didScroll == 0 && d.didEnd == 0)
    }

    @Test(arguments: OSPath.allCases) func clockStopsWhenAllAxesSettle(path: OSPath) {
        let (s, d) = make(path)
        s.setContentOffset(CGPoint(x: 20, y: 400), animated: true)
        s.step(to: date(110))
        let p = s.peek
        #expect(p.presentationOffset == CGPoint(x: 20, y: 400) && p.targetOffset == p.presentationOffset)
        #expect(p.phase == .idle && !p.isClockRunning && !p.isScrollAnimating)
        #expect(d.didEnd == 1)
        s.step(to: date(111))
        #expect(d.didEnd == 1)
    }

    @Test(arguments: OSPath.allCases) func settleDetectorNeedsTwoFrames(path: OSPath) {
        let (s, d) = make(path)
        s.scroll(to: CGPoint(x: 0, y: 300))
        // cost5-C HT6: each drawn frame is delivered by a main run-loop block (the drawn feed), not by a clock tick.
        s.probe.record(CGPoint(x: 0, y: 150), 1)
        pump(0.01)
        #expect(s.peek.presentationOffset.y == 150 && s.phase == .animating && !s.isClockRunning)
        #expect(d.didScroll == 1)
        s.probe.record(CGPoint(x: 0, y: 300), 1)
        pump(0.01)
        #expect(s.phase == .animating && s.isClockRunning, "the drawn target starts the clock for the settle ticks")
        s.step(to: date(100.3))
        #expect(s.phase == .idle && !s.isClockRunning && d.didEnd == 1)
        #expect(s.peek.presentationOffset == CGPoint(x: 0, y: 300))
    }

    @Test(arguments: OSPath.allCases) func aStalledDrawnFeedHandsTheMotionToTheClock(path: OSPath) {
        let (s, d) = make(path)
        s.scroll(to: CGPoint(x: 0, y: 300))
        s.probe.record(CGPoint(x: 0, y: 150), 1)
        pump(0.01)
        #expect(s.peek.presentationOffset.y == 150 && !s.isClockRunning && d.didScroll == 1)
        pump(0.05)                                          // a drawn frame pushes the stall guard on
        #expect(!s.isClockRunning, "the guard waits for the stall interval from the last drawn frame")
        pump(0.1)                                           // nothing drawn for longer than the interval: the clock takes over
        #expect(s.phase == .animating && s.isClockRunning)
        s.probe.record(CGPoint(x: 0, y: 300), 1)
        s.step(to: date(100.1))
        s.step(to: date(100.2))
        #expect(s.phase == .idle && !s.isClockRunning && d.didEnd == 1)
        #expect(s.peek.presentationOffset == CGPoint(x: 0, y: 300))
        // The guard is armed again by the next motion (a fired one-shot timer is replaced).
        s.scroll(to: CGPoint(x: 0, y: 100))
        #expect(!s.isClockRunning)
        pump(0.2)
        #expect(s.phase == .animating && s.isClockRunning)
    }

    @Test(arguments: OSPath.allCases) func theStallGuardNeverFiresAfterTheMotionEnds(path: OSPath) {
        let (s, d) = make(path)
        s.scroll(to: CGPoint(x: 0, y: 300))
        s.probe.record(CGPoint(x: 0, y: 300), 1)
        pump(0.01)                                          // the drawn target: settle ticks on the clock
        s.step(to: date(100.1))
        #expect(s.phase == .idle && !s.isClockRunning && d.didEnd == 1)
        pump(0.2)
        #expect(s.phase == .idle && !s.isClockRunning && d.didEnd == 1)
        s.scroll(to: CGPoint(x: 0, y: 100))
        s.interrupt()                                       // cancelled before any drawn frame
        pump(0.2)
        #expect(s.phase == .idle && !s.isClockRunning)
    }

    @Test(arguments: OSPath.allCases) func staleCompletionTokenIgnored(path: OSPath) {
        let (s, d) = make(path)
        s.scroll(to: CGPoint(x: 0, y: 100))
        let first = s.activeTransactionToken!
        s.scroll(to: CGPoint(x: 0, y: 200))
        let second = s.activeTransactionToken!
        #expect(first != second)
        s.finishTransactionMotion(token: first)
        #expect(s.phase == .animating && d.didEnd == 0)
        s.finishTransactionMotion(token: second)
        #expect(s.phase == .idle && d.didEnd == 1)
        #expect(s.peek.presentationOffset == CGPoint(x: 0, y: 200))
    }

    @Test(arguments: OSPath.allCases) func didScrollAtMostOncePerBatch(path: OSPath) {
        let (s, d) = make(path)
        s.batch {
            s.storage.presentationOffset = CGPoint(x: 1, y: 1)
            s.storage.presentationOffset = CGPoint(x: 2, y: 2)
            s.batch { s.storage.presentationZoom = 2 }
        }
        #expect(d.didScroll == 1)
        s.batch { s.storage.presentationOffset = CGPoint(x: 2, y: 2) }
        #expect(d.didScroll == 1)
    }

    @Test(arguments: OSPath.allCases) func zoomKeepsVisibleCenter(path: OSPath) {
        let (s, _) = make(path)
        s.zoomLimits = ZoomLimits(min: .absolute(1), max: .absolute(4))
        s.setContentOffset(CGPoint(x: 50, y: 100), animated: false)
        // center in content space: (50+50, 100+100) = (100, 200)
        s.setZoomScale(2, animated: false)
        #expect(s.peek.presentationOffset == CGPoint(x: 150, y: 300))
        s.setZoomScale(4, animated: true)
        s.step(to: date(110))
        #expect(s.zoomScale == 4 && s.contentOffset == CGPoint(x: 350, y: 700) && s.phase == .idle)
    }

    @Test(arguments: OSPath.allCases) func unanimatedSetCancelsMotion(path: OSPath) {
        let (s, _) = make(path)
        s.setContentOffset(CGPoint(x: 0, y: 400), animated: true)
        s.setContentOffset(CGPoint(x: 0, y: 10), animated: false)
        #expect(s.phase == .idle && !s.isClockRunning && s.contentOffset == CGPoint(x: 0, y: 10))
    }
}
