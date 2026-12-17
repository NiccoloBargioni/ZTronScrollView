import SwiftUI
import ZTronScrollPhysics
import ScrollArbitration

/// Twin of SwiftUI's `ScrollBounceBehavior` (16.4); SwiftUI's own value cannot be read back without reflection, so
/// the library carries its own (see BounceBehavior's note).
public enum ZTronScrollBounceBehavior: Sendable, Equatable {
    case automatic, always, basedOnSize

    var physics: BounceBehavior {
        switch self {
        case .automatic: return .automatic
        case .always: return .always
        case .basedOnSize: return .basedOnSize
        }
    }
}

private struct ScrollEnabledKey: EnvironmentKey { static let defaultValue = true }
private struct BounceXKey: EnvironmentKey { static let defaultValue = ZTronScrollBounceBehavior.automatic }
private struct BounceYKey: EnvironmentKey { static let defaultValue = ZTronScrollBounceBehavior.automatic }

struct DoubleTapZoom: Equatable {
    var scale: ZTronZoomScale?
}
private struct DoubleTapKey: EnvironmentKey { static let defaultValue: DoubleTapZoom? = nil }
private struct ZoomLimitsKey: EnvironmentKey { static let defaultValue: ZoomLimits? = nil }

extension EnvironmentValues {
    var ztronDoubleTapZoom: DoubleTapZoom? {
        get { self[DoubleTapKey.self] }
        set { self[DoubleTapKey.self] = newValue }
    }
    var ztronZoomLimits: ZoomLimits? {
        get { self[ZoomLimitsKey.self] }
        set { self[ZoomLimitsKey.self] = newValue }
    }
    var ztronScrollIsEnabled: Bool {
        get { self[ScrollEnabledKey.self] }
        set { self[ScrollEnabledKey.self] = newValue }
    }
    var ztronHorizontalBounce: ZTronScrollBounceBehavior {
        get { self[BounceXKey.self] }
        set { self[BounceXKey.self] = newValue }
    }
    var ztronVerticalBounce: ZTronScrollBounceBehavior {
        get { self[BounceYKey.self] }
        set { self[BounceYKey.self] = newValue }
    }
}

extension ZTronZoomScale {
    var bound: ZoomBound {
        switch self {
        case let .absolute(v): return .absolute(v)
        case .fit: return .fit
        case .fill: return .fill
        }
    }
}

extension View {
    /// Environment twin of `ZTronScrollView.zoomRange(min:max:)` (the member wins when both are set).
    public func ztronScrollZoomRange(min: ZTronZoomScale, max: ZTronZoomScale) -> some View {
        environment(\.ztronZoomLimits, ZoomLimits(min: min.bound, max: max.bound))
    }

    /// Environment twin of `ZTronScrollView.doubleTapToZoom(_:scale:)`.
    public func ztronScrollDoubleTapToZoom(_ enabled: Bool = true, scale: ZTronZoomScale? = nil) -> some View {
        environment(\.ztronDoubleTapZoom, enabled ? DoubleTapZoom(scale: scale) : nil)
    }

    /// `scrollDisabled(_:)` for ZTronScrollView on iOS 15+: writes our key and, when available, SwiftUI's.
    @ViewBuilder
    public func ztronScrollDisabled(_ disabled: Bool) -> some View {
        if #available(iOS 16, *) {
            self.environment(\.ztronScrollIsEnabled, !disabled).scrollDisabled(disabled)
        } else {
            self.environment(\.ztronScrollIsEnabled, !disabled)
        }
    }

    /// `scrollBounceBehavior(_:axes:)` for ZTronScrollView on iOS 15+.
    public func ztronScrollBounceBehavior(_ behavior: ZTronScrollBounceBehavior, axes: Axis.Set = [.horizontal, .vertical])
        -> some View {
        transformEnvironment(\.self) { env in
            if axes.contains(.horizontal) { env.ztronHorizontalBounce = behavior }
            if axes.contains(.vertical) { env.ztronVerticalBounce = behavior }
        }
    }
}

