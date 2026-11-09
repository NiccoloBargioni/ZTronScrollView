import SwiftUI

// `scrollDismissesKeyboard(_:)` (SPEC S8 "Behavior", design M8-chrome §4). Measured on a hosted SwiftUI `ScrollView` (17.5,
// 27.0): `.immediately` sets the `UIScrollView`'s `keyboardDismissMode` to `.onDragWithAccessory`, `.interactively` to
// `.interactiveWithAccessory`, `.automatic` and `.never` (and no modifier) to `.none`: a plain scroll view keeps the keyboard.
// Ours dismisses through the content gate (`ContentGatePolicy`): while a text input in the content is edited the gate keeps
// UIKit's focus with a shield and a mask; when the mode resigns on a drag, the drag takes the `.disabled` pair instead, and
// `.disabled` makes UIKit resign the focused field (measured in DBG-s3b), which dismisses the keyboard as the drag begins.

/// When dragging the content dismisses the keyboard; mirrors SwiftUI's `ScrollDismissesKeyboardMode` (iOS 16; conversions in
/// `NativeChromeBridges.swift`).
public enum ZTronScrollDismissesKeyboardMode: Sendable, Equatable {
    /// The platform default: a scroll view keeps the keyboard.
    case automatic
    /// A drag dismisses the keyboard as it begins.
    case immediately
    /// UIKit lets the keyboard follow the finger; ours dismisses it as the drag begins (M8-s3 Open).
    case interactively
    /// Scrolling never dismisses the keyboard.
    case never

    /// Whether a recognized drag resigns a text input edited in the content.
    var resignsOnDrag: Bool { self == .immediately || self == .interactively }
}

extension ZTronScrollView {
    /// `scrollDismissesKeyboard(_:)` for this view on iOS 15+. Wins over ``SwiftUI/View/ztronScrollDismissesKeyboard(_:)``
    /// and over SwiftUI's own modifier above the view.
    public func scrollDismissesKeyboard(_ mode: ZTronScrollDismissesKeyboardMode) -> Self {
        var copy = self
        if copy.chrome.dismissesKeyboard == nil { copy.chrome.dismissesKeyboard = mode }   // the inner (first) call wins
        return copy
    }
}

extension View {
    /// Environment twin of `ZTronScrollView.scrollDismissesKeyboard(_:)`: reaches every `ZTronScrollView` below and applies
    /// SwiftUI's `scrollDismissesKeyboard(_:)` on iOS 16+.
    @ViewBuilder
    public func ztronScrollDismissesKeyboard(_ mode: ZTronScrollDismissesKeyboardMode) -> some View {
        let overlaid = transformEnvironment(\.ztronChromeConfig) { $0.dismissesKeyboard = mode }
        if #available(iOS 16, *) {
            overlaid.scrollDismissesKeyboard(mode.native)
        } else {
            overlaid
        }
    }
}

/// The resolved mode, handed to the state for the content gate: member ?? twin ?? SwiftUI's environment (readable from 18.2,
/// where `ScrollDismissesKeyboardMode` is `Equatable`) ?? `.automatic`. A leaf in a background (a `ViewModifier` returning its
/// bare content is never evaluated); only this leaf re-evaluates when a value changes.
struct DismissKeyboardReader: View {
    let state: ZTronScrollState
    let member: ChromeConfig

    var body: some View {
        if #available(iOS 18.2, *) {
            NativeDismissKeyboardReader { native in Resolver(state: state, member: member, native: native) }
        } else {
            Resolver(state: state, member: member, native: nil)
        }
    }

    static func resolve(member: ZTronScrollDismissesKeyboardMode?, twin: ZTronScrollDismissesKeyboardMode?,
                        native: ZTronScrollDismissesKeyboardMode?) -> ZTronScrollDismissesKeyboardMode {
        member ?? twin ?? native ?? .automatic
    }

    private struct Resolver: View {
        let state: ZTronScrollState
        let member: ChromeConfig
        let native: ZTronScrollDismissesKeyboardMode?
        @Environment(\.ztronChromeConfig) private var twin

        var body: some View {
            state.keyboardDismissMode = DismissKeyboardReader.resolve(member: member.dismissesKeyboard,
                                                                     twin: twin.dismissesKeyboard, native: native)
            return Color.clear.frame(width: 0, height: 0).allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}
