import SwiftUI

// Accessibility scrolling and zooming (SPEC S8, design M8-chrome §5). The viewport is an accessibility container
// (`children: .contain`, as UIKit's scroll view is a container, not an element) with `accessibilityScrollAction` (15+): one
// page toward the edge, then the page announcement (`AccessibilityNotification.PageScrolled`, 17+; before, the container's
// value). Zoom: `accessibilityZoomAction` (16+) doubles / halves the scale. Not measured against UIKit: its scroll view's
// `accessibilityScroll(_:)` returns `false` in a unit-test process (the accessibility bundle is not loaded), so the page
// length and the announcement text are a VoiceOver-on-device check (M8-s3 Open).

enum AccessibilityScrollMath {
    /// The visible length along the axis of `edge`.
    static func visible(_ m: ScrollMetrics, vertical: Bool) -> CGFloat {
        let i = m.adjustedContentInset
        return max(0, vertical ? m.viewportSize.height - i.top - i.bottom : m.viewportSize.width - i.leading - i.trailing)
    }

    /// The offset one page toward `edge` (`.bottom` reveals the content below), clamped; `nil` when the view cannot move there.
    static func target(from o: CGPoint, edge: Edge, metrics m: ScrollMetrics, zoom: CGFloat, axes: Axis.Set) -> CGPoint? {
        let vertical = edge == .top || edge == .bottom
        guard axes.contains(vertical ? .vertical : .horizontal) else { return nil }
        let b = KeyboardScrollMath.bounds(m, zoom: zoom)
        let page = visible(m, vertical: vertical)
        var t = o
        switch edge {
        case .top: t.y = max(b.min.y, o.y - page)
        case .bottom: t.y = min(b.max.y, o.y + page)
        case .leading: t.x = max(b.min.x, o.x - page)
        case .trailing: t.x = min(b.max.x, o.x + page)
        }
        return t == o ? nil : t
    }

    /// "Page i of n" along the vertical axis (else the horizontal one): `n = ceil(E / V)`, `i = floor(o′ / V) + 1` with
    /// `o′` the offset from the top edge.
    static func page(_ o: CGPoint, metrics m: ScrollMetrics, zoom: CGFloat, axes: Axis.Set) -> (index: Int, count: Int) {
        let vertical = axes.contains(.vertical)
        let v = visible(m, vertical: vertical)
        let extent = (vertical ? m.contentSize.height : m.contentSize.width) * zoom
        guard v > 0, extent > 0 else { return (1, 1) }
        let n = max(1, Int((extent / v).rounded(.up)))
        let from = vertical ? o.y + m.adjustedContentInset.top : o.x + m.adjustedContentInset.leading
        return (min(n, max(1, Int((from / v).rounded(.down)) + 1)), n)
    }
}

/// The container's accessibility: container element, scroll action, zoom action. Always attached (values switch, the
/// structure never flips); `scrollInputBehavior(.disabled, for: .accessibility)` makes both actions no-ops.
struct AccessibilityScrollHost: ViewModifier {
    let state: ZTronScrollState
    let axes: Axis.Set
    let member: ChromeConfig
    /// A zoom range is configured: only then is there a zoom action (a plain `ScrollView` offers none). Changes with the
    /// view's configuration only, never while scrolling.
    let zoomable: Bool
    @Environment(\.ztronChromeConfig) private var twin

    func body(content: Content) -> some View {
        let allowed = member.inputBehaviors.over(twin.inputBehaviors).allows(.accessibility)
        let state = state, axes = axes
        return content
            .accessibilityElement(children: .contain)
            .accessibilityScrollAction { edge in
                guard allowed else { return }
                let s = state.peek
                guard let t = AccessibilityScrollMath.target(from: s.presentationOffset, edge: edge, metrics: s.metrics,
                                                             zoom: s.presentationZoom, axes: axes) else { return }
                state.setContentOffset(t, animated: false)
                let p = AccessibilityScrollMath.page(t, metrics: s.metrics, zoom: s.presentationZoom, axes: axes)
                if #available(iOS 17, *) {
                    AccessibilityNotification.PageScrolled(AttributedString("Page \(p.index) of \(p.count)")).post()
                }
            }
            .modifier(AccessibilityZoom(state: state, allowed: allowed, zoomable: zoomable))
    }
}

private struct AccessibilityZoom: ViewModifier {
    let state: ZTronScrollState
    let allowed: Bool
    let zoomable: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if !zoomable {
            content.opacity(1)   // never the bare content: a modifier returning it is not evaluated
        } else if #available(iOS 16, *) {
            content.accessibilityZoomAction { action in
                guard allowed, state.isZoomEnabled else { return }
                let z = state.zoomScale
                state.setZoomScale(action.direction == .zoomIn ? z * 2 : z / 2, animated: true)
            }
        } else {
            content
                .accessibilityAction(named: Text("Zoom in")) {
                    if allowed, state.isZoomEnabled { state.setZoomScale(state.zoomScale * 2, animated: true) }
                }
                .accessibilityAction(named: Text("Zoom out")) {
                    if allowed, state.isZoomEnabled { state.setZoomScale(state.zoomScale / 2, animated: true) }
                }
        }
    }
}
