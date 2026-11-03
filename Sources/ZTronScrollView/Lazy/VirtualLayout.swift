import SwiftUI

/// 16+: the lazy container's placement (design M9 A6). PLACEMENT ONLY: subview `k` goes to `placements[k]`, proposed the
/// lane's cross length and `nil` on the main axis (what `LazyVStack` proposes its children). It never calls
/// `sizeThatFits` or `dimensions(in:)` on a subview (D45). Its size is the model's total on the main axis and the proposal
/// on the cross axis (`nil`: the widest measured view, A10).
///
/// Alignment on the cross axis (resolution Q7, measured 2026-11-03): each row sits in a
/// `.frame(maxWidth: .infinity, alignment:)` (V; `maxHeight` for H) that fills the proposed lane, behind a
/// `LazyDefaultGuide` that resets the row's guide to its default, so the row lands where a native lazy stack puts it: native
/// lazy stacks and grids ignore explicit guides (see `LazyAlignmentUnit`). The frame is a built-in modifier, not this
/// layout measuring the row: R2 measured no row body re-runs with it on 27.0 and 17.5.
///
/// The value is pure (placements are computed in the container body from the committed model), so SwiftUI re-runs this
/// layout exactly when a placement or the total changes.
@available(iOS 16, *)
struct VirtualLayout: Layout {
    let axis: Axis
    let placements: [LazyPlacement]
    let total: CGFloat
    /// The cross length under a `nil` proposal (two-axis scroll view): the widest measured view, monotone.
    let crossFallback: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        switch axis {
        case .vertical: return CGSize(width: proposal.width ?? crossFallback, height: total)
        case .horizontal: return CGSize(width: total, height: proposal.height ?? crossFallback)
        }
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        #if DEBUG
        if Thread.isMainThread { MainActor.assumeIsolated { ZTronRenderCounters.increment("lazy.layoutPasses") } }
        #endif
        let boundsCross = axis == .vertical ? bounds.width : bounds.height
        for (k, subview) in subviews.enumerated() where k < placements.count {
            let p = placements[k]
            let lane = p.crossLength ?? boundsCross
            switch axis {
            case .vertical:
                subview.place(at: CGPoint(x: bounds.minX + p.cross, y: bounds.minY + p.main), anchor: .topLeading,
                              proposal: ProposedViewSize(width: lane, height: nil))
            case .horizontal:
                subview.place(at: CGPoint(x: bounds.minX + p.main, y: bounds.minY + p.cross), anchor: .topLeading,
                              proposal: ProposedViewSize(width: nil, height: lane))
            }
        }
    }
}

/// Where a native lazy stack or grid puts a child on the cross axis, as a fraction of the child's and the lane's length
/// (resolution Q7, measured 2026-11-03 on 17.5 and 27.0 against `LazyVStack`, `LazyHStack` and `LazyVGrid`): native lazy
/// containers ignore every explicit guide, a row's `.alignmentGuide` and a `Text`'s baselines alike, and align the child's
/// default guide with the lane's. Leading / top 0, centre 0.5, trailing / bottom 1, and the text baselines 1 (their default
/// is the bottom) (D82). `nil` for a custom `AlignmentID`: only SwiftUI evaluates its default (open item 36).
enum LazyAlignmentUnit {
    static func of(_ h: HorizontalAlignment) -> CGFloat? {
        switch h {
        case .leading: 0
        case .center: 0.5
        case .trailing: 1
        default: nil
        }
    }

    static func of(_ v: VerticalAlignment) -> CGFloat? {
        switch v {
        case .top: 0
        case .center: 0.5
        case .bottom, .firstTextBaseline, .lastTextBaseline: 1
        default: nil
        }
    }
}

/// Resets a row's cross-axis guide for the container's alignment to its default (`LazyAlignmentUnit`), so the frame the
/// row sits in aligns it as a native lazy container does, explicit guides ignored. A custom `AlignmentID` keeps the row's
/// own value (explicit or default). One modifier type on every path, no conditional content; the 1-byte axis last, so the
/// value has no interior padding (D43).
struct LazyDefaultGuide: ViewModifier {
    let alignment: Alignment
    let axis: Axis

    func body(content: Content) -> some View {
        switch axis {
        case .vertical:
            let h = alignment.horizontal, unit = LazyAlignmentUnit.of(h)
            content.alignmentGuide(h) { d in unit.map { d.width * $0 } ?? d[h] }
        case .horizontal:
            let v = alignment.vertical, unit = LazyAlignmentUnit.of(v)
            content.alignmentGuide(v) { d in unit.map { d.height * $0 } ?? d[v] }
        }
    }
}
