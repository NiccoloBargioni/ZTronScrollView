import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

/// The three values an indicator reads under `.delayed` (D92, design REFRESH-action-delay.md §4), hosted: a custom indicator
/// split into a pull part, a timer part and a trigger part re-runs only the part whose input changed, its top body only when
/// the state changes, and the built-in timer arc runs its body at the timer's start, cancel and end only.
@MainActor
@Suite(.serialized)
struct RefreshDelayIndicatorTests {
    nonisolated(unsafe) static var top = 0, pull = 0, timer = 0, trigger = 0, inits = 0

    final class Token: ObservableObject { init() { RefreshDelayIndicatorTests.inits += 1 } }

    struct PullPart: View {
        let dragPosition: CGFloat
        var body: some View {
            let _ = { RefreshDelayIndicatorTests.pull += 1 }()
            Circle().trim(from: 0, to: dragPosition).stroke(Color.gray).frame(width: 20, height: 20)
        }
    }

    struct TimerPart: View {
        let progress: CGFloat
        let animation: Animation?
        var body: some View {
            let _ = { RefreshDelayIndicatorTests.timer += 1 }()
            Circle().trim(from: 0, to: progress).stroke(Color.blue).frame(width: 28, height: 28)
                .animation(animation, value: progress)
        }
    }

    struct TriggerPart: View {
        let count: Int
        var body: some View {
            let _ = { RefreshDelayIndicatorTests.trigger += 1 }()
            Text("\(count)")
        }
    }

    struct Probe: View {
        @Binding var state: ZTronRefreshState
        @StateObject private var token = Token()
        var body: some View {
            let _ = { RefreshDelayIndicatorTests.top += 1 }()
            ZStack {
                PullPart(dragPosition: state.dragPosition)
                TimerPart(progress: state.delayProgress, animation: state.delayAnimation)
                TriggerPart(count: state.actionCount)
            }
        }
    }

    func reset() {
        Self.top = 0; Self.pull = 0; Self.timer = 0; Self.trigger = 0; Self.inits = 0
        ZTronRenderCounters.reset()
    }

    func host(_ rig: RefreshRig, _ spec: RefresherSpec, _ path: OSPath) -> UIWindow {
        let host = RefreshSlots(coordinator: rig.refresh, state: rig.state, specs: [.top: spec])
        return withOSPath(path) {
            let w = UIWindow(frame: CGRect(origin: .zero, size: CGSize(width: 390, height: 800)))
            w.rootViewController = UIHostingController(rootView: host.ignoresSafeArea())
            w.makeKeyAndVisible()
            return w
        }
    }

    @Test(arguments: OSPath.allCases) func eachPartRunsOnlyWhenItsInputChanges(path: OSPath) async {
        let delay = ZTronRefreshActionDelay.delayed(.milliseconds(500))
        let rig = RefreshRig(path, delays: [.top: delay])
        rig.refresh.playHaptic = { _ in }
        var spec = RefresherSpec(configuration: ZTronRefreshConfiguration(), action: { _ in }, delay: delay)
        spec.indicator = { AnyView(Probe(state: $0)) }
        let w = host(rig, spec, path)
        defer { unhost(w) }
        pump(0.2)
        reset()
        rig.touchDown()
        for p in stride(from: 10, through: 90, by: 10) { rig.finger(toPull: CGFloat(p)); pump(0.016) }
        let pullBefore = Self.pull
        rig.finger(toPull: 110)                                   // the crossing: the timer starts
        pump(0.016)
        #expect(rig.refreshState().mode == .waiting)
        let atCrossing = (top: Self.top, pull: Self.pull, timer: Self.timer, trigger: Self.trigger)
        // Past the trigger the finger keeps moving for a while: `dragPosition` stays 1, nothing in the state changes.
        for p in stride(from: 115, through: 200, by: 5) { rig.finger(toPull: CGFloat(p)); pump(0.016) }
        #expect(Self.top == atCrossing.top, "\(path): no top body past the trigger (\(Self.top - atCrossing.top) extra)")
        #expect(Self.timer == atCrossing.timer && Self.pull == atCrossing.pull)
        // The timer runs out under the finger, then the lift runs the action.
        rig.clock.t += 0.5
        rig.fireWakes()
        pump(0.05)
        #expect(rig.refreshState().mode == .ready)
        rig.lift()
        await rig.pumpTasks()
        pump(0.05)
        #expect(rig.refreshState().actionCount == 1)
        #expect(pullBefore >= 5, "\(path): the pull part follows the pull (\(pullBefore))")
        #expect(Self.timer <= 3, "\(path): the timer part runs at its start and end only (\(Self.timer))")
        #expect(Self.trigger <= 2, "\(path): the trigger part runs once per trigger (\(Self.trigger))")
        #expect(Self.inits == 1, "\(path): one indicator identity from the pull to the refresh")
        #expect(ZTronRenderCounters.value("content.body") == 0)
    }

    @Test(arguments: OSPath.allCases) func theBuiltInArcRunsItsBodyAtTheTimersEdgesOnly(path: OSPath) {
        let delay = ZTronRefreshActionDelay.delayed(.seconds(1))
        let rig = RefreshRig(path, delays: [.top: delay])
        rig.refresh.playHaptic = { _ in }
        let spec = RefresherSpec(configuration: ZTronRefreshConfiguration(), action: { _ in }, delay: delay)
        let w = host(rig, spec, path)
        defer { unhost(w) }
        pump(0.2)
        rig.touchDown()
        for p in stride(from: 10, through: 90, by: 10) { rig.finger(toPull: CGFloat(p)); pump(0.016) }
        ZTronRenderCounters.reset()
        rig.finger(toPull: 120)
        for p in stride(from: 125, through: 200, by: 5) { rig.finger(toPull: CGFloat(p)); pump(0.016) }
        rig.finger(toPull: 60)                                    // a cancel
        pump(0.3)
        // Each D80 slot that builds the indicator has its own arc: count per slot.
        let slots = rig.state.usesGeometryGroup ? 1 : 2
        let arc = ZTronRenderCounters.value("refresh.delayArc.body")
        #expect(arc <= 3 * slots, "\(path): start and cancel, not per frame (\(arc) over \(slots) slot(s))")
    }
}
