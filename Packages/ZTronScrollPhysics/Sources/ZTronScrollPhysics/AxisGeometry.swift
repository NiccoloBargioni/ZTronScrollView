import CoreGraphics
import Foundation

/// Content insets on one axis, in `pt` (`adjustedContentInset` = `contentInset` + safe area, SPEC S6 "Geometry").
public struct AxisInsets: Sendable, Equatable {
    /// Leading (top / left) inset in `pt`.
    public var start: CGFloat
    /// Trailing (bottom / right) inset in `pt`.
    public var end: CGFloat

    /// Non-finite insets become `0`.
    public init(start: CGFloat = 0, end: CGFloat = 0) {
        self.start = start.finiteOrZero
        self.end = end.finiteOrZero
    }

    public static let zero = AxisInsets()

    /// `start + end` in `pt`.
    public var total: CGFloat { start + end }
}

/// Scrollable offset range on one axis (SPEC S6 "Geometry"):
///
///     min = −insets.start
///     max = max(min, contentLength + insets.end − viewportLength)
///
/// `contentLength` is the zoomed length (`unscaled × zoomScale`), all in `pt`.
public struct AxisBounds: Sendable, Equatable {
    /// Lowest offset in `pt`.
    public var min: CGFloat
    /// Highest offset in `pt`; never below ``min``.
    public var max: CGFloat

    /// Bounds from geometry. Non-finite or negative lengths are treated as `0`.
    public init(contentLength: CGFloat, viewportLength: CGFloat, insets: AxisInsets) {
        let content = Swift.max(0, contentLength.finiteOrZero)
        let viewport = Swift.max(0, viewportLength.finiteOrZero)
        let lower = -insets.start.finiteOrZero
        min = lower
        max = Swift.max(lower, content + insets.end.finiteOrZero - viewport)
    }

    /// Explicit bounds; non-finite values become `0` and `max` is raised to `min` when smaller.
    public init(min: CGFloat, max: CGFloat) {
        let lower = min.finiteOrZero
        self.min = lower
        self.max = Swift.max(lower, max.finiteOrZero)
    }

    /// True when `max > min` (there is room to scroll).
    public var isScrollable: Bool { max > min }

    /// `x` clamped into `[min, max]`; `NaN` maps to `min`.
    public func clamped(_ x: CGFloat) -> CGFloat {
        clamp(x, to: min...Swift.max(min, max))
    }

    /// Signed overscroll in `pt`: `0` inside, `x − min < 0` before `min`, `x − max > 0` past `max`
    /// (`NaN` → `0`).
    public func overscroll(of x: CGFloat) -> CGFloat {
        if x < min { return x - min }
        if x > max { return x - max }
        return 0
    }

    /// The edge closest to `x` (`min` on ties): the edge it is beyond when out of bounds.
    public func nearestEdge(to x: CGFloat) -> CGFloat {
        guard !x.isNaN else { return min }
        return x - min <= max - x ? min : max
    }
}

/// A minimum end bound on one axis (D100, a scaling header's collapse travel over content that fits, SPEC S10
/// "Collapsing over content that fits"): the range's `max` is at least
///
///     origin + length + freeShare · free(s)
///
/// where `free(s) = max(0, viewport − insets.total − content·s)` is the slack ``AxisGeometry/alignmentPadding(at:)``
/// shares out. `origin` is in offset space (`hold.end − base` for a header), `length` the travel's fixed part (the band)
/// and `freeShare` the share of the slack the travel adds (the D75 lift, `liftY`). It never moves `min`, placement or
/// the alignment padding.
public struct AxisReach: Sendable, Equatable {
    /// Offset the travel starts from, in `pt`.
    public var origin: CGFloat
    /// The travel's fixed part, in `pt` (never negative).
    public var length: CGFloat
    /// Share of the free length the travel adds (`0` none, `1` all of it).
    public var freeShare: CGFloat

    /// Non-finite values become `0`; a negative `length` becomes `0`.
    public init(origin: CGFloat, length: CGFloat, freeShare: CGFloat = 0) {
        self.origin = origin.finiteOrZero
        self.length = Swift.max(0, length.finiteOrZero)
        self.freeShare = freeShare.finiteOrZero
    }

    /// The bound for a free length `free` (`pt`, non-finite or negative → `0`).
    public func end(free: CGFloat) -> CGFloat {
        origin + length + freeShare * Swift.max(0, free.finiteOrZero)
    }
}

/// Everything the solvers need for one axis.
public struct AxisGeometry: Sendable, Equatable {
    /// Viewport length in `pt`.
    public var viewportLength: CGFloat
    /// Content length at zoom scale 1, in `pt`.
    public var unscaledContentLength: CGFloat
    /// Adjusted content insets.
    public var insets: AxisInsets
    /// Placement of content that fits: `0` leading, `0.5` center, `1` trailing (a `UnitPoint` component).
    public var alignment: CGFloat
    /// A minimum end bound (D100), `nil` for none: ``bounds(at:)`` then equals ``contentBounds(at:)`` bit for bit.
    public var reach: AxisReach?

    /// Non-finite or negative lengths become `0`; non-finite alignment becomes `0`.
    public init(viewportLength: CGFloat, unscaledContentLength: CGFloat, insets: AxisInsets = .zero,
                alignment: CGFloat = 0, reach: AxisReach? = nil) {
        self.viewportLength = Swift.max(0, viewportLength.finiteOrZero)
        self.unscaledContentLength = Swift.max(0, unscaledContentLength.finiteOrZero)
        self.insets = insets
        self.alignment = alignment.finiteOrZero
        self.reach = reach
    }

    /// Zoomed content length `unscaled × scale` in `pt` (non-finite or non-positive scale → `1`).
    public func contentLength(at scale: CGFloat) -> CGFloat {
        unscaledContentLength * scale.positive(or: 1)
    }

    /// Offset bounds at `scale`: ``contentBounds(at:)`` with `max` raised to the ``reach`` (D100) when there is one.
    public func bounds(at scale: CGFloat) -> AxisBounds {
        let content = contentBounds(at: scale)
        guard let reach else { return content }
        return AxisBounds(min: content.min, max: Swift.max(content.max, reach.end(free: freeLength(at: scale))))
    }

    /// The content's own offset bounds at `scale` (SPEC S6 "Geometry"), ignoring ``reach``.
    public func contentBounds(at scale: CGFloat) -> AxisBounds {
        AxisBounds(contentLength: contentLength(at: scale), viewportLength: viewportLength, insets: insets)
    }

    /// Free length in `pt` when the content fits: `max(0, viewport − insets.total − content·s)` (`0` when it overflows).
    public func freeLength(at scale: CGFloat) -> CGFloat {
        Swift.max(0, viewportLength - insets.total - contentLength(at: scale))
    }

    /// Alignment padding in `pt` when the content fits:
    /// `max(0, viewport − insets.total − content·s) × alignment` (`0` when the content overflows). Never reads ``reach``.
    public func alignmentPadding(at scale: CGFloat) -> CGFloat {
        let free = viewportLength - insets.total - contentLength(at: scale)
        return Swift.max(0, free) * alignment
    }

    /// Center of the visible (inset-adjusted) area in viewport coordinates:
    /// `insets.start + (viewport − insets.total) / 2`.
    public var visibleCenter: CGFloat {
        insets.start + (viewportLength - insets.total) / 2
    }

    /// Inset-adjusted viewport length `max(0, viewport − insets.total)` in `pt`.
    public var adjustedViewportLength: CGFloat {
        Swift.max(0, viewportLength - insets.total)
    }
}
