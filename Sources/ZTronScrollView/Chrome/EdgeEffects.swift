import SwiftUI

// Scroll edge effects (SPEC S8, design M8-chrome §7; M8-5). On iOS 26+ a native `ScrollView` blurs the content that scrolls
// under the safe area at each edge (UIKit's scroll pocket: a variable blur over the inset region + 40 pt, shown once the
// content passes under the bars, measured). The look is a private UIKit filter, so instead of imitating it the container
// lays a MIRROR over its viewport: an empty, disabled, hit-test-transparent `UIScrollView` (the one scoped UIKit file
// `Chrome/UIKit/EdgePocketMirror.swift`, option (c), user 2026-11-09) whose offset follows ours near each edge (clamped,
// so it moves only while the content is within reach of an edge). UIKit draws its own pocket over our content. A native
// SwiftUI mirror was measured equal too, but the native scroll observers written above the container observed it. The
// styles reach the mirror through the member or the twin (a native `scrollEdgeEffectStyle` above the container cannot be
// read, as for every chrome modifier). Below iOS 26 there is no native effect (`.automatic` draws nothing, as the OS of that
// era); an explicit `.soft` / `.hard` is emulated with a material over the inset region.

/// Mirrors SwiftUI's `ScrollEdgeEffectStyle` (iOS 26).
public enum ZTronScrollEdgeEffectStyle: Sendable, Equatable {
    case automatic, soft, hard
}

/// One optional value per edge (`nil`: the layer says nothing about the edge).
struct EdgeSlots<Value: Equatable>: Equatable {
    var top: Value?
    var leading: Value?
    var bottom: Value?
    var trailing: Value?

    /// Writes `value` on `edges`; `overwrite: false` keeps an edge already set (the member's first call wins).
    mutating func set(_ value: Value, for edges: Edge.Set, overwrite: Bool) {
        if edges.contains(.top), overwrite || top == nil { top = value }
        if edges.contains(.leading), overwrite || leading == nil { leading = value }
        if edges.contains(.bottom), overwrite || bottom == nil { bottom = value }
        if edges.contains(.trailing), overwrite || trailing == nil { trailing = value }
    }

    func over(_ outer: EdgeSlots) -> EdgeSlots {
        EdgeSlots(top: top ?? outer.top, leading: leading ?? outer.leading, bottom: bottom ?? outer.bottom,
                  trailing: trailing ?? outer.trailing)
    }

    subscript(edge: Edge) -> Value? {
        switch edge {
        case .top: return top
        case .leading: return leading
        case .bottom: return bottom
        case .trailing: return trailing
        }
    }

    var isEmpty: Bool { top == nil && leading == nil && bottom == nil && trailing == nil }
}

extension ZTronScrollView {
    /// SwiftUI's `scrollEdgeEffectStyle(_:for:)` for this view (`nil` = `.automatic`). The inner (first) call wins per edge.
    public func scrollEdgeEffectStyle(_ style: ZTronScrollEdgeEffectStyle?, for edges: Edge.Set) -> Self {
        var copy = self
        copy.chrome.edgeEffectStyle.set(style ?? .automatic, for: edges, overwrite: false)
        return copy
    }

    /// SwiftUI's `scrollEdgeEffectHidden(_:for:)` for this view. The inner (first) call wins per edge.
    public func scrollEdgeEffectHidden(_ hidden: Bool = true, for edges: Edge.Set = .all) -> Self {
        var copy = self
        copy.chrome.edgeEffectHidden.set(hidden, for: edges, overwrite: false)
        return copy
    }
}