/// Reads SwiftUI's `isScrollEnabled` (16+, what `scrollDisabled(_:)` writes) and hands it to `sink`, without making the
/// adapter's availability conditional. A leaf `View` in a background, never a `ViewModifier` whose body returns its
/// content: that body was never evaluated (measured on iOS 27.0 and 17.5, DBG-s3; presumably nothing reads the output of
/// a bare `_ViewModifier_Content`), so `scrollDisabled(_:)` never reached the pan. Only this leaf re-evaluates when the
/// value changes; content bodies are not touched.
@available(iOS 16, *)
struct NativeScrollEnabledReader: View {
    let sink: (Bool) -> Void
    @Environment(\.isScrollEnabled) private var enabled
    var body: some View {
        sink(enabled)
        return Color.clear.frame(width: 0, height: 0).allowsHitTesting(false)
    }
}

// MARK: - Nested scroll policy (docs/design/NESTED-arbitration.md §3, resolutions R1–R7)

/// Which side of a nested pair follows a shared drag (the answer of a ``ZTronNestedScrollPolicy/custom(_:)`` policy).
public enum ZTronNestedScrollOwner: Sendable, Hashable {
    /// The inner `ZTronScrollView` (the one the drag started on) pans; its container ignores the sequence.
    case inner
    /// The container pans (pages); the inner ignores the sequence.
    case outer
}

/// What a ``ZTronNestedScrollPolicy/custom(_:)`` policy sees. Built cold inside the decision, in the drag handler,
/// never in a body: `geometry` is a non-tracked snapshot (reading it records no Observation access).
///
/// `fingerDirection` is ScrollArbitration's `FingerDirection` (the frozen 1.0.0 contract, S16); the library does not
/// re-export that module, so a client that names the type (or its cases outside a switch over this value) adds
/// `import ScrollArbitration`. The memberwise initializer is public so clients can unit-test their `.custom` closures.
@MainActor
public struct ZTronNestedScrollContext {
    /// The inner view's geometry at the decision: `contentOffset`, `zoomScale`, `visibleRect`, …
    public let geometry: ZTronScrollGeometry
    /// The inner view's resolved minimum zoom scale.
    public let minimumZoomScale: CGFloat
    /// The finger's direction along the container's paging axis (screen space); `ScrollArbitration.FingerDirection`.
    public let fingerDirection: FingerDirection
    /// What ``ZTronNestedScrollPolicy/innerWhileScrollable`` would answer: the inner can move with the finger on
    /// the paging axis without rubber-banding.
    public let canFollow: Bool

    public init(geometry: ZTronScrollGeometry, minimumZoomScale: CGFloat, fingerDirection: FingerDirection,
                canFollow: Bool) {
        self.geometry = geometry
        self.minimumZoomScale = minimumZoomScale
        self.fingerDirection = fingerDirection
        self.canFollow = canFollow
    }
}

/// How a `ZTronScrollView` yields a drag to the `ZTronScrollView` (or ScrollArbitration container) that holds it.
///
/// Rules 1–4 of the S16 contract (off-axis swipes and pinches stay inside; a moving side keeps its catch) always
/// run; the policy only replaces rule 5, "the inner can follow the finger on the paging axis". Declared on the inner
/// (`ZTronScrollView.nestedScrollPolicy(_:)`) or propagated by the environment (`View.ztronNestedScrollPolicy(_:)`);
/// the member wins. The default is ``automatic``.
public struct ZTronNestedScrollPolicy: Sendable {
    enum Kind: Sendable {
        case innerWhileScrollable, innerWhenZoomed, inner, outer, independent
        case custom(@MainActor @Sendable (ZTronNestedScrollContext) -> ZTronNestedScrollOwner)
    }
    let kind: Kind

