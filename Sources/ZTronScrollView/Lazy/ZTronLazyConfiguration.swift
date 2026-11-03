import SwiftUI

/// How the virtualizing lazy containers (``ZTronLazyVStack``, ``ZTronLazyHStack``, ``ZTronLazyVGrid``,
/// ``ZTronLazyHGrid``) estimate and materialize their lines. Set it with ``SwiftUI/View/ztronLazyConfiguration(_:)``.
///
/// Lengths are on the container's main axis in unscaled content points. The window unit `u` is the whole viewport length
/// on that axis divided by the zoom octave (`2^⌊log₂ zoom⌋`), so the materialized window changes about twice per viewport
/// scrolled and never because insets, a header, a refresh hold or a pinch inside one octave change (design M9 §4, A2).
public struct ZTronLazyConfiguration: Equatable, Sendable {
    /// The length of a line nobody has measured yet. `nil`: 44 pt until the first measurements, then the running mean of
    /// the measured lines. A non-positive or non-finite value reads as `nil`.
    public var estimatedLength: CGFloat?
    /// Lines kept materialized beyond each edge of the viewport, in window units. Negative or non-finite reads as 0.
    public var overscan: CGFloat
    /// The window's edges snap to multiples of `bucket` window units. Values below 0.05 or non-finite read as 0.05.
    public var bucket: CGFloat
    /// How often a `scrollTo` to a line that was only estimated refines its destination (design M9 §6). Negative reads
    /// as 0.
    public var maxRetargets: Int

    public init(estimatedLength: CGFloat? = nil, overscan: CGFloat = 1, bucket: CGFloat = 0.5, maxRetargets: Int = 4) {
        self.estimatedLength = estimatedLength
        self.overscan = overscan
        self.bucket = bucket
        self.maxRetargets = maxRetargets
    }

    /// The values the model works with (the normalizations documented on each property).
    var resolvedEstimate: CGFloat? {
        guard let e = estimatedLength, e.isFinite, e > 0 else { return nil }
        return e
    }
    var resolvedOverscan: CGFloat { overscan.isFinite ? max(0, overscan) : 0 }
    var resolvedBucket: CGFloat { bucket.isFinite ? max(0.05, bucket) : 0.05 }
    var resolvedMaxRetargets: Int { max(0, maxRetargets) }
}

struct LazyConfigurationKey: EnvironmentKey {
    static let defaultValue = ZTronLazyConfiguration()
}

extension EnvironmentValues {
    var ztronLazyConfiguration: ZTronLazyConfiguration {
        get { self[LazyConfigurationKey.self] }
        set { self[LazyConfigurationKey.self] = newValue }
    }
}

extension View {
    /// Sets the estimate, overscan and window bucketing of the ``ZTronLazyVStack`` family inside this view.
    public func ztronLazyConfiguration(_ configuration: ZTronLazyConfiguration) -> some View {
        environment(\.ztronLazyConfiguration, configuration)
    }
}
