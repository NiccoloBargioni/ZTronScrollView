import SwiftUI
/// Where one indicator sits, in viewport points.
struct RefreshPlacementUnused {
    var frame: CGRect = .zero
}
private struct _Skip {
    /// The indicator's frame: `length` along the pull axis, the free viewport width across it.
    var frame: CGRect
    /// The part of the viewport the indicator may draw in (the gap the pull opened, or everything for an overlay): `box`
    /// within `region`. Empty (zero length at the base) while the gap is closed or scrolled away.
    var clip: CGRect
    var opacity: Double
    /// The indicator's layer group (`RefreshPlacementEffect`), clipped to itself. In the gap its far edge is the content's
    /// edge in every state (open item 19), so the box moves rigidly with the content, also where the gap left the
    /// viewport; an overlay's box is `clip`.
    var box: CGRect
    /// The outer clip around the box: from the edge's base into the viewport (beyond it when the gap is), so nothing shows
    /// above the base; an overlay's is `box`. Drawn as the viewport from the base on (`RefreshPlacementEffect`), the
    /// same clip along the pull axis.
    var region: CGRect

    /// How much of the indicator is inside its clip along the pull axis (`frame ∩ clip`): its visible thickness.
    func visibleLength(vertical: Bool) -> CGFloat {
        vertical ? max(0, min(frame.maxY, clip.maxY) - max(frame.minY, clip.minY))
                 : max(0, min(frame.maxX, clip.maxX) - max(frame.minX, clip.minX))
    }
}

