import SwiftUI

// Accessibility of the refreshers (SPEC S9, design M8b §1.3, D92): VoiceOver and Switch Control users cannot pull, so every
// refresher edge carries an element with the named actions "Refresh" (start edges) / "Load more" (end edges), and state
// changes are announced. The text comes from `ZTronRefreshAccessibility` (`refresherFeedback(accessibility:)`). iOS 17+
// announces through `AccessibilityNotification.Announcement`; iOS 15–16 through UIKit's `UIAccessibility.post`, the one
// other UIKit use the library has (SPEC S2 D93, `Refresh/UIKit/`).

enum RefreshAccessibility {
    static func label(for edge: Edge) -> String { ZTronRefreshAccessibility.automatic.actionName(edge) }

    static func value(for mode: ZTronRefreshState.Mode) -> String { ZTronRefreshAccessibility.automatic.value(mode) }

    static func name(of edge: Edge) -> String {
        switch edge {
        case .top: return "top"
        case .leading: return "leading"
        case .bottom: return "bottom"
        case .trailing: return "trailing"
        }
    }

    /// The accessibility action: starts the refresh with its action, unless one is already running (one at a time).
    @MainActor
    static func perform(_ edge: Edge, on coordinator: RefreshCoordinator) {
        guard !coordinator.engines.values.contains(where: { $0.isRefreshing }) else { return }
        coordinator.begin(edge, runAction: true)
    }

    @MainActor static func announce(_ text: String) { RefreshFeedbackPlayer.announce(text) }
}

/// Plays the refresher's feedback (D92): SwiftUI on iOS 17+, UIKit on iOS 15–16 (SPEC S2 D93). On 17+ the haptics travel as
/// the indicator host's `sensoryFeedback` trigger (`RefreshHapticPulse`); below 17 they play at once.
@MainActor
enum RefreshFeedbackPlayer {
    /// iOS 15–16, or the `.sensoryFeedback` fallback forced (DEBUG, the demo's `-ZTronForceUIKitFeedback`).
    static var usesUIKit: Bool { !ZTronAvailability.isAvailable(.sensoryFeedback) }

    static func play(_ haptic: ZTronRefreshHaptic) {
        #if canImport(UIKit) && os(iOS)
        UIKitRefreshFeedback.play(haptic)
        #endif
    }

    static func prepare() {
        #if canImport(UIKit) && os(iOS)
        UIKitRefreshFeedback.prepare()
        #endif
    }

    static func announce(_ text: String) {
        if !usesUIKit, #available(iOS 17, *) {
            AccessibilityNotification.Announcement(text).post()
        } else {
            #if canImport(UIKit) && os(iOS)
            UIKitRefreshFeedback.announce(text)
            #endif
        }
    }
}

/// A small, hit-test-transparent accessibility element per refresher edge (the overlay is `allowsHitTesting(false)`; an
/// accessibility action does not need a touch). Start edges sit at the top leading corner, end edges at the bottom trailing.
struct RefreshAccessibilityElement: View {
    @ObservedObject var coordinator: RefreshCoordinator
    let edge: Edge

    var body: some View {
        let label = coordinator.accessibility.actionName(edge)
        let mode = coordinator.states[edge]?.mode ?? .notRefreshing
        let isEnd = edge == .bottom || edge == .trailing
        return Color.clear
            .frame(width: 44, height: 44)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(label))
            .accessibilityValue(Text(coordinator.accessibility.value(mode)))
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("ztron.refresh.a11y.\(RefreshAccessibility.name(of: edge))")
            .accessibilityAction { RefreshAccessibility.perform(edge, on: coordinator) }
            .accessibilityAction(named: Text(label)) { RefreshAccessibility.perform(edge, on: coordinator) }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: isEnd ? .bottomTrailing : .topLeading)
    }
}
