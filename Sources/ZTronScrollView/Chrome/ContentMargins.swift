import SwiftUI

// `contentMargins(_:_:for:)` and `safeAreaPadding(_:)` (SPEC S8 "Content & insets", design M8-chrome §3), measured on a
// hosted SwiftUI `ScrollView` on iOS 17.5 and 27.0 (`NativeContentFixtureTests`):
// - `.scrollContent` margins become the `UIScrollView`'s `contentInset` (on top of the adjusted safe area, so
//   `adjustedContentInset` and `ScrollGeometry.contentInsets` include them); on the axis the view does not scroll they also
//   shrink the content's proposal (a vertical view with 20 pt leading / trailing margins lays a 200 pt viewport's content out
//   160 pt wide, at x = 20).
// - `.scrollIndicators` margins become the indicator insets of the axes the view scrolls, and nothing else.
// - `.automatic` is both.
// - The modifier is an environment: applied on a parent it reaches the scroll view; per edge the INNER call wins (the one
//   closest to the scroll view), edges set by different calls combine.
// - `safeAreaPadding` changes the safe area itself, so it adds to the margins and reaches the view through the observed safe
//   area (SPEC S8 strategy 1); the twin falls back to `safeAreaInset` before iOS 17, which feeds the same safe area.

/// Where `contentMargins(_:_:for:)` applies; mirrors SwiftUI's `ContentMarginPlacement` (iOS 17; conversions in
/// `NativeChromeBridges.swift`).
public enum ZTronContentMarginPlacement: Sendable, Equatable {
    /// The content and the scroll indicators.
    case automatic
    /// The content only (it becomes part of `adjustedContentInset`).
    case scrollContent
    /// The scroll indicators only.
    case scrollIndicators
}

/// An optional length per edge: what one layer says. `nil` leaves the edge to the next layer.
struct EdgeValues: Equatable {
    var top: CGFloat?
    var leading: CGFloat?
    var bottom: CGFloat?
    var trailing: CGFloat?

    /// Writes `insets` on `edges`. `overwrite: false` keeps an edge already set (a later member call is OUTER in SwiftUI's
    /// order, so the first call wins); the environment twin overwrites (the inner modifier runs last).
    mutating func set(_ edges: Edge.Set, _ insets: EdgeInsets, overwrite: Bool) {
        func write(_ value: inout CGFloat?, _ edge: Edge.Set, _ length: CGFloat) {
            guard edges.contains(edge), overwrite || value == nil else { return }
            value = length
        }
        write(&top, .top, insets.top)
        write(&leading, .leading, insets.leading)
        write(&bottom, .bottom, insets.bottom)
        write(&trailing, .trailing, insets.trailing)
    }

    /// `self` per edge, else `outer`'s.
    func over(_ outer: EdgeValues) -> EdgeValues {
        EdgeValues(top: top ?? outer.top, leading: leading ?? outer.leading, bottom: bottom ?? outer.bottom,
                   trailing: trailing ?? outer.trailing)
    }

    /// Unset edges are 0.
    var insets: EdgeInsets { EdgeInsets(top: top ?? 0, leading: leading ?? 0, bottom: bottom ?? 0, trailing: trailing ?? 0) }

    /// Writes `edges` for `placement` into `config` (the content and / or the indicator layer).
    static func apply(_ edges: Edge.Set, _ insets: EdgeInsets, for placement: ZTronContentMarginPlacement,
                      to config: inout ChromeConfig, overwrite: Bool) {
        if placement != .scrollIndicators { config.contentMargins.set(edges, insets, overwrite: overwrite) }
        if placement != .scrollContent { config.indicatorMargins.set(edges, insets, overwrite: overwrite) }
    }
}

extension EdgeInsets {
    static func + (l: EdgeInsets, r: EdgeInsets) -> EdgeInsets {
        EdgeInsets(top: l.top + r.top, leading: l.leading + r.leading, bottom: l.bottom + r.bottom,
                   trailing: l.trailing + r.trailing)
    }

    /// `length` on every edge (`nil` = 0, SwiftUI's default margin of a scroll view, measured).
    init(all length: CGFloat?) {
        let l = length ?? 0
        self.init(top: l, leading: l, bottom: l, trailing: l)
    }
}

// MARK: - Members (S8-2a)

extension ZTronScrollView {
    /// `contentMargins(_:_:for:)` for this view on iOS 15+: `.scrollContent` margins are added to `adjustedContentInset`
    /// (and shrink the content's proposal on the axis the view does not scroll), `.scrollIndicators` margins inset the
    /// indicators, `.automatic` does both. Per edge the first call on the view wins, as SwiftUI's inner modifier does; it wins
    /// over ``SwiftUI/View/ztronContentMargins(_:_:for:)``.
    public func contentMargins(_ edges: Edge.Set = .all, _ insets: EdgeInsets,
                               for placement: ZTronContentMarginPlacement = .automatic) -> Self {
        var copy = self
        EdgeValues.apply(edges, insets, for: placement, to: &copy.chrome, overwrite: false)
        return copy
    }

    /// `contentMargins(_:_:for:)` with one length on `edges`.
    public func contentMargins(_ edges: Edge.Set = .all, _ length: CGFloat?,
                               for placement: ZTronContentMarginPlacement = .automatic) -> Self {
        contentMargins(edges, EdgeInsets(all: length), for: placement)
    }

