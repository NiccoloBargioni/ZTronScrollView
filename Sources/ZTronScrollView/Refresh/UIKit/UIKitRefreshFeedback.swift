#if canImport(UIKit) && os(iOS)
import UIKit

/// The refresher's feedback on iOS 15–16 (SPEC S2 amendment D93, design REFRESH-action-delay.md §5.3): UIKit's feedback
/// generators for the haptics and `UIAccessibility.post` for the announcements, which iOS 17+ gives in SwiftUI
/// (`sensoryFeedback`, `AccessibilityNotification`). Called only through `RefreshFeedbackPlayer` when
/// `.sensoryFeedback` is unavailable (iOS 15–16, or its fallback forced in DEBUG). No view, no representable, no window.
@MainActor
enum UIKitRefreshFeedback {
    /// The light impact the crossing warmed up (the action's haptic); a later light impact reuses it.
    private static var prepared: UIImpactFeedbackGenerator?

    static func prepare() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        prepared = generator
    }

    static func play(_ haptic: ZTronRefreshHaptic) {
        switch haptic {
        case let .impact(weight, intensity):
            let generator = weight == .light ? prepared ?? UIImpactFeedbackGenerator(style: .light)
                                             : UIImpactFeedbackGenerator(style: weight == .medium ? .medium : .heavy)
            generator.impactOccurred(intensity: CGFloat(min(1, max(0, intensity))))
        case .selection:
            UISelectionFeedbackGenerator().selectionChanged()
        case .success:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .warning:
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        case .error:
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
        #if DEBUG
        ZTronRenderCounters.increment("refresh.uikit.haptic")
        #endif
    }

    static func announce(_ text: String) {
        UIAccessibility.post(notification: .announcement, argument: text)
        #if DEBUG
        ZTronRenderCounters.increment("refresh.uikit.announce")
        #endif
    }
}
#endif
