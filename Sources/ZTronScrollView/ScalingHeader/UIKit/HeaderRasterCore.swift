import CoreGraphics

// D76 (the crisp magnified header, SPEC S2's second scoped UIKit exception): the pure arithmetic of the raster engine. No
// UIKit import: the engine (`HeaderRasterEngine.swift`) reads the layers and applies these numbers.

/// The raster density rules, as pure functions (SPEC S14 section 3, header raster core).
enum HeaderRasterMath {
    /// A header counts as magnified above this drawn scale (`s > 1 + 1e-5`); below it nothing is raised.
    static let magnifiedThreshold: CGFloat = 1.000_01
    /// `isOneToOne`: the store's density against the layer's on-screen scale, both axes within this fraction.
    static let oneToOneTolerance: CGFloat = 0.01
    /// The tie bias applies when the layer's sub-pixel phase is within this many pixels of a half-pixel sampling tie.
    static let tieWindow: CGFloat = 0.05
    /// The tie bias: a quarter pixel, in store pixels.
    static let tieShift: CGFloat = 0.25

    /// The density factor for the drawn scale `s`: `s` while magnified, exactly 1 otherwise (at rest, collapsed, non-finite).
    static func factor(_ s: CGFloat) -> CGFloat {
        guard s.isFinite, s > magnifiedThreshold else { return 1 }
        return s
    }

    /// Whether a store of `density` pixels per point maps 1:1 onto the screen for a layer drawn at `onScreenX` / `onScreenY`
    /// physical pixels per point. A rotation or an extra user scale fails it.
    static func isOneToOne(onScreenX: CGFloat, onScreenY: CGFloat, density: CGFloat) -> Bool {
        abs(onScreenX / density - 1) < oneToOneTolerance && abs(onScreenY / density - 1) < oneToOneTolerance
    }

    /// The tie bias for an on-screen origin coordinate in physical pixels: a quarter pixel when its fractional part is within
    /// `tieWindow` of one half (nearest sampling would round a tie either way), else 0.
    static func tieBias(originPx: CGFloat) -> CGFloat {
        let phase = originPx - originPx.rounded(.down)
        return abs(phase - 0.5) < tieWindow ? tieShift : 0
    }

    /// The `contentsRect` of a 1:1 store: the tie bias in store pixels over the store's size in pixels. A layer that reports
    /// `contentsAreFlipped` takes the y shift with the opposite sign (measured on 27.0: its unit space is inverted in y).
    static func contentsRect(originPx: CGPoint, sizePx: CGSize, flipped: Bool) -> CGRect {
        CGRect(x: tieBias(originPx: originPx.x) / sizePx.width,
               y: (flipped ? -1 : 1) * tieBias(originPx: originPx.y) / sizePx.height, width: 1, height: 1)
    }

    /// The store's size in pixels for a layer of `size` points at `density` (at least 1 pixel per axis).
    static func storePixels(size: CGSize, density: CGFloat) -> CGSize {
        CGSize(width: max(1, (size.width * density).rounded(.up)), height: max(1, (size.height * density).rounded(.up)))
    }
}
