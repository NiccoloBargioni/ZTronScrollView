import SwiftUI

// The refresh action delay and the refresher's feedback hooks (SPEC S9 amendment D92, design REFRESH-action-delay.md §2).

/// When the action of a pull runs (SPEC S9, D92).
///
/// - `.immediate`: as the pull crosses the trigger (or at the lift, with `triggerMode: .onRelease`).
/// - `.delayed(_:onRefreshCancelled:)`: crossing the trigger starts a timer. A pull that drops below the trigger, or a lift,
///   while it runs cancels the refresh. A timer that runs out under the finger waits for the lift: the action runs at a lift
///   at or past the trigger, and a pull that drops below the trigger first cancels it. `triggerMode` has no effect.
///
/// `==` compares the durations only: the callback is read when it fires, as the actions are.
public struct ZTronRefreshActionDelay: Equatable {
    /// `nil` = `.immediate`.
    public let duration: Duration?
    let onRefreshCancelled: @MainActor () -> Void

    /// The action runs as the pull crosses the trigger. Today's behaviour, the default.
    public static var immediate: ZTronRefreshActionDelay { ZTronRefreshActionDelay(duration: nil, onRefreshCancelled: {}) }

    /// Crossing the trigger starts a timer of `duration`. `onRefreshCancelled` runs on the main actor each time a started
    /// timer is dropped without its action (not when the view disappears). A cancel is not the pull's one action:
    /// crossing again starts a new timer.
    public static func delayed(_ duration: Duration,
                               onRefreshCancelled: @escaping @MainActor () -> Void = {}) -> ZTronRefreshActionDelay {
        ZTronRefreshActionDelay(duration: duration, onRefreshCancelled: onRefreshCancelled)
    }

    public static func == (a: ZTronRefreshActionDelay, b: ZTronRefreshActionDelay) -> Bool { a.duration == b.duration }

    /// The delay in seconds, `nil` for `.immediate`.
    var interval: TimeInterval? { duration?.timeInterval }

    /// A delay length. Swift's `Duration` needs iOS 16, so the library has its own, with the same spellings.
    public struct Duration: Hashable, Comparable, Sendable {
        /// Seconds, ≥ 0.
        public let timeInterval: TimeInterval

        init(timeInterval: TimeInterval) { self.timeInterval = max(0, timeInterval.isFinite ? timeInterval : 0) }

        public static func seconds(_ s: Double) -> Duration { Duration(timeInterval: s) }
        public static func milliseconds(_ ms: Double) -> Duration { Duration(timeInterval: ms / 1000) }
        public static var zero: Duration { Duration(timeInterval: 0) }

        @available(iOS 16, macOS 13, *)
        public init(_ duration: Swift.Duration) {
            let c = duration.components
            self.init(timeInterval: Double(c.seconds) + Double(c.attoseconds) * 1e-18)
        }

        public static func < (a: Duration, b: Duration) -> Bool { a.timeInterval < b.timeInterval }
    }
}

/// What happened to one edge's refresh (D92). `.delayElapsed` and `.cancelled` only occur with `.delayed`.
public enum ZTronRefreshEvent: Equatable, Sendable {
    /// The pull reached the trigger (with `.delayed`: the timer starts).
    case thresholdCrossed
    /// The timer ran out under the finger: a lift at or past the trigger runs the action.
    case delayElapsed
    /// The action starts (a pull, a delay, the accessibility action).
    case actionTriggered
    /// A started timer was dropped (the moments `onRefreshCancelled` runs).
    case cancelled
    /// The refresh ended.
    case completed
}

/// A haptic of the refresher: the `SensoryFeedback` cases a refresh needs, as an iOS 15 type. Played with
/// `.sensoryFeedback` on iOS 17+ and with UIKit's feedback generators on iOS 15–16 (SPEC S2 D93).
public enum ZTronRefreshHaptic: Equatable, Sendable {
    public enum Weight: Equatable, Sendable { case light, medium, heavy }
    case impact(weight: Weight = .light, intensity: Double = 1)
    case selection, success, warning, error
}

/// Which haptic each refresh event plays.
public struct ZTronRefreshHaptics {
    let haptic: (ZTronRefreshEvent, Edge, _ delayed: Bool) -> ZTronRefreshHaptic?

    /// `.impact(.light)` when the action starts; with `.delayed` also `.selection` at the crossing (the timer starts) and
    /// `.impact(.medium)` when the timer runs out under the finger.
    public static var automatic: ZTronRefreshHaptics {
        ZTronRefreshHaptics { event, _, delayed in
            switch event {
            case .actionTriggered: return .impact(weight: .light)
            case .thresholdCrossed: return delayed ? .selection : nil
            case .delayElapsed: return .impact(weight: .medium)
            case .cancelled, .completed: return nil
            }
        }
    }

    public static var disabled: ZTronRefreshHaptics { ZTronRefreshHaptics { _, _, _ in nil } }

    /// The app's own table: `nil` plays nothing for that event.
    public static func custom(_ haptic: @escaping (ZTronRefreshEvent, Edge) -> ZTronRefreshHaptic?) -> ZTronRefreshHaptics {
        ZTronRefreshHaptics { event, edge, _ in haptic(event, edge) }
    }
}

/// The VoiceOver text of the refreshers: the named action, the element's value and the announcements (localise here).
public struct ZTronRefreshAccessibility {
    /// The named accessibility action of an edge ("Refresh" / "Load more").
    public var actionName: (Edge) -> String
    /// The element's value for a mode.
    public var value: (ZTronRefreshState.Mode) -> String
    /// What is announced for an event; `nil` = nothing.
    public var announcement: (ZTronRefreshEvent, Edge) -> String?

    public init(actionName: @escaping (Edge) -> String, value: @escaping (ZTronRefreshState.Mode) -> String,
                announcement: @escaping (ZTronRefreshEvent, Edge) -> String?) {
        self.actionName = actionName
        self.value = value
        self.announcement = announcement
    }

    /// English: "Refresh" / "Load more"; "Idle", "Pulling", "Waiting", "Release to refresh", "Refreshing"; announcements
    /// "Refreshing", "Refresh complete", "Release to refresh", "Refresh cancelled".
    public static var automatic: ZTronRefreshAccessibility {
        ZTronRefreshAccessibility(
            actionName: { $0 == .bottom || $0 == .trailing ? "Load more" : "Refresh" },
            value: { mode in
                switch mode {
                case .notRefreshing: return "Idle"
                case .pulling: return "Pulling"
                case .waiting: return "Waiting"
                case .ready: return "Release to refresh"
                case .refreshing: return "Refreshing"
                }
            },
            announcement: { event, _ in
                switch event {
                case .thresholdCrossed: return nil
                case .delayElapsed: return "Release to refresh"
                case .actionTriggered: return "Refreshing"
                case .cancelled: return "Refresh cancelled"
                case .completed: return "Refresh complete"
                }
            })
    }
}
