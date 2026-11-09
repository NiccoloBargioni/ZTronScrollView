import SwiftUI

// `scrollClipDisabled(_:)` and `scrollContentBackground(_:)` (SPEC S8 "Content & insets", design M8-chrome §3).
// Measured on a hosted SwiftUI `ScrollView` (`NativeContentFixtureTests`): `scrollClipDisabled()` turns the `UIScrollView`'s
// `clipsToBounds` off; touches still end at the scroll view's bounds (UIKit hit-tests the scroll view before its subviews),
// which the container's `contentShape(Rectangle())` keeps here. `scrollContentBackground(_:)` is SwiftUI's environment for
// Lists / TextEditors / Forms inside the content: a `ScrollView` has no background of its own, nor has a `ZTronScrollView`.

extension ZTronScrollView {
    /// `scrollClipDisabled(_:)` for this view on iOS 15+: the content draws outside the viewport. Hit-testing still ends at
    /// the viewport (as UIKit's `clipsToBounds = false`). Wins over ``SwiftUI/View/ztronScrollClipDisabled(_:)``.
    public func scrollClipDisabled(_ disabled: Bool = true) -> Self {
        var copy = self
        copy.chrome.clipDisabled = disabled
        return copy
    }

    /// `scrollContentBackground(_:)` for this view: forwarded to SwiftUI's modifier on the content (iOS 16+), where Lists,
    /// Forms and TextEditors read it. The scroll view itself draws no background, as SwiftUI's `ScrollView`.
    public func scrollContentBackground(_ visibility: Visibility) -> Self {
        var copy = self
        copy.chrome.contentBackground = visibility
        return copy
    }
}

extension View {
    /// Environment twin of ``ZTronScrollView/scrollClipDisabled(_:)``: reaches every `ZTronScrollView` below and applies
    /// SwiftUI's `scrollClipDisabled(_:)` on iOS 17+.
    @ViewBuilder
    public func ztronScrollClipDisabled(_ disabled: Bool = true) -> some View {
        let overlaid = transformEnvironment(\.ztronChromeConfig) { $0.clipDisabled = disabled }
        if #available(iOS 17, *) {
            overlaid.scrollClipDisabled(disabled)
        } else {
            overlaid
        }
    }

    /// Twin of ``ZTronScrollView/scrollContentBackground(_:)``: SwiftUI's `scrollContentBackground(_:)` on iOS 16+ (an
    /// environment that already reaches the content of every scroll view below), the identity before.
    @ViewBuilder
    public func ztronScrollContentBackground(_ visibility: Visibility) -> some View {
        if #available(iOS 16, *) {
            scrollContentBackground(visibility)
        } else {
            self
        }
    }
}

/// The viewport's clip: the rectangle, or the rectangle grown by a large margin when clipping is disabled. One shape with a
/// parameter, so turning clipping on or off changes a value, never the structure (M5 R6).
struct ViewportClip: Shape {
    var disabled: Bool

    static let unclippedMargin: CGFloat = 100_000

    func path(in rect: CGRect) -> Path {
        Path(disabled ? rect.insetBy(dx: -Self.unclippedMargin, dy: -Self.unclippedMargin) : rect)
    }
}

/// The container's clip, resolved member ?? twin ?? clipped. Reads the twin environment itself, so a twin change
/// re-evaluates this modifier only (never the container nor the content).
struct ViewportClipModifier: ViewModifier {
    let member: ChromeConfig
    @Environment(\.ztronChromeConfig) private var twin

    func body(content: Content) -> some View {
        content.clipShape(ViewportClip(disabled: member.clipDisabled ?? twin.clipDisabled ?? false))
    }
}

/// Forwards the member's `scrollContentBackground(_:)` to SwiftUI on the content (16+). Unset, nothing is applied, so a
/// value set above the view (SwiftUI's private environment) still reaches the content. The branch follows whether the call
/// site has the member, not its value (`.scrollContentBackground(flag ? .hidden : .visible)` never flips it).
struct ContentBackgroundForwarding: ViewModifier {
    let visibility: Visibility?

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 16, *), let visibility {
            content.scrollContentBackground(visibility)
        } else {
            content
        }
    }
}
