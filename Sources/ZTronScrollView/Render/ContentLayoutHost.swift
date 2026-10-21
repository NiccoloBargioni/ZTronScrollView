import SwiftUI

/// Sizes and places the content like SwiftUI's ScrollView (measured 17.5-27.0, D45): on a scrollable axis the content is
/// proposed nil (its ideal size), overflows from the top-leading corner without counting, and the host takes the parent's
/// proposal (nil becomes 0); on an axis the view does not scroll the content gets the parent's proposal and the host takes
/// the content's size, past the proposal when the content is bigger. (A flexible frame straight around the fixed-size
/// content would adopt the overflowing size and get centered by the parent: hence the zero frame in between.)
///
/// Frames on every OS path, no `Layout`: a `Layout` that sizes itself from `subviews.first?.sizeThatFits` (needed for
/// the second rule) re-ran content bodies on 17.5 when a sibling resized (2 of 4 runs, 0 of 4 without that call; design
/// MULTIVIEW §3). No branch, so the content's identity never depends on the path (R6).
struct ContentLayoutHost: ViewModifier {
    let axes: Axis.Set

    func body(content: Content) -> some View {
        let h = axes.contains(.horizontal), v = axes.contains(.vertical)
        return content
            .fixedSize(horizontal: h, vertical: v)
            .frame(width: h ? 0 : nil, height: v ? 0 : nil, alignment: .topLeading)
            .frame(maxWidth: h ? .infinity : nil, maxHeight: v ? .infinity : nil, alignment: .topLeading)
    }
}

// MARK: Content size measurement (unscaled: below the transform)

struct ContentSizeKey: PreferenceKey {
    static let defaultValue: CGSize = .zero
    static func reduce(value: inout CGSize, nextValue: () -> CGSize) {
        let n = nextValue()
        if n != .zero { value = n }
    }
}

/// Preference values travel to every ancestor, and the fallback measurements (`ContentSizeKey`, `ViewportMetricsKey`)
/// belong to one `ZTronScrollView`: without this, a `ZTronScrollView` in the content of another one overwrote the
/// outer's content size and viewport with its own (the outer then fit its content and never scrolled). Applied outside
/// the receivers, so each view still reads its own values.
struct MeasurementIsolation: ViewModifier {
    func body(content: Content) -> some View {
        content
            .transformPreference(ContentSizeKey.self) { $0 = ContentSizeKey.defaultValue }
            .transformPreference(ViewportMetricsKey.self) { $0 = ViewportMetricsKey.defaultValue }
    }
}

struct ContentSizeMeasure: ViewModifier {
    let state: ZTronScrollState

    @ViewBuilder
    func body(content: Content) -> some View {
        if state.usesGeometryChange, #available(iOS 16, *) {
            content.onGeometryChange(for: CGSize.self, of: { $0.size }, action: { state.setContentSize($0) })
        } else {
            content
                .background(GeometryReader { Color.clear.preference(key: ContentSizeKey.self, value: $0.size) })
                .onPreferenceChange(ContentSizeKey.self) { state.setContentSize($0) }
        }
    }
}
