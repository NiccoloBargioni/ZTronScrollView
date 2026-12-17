import SwiftUI

/// The outermost enclosing `ZTronScrollView`'s marker in its content's environment (PICKER-s2): item 47's control claim reads
/// "outermost" from its absence (`PanGestureAdapter`). Until PICKER-s4 S1b the outermost view's picker probe reported to the
/// views nested in it through this hub; since then every view joins its window's recognizer (`PickerProbeRegistry`), and the
/// hub only marks the tree.
@MainActor
final class PickerProbeHub: Equatable {
    nonisolated static func == (l: PickerProbeHub, r: PickerProbeHub) -> Bool { l === r }
}

private struct PickerProbeHubKey: EnvironmentKey {
    static var defaultValue: PickerProbeHub? { nil }
}

extension EnvironmentValues {
    /// The probe hub of the outermost enclosing `ZTronScrollView` (set on its content and passed down unchanged).
    var ztronPickerProbeHub: PickerProbeHub? {
        get { self[PickerProbeHubKey.self] }
        set { self[PickerProbeHubKey.self] = newValue }
    }
}

/// PICKER-s4 S1b (gap 2 of docs/design/PICKER-default-on.md §3): what a tree of `ZTronScrollView`s shares for D88's probe, the
/// window one of its views joined. The outermost view makes it and hands it to its content, its scaling header and its refresh
/// overlays; nested views pass it on unchanged. A view inside another ZTron view whose own window cannot be told without a
/// UIKit view waits here instead of building an anchor (docs/design/PICKER-decline.md §5.1). The window is held weakly and
/// opaquely: the UIKit side (`PickerProbeRoute`) publishes and reads `UIWindow`s.
@MainActor
final class PickerProbeScope: Equatable {
    private weak var window: AnyObject?
    private var waiters: [ObjectIdentifier: @MainActor (AnyObject) -> Void] = [:]

    /// A view of the tree joined `window`: every waiter hears it once per new window.
    func publish(_ window: AnyObject) {
        guard window !== self.window else { return }
        self.window = window
        for notify in waiters.values { notify(window) }
    }

    /// `notify` runs now if a window is known, and at each new `publish`, until `stopWaiting`. One entry per waiter.
    func wait<W: AnyObject>(_ waiter: AnyObject, _ notify: @escaping @MainActor (W) -> Void) {
        let deliver: @MainActor (AnyObject) -> Void = { if let w = $0 as? W { notify(w) } }
        waiters[ObjectIdentifier(waiter)] = deliver
        if let window { deliver(window) }
    }

    func stopWaiting(_ waiter: AnyObject) { waiters[ObjectIdentifier(waiter)] = nil }

    var waiterCount: Int { waiters.count }

    nonisolated static func == (l: PickerProbeScope, r: PickerProbeScope) -> Bool { l === r }
}

private struct PickerProbeScopeKey: EnvironmentKey {
    static var defaultValue: PickerProbeScope? { nil }
}

extension EnvironmentValues {
    /// The probe scope of the enclosing `ZTronScrollView`s' tree (their content, scaling headers and refresh overlays); nil
    /// where no ZTron view encloses.
    var ztronPickerProbeScope: PickerProbeScope? {
        get { self[PickerProbeScopeKey.self] }
        set { self[PickerProbeScopeKey.self] = newValue }
    }
}
