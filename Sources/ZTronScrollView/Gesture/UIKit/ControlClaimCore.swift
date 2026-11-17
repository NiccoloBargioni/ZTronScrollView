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

    /// Touch-down: the sequence's only touch, inside the viewport, on a control, with a tip for B2's host stop (route A finds
    /// none when no superview of the hit view holds the viewport's visible part, §9.3). Anything else fails the claim.
    static func tracks(touches: Int, eventTouches: Int, inViewport: Bool, hasTip: Bool, control: Control?) -> Bool {
        touches == 1 && eventTouches == 1 && inViewport && hasTip && control != nil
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

// MARK: - Route A in sheets (17.x; D102, design §9.3)

extension ControlClaimCore {
    /// Where the claim's recognizer finds its window and the viewport.
    enum Route: String, Equatable, Sendable {
        /// The anchor representable in the view's background (§8): it knows its window, and its bounds are the viewport.
        case anchor
        /// Route A's pure SwiftUI leaf first (§9). One main-queue hop after it appears, D89's attribution places the view: in a
        /// sheet it keeps route A, anywhere else it switches to the anchor once.
        case sheetCheck
    }

    /// 17.x in an app checks for a sheet, because there a UIKit view in a `TabView(.page)` page makes the sheet large-only
    /// (§9). The anchor everywhere else: 15–16 have D31's anchor in every view already, 18+ has no large-only sheet, and an
    /// app extension has no `UIApplication.shared` for the scene walk.
    static func route(osMajor: Int, isAppExtension: Bool) -> Route {
        osMajor == 17 && !isAppExtension ? .sheetCheck : .anchor
    }

    /// The attribution can run: the stored frame is not empty and its centre lies in the window. An off-screen pager page and
    /// 17.5's first zero-height sheet frame wait for a later frame report.
    static func isResolvable(frame: CGRect, windowBounds: CGRect) -> Bool {
        frame.width > 0 && frame.height > 0 && windowBounds.contains(CGPoint(x: frame.midX, y: frame.midY))
    }

    enum SheetCheck: Equatable, Sendable {
        /// Checked again one hop after the next appearance or frame report; meanwhile route A, with no recognizer.
        case wait
        /// In a sheet: route A's recognizer goes on the sheet's window.
        case sheet
        /// Anywhere else: the anchor, once. It runs nothing per frame.
        case anchor
    }

    /// One check. Several foreground window scenes make the window ambiguous: the anchor. No foreground window scene, or a
    /// frame that is not resolvable: wait. Then D89's attribution decides: a sheet → `.sheet`; outside any sheet → `.anchor`;
    /// a dismissing presentation, or no root claiming the viewport → wait. A view in doubt keeps route A, which puts no UIKit
    /// view in the content: a wrong `.sheet` costs one stored frame per frame of ancestor motion, a wrong `.anchor` in a 17.x
    /// pager sheet would cost its detents.
    static func sheetCheck(foregroundScenes: Int, resolvable: Bool, outcome: SheetAttribution.Outcome?) -> SheetCheck {
        guard foregroundScenes < 2 else { return .anchor }
        guard foregroundScenes == 1, resolvable, let outcome else { return .wait }
        switch outcome {
        case .sheet: return .sheet
        case .outside: return .anchor
        case .dismissing, .unresolved: return .wait
        }
    }

    /// Route A's touch-down: the touch's window point in viewport space, and whether it lies in the stored frame.
    static func locate(windowPoint p: CGPoint, frame: CGRect) -> (local: CGPoint, inViewport: Bool) {
        (CGPoint(x: p.x - frame.minX, y: p.y - frame.minY), frame.contains(p))
    }

    /// The part of the viewport B2's tip must hold: the frame within the window, inset by 1 pt so that a view which clips the
    /// viewport exactly still holds it. nil: nothing on screen (no tip: the claim fails at touch-down).
    static func visiblePart(frame: CGRect, windowBounds: CGRect) -> CGRect? {
        let visible = frame.intersection(windowBounds).insetBy(dx: 1, dy: 1)
        return visible.isNull || visible.isEmpty ? nil : visible
    }

    /// D91's window order for one scene: the key window first, then the others in the scene's order.
    static func keyFirst<W>(_ windows: [W], isKey: (W) -> Bool) -> [W] {
        windows.filter(isKey) + windows.filter { !isKey($0) }
    }
}