extension View {
    /// Environment twin of `ZTronScrollView.scrollEdgeEffectStyle(_:for:)`: reaches every `ZTronScrollView` below and applies
    /// SwiftUI's `scrollEdgeEffectStyle(_:for:)` on iOS 26+.
    @ViewBuilder
    public func ztronScrollEdgeEffectStyle(_ style: ZTronScrollEdgeEffectStyle?, for edges: Edge.Set) -> some View {
        let overlaid = transformEnvironment(\.ztronChromeConfig) { $0.edgeEffectStyle.set(style ?? .automatic, for: edges, overwrite: true) }
        if #available(iOS 26, *) {
            overlaid.scrollEdgeEffectStyle(style?.native, for: edges)
        } else {
            overlaid
        }
    }

    /// Environment twin of `ZTronScrollView.scrollEdgeEffectHidden(_:for:)`: reaches every `ZTronScrollView` below and
    /// applies SwiftUI's `scrollEdgeEffectHidden(_:for:)` on iOS 26+.
    @ViewBuilder
    public func ztronScrollEdgeEffectHidden(_ hidden: Bool = true, for edges: Edge.Set = .all) -> some View {
        let overlaid = transformEnvironment(\.ztronChromeConfig) { $0.edgeEffectHidden.set(hidden, for: edges, overwrite: true) }
        if #available(iOS 26, *) {
            overlaid.scrollEdgeEffectHidden(hidden, for: edges)
        } else {
            overlaid
        }
    }

    /// SwiftUI's `safeAreaBar(edge:alignment:spacing:content:)` on iOS 26+ (a safe-area inset whose content the scroll edge
    /// effect treats as a bar); `safeAreaInset(edge:alignment:spacing:content:)` below.
    @ViewBuilder
    public func ztronSafeAreaBar<V: View>(edge: VerticalEdge, alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil,
                                          @ViewBuilder content: () -> V) -> some View {
        if #available(iOS 26, *) {
            safeAreaBar(edge: edge, alignment: alignment, spacing: spacing, content: content)
        } else {
            safeAreaInset(edge: edge, alignment: alignment, spacing: spacing, content: content)
        }
    }

    /// The horizontal-edge form of `ztronSafeAreaBar(edge:alignment:spacing:content:)`.
    @ViewBuilder
    public func ztronSafeAreaBar<V: View>(edge: HorizontalEdge, alignment: VerticalAlignment = .center, spacing: CGFloat? = nil,
                                          @ViewBuilder content: () -> V) -> some View {
        if #available(iOS 26, *) {
            safeAreaBar(edge: edge, alignment: alignment, spacing: spacing, content: content)
        } else {
            safeAreaInset(edge: edge, alignment: alignment, spacing: spacing, content: content)
        }
    }

    /// SwiftUI's `backgroundExtensionEffect(isEnabled:)` on iOS 26+; unchanged below (no such effect before iOS 26).
    @ViewBuilder
    public func ztronBackgroundExtensionEffect(isEnabled: Bool = true) -> some View {
        if #available(iOS 26, *) {
            backgroundExtensionEffect(isEnabled: isEnabled)
        } else {
            self
        }
    }
}

// MARK: - Resolution and math

struct EdgeEffectResolution: Equatable {
    var style: EdgeSlots<ZTronScrollEdgeEffectStyle>
    var hidden: EdgeSlots<Bool>

    static func resolve(member: ChromeConfig, twin: ChromeConfig) -> EdgeEffectResolution {
        EdgeEffectResolution(style: member.edgeEffectStyle.over(twin.edgeEffectStyle),
                             hidden: member.edgeEffectHidden.over(twin.edgeEffectHidden))
    }

    /// iOS 26+: some edge of a scrolling axis is not hidden, so UIKit would draw a pocket there.
    func drawsNatively(_ axes: Axis.Set) -> Bool {
        (axes.contains(.vertical) && (hidden.top != true || hidden.bottom != true))
            || (axes.contains(.horizontal) && (hidden.leading != true || hidden.trailing != true))
    }

    /// The style drawn by the emulation below iOS 26 at `edge` (`nil`: nothing): an explicit `.soft` / `.hard` not hidden.
    func emulated(_ edge: Edge) -> ZTronScrollEdgeEffectStyle? {
        guard hidden[edge] != true, let s = style[edge], s != .automatic else { return nil }
        return s
    }
}

enum EdgeEffectMath {
    /// The extra length the native pocket reaches past the inset region (27.0, measured: 62 pt inset → 102 pt pocket).
    static let extension_: CGFloat = 40

    /// How far the mirror follows the content near an edge: past every inset the pocket can switch on (the native one turns
    /// on once the content passes under the bars, i.e. at an offset of the bar's height; measured 30 → 32, 60 → 62).
    static func reach(inset: CGFloat) -> CGFloat { max(0, inset) + extension_ }

    /// The distance the content has scrolled past its rest at the leading edge of an axis, and before its far end,
    /// each clamped to `[0, reach]` (0 while rubber-banding at that edge).
    static func mirror(offset o: CGFloat, insetStart: CGFloat, insetEnd: CGFloat, viewport: CGFloat, scaledContent: CGFloat,
                       reach: CGFloat) -> (start: CGFloat, end: CGFloat) {
        let start = o + insetStart
        let maxOffset = max(-insetStart, scaledContent + insetEnd - viewport)
        let end = maxOffset - o
        return (min(max(0, start), reach), min(max(0, end), reach))
    }
}

