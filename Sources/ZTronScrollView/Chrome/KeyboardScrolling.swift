import SwiftUI

// Hardware-keyboard scrolling (SPEC S8, design M8-chrome §5). Measured on a hosted SwiftUI `ScrollView` (17.5, 27.0): the
// `UIScrollView` behind it has `allowsKeyboardScrolling == false`, so UIKit's own key handling is off there; what SwiftUI does
// with the keys is a UI-lane measurement (M8-s3 Open). Until it is measured `.automatic` handles no key (no focus is added to
// the view); `.focused` (17+) and `.global` (every OS) are opt-in.

/// Which keys scroll the view.
public enum ZTronKeyboardScrollingMode: Sendable, Equatable {
    /// The platform default; handles no key until the native behaviour is measured (M8-s3 Open).
    case automatic
    /// iOS 17+: the view takes the focus and handles the arrows, space, page up / down, home and end while focused
    /// (`focusable` + `onKeyPress`, repeats included). Before 17 it handles no key.
    case focused
    /// Every OS: app-wide shortcuts (hidden buttons with `keyboardShortcut`), the same keys without a focus; no key repeat.
    case global
    /// No key scrolls the view.
    case disabled
}

/// The target offsets of the keys, clamped to the scroll bounds.
enum KeyboardScrollMath {
    static let arrowStep: CGFloat = 40
    /// A page: the visible length minus a 32 pt overlap.
    static func page(_ visible: CGFloat) -> CGFloat { max(0, visible - 32) }

    enum Key: CaseIterable { case up, down, left, right, space, shiftSpace, pageUp, pageDown, home, end }

    /// The lowest and highest offset on each axis at `zoom`.
    static func bounds(_ m: ScrollMetrics, zoom: CGFloat) -> (min: CGPoint, max: CGPoint) {
        let i = m.adjustedContentInset
        let lo = CGPoint(x: -i.leading, y: -i.top)
        return (lo, CGPoint(x: max(lo.x, m.contentSize.width * zoom - m.viewportSize.width + i.trailing),
                            y: max(lo.y, m.contentSize.height * zoom - m.viewportSize.height + i.bottom)))
    }

    /// The offset `key` moves `o` to. A view that scrolls only horizontally maps up / down / page / home / end to its axis.
    static func target(from o: CGPoint, key: Key, metrics m: ScrollMetrics, zoom: CGFloat, axes: Axis.Set) -> CGPoint {
        let b = bounds(m, zoom: zoom)
        let i = m.adjustedContentInset
        let primaryIsX = !axes.contains(.vertical) && axes.contains(.horizontal)
        let visible = primaryIsX ? m.viewportSize.width - i.leading - i.trailing : m.viewportSize.height - i.top - i.bottom
        var t = o
        func movePrimary(_ d: CGFloat) { if primaryIsX { t.x += d } else { t.y += d } }
        func primaryEdge(_ end: Bool) {
            if primaryIsX { t.x = end ? b.max.x : b.min.x } else { t.y = end ? b.max.y : b.min.y }
        }
        switch key {
        case .up: movePrimary(-arrowStep)
        case .down: movePrimary(arrowStep)
        case .left: if axes.contains(.horizontal) { t.x -= arrowStep }
        case .right: if axes.contains(.horizontal) { t.x += arrowStep }
        case .space, .pageDown: movePrimary(page(visible))
        case .shiftSpace, .pageUp: movePrimary(-page(visible))
        case .home: primaryEdge(false)
        case .end: primaryEdge(true)
        }
        return CGPoint(x: min(max(t.x, b.min.x), b.max.x), y: min(max(t.y, b.min.y), b.max.y))
    }
}

extension View {
    /// Hardware-keyboard scrolling for every `ZTronScrollView` below (the inner call wins). See ``ZTronKeyboardScrollingMode``.
    public func ztronScrollKeyboardScrolling(_ mode: ZTronKeyboardScrollingMode) -> some View {
        transformEnvironment(\.ztronChromeConfig) { $0.keyboardScrolling = mode }
    }
}

/// The container's key handling. A static `#available` branch; on 17+ `focusable` / `onKeyPress` are always attached and
/// switched by value (a disabled view is not focusable and ignores the keys), so the structure never flips.
struct KeyboardScrollingHost: ViewModifier {
    let state: ZTronScrollState
    let axes: Axis.Set
    let member: ChromeConfig
    @Environment(\.ztronChromeConfig) private var twin

    func body(content: Content) -> some View {
        let mode = twin.keyboardScrolling ?? .automatic
        let allowed = member.inputBehaviors.over(twin.inputBehaviors).allows(.keyboard)
        let state = state, axes = axes
        let scroll: (KeyboardScrollMath.Key) -> Void = { key in
            guard allowed else { return }
            let s = state.peek
            state.setContentOffset(KeyboardScrollMath.target(from: s.presentationOffset, key: key, metrics: s.metrics,
                                                             zoom: s.presentationZoom, axes: axes), animated: true)
        }
        return content
            .modifier(FocusedKeyHandlers(enabled: mode == .focused && allowed, scroll: scroll))
            .overlay(GlobalKeyShortcuts(enabled: mode == .global && allowed, scroll: scroll))
    }
}

private struct FocusedKeyHandlers: ViewModifier {
    let enabled: Bool
    let scroll: (KeyboardScrollMath.Key) -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 17, *) {
            content
                .focusable(enabled)
                .onKeyPress(keys: [.upArrow, .downArrow, .leftArrow, .rightArrow, .space, .pageUp, .pageDown, .home, .end],
                            phases: [.down, .repeat]) { press in
                    guard enabled, let key = Self.key(press.key, shift: press.modifiers.contains(.shift)) else { return .ignored }
                    scroll(key)
                    return .handled
                }
        } else {
            content.opacity(1)   // never the bare content: a modifier returning it is not evaluated
        }
    }

    @available(iOS 17, *)
    static func key(_ k: KeyEquivalent, shift: Bool) -> KeyboardScrollMath.Key? {
        switch k {
        case .upArrow: return .up
        case .downArrow: return .down
        case .leftArrow: return .left
        case .rightArrow: return .right
        case .space: return shift ? .shiftSpace : .space
        case .pageUp: return .pageUp
        case .pageDown: return .pageDown
        case .home: return .home
        case .end: return .end
        default: return nil
        }
    }
}

/// `.global`: one hidden button per key with its `keyboardShortcut` (iOS 14+), at 0 × 0; nothing while disabled.
private struct GlobalKeyShortcuts: View {
    let enabled: Bool
    let scroll: (KeyboardScrollMath.Key) -> Void
    static let shortcuts: [(KeyEquivalent, EventModifiers, KeyboardScrollMath.Key)] = [
        (.upArrow, [], .up), (.downArrow, [], .down), (.leftArrow, [], .left), (.rightArrow, [], .right),
        (.space, [], .space), (.space, .shift, .shiftSpace), (.pageUp, [], .pageUp), (.pageDown, [], .pageDown),
        (.home, [], .home), (.end, [], .end),
    ]

    var body: some View {
        ZStack {
            if enabled {
                ForEach(Self.shortcuts.indices, id: \.self) { i in
                    let s = Self.shortcuts[i]
                    Button("") { scroll(s.2) }.keyboardShortcut(s.0, modifiers: s.1)
                }
            }
        }
        .frame(width: 0, height: 0)
        .opacity(0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