    /// ``innerWhileScrollable``: UIScrollView parity.
    public static let automatic = ZTronNestedScrollPolicy(kind: .innerWhileScrollable)
    /// The inner follows while it can scroll in the finger's direction; the container takes the swipe at an edge
    /// (even while zoomed) and when the content fits.
    public static let innerWhileScrollable = ZTronNestedScrollPolicy(kind: .innerWhileScrollable)
    /// The inner follows iff `zoomScale > minimumZoomScale` (it rubber-bands at its edge while zoomed); at the
    /// minimum zoom the container takes every on-axis swipe.
    public static let innerWhenZoomed = ZTronNestedScrollPolicy(kind: .innerWhenZoomed)
    /// The container never takes a drag that starts on this view.
    public static let inner = ZTronNestedScrollPolicy(kind: .inner)
    /// This view never pans a shared on-axis drag (off-axis swipes and pinches stay here).
    public static let outer = ZTronNestedScrollPolicy(kind: .outer)
    /// No arbitration with the nested container (the `ZTronScrollView` that holds this view): both follow the drag,
    /// as standalone scrollers would. An external ScrollArbitration container (a ZTronPages pager) is still joined,
    /// with ``innerWhileScrollable``'s answer.
    public static let independent = ZTronNestedScrollPolicy(kind: .independent)
    /// Decides from a non-tracked ``ZTronNestedScrollContext`` at the swipe's hysteresis.
    public static func custom(_ decide: @escaping @MainActor @Sendable (ZTronNestedScrollContext) -> ZTronNestedScrollOwner)
        -> ZTronNestedScrollPolicy {
        ZTronNestedScrollPolicy(kind: .custom(decide))
    }

    var isIndependent: Bool {
        if case .independent = kind { return true }
        return false
    }

    /// Whether this view registers with `arbiter`: always with an external one; with the nested container of an
    /// outer `ZTronScrollView` unless ``independent``.
    func joins(_ arbiter: any ScrollArbiter) -> Bool {
        !(isIndependent && arbiter is NestedScrollArbiter)
    }
}

private struct NestedScrollPolicyKey: EnvironmentKey { static let defaultValue = ZTronNestedScrollPolicy.automatic }

extension EnvironmentValues {
    var ztronNestedScrollPolicy: ZTronNestedScrollPolicy {
        get { self[NestedScrollPolicyKey.self] }
        set { self[NestedScrollPolicyKey.self] = newValue }
    }
}

extension View {
    /// Environment twin of `ZTronScrollView.nestedScrollPolicy(_:)` (the member wins when both are set). Propagates:
    /// placed on a container's content it applies to every `ZTronScrollView` inside.
    public func ztronNestedScrollPolicy(_ policy: ZTronNestedScrollPolicy) -> some View {
        environment(\.ztronNestedScrollPolicy, policy)
    }
}

private struct YieldsToSheetKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    /// `View.ztronScrollYieldsToSheet(_:)`; read by the gesture adapters only (SPEC S12 "Inside a bottom sheet").
    var ztronYieldsToSheet: Bool {
        get { self[YieldsToSheetKey.self] }
        set { self[YieldsToSheetKey.self] = newValue }
    }
}

extension View {
    /// Lets an enclosing bottom sheet (`.sheet` with detents) take every drag that starts on a `ZTronScrollView`
    /// inside this view. While `true` the scroll view is inert to drags: its pan, touch observer, pinch and double tap are
    /// attached with `GestureMask.subviews`, so the sheet sees the touch, and Buttons / controls in the content keep
    /// working. `ztronScrollYieldsToSheet(detent != .large)` reproduces `presentationContentInteraction(.resizes)`
    /// (an upward drag at a smaller detent expands the sheet first; the content scrolls once the sheet is large);
    /// never calling it behaves like `.scrolls`. Environment-backed and propagating (no member twin: SwiftUI has no
    /// counterpart). Flipping it re-evaluates the gesture attachment only, never the content; a drag or pinch in flight
    /// ends like a cancelled touch, and a deceleration keeps settling (nothing can catch it while inert).
    public func ztronScrollYieldsToSheet(_ yields: Bool = true) -> some View {
        environment(\.ztronYieldsToSheet, yields)
    }
}

private struct HeaderSwallowsSheetDragKey: EnvironmentKey { static let defaultValue = true }