/// The mirror's target: the scrolled distances at each edge (rounded to whole points: a sub-point change never flips the
/// native pocket, which switches on whole-point offsets).
struct EdgeDistances: Equatable {
    var top: CGFloat = 0
    var bottom: CGFloat = 0
    var leading: CGFloat = 0
    var trailing: CGFloat = 0
    /// False until the content has been measured.
    var measured = false
    /// The container's adjusted content insets (the mirror's insets follow them).
    var inset = EdgeInsets()

    init() {}

    /// Zero until the content is measured: the first samples carry the zero offset from before the inset is applied, and a
    /// native hard pocket, once shown, stays shown (measured, 27.0).
    init(sample: ChromeSample, axes: Axis.Set) {
        let m = sample.metrics
        self.init(offset: sample.offset, zoom: sample.zoom, contentSize: m.contentSize, inset: m.adjustedContentInset,
                  viewport: m.viewportSize, axes: axes)
    }

    @MainActor init(geometry g: ZTronScrollGeometry, axes: Axis.Set) {
        self.init(offset: g.contentOffset, zoom: g.zoomScale, contentSize: g.contentSize, inset: g.contentInsets,
                  viewport: g.containerSize, axes: axes)
    }

    init(offset: CGPoint, zoom: CGFloat, contentSize: CGSize, inset i: EdgeInsets, viewport: CGSize, axes: Axis.Set) {
        guard contentSize.width > 0 || contentSize.height > 0 else { return }
        measured = true
        inset = i
        if axes.contains(.vertical) {
            let r = EdgeEffectMath.mirror(offset: offset.y, insetStart: i.top, insetEnd: i.bottom, viewport: viewport.height,
                                          scaledContent: contentSize.height * zoom,
                                          reach: EdgeEffectMath.reach(inset: max(i.top, i.bottom)))
            top = r.start.rounded(.up)
            bottom = r.end.rounded(.up)
        }
        if axes.contains(.horizontal) {
            let r = EdgeEffectMath.mirror(offset: offset.x, insetStart: i.leading, insetEnd: i.trailing, viewport: viewport.width,
                                          scaledContent: contentSize.width * zoom,
                                          reach: EdgeEffectMath.reach(inset: max(i.leading, i.trailing)))
            leading = r.start.rounded(.up)
            trailing = r.end.rounded(.up)
        }
    }
}

// MARK: - Overlay

/// The viewport overlay: the native mirror on iOS 26+, the explicit-style emulation below. Cold: re-evaluates when the
/// configuration changes; the hot part is a `ChromeLeaf` that writes the mirror only when it changes (near an edge).
struct EdgeEffectsOverlay: View {
    let state: ZTronScrollState
    let axes: Axis.Set
    let member: ChromeConfig
    @Environment(\.ztronChromeConfig) private var twin

