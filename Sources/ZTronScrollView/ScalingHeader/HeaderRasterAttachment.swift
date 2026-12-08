import SwiftUI

// D76 attachments (the crisp magnified header): the SwiftUI-typed slots the header's chrome installs
// (`HeaderFrameModifier.chrome`). Pure SwiftUI: the engine's UIKit code lives in `ScalingHeader/UIKit/`, so no file outside
// that directory names a UIKit type; without UIKit, or with no engine (not a `.stretch` header, or the DEBUG switch), every
// slot draws nothing.

#if canImport(UIKit) && os(iOS)
/// The inner raster probe's slot (nothing without an engine).
struct HeaderRasterProbeSlot: View {
    let engine: HeaderRasterEngine?
    var body: some View {
        if let engine { HeaderRasterSlot(engine: engine, inner: true) }
    }
}

/// The outer boundary probe's slot (nothing without an engine): outside the header's clip.
struct HeaderRasterBoundarySlot: View {
    let engine: HeaderRasterEngine?
    var body: some View {
        if let engine { HeaderRasterSlot(engine: engine, inner: false) }
    }
}
#else
/// No UIKit: no engine.
@MainActor final class HeaderRasterEngine: ObservableObject {
    func tick(scale s: CGFloat) {}
}
struct HeaderRasterProbeSlot: View {
    let engine: HeaderRasterEngine?
    var body: some View { EmptyView() }
}
struct HeaderRasterBoundarySlot: View {
    let engine: HeaderRasterEngine?
    var body: some View { EmptyView() }
}
#endif