extension EnvironmentValues {
    /// `View.ztronScrollHeaderSwallowsSheetDrag(_:)`; read by the sheet drag source only (D94).
    var ztronHeaderSwallowsSheetDrag: Bool {
        get { self[HeaderSwallowsSheetDragKey.self] }
        set { self[HeaderSwallowsSheetDragKey.self] = newValue }
    }
}

extension View {
    /// Inside a sheet, decides who takes a drag that starts on a `ZTronScrollView` with a scaling header
    /// (`withScalingHeader`). `true` (the default): the header does, the same way on every iOS version. A pull past the top
    /// grows the header (`.stretch`) or opens the gap above the content (`.preserve`) as outside a sheet, and a drag that
    /// starts on the content never moves, expands or dismisses the sheet; the grabber and the sheet's own areas still do.
    /// `false`: the sheet does, as with SwiftUI's `ScrollView`. At the top a pull down moves or dismisses the sheet, and at
    /// a smaller detent a push up expands it first. Applies where the sheet drag source runs (D87: every `ZTronScrollView`
    /// in a sheet, unless `ztronScrollUIKitPan(_:)` leaves `.inSheet` out). It is ignored by a view without a scaling
    /// header, by one whose vertical axis does not bounce, and by one with a refresher, whose control owns the pull.
    /// `ztronScrollYieldsToSheet(true)` wins over it. Environment-backed and propagating, read once per view when it
    /// enters a sheet.
    public func ztronScrollHeaderSwallowsSheetDrag(_ swallows: Bool = true) -> some View {
        environment(\.ztronHeaderSwallowsSheetDrag, swallows)
    }
}

/// `View.ztronScrollPickersAbsorbDrags(_:)`'s three states (PICKER-s4 S1, design docs/design/PICKER-default-on.md §4): no
/// modifier on the way up (`.unset`), `true` (`.on`), `false` (`.off`). `PickerProbeMode.resolve` turns it into what a view does.
enum PickerAbsorbSetting: Equatable, Sendable {
    case unset, on, off
}

private struct PickersAbsorbDragsKey: EnvironmentKey { static let defaultValue = PickerAbsorbSetting.unset }

extension EnvironmentValues {
    /// `View.ztronScrollPickersAbsorbDrags(_:)`; read by the pan adapter only (spike PICKER-s1, D84; three states since PICKER-s4 S1).
    var ztronPickersAbsorbDrags: PickerAbsorbSetting {
        get { self[PickersAbsorbDragsKey.self] }
        set { self[PickersAbsorbDragsKey.self] = newValue }
    }
}

extension View {
    /// Lets a wheel picker (`Picker` with `.wheel`, `DatePicker` with `.wheel`) inside a `ZTronScrollView` in this view
    /// keep a drag that starts on it, as in a native `ScrollView`: the wheel turns and the scroll view stays put. A drag
    /// within 45° of the horizontal still scrolls a horizontal view or pager; Buttons, sliders and other controls are
    /// unaffected. While `true` each window has one passive recognizer (UIKit, scoped to `Gesture/UIKit/`), shared by
    /// every such scroll view in it, that only reads where a touch sequence begins; `false` installs nothing on iOS 17+.
    /// The setting has three states: unset (no modifier above the view, the default), `true` and `false`; the nearest
    /// modifier wins. Unset behaves as `false`; an explicit value always keeps its own meaning, whatever the unset state does.
    /// Switching it at run time changes only what the scroll view installs: the content keeps its state and its bodies.
    /// Environment-backed and propagating. Apply it at or above the outermost `ZTronScrollView`: on iOS 17+ a nested
    /// view that has it, under an outermost view that does not, behaves as off where its window cannot be told without a
    /// UIKit view (a nested view never builds one). SPEC S2 / S12 amendment 2026-11-08 (D88).
    public func ztronScrollPickersAbsorbDrags(_ absorbs: Bool = true) -> some View {
        environment(\.ztronPickersAbsorbDrags, absorbs ? .on : .off)
    }
}
