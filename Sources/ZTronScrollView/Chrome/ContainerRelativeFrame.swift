import SwiftUI

// `containerRelativeFrame` (SPEC S8 "Content & insets", design M8-chrome §3), a content-level modifier in dual mode (S8
// strategy 3): inside a `ZTronScrollView` it resolves against that view's container, outside it is SwiftUI's own (17+) or the
// identity. SwiftUI's modifier cannot see our viewport (it resolves against its own containers), hence the `ztron` spelling.
// The container, measured on a hosted SwiftUI `ScrollView` (`NativeContentFixtureTests`): the viewport minus
// `adjustedContentInset` (so the safe area the view adjusts for and the content margins are taken off), the same rectangle as
// `ScrollGeometry.containerSize`. Resolved in unscaled content points, so zooming never relayouts (S4); the leaf wakes on the
// cold metrics channel only, so rotation re-runs these modifiers and no content body.

/// How the length along one axis is derived from the container's length.
enum ContainerRelativeLength {
    case full
    case grid(count: Int, span: Int, spacing: CGFloat)
    case custom((CGFloat, Axis) -> CGFloat)

    /// The length for the container length `container` on `axis` (never negative).
    func resolve(_ container: CGFloat, axis: Axis) -> CGFloat {
        switch self {
        case .full:
            return max(0, container)
        case let .grid(count, span, spacing):
            let n = CGFloat(max(1, count)), k = CGFloat(max(1, span))
            let cell = max(0, (container - (n - 1) * spacing) / n)   // measured: a 0 container gives (span − 1)·spacing
            return cell * k + (k - 1) * spacing
        case let .custom(length):
            return max(0, length(container, axis))
        }
    }
}

enum ContainerRelativeMath {
    /// The container of a `ZTronScrollView`: viewport minus `adjustedContentInset`; `nil` before the first layout.
    static func container(_ m: ScrollMetrics) -> CGSize? {
        guard m.viewportSize.width > 0, m.viewportSize.height > 0 else { return nil }
        let i = m.adjustedContentInset
        return CGSize(width: max(0, m.viewportSize.width - i.leading - i.trailing),
                      height: max(0, m.viewportSize.height - i.top - i.bottom))
    }

    /// The frame `axes` get (`nil` on the other axes, and on every axis before the first layout).
    static func frame(_ m: ScrollMetrics, axes: Axis.Set, length: ContainerRelativeLength) -> (width: CGFloat?, height: CGFloat?) {
        guard let c = container(m) else { return (nil, nil) }
        return (axes.contains(.horizontal) ? length.resolve(c.width, axis: .horizontal) : nil,
                axes.contains(.vertical) ? length.resolve(c.height, axis: .vertical) : nil)
    }
}

extension View {
    /// `containerRelativeFrame(_:alignment:)` on iOS 15+: inside a `ZTronScrollView` the frame of that view's container on
    /// `axes`; elsewhere SwiftUI's modifier (17+), the identity before.
    public func ztronContainerRelativeFrame(_ axes: Axis.Set, alignment: Alignment = .center) -> some View {
        modifier(ContainerRelativeFrameModifier(axes: axes, alignment: alignment, length: .full))
    }

    /// `containerRelativeFrame(_:count:span:spacing:alignment:)` on iOS 15+: `span` of `count` equal cells separated by
    /// `spacing`, `(container − (count − 1)·spacing) / count · span + (span − 1)·spacing`.
    public func ztronContainerRelativeFrame(_ axes: Axis.Set, count: Int, span: Int = 1, spacing: CGFloat,
                                            alignment: Alignment = .center) -> some View {
        modifier(ContainerRelativeFrameModifier(axes: axes, alignment: alignment,
                                                length: .grid(count: count, span: span, spacing: spacing)))
    }

    /// `containerRelativeFrame(_:alignment:_:)` on iOS 15+: `length(container length, axis)` on each axis in `axes`.
    public func ztronContainerRelativeFrame(_ axes: Axis.Set, alignment: Alignment = .center,
                                            _ length: @escaping (CGFloat, Axis) -> CGFloat) -> some View {
        modifier(ContainerRelativeFrameModifier(axes: axes, alignment: alignment, length: .custom(length)))
    }
}

struct ContainerRelativeFrameModifier: ViewModifier {
    let axes: Axis.Set
    let alignment: Alignment
    let length: ContainerRelativeLength
    @Environment(\.ztronScrollState) private var state

    @ViewBuilder
    func body(content: Content) -> some View {
        if let state {
            let axes = axes, alignment = alignment, length = length
            ChromeLeaf(state, channels: .metrics) { sample in
                let f = ContainerRelativeMath.frame(sample.metrics, axes: axes, length: length)
                content.frame(width: f.width, height: f.height, alignment: alignment)
            }
        } else {
            NativeContainerRelativeFrame(content: content, axes: axes, alignment: alignment, length: length)
        }
    }
}

/// Outside a `ZTronScrollView`: SwiftUI's own modifier where it exists.
private struct NativeContainerRelativeFrame<Content: View>: View {
    let content: Content
    let axes: Axis.Set
    let alignment: Alignment
    let length: ContainerRelativeLength

    var body: some View {
        if #available(iOS 17, *) {
            switch length {
            case .full:
                content.containerRelativeFrame(axes, alignment: alignment)
            case let .grid(count, span, spacing):
                content.containerRelativeFrame(axes, count: count, span: span, spacing: spacing, alignment: alignment)
            case let .custom(l):
                content.containerRelativeFrame(axes, alignment: alignment, l)
            }
        } else {
            content
        }
    }
}
