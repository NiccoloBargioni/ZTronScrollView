import SwiftUI

// System integrations (design M8-chrome §7, M8-7). UIKit's large-title collapse, `toolbarMinimizationBehavior`,
// `tabBarMinimizeBehavior` and the status-bar tap-to-top follow the window's UIScrollView, which pure SwiftUI cannot
// drive (parity-matrix rows; on iOS 26+ the D98 pocket mirror is one, measured in M8-s7). This hook gives an app what it
// needs to drive its own chrome (`toolbarBackground`, `.toolbar(.hidden, for: .tabBar)`, …) from a `ZTronScrollView` or a
// native `ScrollView` alike; `ZTronScrollState.scrollToTop(animated:)` is the app's own tap-to-top.

/// Which way the content last moved: `.down` while the offset grows (toward the content's end, the finger going up).
public enum ZTronScrollDirection: Sendable, Equatable {
    case none, up, down
}

/// What chrome usually follows: whether the view rests at its top, the last direction it moved and the pull past the top.
public struct ZTronScrollChromeHooks: Sendable, Equatable {
    /// The content's top edge is at (or past) the top inset; leaves at 1 pt of scroll and returns at 0 (hysteresis).
    public var isAtTop: Bool
    /// Changes only when the direction flips (1 pt of travel the other way).
    public var scrollDirection: ZTronScrollDirection
    /// How far the content is pulled down past its top (0 otherwise).
    public var topOvershoot: CGFloat

    public init(isAtTop: Bool = true, scrollDirection: ZTronScrollDirection = .none, topOvershoot: CGFloat = 0) {
        self.isAtTop = isAtTop
        self.scrollDirection = scrollDirection
        self.topOvershoot = topOvershoot
    }
}

/// The pure part of the hook (tested without a host): the next hooks for a scrolled distance `d` (offset + top inset).
struct ChromeHookTracker {
    static let hysteresis: CGFloat = 1

    private(set) var hooks = ZTronScrollChromeHooks()
    /// The farthest distance along the current direction (the first distance while there is none).
    private var anchor: CGFloat?

    /// Returns the new hooks when they changed.
    mutating func update(distance d: CGFloat) -> ZTronScrollChromeHooks? {
        var next = hooks
        next.isAtTop = hooks.isAtTop ? d <= Self.hysteresis : d <= 0
        next.topOvershoot = max(0, -d)
        var a = anchor ?? d
        switch hooks.scrollDirection {
        case .down: a = max(a, d)
        case .up: a = min(a, d)
        case .none: break
        }
        if hooks.scrollDirection != .down, d - a >= Self.hysteresis {
            next.scrollDirection = .down
            a = d
        } else if hooks.scrollDirection != .up, a - d >= Self.hysteresis {
            next.scrollDirection = .up
            a = d
        }
        anchor = a
        guard next != hooks else { return nil }
        hooks = next
        return next
    }
}

extension View {
    /// Calls `action` when ``ZTronScrollChromeHooks`` change for the enclosing `ZTronScrollView` (or, on iOS 18+, a native
    /// `ScrollView`): cold, at an `isAtTop` change, a direction flip, and while the content is pulled past its top.
    public func onZTronScrollChromeChange(_ action: @escaping (ZTronScrollChromeHooks) -> Void) -> some View {
        modifier(ChromeHookModifier(action: action))
    }
}

struct ChromeHookModifier: ViewModifier {
    let action: (ZTronScrollChromeHooks) -> Void
    @State private var tracker = TrackerBox()

    func body(content: Content) -> some View {
        content.onZTronScrollGeometryChange(for: CGFloat.self, of: { ($0.contentOffset.y + $0.contentInsets.top).rounded() }) { _, d in
            if let hooks = tracker.value.update(distance: d) { action(hooks) }
        }
    }

    final class TrackerBox { var value = ChromeHookTracker() }
}
