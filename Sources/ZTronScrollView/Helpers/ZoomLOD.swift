import SwiftUI

// Zoom level of detail (SPEC S6 helper, design M8-chrome §6). The level is a cold value derived from the hot zoom: a small
// leaf in the background reads the zoom (`ChromeLeaf` on `.zoom`) and writes the level only when it changes, so `content`
// re-evaluates on a level change only, never per zoom frame. Hysteresis (±5 % around each step) keeps the level from
// flickering while the zoom rests near a step. No native counterpart (a SwiftUI `ScrollView` does not zoom on iOS).

enum ZoomLODMath {
    static let hysteresis: CGFloat = 0.05

    /// The level for `zoom`: the largest `i` with `steps[i] ≤ zoom` (0 below the first step), sticky within ±5 % of the
    /// step the current level crossed: going up needs `zoom ≥ steps[i] · 1.05`, going down `zoom < steps[current] · 0.95`.
    static func level(zoom: CGFloat, steps: [CGFloat], current: Int?) -> Int {
        guard !steps.isEmpty else { return 0 }
        let raw = steps.lastIndex { $0 <= zoom } ?? 0
        guard let current, current >= 0, current < steps.count, raw != current else { return raw }
        if raw > current {
            // Up: every step above `current` up to `raw` must be passed by the margin.
            var l = current
            while l + 1 <= raw, zoom >= steps[l + 1] * (1 + hysteresis) { l += 1 }
            return l
        }
        // Down: leave `current` only below its own step minus the margin.
        var l = current
        while l > raw, zoom < steps[l] * (1 - hysteresis) { l -= 1 }
        return l
    }
}

/// Renders `content(level, step)` for the enclosing `ZTronScrollView`'s zoom, where `level` is the largest index with
/// `steps[level] ≤ zoomScale` (sorted ascending; 0 below the first step) and `step = steps[level]`. `content` re-evaluates
/// only when the level changes; outside a `ZTronScrollView` the level is the one for zoom 1.
public struct ZTronZoomLODReader<Content: View>: View {
    let steps: [CGFloat]
    let content: (_ level: Int, _ step: CGFloat) -> Content
    @Environment(\.ztronScrollState) private var state
    @State private var level: Int?

    public init(steps: [CGFloat], @ViewBuilder content: @escaping (_ level: Int, _ step: CGFloat) -> Content) {
        self.steps = steps.sorted()
        self.content = content
    }

    public var body: some View {
        let l = level ?? ZoomLODMath.level(zoom: state?.zoomScale ?? 1, steps: steps, current: nil)
        let step = steps.isEmpty ? 1 : steps[min(max(0, l), steps.count - 1)]
        #if DEBUG
        ZTronRenderCounters.increment("zoomLOD.content")
        #endif
        return content(l, step)
            .background(Group {
                if let state {
                    ChromeLeaf(state, channels: .zoom) { sample in
                        LevelWriter(level: ZoomLODMath.level(zoom: sample.zoom, steps: steps, current: level)) { level = $0 }
                    }
                }
            })
    }
}

/// Writes `level` up when it differs from the last one written (on appear and on change; never during the body).
private struct LevelWriter: View {
    let level: Int
    let sink: (Int) -> Void
    var body: some View {
        Color.clear.frame(width: 0, height: 0)
            .onAppear { sink(level) }
            .onChangeCompat(of: level) { sink($0) }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
