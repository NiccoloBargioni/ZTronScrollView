import SwiftUI

// D76 attachments (the crisp magnified header): the SwiftUI-typed slots the header's chrome installs
// (`HeaderFrameModifier.chrome`). Pure SwiftUI: the engine's UIKit code lives in `ScalingHeader/UIKit/`, so no file outside
// that directory names a UIKit type; without UIKit, or with no engine (not a `.stretch` header, or the DEBUG switch), every
// slot draws nothing.

#if canImport(UIKit) && os(iOS)
/// The inner raster probe's slot (nothing without an engine).
struct HeaderRasterProbeSlot: View {
    let engine: HeaderRasterEngine?
    /// SPIKE: the header's target is magnified in this update (the slot's only input besides the engine).
    var intent = false
    var body: some View {
        if let engine {
            if engine.asyncMode { HeaderRasterGate(engine: engine, gate: engine.gate, inner: true, intent: intent) } else { HeaderRasterSlot(engine: engine, inner: true) }
        }
    }
}

/// The outer boundary probe's slot (nothing without an engine): outside the header's clip.
struct HeaderRasterBoundarySlot: View {
    let engine: HeaderRasterEngine?
    var intent = false
    var body: some View {
        if let engine {
            if engine.asyncMode { HeaderRasterGate(engine: engine, gate: engine.gate, inner: false, intent: intent) } else { HeaderRasterSlot(engine: engine, inner: false) }
        }
    }
}

/// SPIKE: a leaf of its own that holds a probe in the view tree only while the engine is not armed (the header at rest). It
/// observes the engine's gate model (which publishes once per return to rest; the header's modifier does not observe it) and takes `intent` as an input, so a change of either
/// re-evaluates this leaf and nothing above it.
struct HeaderRasterGate: View {
    let engine: HeaderRasterEngine
    @ObservedObject var gate: HeaderRasterGateModel
    let inner: Bool
    let intent: Bool
    var body: some View {
        if engine.probesPresent { HeaderRasterSlot(engine: engine, inner: inner).transition(.identity) }
    }
}
#else
/// No UIKit: no engine.
@MainActor final class HeaderRasterEngine: ObservableObject {
    nonisolated let asyncMode = false
    func tick(scale s: CGFloat) {}
    func bodyIntent(_ magnified: Bool) {}
}
struct HeaderRasterProbeSlot: View {
    let engine: HeaderRasterEngine?
    var intent = false
    var body: some View { EmptyView() }
}
struct HeaderRasterBoundarySlot: View {
    let engine: HeaderRasterEngine?
    var intent = false
    var body: some View { EmptyView() }
}
#endif
