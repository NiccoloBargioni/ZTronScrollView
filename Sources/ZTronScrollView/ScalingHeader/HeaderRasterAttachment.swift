import SwiftUI

// D76 engine attachments (cost6-E rebase onto 0d796b1, M8b-s9 material): the SwiftUI-typed slots the header's chrome
// installs (`HeaderFrameModifier.chrome`). Pure SwiftUI: the engine's UIKit code lives in `ScalingHeader/UIKit/`; without
// UIKit (or with no engine: `-ZTronSpikeRaster off`, the default) every slot draws nothing.

extension HeaderLiveInput {
    /// The input with the effects' animatable data replaced (`HeaderRasterTick`, which shares `HeaderStretchEffect`'s).
    func withEffectData(_ data: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, CGFloat>) -> HeaderLiveInput {
        var l = self
        l.effectData = data
        return l
    }
}

/// cost6-E `-ZTronE6Slots <tokens>` (scratch attribution): `notick` (no per-frame tick effect), `noinner` (no inner probe),
/// `nobound` (no boundary probe), `innerout` (the inner probe above the stretch effect, inside the clip).
enum E6Slots {
    static let tokens: Set<String> = {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-ZTronE6Slots"), i + 1 < a.count else { return [] }
        return Set(a[i + 1].split(separator: ",").map(String.init))
    }()
    static let tick = !tokens.contains("notick")
    static let innerIn = !tokens.contains("noinner") && !tokens.contains("innerout")
    static let innerOut = tokens.contains("innerout")
    static let bound = !tokens.contains("nobound") && !tokens.contains("boundslot")
    static let boundSlot = tokens.contains("boundslot")
}

#if canImport(UIKit) && os(iOS)
/// The inner raster probe's slot (nothing without an engine): the shipped lean chain only (`HeaderRasterLeanSlot`).
struct HeaderRasterProbeSlot: View {
    let engine: HeaderRasterEngine?
    var body: some View {
        if let engine { HeaderRasterLeanSlot(engine: engine, inner: true) }
    }
}

/// The outer boundary probe's slot (only with an engine and `-ZTronSpikeRasterBound`).
struct HeaderRasterBoundarySlot: View {
    let engine: HeaderRasterEngine?
    var body: some View {
        if let engine, SpikeRaster.bound != nil { HeaderRasterLeanSlot(engine: engine, inner: false) }
    }
}

/// The per-frame raster tick, or nothing without an engine.
struct HeaderRasterTickSlot: ViewModifier {
    let live: HeaderLiveInput
    let engine: HeaderRasterEngine?
    func body(content: Content) -> some View {
        if let engine { content.modifier(HeaderRasterTick(live: live, engine: engine)) } else { content }
    }
}
#else
/// No UIKit: no engine.
@MainActor final class HeaderRasterEngine: ObservableObject {}
struct HeaderRasterProbeSlot: View {
    let engine: HeaderRasterEngine?
    var body: some View { EmptyView() }
}
struct HeaderRasterBoundarySlot: View {
    let engine: HeaderRasterEngine?
    var body: some View { EmptyView() }
}
struct HeaderRasterTickSlot: ViewModifier {
    let live: HeaderLiveInput
    let engine: HeaderRasterEngine?
    func body(content: Content) -> some View { content }
}
#endif
