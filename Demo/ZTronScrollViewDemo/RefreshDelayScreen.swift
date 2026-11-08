import SwiftUI
import ZTronScrollView

/// D92: the refresh action delay (`-ZTronScreen refresh -ZTronRefreshSection delayed`, design REFRESH-action-delay.md §6).
/// `-ZTronRefreshDelay <ms>` sets the delay (default 800; 0 = `.immediate`), the picker changes it. The custom indicator is
/// split into a pull part, a timer part and a trigger part, each counting its body (`delay.part.*`), so a test reads that
/// each runs only when its own input changes. The actions, the cancels and the events are logged in a reference (nothing
/// re-renders the screen during a gesture) and shown by `Info`.
struct RefreshDelaySection: View {
    @State private var state = ZTronScrollState()
    @State private var delayMS: Int = RefreshDelaySection.argument
    @State private var info = ""
    @State private var snapshot: [String: Int] = [:]
    private let log = RefreshDelayLog()
    private static let keys = ["refresh.actions", "content.body", "delay.part.top", "delay.part.pull", "delay.part.timer",
                               "delay.part.trigger", "delay.indicator.inits"]

    static var argument: Int {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-ZTronRefreshDelay"), i + 1 < a.count, let ms = Int(a[i + 1]) { return ms }
        return 800
    }

    private var delay: ZTronRefreshActionDelay {
        guard delayMS > 0 else { return .immediate }
        let log = log
        return .delayed(.milliseconds(Double(delayMS)), onRefreshCancelled: { log.cancels += 1 })
    }

    var body: some View {
        let log = log
        VStack(spacing: 4) {
            HStack(spacing: 8) {
                Button("Reset") { reset() }.accessibilityIdentifier("Reset")
                Button("Info") { readout() }.accessibilityIdentifier("Info")
                Picker("Delay", selection: $delayMS) {
                    Text("now").tag(0)
                    Text("300").tag(300)
                    Text("800").tag(800)
                    Text("2 s").tag(2000)
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("delay.picker")
            }
            VStack(spacing: 0) {
                ForEach(Self.keys, id: \.self) { CounterRow(key: $0, value: snapshot[$0] ?? 0) }
                Text(info).font(.caption2).accessibilityIdentifier("stateInfo").accessibilityValue(info)
            }
            ZTronScrollView(.vertical, state: state) {
                VStack(spacing: 0) { ForEach(0..<40, id: \.self) { RefreshRow(index: $0) } }
            }
            .refresher(refreshView: { DelayIndicator($0) }, refreshActionDelay: delay) {
                log.actions += 1
                try? await Task.sleep(nanoseconds: 600_000_000)
            }
            .onRefresherEvent { event, _ in log.events.append("\(event)") }
            .frame(height: 360)
            .border(Color.gray)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("refresh.list")
        }
        .font(.caption)
        .padding(6)
    }

    private func reset() {
        state.endRefreshing()
        state.setContentOffset(.zero, animated: false)
        log.reset()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            #if DEBUG
            ZTronRenderCounters.reset()
            #endif
        }
    }

    private func readout() {
        #if DEBUG
        snapshot = ZTronRenderCounters.snapshot
        #endif
        info = "actions=\(log.actions) cancels=\(log.cancels) events=\(log.events.joined(separator: ","))"
    }
}

/// What the delayed section's callbacks record; a reference, so recording never re-renders the screen.
final class RefreshDelayLog {
    var actions = 0
    var cancels = 0
    var events: [String] = []

    func reset() {
        actions = 0
        cancels = 0
        events = []
    }
}

/// The custom indicator: three parts, each fed only the value it shows (SwiftUI skips a child whose inputs are unchanged).
struct DelayIndicator: View {
    @Binding var state: ZTronRefreshState
    @StateObject private var identity = DelayIndicatorIdentity()

    init(_ state: Binding<ZTronRefreshState>) { _state = state }

    var body: some View {
        #if DEBUG
        let _ = ZTronRenderCounters.increment("delay.part.top")
        #endif
        HStack(spacing: 8) {
            DelayPullPart(dragPosition: state.dragPosition, ready: state.mode == .ready)
            DelayTimerPart(progress: state.delayProgress, animation: state.delayAnimation)
            DelayTriggerPart(count: state.actionCount)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("delay.indicator")
        .accessibilityValue("\(state.mode)")
    }
}

/// Counts its creations: the indicator keeps one identity from the pull to the end of the refresh.
@MainActor
final class DelayIndicatorIdentity: ObservableObject {
    init() {
        #if DEBUG
        ZTronRenderCounters.increment("delay.indicator.inits")
        #endif
    }
}

struct DelayPullPart: View {
    let dragPosition: CGFloat
    let ready: Bool
    var body: some View {
        #if DEBUG
        let _ = ZTronRenderCounters.increment("delay.part.pull")
        #endif
        Circle().trim(from: 0, to: dragPosition)
            .stroke(ready ? Color.green : Color.secondary, lineWidth: 3)
            .frame(width: 20, height: 20)
    }
}

/// The timer: SwiftUI interpolates the ring at render time, so its body runs at the timer's start, cancel and end only.
struct DelayTimerPart: View {
    let progress: CGFloat
    let animation: Animation?
    var body: some View {
        #if DEBUG
        let _ = ZTronRenderCounters.increment("delay.part.timer")
        #endif
        Circle().trim(from: 0, to: progress)
            .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 3, lineCap: .round))
            .rotationEffect(.degrees(-90))
            .frame(width: 20, height: 20)
            .animation(animation, value: progress)
    }
}

struct DelayTriggerPart: View {
    let count: Int
    @State private var flash = false
    var body: some View {
        #if DEBUG
        let _ = ZTronRenderCounters.increment("delay.part.trigger")
        #endif
        Image(systemName: "bolt.fill")
            .foregroundColor(flash ? .orange : .secondary)
            .onChangeCompatDemo(of: count) { flash.toggle() }
    }
}

extension View {
    /// `onChange(of:)` with the iOS 14 signature below 17, without the 17 deprecation warning above.
    @ViewBuilder
    func onChangeCompatDemo<V: Equatable>(of value: V, perform: @escaping () -> Void) -> some View {
        if #available(iOS 17, *) {
            onChange(of: value) { perform() }
        } else {
            onChange(of: value) { _ in perform() }
        }
    }
}
