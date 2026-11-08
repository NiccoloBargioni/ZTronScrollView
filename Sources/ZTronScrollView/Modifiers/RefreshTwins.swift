import SwiftUI

// `ztronRefresher` twins (SPEC S9, design M8b §1.2, S8 strategy 2b): the same declarations as the members of
// `ZTronScrollView`, carried by the environment so one call above a scroll view configures every `ZTronScrollView` below
// it. Inner calls come later in the list, so they replace the outer ones per edge. The environment value is cold; no
// hot value ever travels through it.

private struct RefreshSpecsKey: EnvironmentKey {
    static var defaultValue: [RefresherDecl] { [] }
}

private struct ReachEdgesKey: EnvironmentKey {
    static var defaultValue: [ReachEdgeDecl] { [] }
}

private struct RefresherFeedbackKey: EnvironmentKey {
    static var defaultValue: RefresherFeedbackDecl? { nil }
}

private struct RefresherEventsKey: EnvironmentKey {
    static var defaultValue: [RefresherEventHandler] { [] }
}

extension EnvironmentValues {
    /// The refreshers the `ztronRefresher` twins declared above this view, outermost first.
    var ztronRefreshSpecs: [RefresherDecl] {
        get { self[RefreshSpecsKey.self] }
        set { self[RefreshSpecsKey.self] = newValue }
    }

    /// The `onZTronScrollReachEdge` registrations declared above this view, outermost first.
    var ztronReachEdges: [ReachEdgeDecl] {
        get { self[ReachEdgesKey.self] }
        set { self[ReachEdgesKey.self] = newValue }
    }

    /// The innermost `ztronRefresherFeedback` above this view (D92).
    var ztronRefresherFeedback: RefresherFeedbackDecl? {
        get { self[RefresherFeedbackKey.self] }
        set { self[RefresherFeedbackKey.self] = newValue }
    }

    /// The `onZTronRefresherEvent` handlers declared above this view, outermost first (D92).
    var ztronRefresherEvents: [RefresherEventHandler] {
        get { self[RefresherEventsKey.self] }
        set { self[RefresherEventsKey.self] = newValue }
    }
}

/// One `refresherFeedback` / `ztronRefresherFeedback` call as stored (D92).
struct RefresherFeedbackDecl {
    var haptics: ZTronRefreshHaptics
    var accessibility: ZTronRefreshAccessibility
}

/// One `onRefresherEvent` / `onZTronRefresherEvent` handler (D92).
typealias RefresherEventHandler = @MainActor (ZTronRefreshEvent, Edge) -> Void

/// One `onZTronScrollReachEdge` call as stored; the closure is refreshed in place on every evaluation.
struct ReachEdgeDecl {
    var edge: Edge
    var threshold: CGFloat
    var perform: () -> Void
}

extension View {
    private func declaring(_ decl: RefresherDecl) -> some View {
        transformEnvironment(\.ztronRefreshSpecs) { $0.append(decl) }
    }

    /// Environment twin of ``ZTronScrollView/refresher(style:overlay:configuration:refreshActionDelay:action:)`` (async action). The member
    /// wins over the twin on the same edge; both win over SwiftUI's `.refreshable`.
    public func ztronRefresher(style: ZTronRefreshStyle = .default, overlay: Bool = false,
                               configuration: ZTronRefreshConfiguration = .default,
                               refreshActionDelay: ZTronRefreshActionDelay = .immediate,
                               action: @escaping @MainActor () async -> Void) -> some View {
        declaring(.async(style: style, overlay: overlay, configuration: configuration, delay: refreshActionDelay,
                         action: { _ in await action() }))
    }

    /// Twin of the completion-handler form: the refresh ends when `done` is called (idempotent, any thread).
    public func ztronRefresher(style: ZTronRefreshStyle = .default, overlay: Bool = false,
                               configuration: ZTronRefreshConfiguration = .default,
                               refreshActionDelay: ZTronRefreshActionDelay = .immediate,
                               action: @escaping @MainActor (_ done: @escaping @Sendable () -> Void) -> Void) -> some View {
        declaring(.completion(style: style, overlay: overlay, configuration: configuration, delay: refreshActionDelay,
                              action: action))
    }

