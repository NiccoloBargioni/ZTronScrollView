import Foundation
import SwiftUI
import Testing
import ZTronScrollPhysics
@testable import ZTronScrollView

/// The refresh action delay (D92, design REFRESH-action-delay.md §3): the engine's timer and cancel rows as values, then the
/// coordinator (the timer wake with no frames, the callbacks, the events, `actionCount`, the haptics) on both OS paths.
@MainActor
@Suite(.serialized)
struct RefreshDelayTests {
    func input(_ pull: CGFloat, tracking: Bool = true, enabled: Bool = true, t: TimeInterval = 0) -> RefreshEngine.Input {
        RefreshEngine.Input(pull: pull, isTracking: tracking, enabled: enabled, isSettled: true, time: t)
    }

    func delayed(_ d: TimeInterval = 1, _ config: ZTronRefreshConfiguration = ZTronRefreshConfiguration()) -> RefreshEngine {
        RefreshEngine(config: config, edge: .top, delay: d)
    }

    /// An engine past the trigger at t = 0, its timer running until t = 1.
    func waiting() -> RefreshEngine {
        var e = delayed()
        _ = e.handle(.sample(input(40)))
        _ = e.handle(.sample(input(100)))
        return e
    }

    /// An engine whose timer ran out under the finger.
    func ready() -> RefreshEngine {
        var e = waiting()
        _ = e.handle(.sample(input(120, t: 1)))
        return e
    }

    static let cancel: [RefreshEngine.Effect] = [.delayProgress(0, curve: .cancel), .announce(.cancelled)]

    // MARK: The engine

