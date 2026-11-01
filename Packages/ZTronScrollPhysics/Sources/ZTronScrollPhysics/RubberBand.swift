import CoreGraphics
import Foundation

/// UIKit's rubber-band resistance past an edge (SPEC S6 "Rubber band").
///
/// With coefficient `c` and dimension `d` (the viewport length on the axis, `pt`), an overscroll `x` (`pt`, finger
/// travel past the edge) is shown as
///
///     f(x) = (1 − 1 / (|x|·c/d + 1)) · d · sign(x) = x·c·d / (|x|·c + d)
///
/// `f` is odd, strictly increasing, `|f| < d`, and `f′(0) = c`. Its inverse rebuilds the baseline when catching
/// content mid-bounce:
///
///     x = |f|·d / (c·(d − |f|)) · sign(f)
///
/// A free length `L` (an edge with a refresh control, D67) passes the first `L` points through 1:1 and bands the rest:
/// `g(x) = x` for `|x| ≤ L`, `(L + f(|x| − L))·sign(x)` beyond, so `|g| < L + d`. Native measured it with
/// `UIRefreshControl`: `L` = the control's 60 pt (docs/design/PHYSICS-calibration.md, DBG-s11).
///
/// A non-positive or non-finite dimension degrades to a clamp (`f ≡ 0`, the free length too); a non-positive or
/// non-finite coefficient falls back to `0.55`; a negative or non-finite free length is `0`; non-finite inputs return `0`.
public struct RubberBand: Sendable, Equatable {
    /// `c` (dimensionless).
    public var coefficient: CGFloat
    /// `d` in `pt` (viewport length on the axis).
    public var dimension: CGFloat
    /// `L` in `pt`: overscroll shown 1:1 before the band starts.
    public var freeLength: CGFloat

    public init(dimension: CGFloat, coefficient: CGFloat = 0.55, freeLength: CGFloat = 0) {
        self.dimension = dimension.finiteOrZero
        self.coefficient = coefficient.positive(or: 0.55)
        self.freeLength = Swift.max(0, freeLength.finiteOrZero)
    }

    /// `x` within the free length, then `L + f(|x| − L)` with `f(y) = y·c·d / (y·c + d)` in `pt`; the banded part never
    /// reaches `d` (saturates at `d.nextDown`) and the sum never reaches `L + d` (the sum can round up to it when
    /// `d` is tiny next to `L`).
    public func displacement(forOverscroll x: CGFloat) -> CGFloat {
        let d = dimension, c = coefficient.positive(or: 0.55), l = Swift.max(0, freeLength)
        guard d.isFinite, d > 0, x.isFinite, x != 0 else { return 0 }
        if abs(x) <= l { return x }
        let y = abs(x) - l
        let magnitude = y * c * d / (y * c + d)
        return Swift.min(l + Swift.min(magnitude, d.nextDown), (l + d).nextDown) * x.signum
    }

    /// `f` within the free length, then `L + y·d / (c·(d − y))` with `y = |f| − L` first clamped to `d·(1 − 1e-6)`
    /// (asymptote guard), in `pt`.
    public func overscroll(forDisplacement f: CGFloat) -> CGFloat {
        let d = dimension, c = coefficient.positive(or: 0.55), l = Swift.max(0, freeLength)
        guard d.isFinite, d > 0, f.isFinite, f != 0 else { return 0 }
        if abs(f) <= l { return f }
        let magnitude = Swift.min(abs(f) - l, d * (1 - 1e-6))
        return (l + magnitude * d / (c * (d - magnitude))) * f.signum
    }
}