    /// Twin with a custom indicator built from a binding to the refresh state.
    public func ztronRefresher<RefreshView: View>(@ViewBuilder refreshView: @escaping (Binding<ZTronRefreshState>) -> RefreshView,
                                                  overlay: Bool = false, configuration: ZTronRefreshConfiguration = .default,
                                                  refreshActionDelay: ZTronRefreshActionDelay = .immediate,
                                                  action: @escaping @MainActor () async -> Void) -> some View {
        declaring(.async(style: .default, overlay: overlay, configuration: configuration, delay: refreshActionDelay,
                         indicator: { AnyView(refreshView($0)) }, action: { _ in await action() }))
    }

    /// Twin with a custom indicator and a completion-handler action.
    public func ztronRefresher<RefreshView: View>(@ViewBuilder refreshView: @escaping (Binding<ZTronRefreshState>) -> RefreshView,
                                                  overlay: Bool = false, configuration: ZTronRefreshConfiguration = .default,
                                                  refreshActionDelay: ZTronRefreshActionDelay = .immediate,
                                                  action: @escaping @MainActor (_ done: @escaping @Sendable () -> Void) -> Void) -> some View {
        declaring(.completion(style: .default, overlay: overlay, configuration: configuration, delay: refreshActionDelay,
                              indicator: { AnyView(refreshView($0)) }, action: action))
    }

    /// Twin of the edge-aware form.
    public func ztronRefresher(edges: Edge.Set, style: ZTronRefreshStyle = .default, overlay: Bool = false,
                               configuration: ZTronRefreshConfiguration = .default,
                               refreshActionDelay: ZTronRefreshActionDelay = .immediate,
                               action: @escaping @MainActor (Edge) async -> Void) -> some View {
        declaring(.async(edges: edges, style: style, overlay: overlay, configuration: configuration, delay: refreshActionDelay,
                         action: action))
    }

    /// Calls `perform` once each time a `ZTronScrollView` below this view ARRIVES within `threshold` points of `edge`
    /// ("did reach bottom"): it re-arms only when the offset is more than 1 pt further away, so a bounce at the edge fires
    /// once, and a content append (which moves the end edge away) re-arms it. Evaluated when the scroll view flushes
    /// `didScroll` (at most once per frame) and on every layout change, never from a view body. Appears at the edge
    /// (short content, a list at the top) counts as an arrival.
    public func onZTronScrollReachEdge(_ edge: Edge, threshold: CGFloat = 0, perform: @escaping () -> Void) -> some View {
        transformEnvironment(\.ztronReachEdges) {
            $0.append(ReachEdgeDecl(edge: edge, threshold: threshold, perform: perform))
        }
    }

    /// Environment twin of ``ZTronScrollView/refresherFeedback(haptics:accessibility:)``: the haptics and VoiceOver text of
    /// every `ZTronScrollView` refresher below this view. An inner call (or the member) wins.
    public func ztronRefresherFeedback(haptics: ZTronRefreshHaptics = .automatic,
                                       accessibility: ZTronRefreshAccessibility = .automatic) -> some View {
        environment(\.ztronRefresherFeedback, RefresherFeedbackDecl(haptics: haptics, accessibility: accessibility))
    }

    /// Environment twin of ``ZTronScrollView/onRefresherEvent(perform:)``: every refresh event of the `ZTronScrollView`s
    /// below this view, on the main actor, after the library's own feedback. Handlers accumulate, outermost first.
    public func onZTronRefresherEvent(perform: @escaping @MainActor (ZTronRefreshEvent, Edge) -> Void) -> some View {
        transformEnvironment(\.ztronRefresherEvents) { $0.append(perform) }
    }
}
