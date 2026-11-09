import SwiftUI

// `scrollInputBehavior(_:for:)` (SPEC S8 "Behavior", design M8-chrome §4; D3 gating). Compile-confirmed against the iOS 27
// SDK interface: `ScrollInputBehavior` and `ScrollInputKind` are iOS 18.0, and `ScrollInputKind` declares no member on iOS
// (only `handGestureShortcut` on watchOS and `look` on visionOS), so SwiftUI's modifier cannot be called with any kind on
// iOS (open Q3 resolved): there is no native behavior to forward or to measure. Ours gates each input source of the view.

/// Whether an input source scrolls the view; mirrors SwiftUI's `ScrollInputBehavior` (iOS 18).
public enum ZTronScrollInputBehavior: Sendable, Equatable {
    /// The platform default (enabled on iOS).
    case automatic
    case enabled
    case disabled
}

/// An input source of the view.
public struct ZTronScrollInputKind: Hashable, Sendable {
    let id: Int
    /// A finger dragging the content (the pan).
    public static let drag = ZTronScrollInputKind(id: 0)
    /// Dragging a scroll indicator (UIKit's direct manipulation; not offered, the behavior is accepted and has no effect).
    public static let scrollIndicator = ZTronScrollInputKind(id: 1)
    /// A hardware keyboard (`ztronScrollKeyboardScrolling`).
    public static let keyboard = ZTronScrollInputKind(id: 2)
    /// The accessibility scroll and zoom actions.
    public static let accessibility = ZTronScrollInputKind(id: 3)
}

/// One behavior per kind; `nil` defers to the next layer.
struct ScrollInputBehaviors: Equatable {
    var byKind: [ZTronScrollInputKind: ZTronScrollInputBehavior] = [:]

    func over(_ outer: ScrollInputBehaviors) -> ScrollInputBehaviors {
        ScrollInputBehaviors(byKind: byKind.merging(outer.byKind) { inner, _ in inner })
    }

    /// Whether `kind` scrolls the view (`.automatic` = enabled).
    func allows(_ kind: ZTronScrollInputKind) -> Bool { byKind[kind] != .disabled }
}

extension ZTronScrollView {
    /// `scrollInputBehavior(_:for:)` for this view on iOS 15+: `.disabled` for `.drag` stops the pan (as `scrollDisabled`, but
    /// programmatic scrolling, the keyboard and accessibility still scroll), for `.keyboard` the keyboard handlers, for
    /// `.accessibility` the accessibility actions. Per kind the first call on the view wins; it wins over the twin.
    public func scrollInputBehavior(_ behavior: ZTronScrollInputBehavior, for kind: ZTronScrollInputKind) -> Self {
        var copy = self
        if copy.chrome.inputBehaviors.byKind[kind] == nil { copy.chrome.inputBehaviors.byKind[kind] = behavior }
        return copy
    }
}

extension View {
    /// Environment twin of `ZTronScrollView.scrollInputBehavior(_:for:)` (per kind the inner call wins). SwiftUI's modifier is
    /// not applied: on iOS it has no kind to apply it with.
    public func ztronScrollInputBehavior(_ behavior: ZTronScrollInputBehavior, for kind: ZTronScrollInputKind) -> some View {
        transformEnvironment(\.ztronChromeConfig) { $0.inputBehaviors.byKind[kind] = behavior }
    }
}

/// The resolved behaviors (member over twin), handed to the state: the pan reads `dragInputEnabled`, the keyboard and
/// accessibility hosts read `inputBehaviors`. A leaf in a background, as `DismissKeyboardReader`.
struct ScrollInputReader: View {
    let state: ZTronScrollState
    let member: ChromeConfig
    @Environment(\.ztronChromeConfig) private var twin

    var body: some View {
        let resolved = member.inputBehaviors.over(twin.inputBehaviors)
        state.inputBehaviors = resolved
        return Color.clear.frame(width: 0, height: 0).allowsHitTesting(false).accessibilityHidden(true)
    }
}