    @Test func theCrossingStartsTheTimerWithoutTheAction() {
        var e = delayed(0.8)
        #expect(e.handle(.sample(input(40))) == [.mode(.pulling, animated: false), .progress(0.4)])
        #expect(e.handle(.sample(input(100, t: 2))) ==
                [.progress(1), .crossed, .mode(.waiting, animated: true), .delayProgress(1, curve: .linear(0.8))])
        #expect(e.phase == .waiting(until: 2.8) && !e.firedThisPull && !e.isRefreshing)
        #expect(e.handle(.sample(input(180, t: 2.5))) == [], "past the trigger: nothing changes until the deadline")
    }

    @Test func droppingBelowTheTriggerCancelsAndCrossingAgainRestartsTheTimer() {
        var e = waiting()
        #expect(e.handle(.sample(input(99, t: 0.5))) == [.progress(0.99)] + Self.cancel + [.mode(.pulling, animated: true)])
        #expect(e.phase == .pulling && !e.firedThisPull)
        #expect(e.handle(.sample(input(101, t: 0.6))) ==
                [.progress(1), .crossed, .mode(.waiting, animated: true), .delayProgress(1, curve: .linear(1))])
        #expect(e.phase == .waiting(until: 1.6), "a fresh timer, counted from the new crossing")
    }

    @Test func theDeadlineUnderTheFingerMakesItReady() {
        var e = waiting()
        #expect(e.handle(.sample(input(130, t: 0.99))) == [])
        #expect(e.handle(.sample(input(130, t: 1))) == [.mode(.ready, animated: true), .announce(.ready)])
        #expect(e.phase == .ready)
        #expect(e.handle(.sample(input(400, t: 3))) == [], "ready waits for the lift, however long")
    }

    @Test func aLiftWhileTheTimerRunsCancelsAtAnyPull() {
        var e = waiting()
        #expect(e.handle(.lift(input(160, t: 0.4), cancelled: false)) ==
                Self.cancel + [.mode(.notRefreshing, animated: true), .retract(.pull)])
        #expect(e.retractLook == .pull && !e.holdApplied && !e.firedThisPull, "no hold, no action: it goes back as a pull")
        // The timer's old deadline passes during the retraction: nothing fires.
        #expect(!e.handle(.sample(input(80, tracking: false, t: 1.2))).contains(.trigger))
    }

    @Test func theReadyLiftAtOrPastTheTriggerFiresAndHolds() {
        var e = ready()
        #expect(e.handle(.lift(input(110, t: 2), cancelled: false)) ==
                [.mode(.refreshing, animated: true), .trigger, .announce(.refreshing), .hold(60, reveal: false)])
        #expect(e.phase == .refreshing(since: 2) && e.holdApplied)
        // The refresh ends: the timer's target goes back with the mode, unanimated.
        let fx = e.handle(.done(input(0, tracking: false, t: 3)))
        #expect(fx.contains(.mode(.notRefreshing, animated: true)) && fx.contains(.delayProgress(0, curve: .none)))
        #expect(fx.contains(.announce(.complete)) && !fx.contains(.announce(.cancelled)))
    }

    @Test func readyCancelsBelowTheTriggerAndAtACancelledLift() {
        var a = ready()
        #expect(a.handle(.sample(input(70, t: 2))) == [.progress(0.7)] + Self.cancel + [.mode(.pulling, animated: true)])
        #expect(a.phase == .pulling)
        var b = ready()
        let fx = b.handle(.lift(input(150, t: 2), cancelled: true))
        #expect(Array(fx.prefix(2)) == Self.cancel && !fx.contains(.trigger))
        var c = ready()
        #expect(!c.handle(.lift(input(90, t: 2), cancelled: false)).contains(.trigger), "the lift is a position too")
    }

    @Test func aDisabledEdgeOrAnEndedTouchCancels() {
        var a = waiting()
        #expect(Array(a.handle(.sample(input(150, enabled: false, t: 0.5))).prefix(2)) == Self.cancel)
        #expect(a.phase == .idle)
        var b = ready()
        #expect(Array(b.handle(.sequenceEnd(input(150, t: 2))).prefix(2)) == Self.cancel)
        #expect(b.phase == .idle)
    }

    @Test func beginAndEndWhileWaitingAreNoOps() {
        var e = waiting()
        #expect(e.handle(.begin(input(150, t: 0.5), runAction: true)) == [])
        #expect(e.handle(.done(input(150, t: 0.6))) == [])
        #expect(e.phase == .waiting(until: 1))
    }

    @Test func aDisappearanceResetsWithoutACancelReport() {
        var e = waiting()
        let fx = e.handle(.cancel)
        #expect(!fx.contains(.announce(.cancelled)) && fx.contains(.delayProgress(0, curve: .none)))
        #expect(e.phase == .idle && e.mode == .notRefreshing)
    }

    @Test func aZeroDelayIsReadyAtTheCrossingLikeOnRelease() {
        var e = delayed(0)
        _ = e.handle(.sample(input(50)))
        #expect(e.handle(.sample(input(100, t: 1))) == [.progress(1), .crossed, .mode(.waiting, animated: true),
                                                        .delayProgress(1, curve: .linear(0)), .mode(.ready, animated: true),
                                                        .announce(.ready)])
        #expect(e.handle(.lift(input(100, t: 1.5), cancelled: false)).contains(.trigger))
        // A crossing between two samples fires at the lift only with no timer to wait for.
        var z = delayed(0)
        #expect(z.handle(.lift(input(130, t: 1), cancelled: false)).contains(.trigger))
        var d = delayed(0.5)
        #expect(!d.handle(.lift(input(130, t: 1), cancelled: false)).contains(.trigger))
    }

    @Test func triggerModeHasNoEffectWithADelay() {
        var e = delayed(1, ZTronRefreshConfiguration(triggerMode: .onRelease))
        _ = e.handle(.sample(input(100)))
        #expect(e.phase == .waiting(until: 1), "the delay rules, not .onRelease's arming")
    }

    // MARK: The coordinator, on both OS paths

    @Test(arguments: OSPath.allCases) func theTimerRunsOutWithNoFramesAndTheActionRunsAtTheLift(path: OSPath) async {
        var events: [ZTronRefreshEvent] = []
        var haptics: [ZTronRefreshHaptic] = []
        var cancels = 0
        let r = RefreshRig(path, delays: [.top: .delayed(.milliseconds(800), onRefreshCancelled: { cancels += 1 })])
        r.refresh.onEvent = { event, _ in events.append(event) }
        r.refresh.playHaptic = { haptics.append($0) }
        r.touchDown()
        r.finger(toPull: 40)
        r.finger(toPull: 120)
        #expect(r.refreshState().mode == .waiting && r.refreshState().delayProgress == 1)
        #expect(r.refreshState().delayAnimation == .linear(duration: 0.8))
        #expect(r.wakes.contains { abs($0.delay - 0.8) < 0.02 }, "one wake at the deadline")
        // The finger holds still: no frames. The wake samples.
        r.clock.t += 0.8
        r.fireWakes()
        #expect(r.refreshState().mode == .ready && r.gate.started == 0)
        #expect(r.announcements == ["Release to refresh"])
        r.lift()
        await r.pumpTasks()
        #expect(r.gate.started == 1 && r.refreshState().mode == .refreshing && r.refreshState().actionCount == 1)
        #expect(r.hold.top == 60)
        #expect(events == [.thresholdCrossed, .delayElapsed, .actionTriggered] && cancels == 0)
        #expect(haptics == [.selection, .impact(weight: .medium), .impact(weight: .light)])
        await r.completeAction()
        r.settle()
        r.clock.t += 1
        r.fireWakes()
        r.settle()
        #expect(events.last == .completed && r.refreshState().delayProgress == 0)
    }

    @Test(arguments: OSPath.allCases) func aLiftOrAPullBackWhileWaitingCancelsAndCallsBack(path: OSPath) async {
        var events: [ZTronRefreshEvent] = []
        var cancels = 0
        let r = RefreshRig(path, delays: [.top: .delayed(.seconds(1), onRefreshCancelled: { cancels += 1 })])
        r.refresh.onEvent = { event, _ in events.append(event) }
        r.refresh.playHaptic = { _ in }
        // A pull back below the trigger, then a lift during a second timer.
        r.touchDown()
        r.finger(toPull: 120)
        r.finger(toPull: 80)
        #expect(cancels == 1 && r.refreshState().mode == .pulling && r.refreshState().delayProgress == 0)
        #expect(r.refreshState().delayAnimation == .easeOut(duration: 0.2))
        r.finger(toPull: 130)
        #expect(r.refreshState().mode == .waiting, "a new crossing restarts the timer")
        r.lift()
        r.settle()
        r.clock.t += 2
        r.fireWakes()
        r.settle()
        await r.pumpTasks()
        #expect(cancels == 2 && r.gate.started == 0 && r.hold.top == 0 && r.refreshState().actionCount == 0)
        #expect(events == [.thresholdCrossed, .cancelled, .thresholdCrossed, .cancelled])
        #expect(r.announcements == ["Refresh cancelled", "Refresh cancelled"])
    }

    @Test(arguments: OSPath.allCases) func immediateKeepsTodaysFeedback(path: OSPath) async {
        var events: [ZTronRefreshEvent] = []
        var haptics: [ZTronRefreshHaptic] = []
        let r = RefreshRig(path)
        r.refresh.onEvent = { event, _ in events.append(event) }
        r.refresh.playHaptic = { haptics.append($0) }
        r.touchDown()
        r.finger(toPull: 120)
        await r.pumpTasks()
        #expect(r.gate.started == 1 && r.refreshState().actionCount == 1 && r.refreshState().delayProgress == 0)
        #expect(events == [.thresholdCrossed, .actionTriggered])
        #expect(haptics == [.impact(weight: .light)], "the crossing of an immediate refresher plays nothing more")
        #expect(r.announcements == ["Refreshing"])
    }

    @Test(arguments: OSPath.allCases) func appCallbacksRunAfterTheTransition(path: OSPath) {
        var phaseInCallback: RefreshEngine.Phase?
        var r: RefreshRig!
        r = RefreshRig(path, delays: [.top: .delayed(.seconds(1), onRefreshCancelled: { phaseInCallback = r.engine().phase })])
        r.refresh.playHaptic = { _ in }
        r.touchDown()
        r.finger(toPull: 120)
        r.finger(toPull: 50)
        #expect(phaseInCallback == .pulling, "the engine had finished its transition")
    }

    @Test func customHapticsAndAccessibilityReplaceTheDefaults() {
        let haptics = ZTronRefreshHaptics.custom { event, _ in event == .cancelled ? .warning : nil }
        #expect(haptics.haptic(.cancelled, .top, true) == .warning && haptics.haptic(.actionTriggered, .top, false) == nil)
        #expect(ZTronRefreshHaptics.disabled.haptic(.actionTriggered, .top, false) == nil)
        let auto = ZTronRefreshHaptics.automatic
        #expect(auto.haptic(.thresholdCrossed, .top, false) == nil && auto.haptic(.thresholdCrossed, .top, true) == .selection)
        let a = ZTronRefreshAccessibility.automatic
        #expect(a.value(.waiting) == "Waiting" && a.value(.ready) == "Release to refresh")
        #expect(a.announcement(.cancelled, .top) == "Refresh cancelled" && a.announcement(.thresholdCrossed, .top) == nil)
        #expect(a.actionName(.trailing) == "Load more")
    }

    @Test func durationsSpellLikeSwiftsAndCompareByLength() {
        #expect(ZTronRefreshActionDelay.Duration.milliseconds(800).timeInterval == 0.8)
        #expect(ZTronRefreshActionDelay.Duration.seconds(2) > .milliseconds(1999))
        #expect(ZTronRefreshActionDelay.Duration.seconds(-3) == .zero)
        if #available(iOS 16, *) {   // Swift's `Duration` (iOS 16): Swift 6.3.1 / Xcode 26.4.1 refuses it unguarded (6.4 did not)
            #expect(ZTronRefreshActionDelay.Duration(.milliseconds(250)).timeInterval == 0.25)
        }
        #expect(ZTronRefreshActionDelay.delayed(.seconds(1), onRefreshCancelled: {}) == .delayed(.seconds(1)))
        #expect(ZTronRefreshActionDelay.immediate != .delayed(.zero) && ZTronRefreshActionDelay.immediate.duration == nil)
    }
}
