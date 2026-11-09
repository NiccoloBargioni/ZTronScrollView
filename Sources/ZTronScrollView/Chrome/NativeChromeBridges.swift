import SwiftUI

// Conversions between the chrome mirrors and SwiftUI's own types (SPEC S8-4, design M8-chrome §1; D3 gating). Each type is
// gated at the first OS where the conversion can be written: SwiftUI's value types are opaque structs, so "native → ours"
// compares with the native statics through `Equatable` (the indicator visibility is `Equatable` from iOS 16.4, though the
// type itself exists from 16.0), and "ours → native" is a switch onto the statics. Indicator part (M8-1); the other chrome
// types append their conversions here.

// MARK: Scroll indicator visibility (16.0 / 16.4)

@available(iOS 16, *)
extension ZTronScrollIndicatorVisibility {
    /// SwiftUI's value for this case.
    public var native: ScrollIndicatorVisibility {
        switch self {
        case .automatic: return .automatic
        case .visible: return .visible
        case .hidden: return .hidden
        case .never: return .never
        }
    }
}

@available(iOS 16.4, *)
extension ZTronScrollIndicatorVisibility {
    /// Our case for SwiftUI's value, by comparing with its statics (`Equatable` from iOS 16.4); `nil` for a case this
    /// library does not know.
    public init?(_ native: ScrollIndicatorVisibility) {
        if native == .automatic {
            self = .automatic
        } else if native == .visible {
            self = .visible
        } else if native == .hidden {
            self = .hidden
        } else if native == .never {
            self = .never
        } else {
            return nil
        }
    }
}

/// Reads SwiftUI's `horizontalScrollIndicatorVisibility` / `verticalScrollIndicatorVisibility` (the environment the native
/// `scrollIndicators(_:axes:)` writes) and hands both to `content`. The keys exist from iOS 16.0, but the values can be
/// mapped from 16.4 on, so this is the 16.4 half of the resolution; below it `IndicatorNativeEnvironment` passes `nil`.
@available(iOS 16.4, *)
struct NativeIndicatorVisibilityReader<Content: View>: View {
    let content: (AxisPair<ZTronScrollIndicatorVisibility>?) -> Content
    @Environment(\.horizontalScrollIndicatorVisibility) private var horizontal
    @Environment(\.verticalScrollIndicatorVisibility) private var vertical

    var body: some View {
        content(AxisPair(horizontal: ZTronScrollIndicatorVisibility(horizontal),
                         vertical: ZTronScrollIndicatorVisibility(vertical)))
    }
}

/// The native indicator environment where it can be read (iOS 16.4+), `nil` below. A static `#available` branch (the OS
/// never changes), so the content's structural identity is stable.
struct IndicatorNativeEnvironment<Content: View>: View {
    let content: (AxisPair<ZTronScrollIndicatorVisibility>?) -> Content

    init(@ViewBuilder content: @escaping (AxisPair<ZTronScrollIndicatorVisibility>?) -> Content) {
        self.content = content
    }

    var body: some View {
        if #available(iOS 16.4, *) {
            NativeIndicatorVisibilityReader(content: content)
        } else {
            content(nil)
        }
    }
}

// MARK: Content margin placement (17.0)

// One way only (as `ScrollBounceBehavior`, D8): SwiftUI's `ContentMarginPlacement` is not `Equatable` in any SDK up to 27.0,
// so a native value cannot be mapped back.

@available(iOS 17, *)
extension ZTronContentMarginPlacement {
    /// SwiftUI's value for this case.
    public var native: ContentMarginPlacement {
        switch self {
        case .automatic: return .automatic
        case .scrollContent: return .scrollContent
        case .scrollIndicators: return .scrollIndicators
        }
    }
}

// MARK: Scroll dismisses keyboard mode (16.0 / 18.2)

@available(iOS 16, *)
extension ZTronScrollDismissesKeyboardMode {
    /// SwiftUI's value for this case.
    public var native: ScrollDismissesKeyboardMode {
        switch self {
        case .automatic: return .automatic
        case .immediately: return .immediately
        case .interactively: return .interactively
        case .never: return .never
        }
    }
}

@available(iOS 18.2, *)
extension ZTronScrollDismissesKeyboardMode {
    /// Our case for SwiftUI's value, by comparing with its statics (`Equatable` from iOS 18.2); `nil` for a case this
    /// library does not know.
    public init?(_ native: ScrollDismissesKeyboardMode) {
        if native == .automatic {
            self = .automatic
        } else if native == .immediately {
            self = .immediately
        } else if native == .interactively {
            self = .interactively
        } else if native == .never {
            self = .never
        } else {
            return nil
        }
    }
}

/// Reads SwiftUI's `scrollDismissesKeyboardMode` (the environment the native `scrollDismissesKeyboard(_:)` writes, 16+),
/// mapped from 18.2 on.
@available(iOS 18.2, *)
struct NativeDismissKeyboardReader<Content: View>: View {
    let content: (ZTronScrollDismissesKeyboardMode?) -> Content
    @Environment(\.scrollDismissesKeyboardMode) private var mode

    var body: some View { content(ZTronScrollDismissesKeyboardMode(mode)) }
}

// MARK: Scroll edge effect style (26.0)

@available(iOS 26, *)
extension ZTronScrollEdgeEffectStyle {
    /// SwiftUI's value for this case.
    public var native: ScrollEdgeEffectStyle {
        switch self {
        case .automatic: return .automatic
        case .soft: return .soft
        case .hard: return .hard
        }
    }

    /// Our case for SwiftUI's value; `nil` for a style this library does not know.
    public init?(_ native: ScrollEdgeEffectStyle) {
        if native == .automatic {
            self = .automatic
        } else if native == .soft {
            self = .soft
        } else if native == .hard {
            self = .hard
        } else {
            return nil
        }
    }
}
