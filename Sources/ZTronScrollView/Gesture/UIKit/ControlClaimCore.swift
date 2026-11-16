import Foundation

// Pure core of the control claim (open item 47, option B2; SPEC S2 amendment 2026-11-16; design
// docs/design/UIKIT-control-claim.md §2, §5). No UIKit and no `#if`: `ControlClaimCoreTests` covers it on every OS. The shell
// (`ControlClaim.swift`) forwards public UIKit values to these rules and does nothing else.

enum ControlClaimCore {
    /// The UIKit controls the claim serves: `UISlider` (a SwiftUI `Slider` below 26) and `UISwitch` (a `Toggle`).
    enum Control: Equatable, Sendable {
        case slider
        case toggle
    }

    /// The hit view and its first four superviews: a `Toggle`'s hit view is a plain view three levels inside its `UISwitch`
    /// (measured on 17.5 and 18.5), one level of margin for the OSes not measured.
    static let walkLength = 5

    /// The first control on the walk from the hit view up (`kinds[0]` = the hit view), within `walkLength` views.
    static func control(onWalk kinds: [Control?]) -> Control? {
        for kind in kinds.prefix(walkLength) {
            if let kind { return kind }
        }
        return nil
    }

    /// Touch-down: the sequence's only touch, inside the viewport, on a control. Anything else fails the claim.
    static func tracks(touches: Int, eventTouches: Int, inViewport: Bool, control: Control?) -> Bool {
        touches == 1 && eventTouches == 1 && inViewport && control != nil
    }

    /// Travel from the touch-down point (window coordinates) at which the claim decides.
    static let decisionDistance: CGFloat = 4

    enum Decision: Equatable, Sendable {
        /// Less than `decisionDistance` of travel: still possible.
        case undecided
        /// Mostly horizontal travel in a view that cannot scroll horizontally: the control keeps the drag.
        case claim
        /// Anything else: the claim steps aside for the sequence.
        case fail
    }

    /// One decision per sequence, at 4 pt (a claim at touch-down also took a 60° diagonal from the page, §3.2).
    static func decide(dx: CGFloat, dy: CGFloat, viewScrollsX: Bool) -> Decision {
        guard dx * dx + dy * dy >= decisionDistance * decisionDistance else { return .undecided }
        return abs(dx) > abs(dy) && !viewScrollsX ? .claim : .fail
    }

    /// A recognizer UIKit asks the claim about, as the shell classifies it from its `view`.
    enum Other: Equatable, Sendable {
        /// On a `UIScrollView`; `scrollsX` from `scrollsHorizontally(contentWidth:boundsWidth:bouncesHorizontally:)`.
        case scrollView(scrollsX: Bool)
        /// On the window: D31's observer, the picker probe, UIKit's own gates.
        case window
        /// On a view that contains the anchor and is neither of the above: SwiftUI's recognizer for the hosting view.
        case anchorAncestor
        /// Anything else, the control's own recognizers included.
        case unrelated
    }

    /// `canPrevent(_:)`: the recognizers of scroll views that cannot scroll horizontally (the page's pan and its delayed-touches
    /// recognizer) and, for a claimed `Toggle` only, SwiftUI's hosting-view recognizer (B2's host stop, §3.4). Nothing else.
    static func prevents(_ other: Other, claimed: Control?) -> Bool {
        switch other {
        case let .scrollView(scrollsX): return !scrollsX
        case .anchorAncestor: return claimed == .toggle
        case .window, .unrelated: return false
        }
    }

    /// Whether a scroll view scrolls horizontally, from its public `contentSize.width`, `bounds.width` and
    /// `alwaysBounceHorizontal` (read for this check only).
    static func scrollsHorizontally(contentWidth: CGFloat, boundsWidth: CGFloat, bouncesHorizontally: Bool) -> Bool {
        contentWidth > boundsWidth + 0.5 || bouncesHorizontally
    }

    /// The state a lift or a cancel leaves: a recognized claim ends (or is cancelled), an undecided one fails.
    enum Finish: Equatable, Sendable {
        case ended
        case cancelled
        case failed
    }

    static func finish(recognized: Bool, cancelled: Bool) -> Finish {
        guard recognized else { return .failed }
        return cancelled ? .cancelled : .ended
    }
}
