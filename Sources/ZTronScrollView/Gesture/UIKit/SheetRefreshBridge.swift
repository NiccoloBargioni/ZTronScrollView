import SwiftUI

// Pure core of the refresher on the sheet proxy (D89; design docs/design/SHEET-parity.md §5 item 11). No UIKit and no `#if`;
// `SheetRefreshBridgeTests` covers it 100 %. In a sheet the pull at the top belongs to the proxy's `UIRefreshControl`: it
// decides whether the sheet or the content takes a drag down at the top (SHEET-s4). Its pull and its inset stay UIKit's;
// our refresher runs the action and draws the indicator. The shell (S3) owns the control and applies the actions.

enum SheetRefreshOwner: Equatable, Sendable {
    /// The proxy's refresh control detects the pull and holds the inset; our engine does not track this edge's pull.
    case refreshControl
    /// Our refresh engine, on the offsets the proxy mirrors into our state (UIKit has no control for this edge).
    case ours
}

/// The refresher's two sides on the proxy path: UIKit's control and our refresh engine.
struct SheetRefreshBridge: Equatable, Sendable {
    enum Action: Equatable, Sendable {
        /// Start our refresher's action (its `.refreshing` state and indicator), as if our own pull had triggered it.
        case beginOurRefresh
        /// `beginRefreshing()` on the control: our refresher began from code, so the control holds the inset too.
        case beginControlRefreshing
        /// `endRefreshing()` on the control: our action ended.
        case endControlRefreshing
    }

    /// The edge `UIRefreshControl` serves: the top of a vertical scroll view.
    static func owner(of edge: Edge, scrollsVertically: Bool) -> SheetRefreshOwner {
        edge == .top && scrollsVertically ? .refreshControl : .ours
    }

    /// The shell installs a refresh control on the proxy only for a refresher on an edge it owns.
    static func needsRefreshControl(edges: Edge.Set, scrollsVertically: Bool) -> Bool {
        edges.contains(.top) && owner(of: .top, scrollsVertically: scrollsVertically) == .refreshControl
    }

    /// The control's inset, mirrored into our state as the refresher's hold: the proxy's `adjustedContentInset.top`
    /// minus the `contentInset.top` we wrote (`contentInsetAdjustmentBehavior = .never`, so the rest is the control's).
    /// It is never written back (§5 item 6).
    static func mirroredHold(adjustedTop: CGFloat, contentInsetTop: CGFloat) -> CGFloat {
        Swift.max(0, adjustedTop - contentInsetTop)
    }

    private(set) var isControlRefreshing = false
    private(set) var isOurRefreshing = false

    /// The control's `.valueChanged`. At its trigger (`isRefreshing` true) our refresher begins unless it already runs;
    /// the control stays refreshing until our action ends.
    mutating func controlValueChanged(isRefreshing: Bool) -> [Action] {
        let began = isRefreshing && !isControlRefreshing
        isControlRefreshing = isRefreshing
        guard began, !isOurRefreshing else { return [] }
        isOurRefreshing = true
        return [.beginOurRefresh]
    }

    /// Our refresher's state changed (`ZTronRefreshState` entered or left refreshing). The end of our action ends the
    /// control; a refresh begun from code begins it.
    mutating func ourRefreshChanged(isRefreshing: Bool) -> [Action] {
        defer { isOurRefreshing = isRefreshing }
        if isRefreshing && !isOurRefreshing && !isControlRefreshing {
            isControlRefreshing = true
            return [.beginControlRefreshing]
        }
        if !isRefreshing && isOurRefreshing && isControlRefreshing {
            isControlRefreshing = false
            return [.endControlRefreshing]
        }
        return []
    }
}
