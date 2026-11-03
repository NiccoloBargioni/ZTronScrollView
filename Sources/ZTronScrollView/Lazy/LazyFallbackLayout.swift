import SwiftUI

/// iOS 15 / forced fallback of `VirtualLayout` (design M9 §2, A6): a top-leading `ZStack` of offset rows, framed to the
/// model's total on the main axis. Each row is wrapped by `LazyFallbackCell` (natural main length, the lane on the cross
/// axis, aligned as a native lazy stack aligns it, then offset to its placement), so the stack itself measures nothing.
struct LazyFallbackLayout<Rows: View>: View {
    let axis: Axis
    let total: CGFloat
    let rows: Rows

    init(axis: Axis, total: CGFloat, @ViewBuilder rows: () -> Rows) {
        self.axis = axis
        self.total = total
        self.rows = rows()
    }

    var body: some View {
        switch axis {
        case .vertical:
            ZStack(alignment: .topLeading) { rows }
                .frame(maxWidth: .infinity, minHeight: total, maxHeight: total, alignment: .topLeading)
        case .horizontal:
            ZStack(alignment: .topLeading) { rows }
                .frame(minWidth: total, maxWidth: total, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

/// One cell on the fallback path: the row at its ideal main length, in a frame of the lane's cross length that aligns it by
/// its default guide (`LazyDefaultGuide` runs first, resolution Q7), offset to its placement.
struct LazyFallbackCell: ViewModifier {
    let axis: Axis
    let placement: LazyPlacement
    let alignment: Alignment

    /// A grid lane has a fixed cross length; a stack row or a header fills the stack's cross length.
    func body(content: Content) -> some View {
        switch axis {
        case .vertical:
            content
                .fixedSize(horizontal: false, vertical: true)
                .frame(minWidth: placement.crossLength, maxWidth: placement.crossLength ?? .infinity, alignment: alignment)
                .offset(x: placement.cross, y: placement.main)
        case .horizontal:
            content
                .fixedSize(horizontal: true, vertical: false)
                .frame(minHeight: placement.crossLength, maxHeight: placement.crossLength ?? .infinity, alignment: alignment)
                .offset(x: placement.main, y: placement.cross)
        }
    }
}