    /// `contentMargins(_:for:)`: `length` on every edge.
    public func contentMargins(_ length: CGFloat, for placement: ZTronContentMarginPlacement = .automatic) -> Self {
        contentMargins(.all, EdgeInsets(all: length), for: placement)
    }
}

// MARK: - Twins (S8-2b)

extension View {
    /// Environment twin of `ZTronScrollView.contentMargins(_:_:for:)`: reaches every `ZTronScrollView` below (per edge
    /// the inner call wins) and applies SwiftUI's `contentMargins(_:_:for:)` on iOS 17+.
    @ViewBuilder
    public func ztronContentMargins(_ edges: Edge.Set = .all, _ insets: EdgeInsets,
                                    for placement: ZTronContentMarginPlacement = .automatic) -> some View {
        let overlaid = transformEnvironment(\.ztronChromeConfig) {
            EdgeValues.apply(edges, insets, for: placement, to: &$0, overwrite: true)
        }
        if #available(iOS 17, *) {
            overlaid.contentMargins(edges, insets, for: placement.native)
        } else {
            overlaid
        }
    }

    /// Twin of `contentMargins(_:_:for:)` with one length on `edges`.
    public func ztronContentMargins(_ edges: Edge.Set = .all, _ length: CGFloat?,
                                    for placement: ZTronContentMarginPlacement = .automatic) -> some View {
        ztronContentMargins(edges, EdgeInsets(all: length), for: placement)
    }

    /// Twin of `contentMargins(_:for:)`.
    public func ztronContentMargins(_ length: CGFloat, for placement: ZTronContentMarginPlacement = .automatic) -> some View {
        ztronContentMargins(.all, EdgeInsets(all: length), for: placement)
    }

    /// `safeAreaPadding(_:)` on iOS 15+: SwiftUI's modifier on 17+; before, a clear `safeAreaInset` per edge, which grows the
    /// safe area the same way. Every scroll view below (native or ZTron) adds it to its adjusted inset.
    public func ztronSafeAreaPadding(_ insets: EdgeInsets) -> some View {
        modifier(SafeAreaPaddingCompat(insets: insets))
    }

    /// `safeAreaPadding(_:_:)`: `length` on `edges` (`nil` = SwiftUI's default padding, 16 pt on iOS).
    public func ztronSafeAreaPadding(_ edges: Edge.Set = .all, _ length: CGFloat? = nil) -> some View {
        let l = length ?? SafeAreaPaddingCompat.defaultLength
        return ztronSafeAreaPadding(EdgeInsets(top: edges.contains(.top) ? l : 0, leading: edges.contains(.leading) ? l : 0,
                                               bottom: edges.contains(.bottom) ? l : 0,
                                               trailing: edges.contains(.trailing) ? l : 0))
    }

    /// `safeAreaPadding(_:)` with one length on every edge.
    public func ztronSafeAreaPadding(_ length: CGFloat) -> some View {
        ztronSafeAreaPadding(EdgeInsets(all: length))
    }
}

/// `safeAreaPadding` (17+) or its iOS 15 equivalent: one clear `safeAreaInset` per edge.
struct SafeAreaPaddingCompat: ViewModifier {
    let insets: EdgeInsets
    static let defaultLength: CGFloat = 16

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 17, *) {
            content.safeAreaPadding(insets)
        } else {
            content
                .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: insets.top) }
                .safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: insets.bottom) }
                .safeAreaInset(edge: .leading, spacing: 0) { Color.clear.frame(width: insets.leading) }
                .safeAreaInset(edge: .trailing, spacing: 0) { Color.clear.frame(width: insets.trailing) }
        }
    }
}

// MARK: - Container side

/// The content's layout host with the content margins: resolves member over twin, hands the margins to the state (they join
/// `adjustedContentInset` at the next viewport commit, as the scaling header's resting height does) and shrinks the proposal
/// on the axes the view does not scroll. Reads the twin environment itself, so a twin change re-evaluates this modifier and
/// never a content body.
struct ContentMarginsLayout: ViewModifier {
    let state: ZTronScrollState
    let axes: Axis.Set
    let useLayout: Bool
    let member: ChromeConfig
    @Environment(\.ztronChromeConfig) private var twin

    /// The part of `margins` taken off the proposal: the edges across the axes the view does not scroll.
    static func crossInsets(_ margins: EdgeInsets, axes: Axis.Set) -> EdgeInsets {
        EdgeInsets(top: axes.contains(.vertical) ? 0 : margins.top, leading: axes.contains(.horizontal) ? 0 : margins.leading,
                   bottom: axes.contains(.vertical) ? 0 : margins.bottom,
                   trailing: axes.contains(.horizontal) ? 0 : margins.trailing)
    }

    func body(content: Content) -> some View {
        let margins = member.contentMargins.over(twin.contentMargins).insets
        state.contentMarginInset = margins   // cold: read by the next viewport commit
        return content
            .modifier(ContentLayoutHost(axes: axes, useLayout: useLayout, crossInsets: Self.crossInsets(margins, axes: axes)))
            .onChangeCompat(of: margins) { _ in state.contentMarginsChanged() }
    }
}
