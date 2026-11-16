import SwiftUI

/// What `withScalingHeader` stores on the view value (`ScrollViewConfig.header`, cold, held by a `HeaderSpecBox`). The
/// builder is type-erased: the erased type is fixed at the call site, so the header's identity and `@State` survive every
/// update, and the member can return `Self`. `==` compares the value fields only (a new builder closure is always
/// applied, R7).
struct HeaderSpec {
    var size: ZTronHeaderSize
    /// The `pull:` reaction (the former `scalingBehavior:`).
    var behavior: ZTronHeaderScalingBehavior
    /// D68: the `collapse:` reaction (with its `.slideBehind` backdrop).
    var collapse: ZTronHeaderCollapseBehavior = .compress
    var snap: ZTronHeaderSnap
    var fade: ZTronHeaderFade?
    var background: ZTronHeaderBackground?
    var overflow: ZTronHeaderOverflow = .uncapped
    /// D75, `fittingContent:`: where content that fits sits relative to the header (in `HeaderSizing`: a change runs
    /// `headerSpecChanged()`, which publishes the content's alignment, `ZTronScrollState.alignmentChanged()`).
    var fitting: ZTronHeaderFittingContent = .topAligned
    /// D100, `fittingScroll:` (in `HeaderSizing`, carried into `HeaderMetrics.fittingScroll`: a cold spec change).
    var fittingScroll: ZTronHeaderFittingScroll = .bounce
    /// D76, `stretchContent:`: render-only (not in `HeaderSizing`): a change runs no `headerSpecChanged()` and leaves the
    /// metrics alone; it reaches the frame leaf through the host's body (one cold run, like a `fade:` change).
    var stretchContent: ZTronHeaderStretchContent = .keepTextMagnified
    var builder: (ZTronHeaderProxy) -> AnyView

    /// The state's cold values with the resolved pull behavior (D65: the member, else the environment, else `.openGap`;
    /// resolved by the container, which reads both).
    func sizing(pull: ZTronHeaderPullBehavior) -> HeaderSizing {
        HeaderSizing(size: size, behavior: behavior, collapse: collapse, snap: snap, overflow: overflow, pull: pull,
                     fitting: fitting, fittingScroll: fittingScroll)
    }
}

/// The installed spec behind one immutable reference (`ScrollViewConfig.headerBox`): what the container hands its header
/// slots (`HeaderOverlay`, `HeaderHost`). A container evaluation that is not a parent rebuild (an environment change: the
/// size classes of a rotation re-evaluate the container) hands them the very same pointer, so they compare equal in every
/// SwiftUI comparison, the byte compare of a type SwiftUI has only just met included (D43). The spec inline (a closure,
/// enums with payloads, inner padding) compared unequal there: the slot's body ran again and with it the user's builder
/// (ShortCollapseUITests T10 on 27.0 forced, a rotation while collapsed: `header.builder` 1 in 2 of 8 runs). A
/// `withScalingHeader` call, in the parent's body, makes a new one: a parent rebuild still applies its new builder (R7).
final class HeaderSpecBox {
    let spec: HeaderSpec

    init(_ spec: HeaderSpec) { self.spec = spec }
}

/// The cold values the state needs to resolve and snap the header (`ZTronScrollState.headerSpec`).
struct HeaderSizing: Equatable {
    var size: ZTronHeaderSize
    var behavior: ZTronHeaderScalingBehavior
    /// D68: the collapse mode (carried into `HeaderMetrics.collapse`); a change (the backdrop's too) is a cold spec change.
    var collapse: ZTronHeaderCollapseBehavior = .compress
    var snap: ZTronHeaderSnap
    var overflow: ZTronHeaderOverflow = .uncapped
    /// D65: where a `.preserve` header's pull gap opens (carried into `HeaderMetrics.pull`). A change is a cold spec change
    /// (`headerSpecChanged()`), like a behavior change.
    var pull: ZTronHeaderPullBehavior = .openGap
    /// D75: where content that fits sits (`ZTronScrollState.resolvedAlignment()`); a change is a cold spec change.
    var fitting: ZTronHeaderFittingContent = .topAligned
    /// D100: carried into `HeaderMetrics.fittingScroll` (the range's reach, the release rule); a cold spec change.
    var fittingScroll: ZTronHeaderFittingScroll = .bounce

    /// `HeaderMath.metrics` plus its DEBUG warnings (cold: the state's commits, never the layout path); `nil` while the
    /// width is unknown or `.fit` unmeasured.
    @MainActor func resolve(width: CGFloat, natural: CGFloat?, vertical: Bool, containerHeight: CGFloat) -> HeaderMetrics? {
        let metrics = HeaderMath.metrics(size: size, width: width, natural: natural, behavior: behavior,
                                         collapse: collapse.kind, pull: pull, vertical: vertical,
                                         containerHeight: containerHeight, overflow: overflow,
                                         fittingScroll: fittingScroll)
        #if DEBUG
        if let warning = HeaderMath.warning(size: size, width: width, natural: natural, containerHeight: containerHeight,
                                            overflow: overflow, collapse: collapse.kind) {
            HeaderDiagnostics.note(warning)
        }
        if let requested = collapse.requestedParallax, let k = collapse.parallax {
            HeaderDiagnostics.note("withScalingHeader: .slideBehind(parallax: \(requested)) is outside 0…1, read as \(k)")
        }
        if metrics != nil, behavior == .stretch, !vertical {
            HeaderDiagnostics.note("withScalingHeader: .stretch is inert on a scroll view without the vertical axis (a fixed banner)")
        }
        if let metrics, fittingScroll.collapses, !vertical || metrics.band <= 0 {
            HeaderDiagnostics.note(vertical
                ? "withScalingHeader: fittingScroll: .collapse is inert on a header without a collapse band (min >= max)"
                : "withScalingHeader: fittingScroll: .collapse is inert on a scroll view without the vertical axis (a fixed banner)")
        }
        #endif
        return metrics
    }
}

#if DEBUG
/// DEBUG notes of the scaling header (degenerate sizes, inert `.stretch`): one `NSLog` line per distinct message per
/// process, also counted (`header.note`) and kept (`ZTronRenderCounters.notes["header.note"]`) for the tests.
@MainActor
enum HeaderDiagnostics {
    private static var seen = Set<String>()

    static func note(_ message: String) {
        ZTronRenderCounters.increment("header.note")
        ZTronRenderCounters.notes["header.note"] = message
        guard seen.insert(message).inserted, seen.count <= 64 else { return }
        NSLog("[ZTronScrollView] %@", message)
    }
}
#endif
