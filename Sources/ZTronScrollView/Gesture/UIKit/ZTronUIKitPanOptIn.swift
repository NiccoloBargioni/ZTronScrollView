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

/// Who takes a drag that starts on a control while an app's own SwiftUI drag gesture sits above the view.
/// - Below iOS 26, a mostly horizontal drag from a `Slider` or a `Toggle` inside a `ZTronScrollView` in SwiftUI's vertical
///   `ScrollView`, where `.inNativeScrollView`'s UIKit pan cannot run (iOS 15–25, or an SDK older than iOS 26): only views that
///   opted into `.inNativeScrollView` (the control claim).
/// - From iOS 26, a drag in any direction from a `Slider`'s thumb inside any `ZTronScrollView`: the slider's own pan takes it, as
///   in SwiftUI's `ScrollView` (the slider route, D118 and D119). The value only decides whether SwiftUI's gestures above the
///   slider may still see it.
public enum ZTronControlDrags: Sendable, Hashable {
    /// The control follows the drag and the page stays put, as in a native `ScrollView` (the default). From iOS 26 no SwiftUI
    /// gesture sees a drag that starts on a `Slider`'s thumb in the view, an app's own included.
    case control
    /// SwiftUI's gestures decide, as before the control claim: an app drag gesture above the page takes the drag, as it
    /// does above a native `ScrollView`; with no such gesture the page takes it and the control does not move. From iOS 26
    /// SwiftUI's gestures above a `Slider` keep seeing such a drag, as above SwiftUI's `ScrollView` (the slider still follows
    /// it, and the `ZTronScrollView`s do not move). For apps that put their own drag gesture above the view.
    case ancestorGestures
}

private struct ZTronUIKitPanKey: EnvironmentKey {
    static let defaultValue = ZTronUIKitPan.standard
}

private struct ZTronControlDragsKey: EnvironmentKey {
    static let defaultValue = ZTronControlDrags.control
}

extension EnvironmentValues {
    var ztronUIKitPan: ZTronUIKitPan {
        get { self[ZTronUIKitPanKey.self] }
        set { self[ZTronUIKitPanKey.self] = newValue }
    }

    var ztronControlDrags: ZTronControlDrags {
        get { self[ZTronControlDragsKey.self] }
        set { self[ZTronControlDragsKey.self] = newValue }
    }
}

extension View {
    /// Sets the UIKit drag paths `ZTronScrollView`s below this view may take. The innermost value wins, and the set names
    /// every scenario: `[]` turns them all off. Each view reads the value once, when it first appears; a later change
    /// applies to views created after it. `controlDrags` is read the same way; apply the modifier at or above the outermost
    /// `ZTronScrollView`, where the control claim is built.
    ///
    ///     .sheet(isPresented: $shown) { Carousel().ztronScrollUIKitPan([]) }   // opts out: today's SwiftUI drags
    ///     Feed().ztronScrollUIKitPan([.inSheet, .inNativeScrollView], controlDrags: .ancestorGestures)   // an app drag above
    public func ztronScrollUIKitPan(_ scenarios: ZTronUIKitPan, controlDrags: ZTronControlDrags = .control) -> some View {
        environment(\.ztronUIKitPan, scenarios).environment(\.ztronControlDrags, controlDrags)
    }
}
