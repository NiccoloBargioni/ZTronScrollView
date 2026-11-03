import SwiftUI

/// 16+: the lazy container's placement (design M9 A6). PLACEMENT ONLY: subview `k` goes to `placements[k]`, proposed the
/// lane's cross length and `nil` on the main axis (what `LazyVStack` proposes its children). It never calls
/// `sizeThatFits` or `dimensions(in:)` on a subview (D45). Its size is the model's total on the main axis and the proposal
/// on the cross axis (`nil`: the widest measured view, A10).
///
/// Alignment on the cross axis is the row's (resolution Q7, 2026-11-03): each row sits in a
/// `.frame(maxWidth: .infinity, alignment:)` (V; `maxHeight` for H) that fills the proposed lane, so SwiftUI's own frame
/// aligns the row by its alignment guides, custom ones included, exactly as a native lazy stack does. The frame is a
/// built-in modifier, not this layout measuring the row: R2 measured no row body re-runs with it on 27.0 and 17.5.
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
