import SwiftUI
import ZTronScrollPhysics

/// SPIKE B (seam, M8b-3 R5): the header's VISIBLE bottom edge as a render-time function, like the content's
/// `ContentTransform`. The edge is a `GeometryEffect` evaluated with the same (animated) viewport size and the same
/// committed data (`ResizeCommit`, target offset/zoom, adjusted insets) the content transform resolves, so in every frame
/// the header's drawn bottom and the content's drawn top come from the same numbers: per frame in an app-driven animated
/// resize, at once in a system rotation (laid out once at the final size).
///
/// The effect moves a constant-size rectangle (`side` x `side`, anchored top-leading in a viewport-sized mask, so Core
/// Animation never animates its bounds during a rotation) whose bottom edge is the drawn header bottom:
/// `top0(t) + min + band(t) − clamp(o′, 0, band(t)) + stretch`, with `o′` = the drawn offset + `base(t)` and the header's
/// resize geometry interpolated like the content's (`HeaderResize.lerp`). The mask can only CUT the header: the layout
/// frame must cover the edge, so while a resize is open the header is laid out at least to the drawn edge at both ends of
/// the transition (`HeaderEdge.layoutHeight`).
struct HeaderEdgeEffect: GeometryEffect {
    /// The content's transform (offset, zoom, insets animatable; commit, limits, alignment, paging). Never records the probe.
    var content: ContentTransform
    /// The header's committed top edge and `base` (`aci.top − hold.top`), animatable so a transaction (an inset or safe
    /// area animation) moves them in lockstep with the layout's interpolated frame.
    var top0: CGFloat
    var base: CGFloat
    let header: HeaderMetrics?

    static let side: CGFloat = 10_000

    var animatableData: AnimatablePair<TransformVector, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(content.animatableData, AnimatablePair(top0, base)) }
        set {
            content.animatableData = newValue.first
            top0 = newValue.second.first
            base = newValue.second.second
        }
    }

    /// The header's drawn bottom edge (viewport y) at `size`; nil without a header driven by the vertical offset.
    func edge(size: CGSize) -> CGFloat? {
        guard let m = header, m.vertical else { return nil }
        let commit = content.commit
        let r = content.resolved(size: size)
        var top0 = self.top0, base = self.base, band = m.band
        if !content.isPlainFrame(size: size), let cur = commit.current.header {
            // The header geometry drawn at `size`, relative to the committed one (the animated fields carry the rest).
            let t = ResizeMath.progress(size: size, from: commit.previous.viewport, to: commit.current.viewport)
            if let g = HeaderResize.lerp(commit.previous.header, cur, t) {
                base += g.base - cur.base
                top0 += (g.base - cur.base) - (g.band - cur.band)
                band = g.band
            }
        }
        let o = r.offset.y + base
        guard o.isFinite else { return nil }
        let c = min(max(o, 0), band)
        let stretch = m.behavior == .stretch ? max(0, -o) : 0
        return top0 + m.min + band - c + stretch
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let e = edge(size: size) ?? Self.side / 2
        #if DEBUG
        ZTronSeamTrace.note(String(format: "fx.edge w=%.1f h=%.1f e=%.2f open=%d", size.width, size.height, e,
                                   content.commit.isOpen ? 1 : 0))
        if Thread.isMainThread {
            MainActor.assumeIsolated {
                ZTronRenderCounters.increment("header.edge")
                if content.commit.isOpen { ZTronRenderCounters.increment("header.edgeOpen") }
            }
        }
        #endif
        return ProjectionTransform(CGAffineTransform(translationX: -Self.side / 2, y: e - Self.side))
    }
}

/// The mask: a viewport-sized clear view (so the effect is asked about the viewport size) carrying the constant-size
/// rectangle the effect places. Reads nothing.
struct HeaderEdgeMask: View {
    let effect: HeaderEdgeEffect

    var body: some View {
        Color.clear
            .overlay(alignment: .topLeading) {
                Rectangle().frame(width: HeaderEdgeEffect.side, height: HeaderEdgeEffect.side)
            }
            .modifier(effect)
    }
}

enum HeaderEdge {
    /// The layout height that covers the drawn edge: the live height, and while a resize is open at least the drawn edge
    /// at both ends (and the middle) of the transition, so the mask never has to reveal more than the layout drew. Without
    /// an open resize the layout bottom IS the edge at rest (same snapped target).
    static func layoutHeight(h: CGFloat, top0: CGFloat, edge: HeaderEdgeEffect, metrics m: ScrollMetrics) -> CGFloat {
        let c = m.resize
        guard c.isOpen, m.header?.vertical == true else { return h }
        let a = c.previous.viewport, b = c.current.viewport
        guard a.width > 0, a.height > 0, b.width > 0, b.height > 0 else { return h }
        var bottom = top0 + h
        let mid = CGSize(width: (a.width + b.width) / 2, height: (a.height + b.height) / 2)
        for size in [a, mid, b] {
            if let e = edge.edge(size: size), e.isFinite { bottom = max(bottom, e) }
        }
        return max(h, bottom - top0)
    }
}

#if DEBUG
/// SPIKE B diagnostics: a trace hook the demo installs (it adds the UIKit animation context to each line); main thread.
public enum ZTronSeamTrace {
    nonisolated(unsafe) public static var log: ((String) -> Void)?
    static func note(_ s: @autoclosure () -> String) {
        guard let log, Thread.isMainThread else { return }
        log(s())
    }
}
#endif