/// The formulas of M8b §1.3 in viewport points, y down. `d` is the distance from the edge's base (the adjusted inset
/// without this edge's own hold, plus the live header height) INTO the viewport; the gap a pull opens is `[0, pull]`.
/// The design text writes `top0 − …`; with y down the band grows from `top0` toward the content, as `UIRefreshControl`.
enum RefreshIndicatorMathNew {
    /// - Parameters:
    ///   - pull: signed displayed overscroll past the edge, against the bounds without the hold (`RefreshMath.signedPull`):
    ///     where the content's edge is along `d`.
    ///   - length: the indicator's thickness along the pull axis (`configuration.indicatorHeight`).
    ///   - hold: the gap a hold keeps open (`RefreshEngine.holdSize`); `nil` = `length`.
    ///   - base: `adjustedContentInset − refreshHold` per edge.
    ///   - header: the live scaling header height counted onto the top base (0 until M8b-3).
    /// - Returns: `nil` for a degenerate viewport, for an overlay none of whose indicator is inside its clip, and in the
    ///   gap for a closed gap (`pull <= 0`) unless `refreshing` (a pull or its release ends there, as before). While
    ///   refreshing (the hold, the spinner's retraction) the placement in the gap is kept whatever the pull (open item 19):
    ///   with the gap closed or scrolled off the viewport the indicator draws nothing (`clip` empty), its box stays on
    ///   the content's edge.
    ///   - band: with `overlay`, the `.stretch` band (`inStretchBand`, S-RS-1): the overlay's look, drawn only over the
    ///     band the pull stretches, its far edge on the header's drawn bottom (see the branch).
    static func placement(edge: Edge, style: ZTronRefreshStyle, overlay: Bool, band: Bool = false, refreshing: Bool,
                          dragPosition: CGFloat, pull: CGFloat, length: CGFloat, viewport: CGSize, base: EdgeInsets,
                          header: CGFloat = 0, hold: CGFloat? = nil) -> RefreshPlacement? {
        let p = max(0, pull)
        let L = max(0, length)
        let vertical = edge == .top || edge == .bottom
        let along = vertical ? viewport.height : viewport.width
        let crossStart = vertical ? base.leading : base.top
        let crossEnd = vertical ? viewport.width - base.trailing : viewport.height - base.bottom
        guard crossEnd > crossStart, along > 0, pull.isFinite else { return nil }
        let b: CGFloat
        switch edge {
        case .top: b = base.top + header
        case .bottom: b = base.bottom
        case .leading: b = base.leading
        case .trailing: b = base.trailing
        }
        // The centre of the indicator, its box, the visible part and the outer clip, along d.
        let center: CGFloat
        let opacity: Double
        let box: (CGFloat, CGFloat)
        let visible: (CGFloat, CGFloat)
        let region: (CGFloat, CGFloat)
        if overlay, band {
            // The `.stretch` band `[0, pull]` (S-RS-1, open item 30): the band is the header the pull stretches, its far
            // end the header's drawn bottom, on the content's top. As an overlay it slides in from outside the base with
            // the pull and sits at `[0, L]` once the band is `L` long, now also while refreshing: below that it stays on
            // the band's far end (a refreshing `.system` spinner: centred in the band, R1-RC1-1), so a hold the content is scrolled out of (and a programmatic hold's opening) moves it
            // with the content, clipped to the band, as open item 19 does in the gap. Before, it stayed at `[0, L]` while
            // refreshing whatever the pull and was drawn over the content scrolled under it (seam lab: 168-275 frames).
            // The box and the region are the gap's, so its layer exists off the screen and moves rigidly with the
            // content (open items 18, 19); the same pixels as before under a pull and at the hold's rest (`H ≥ L`).
            guard refreshing || pull > 0 else { return nil }
            let s = pull
            let H = max(0, hold ?? L)
            if style == .system, refreshing || s > 0 {
                // R1-RC1-1: the 20 pt spinner is centred in the band, as in the gap (`s/2`), up to `L` (then `[0, L]`
                // as above: the same place once the band is `L` long, so a refresh triggered by a pull starts there).
                // On the far end a hold shorter than `L/2 + 10` (40 at the default L 60) cut it at the band's start, and
                // one of 20 or less hid it for the whole refresh. Also in its retraction (the leaf's `refreshing`), so
                // the refresh's end moves nothing. Scrolled away it goes on with the content's edge until it sits where
                // the hold rests it (`H − rest` before the edge), then moves rigidly with the content, as the gap's.
                let rest = min(H, L) / 2
                center = s > 0 ? min(s, L) / 2 : s - min(H - rest, -s / 2)
            } else {
                center = min(s, L) - L / 2
            }
            opacity = refreshing ? 1 : Double(L > 0 ? min(1, max(p / L, dragPosition)) : 1)
            box = (s - max(s, L, H), s)
            visible = (0, p)
            region = (0, max(s, along))
        } else if overlay {
            // Floats over the content: slides in from outside the base with the pull, sits at L when refreshing.
            center = -L / 2 + (refreshing ? L : (L > 0 ? L * min(1, max(p / L, dragPosition)) : min(p, L)))
            // To the viewport's far edge, and never shorter than the indicator: a base beyond the viewport (a `.stretch`
            // band below the landscape screen) keeps the indicator, off-screen, where a rotation's interpolation finds it
            // (open item 18). Past the far edge the container's clip bounds the drawing anyway.
            let clipEnd = max(0, along - b, center + L / 2)
            opacity = refreshing ? 1 : Double(L > 0 ? min(1, max(p / L, dragPosition)) : 1)
            guard clipEnd > 0, center + L / 2 > 0, center - L / 2 < clipEnd else { return nil }
            box = (0, clipEnd)
            visible = box
            region = box
        } else {
            // In the gap `[0, pull]`, its far end on the content's edge. Open item 19: while refreshing the box keeps that
            // far edge whatever the pull, also where the content covers the base (a hold scrolled away, S7 in a rotation), so its
            // layer exists and moves rigidly with the content; `region` (from the base on) keeps the drawing to the gap.
            // The box reaches `max(L, hold)` before the content's edge (the whole gap when it is longer): it holds the
            // indicator's part before the edge, and the visible gap of any interpolated frame of an animation that
            // ends at rest (a gap of at most the hold).
            guard refreshing || pull > 0 else { return nil }
            let s = pull
            let H = max(0, hold ?? L)
            switch style {
            case .system:
                // Centred in the gap, as UIRefreshControl. With the gap closed (s <= 0, nothing visible) it keeps
                // going with the content's edge, continuous at 0, until it sits where the hold rests it (H/2 before
                // the edge) and then moves rigidly with the content: a rotation that brings a scrolled-away hold back
                // interpolates it at that place.
                center = s > 0 ? s / 2 : s - min(H, -s) / 2
                opacity = refreshing ? 1 : Double(max(0, min(1, dragPosition)))
            case .default:
                center = s - L / 2                                // glued to the content's edge, following the pull 1:1
                opacity = 1
            }
            box = (s - max(s, L, H), s)
            visible = (0, p)
            region = (0, max(s, along))
        }
        func interval(_ d0: CGFloat, _ d1: CGFloat) -> (CGFloat, CGFloat) {
            switch edge {
            case .top, .leading: return (b + d0, b + d1)
            case .bottom, .trailing: return (along - b - d1, along - b - d0)
            }
        }
        func rect(_ a: (CGFloat, CGFloat)) -> CGRect {
            vertical
                ? CGRect(x: crossStart, y: a.0, width: crossEnd - crossStart, height: a.1 - a.0)
                : CGRect(x: a.0, y: crossStart, width: a.1 - a.0, height: crossEnd - crossStart)
        }
        return RefreshPlacement(frame: rect(interval(center - L / 2, center + L / 2)), clip: rect(interval(visible.0, visible.1)),
                                opacity: opacity, box: rect(interval(box.0, box.1)), region: rect(interval(region.0, region.1)))
    }
}
