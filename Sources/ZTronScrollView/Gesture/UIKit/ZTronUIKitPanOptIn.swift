import SwiftUI

// The switch for every UIKit drag path (D60's `ztronScrollUIKitPan(_:)`, design docs/design/UIKIT-pan.md §3), with D87's
// default: the sheet path is on unless the app opts out (docs/design/SHEET-parity.md §4, the first option of "On by default,
// with an opt-out"; §12 Q2). SwiftUI only. The adapter latches the value once per view (D60's latch, wired by S3).

/// The scenarios in which a `ZTronScrollView` may take a UIKit drag path.
public struct ZTronUIKitPan: OptionSet, Sendable, Hashable {
    public let rawValue: Int

    public init(rawValue: Int) { self.rawValue = rawValue }

    /// Inside SwiftUI's own vertical `ScrollView`, on iOS 26+ in apps built with the iOS 26 SDK or later, the view's drags
    /// come from a UIKit pan that lets the page scroll under drags the view cannot follow (D60 N). Off by default; it
    /// does nothing on older OSes or SDKs, in a `List`, a `Form`, a `TabView` page or a horizontal `ScrollView`.
    /// Name `.inSheet` too to keep the sheet path: `[.inNativeScrollView]` alone turns it off below (D91).
    public static let inNativeScrollView = ZTronUIKitPan(rawValue: 1 << 0)

    /// Inside a sheet the view's drags come from an invisible `UIScrollView`, so the sheet, its detents and the content
    /// share drags as they do with SwiftUI's `ScrollView` (D87). On by default.
    public static let inSheet = ZTronUIKitPan(rawValue: 1 << 1)

    /// What a view gets when no `ztronScrollUIKitPan(_:)` is above it: `[.inSheet]`.
    public static let standard: ZTronUIKitPan = [.inSheet]
}

private struct ZTronUIKitPanKey: EnvironmentKey {
    static let defaultValue = ZTronUIKitPan.standard
}

extension EnvironmentValues {
    var ztronUIKitPan: ZTronUIKitPan {
        get { self[ZTronUIKitPanKey.self] }
        set { self[ZTronUIKitPanKey.self] = newValue }
    }
}

extension View {
    /// Sets the UIKit drag paths `ZTronScrollView`s below this view may take. The innermost value wins, and the set names
    /// every scenario: `[]` turns them all off. Each view reads the value once, when it first appears; a later change
    /// applies to views created after it.
    ///
    ///     .sheet(isPresented: $shown) { Carousel().ztronScrollUIKitPan([]) }   // opts out: today's SwiftUI drags
    public func ztronScrollUIKitPan(_ scenarios: ZTronUIKitPan) -> some View {
        environment(\.ztronUIKitPan, scenarios)
    }
}