    var body: some View {
        let resolved = EdgeEffectResolution.resolve(member: member, twin: twin)
        Group {
            if #available(iOS 26, *) {
                if resolved.drawsNatively(axes) {
                    NativeEdgePocketMirror(state: state, axes: axes, resolved: resolved)
                }
            } else {
                EdgeEffectEmulation(state: state, axes: axes, resolved: resolved)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// iOS 26+: the scoped UIKit mirror (`Chrome/UIKit/EdgePocketMirror.swift`) over the viewport, fed by an observer on the
/// state's hub: a closure run after every write batch, outside SwiftUI's update cycle, that hands the mirror each changed
/// `EdgeDistances` (near an edge only: mid-content both distances are clamped and nothing changes). A hot `ChromeLeaf` cost
/// a body evaluation per frame (+200 µs per step on 27.0, measured).
@available(iOS 26, *)
struct NativeEdgePocketMirror: View {
    let state: ZTronScrollState
    let axes: Axis.Set
    let resolved: EdgeEffectResolution
    @State private var observer = EdgePocketObserver()

    var body: some View {
        observer.axes = axes
        return EdgePocketMirror(observer: observer, resolved: resolved)
            .ignoresSafeArea()
            .onAppear {
                guard observer.token == nil else { return }
                observer.token = observer.add(to: state.observers)
                state.deliverObservers()
            }
            .onDisappear {
                guard let token = observer.token else { return }
                state.observers.remove(token)
                observer.token = nil
            }
    }
}

/// Computes the distances from each delivered geometry and hands a changed value to the mirror view (the latest one when
/// the view connects later). Fires no action, so the hub counts nothing for it.
@MainActor
final class EdgePocketObserver: GeometryObserverBox {
    var axes: Axis.Set = .vertical
    var token: ObserverHub.Token?
    private var last: EdgeDistances?
    private var delivered: EdgeDistances?
    private var sink: ((EdgeDistances) -> Void)?

    /// Sets the receiver (the view, when made) and hands it the latest distances computed before it existed.
    func connect(_ sink: @escaping (EdgeDistances) -> Void) {
        self.sink = sink
        deliver()
    }

    override func evaluate(_ g: ZTronScrollGeometry) -> Bool {
        let new = EdgeDistances(geometry: g, axes: axes)
        guard last != new else { return false }
        last = new
        deliver()
        return false
    }

    private func deliver() {
        guard let sink, let last, last != delivered else { return }
        delivered = last
        sink(last)
    }
}

/// Below iOS 26: an explicit `.soft` (material fading out over 40 pt) or `.hard` (bar material + hairline) over the inset
/// region of an edge, shown once the content has scrolled past its rest there.
struct EdgeEffectEmulation: View {
    let state: ZTronScrollState
    let axes: Axis.Set
    let resolved: EdgeEffectResolution

    var body: some View {
        let edges = [Edge.top, .bottom, .leading, .trailing].filter { e in
            resolved.emulated(e) != nil && (e == .top || e == .bottom ? axes.contains(.vertical) : axes.contains(.horizontal))
        }
        if !edges.isEmpty {
            ChromeLeaf(state, channels: [.offset, .zoom, .metrics], counter: "edgeEffect.leaf") { sample in
                let mirror = EdgeDistances(sample: sample, axes: axes)
                let i = sample.metrics.adjustedContentInset
                ZStack {
                    ForEach(edges, id: \.self) { e in
                        EmulatedEdge(edge: e, style: resolved.emulated(e) ?? .soft, inset: Self.inset(i, e),
                                     visible: Self.distance(mirror, e) > 0)
                    }
                }
            }
        }
    }

    static func inset(_ i: EdgeInsets, _ e: Edge) -> CGFloat {
        switch e {
        case .top: return i.top
        case .bottom: return i.bottom
        case .leading: return i.leading
        case .trailing: return i.trailing
        }
    }

    static func distance(_ m: EdgeDistances, _ e: Edge) -> CGFloat {
        switch e {
        case .top: return m.top
        case .bottom: return m.bottom
        case .leading: return m.leading
        case .trailing: return m.trailing
        }
    }
}

private struct EmulatedEdge: View {
    let edge: Edge
    let style: ZTronScrollEdgeEffectStyle
    let inset: CGFloat
    let visible: Bool

    var body: some View {
        let vertical = edge == .top || edge == .bottom
        let length = style == .hard ? inset : inset + EdgeEffectMath.extension_
        let alignment: Alignment = [.top: .top, .bottom: .bottom, .leading: .leading, .trailing: .trailing][edge] ?? .top
        let toward: UnitPoint = [.top: .top, .bottom: .bottom, .leading: .leading, .trailing: .trailing][edge] ?? .top
        let away: UnitPoint = [.top: .bottom, .bottom: .top, .leading: .trailing, .trailing: .leading][edge] ?? .bottom
        let region = Group {
            if style == .hard {
                Rectangle().fill(.bar)
                    .overlay(alignment: Alignment(horizontal: alignment.horizontal == .leading ? .trailing : alignment.horizontal == .trailing ? .leading : .center,
                                                  vertical: alignment.vertical == .top ? .bottom : alignment.vertical == .bottom ? .top : .center)) {
                        Rectangle().fill(Color.black.opacity(0.1))
                            .frame(width: vertical ? nil : 1, height: vertical ? 1 : nil)
                    }
            } else {
                Rectangle().fill(.ultraThinMaterial)
                    .mask(LinearGradient(colors: [.black, .black, .clear], startPoint: toward, endPoint: away))
            }
        }
        return region
            .frame(width: vertical ? nil : length, height: vertical ? length : nil)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment)
            .opacity(visible && inset > 0 ? 1 : 0)
            .animation(.easeInOut(duration: 0.2), value: visible)
    }
}
