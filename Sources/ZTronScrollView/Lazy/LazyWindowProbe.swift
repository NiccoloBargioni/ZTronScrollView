import SwiftUI

/// The lazy container's window probe (design M9 §3, the `ReaderProbe` pattern of M2 §8): a 0×0 leaf that reads the hot
/// visible rect in its own body and reports the derived `LazyWindow`, which the container stores in `@State` only when it
/// changes. Its inputs are cold (the container's origin and cross length, the configuration), so a frame of motion costs
/// this leaf's body and the arithmetic of `LazyLayoutModel.window` and nothing else (S4).
struct LazyWindowProbe: View {
    let state: ZTronScrollState
    let input: LazyProbeInput
    let update: (LazyWindow) -> Void

    var body: some View {
        let input = input
        ReaderProbe(state: state, transform: { LazyLayoutModel.window(geometry: $0, input: input) }, update: update)
    }
}

/// The container's frame in the content space, as far as the window and the lanes need it: the origin and the cross
/// length. Not the main-axis length, which changes at every flush (observing it would add a container body per flush).
struct LazyContainerFrame: Equatable {
    var origin: CGPoint
    var crossLength: CGFloat

    init(frame: CGRect, axis: Axis) {
        let snap = { (v: CGFloat) -> CGFloat in v.isFinite ? (v * 2).rounded() / 2 : 0 }
        origin = CGPoint(x: snap(frame.minX), y: snap(frame.minY))
        crossLength = LazyLayoutModel.snapCross(axis == .vertical ? frame.width : frame.height)
    }
}

private struct LazyContainerFrameKey: PreferenceKey {
    static let defaultValue: LazyContainerFrame? = nil
    static func reduce(value: inout LazyContainerFrame?, nextValue: () -> LazyContainerFrame?) { value = nextValue() ?? value }
}

/// Cold observer of the container's origin and cross length (A10: mandatory, siblings before the container move it).
/// `onGeometryChange` on 16+; a background `GeometryReader` with a preference read inside that background on the fallback
/// path, so nothing propagates to an ancestor (D30).
struct LazyContainerFrameObserver: ViewModifier {
    let axis: Axis
    let usesGeometryChange: Bool
    let update: (LazyContainerFrame) -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        let axis = axis
        if usesGeometryChange, #available(iOS 16, *) {
            content.onGeometryChange(for: LazyContainerFrame.self,
                                     of: { LazyContainerFrame(frame: $0.frame(in: ZTronCoordinateSpaces.content), axis: axis) },
                                     action: update)
        } else {
            content.background(
                GeometryReader { proxy in
                    Color.clear.preference(key: LazyContainerFrameKey.self,
                                           value: LazyContainerFrame(frame: proxy.frame(in: ZTronCoordinateSpaces.content), axis: axis))
                }
                .onPreferenceChange(LazyContainerFrameKey.self) { if let f = $0 { update(f) } }
            )
        }
    }
}
