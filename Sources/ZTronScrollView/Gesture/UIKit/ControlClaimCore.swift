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

    /// Touch-down: the sequence's only touch, inside the viewport, on a control. Anything else fails the claim, an event that
    /// lists no touches (`allTouches` nil) too. Only a tracked touch looks for B2's tip, and fails without one (route A finds
    /// none when no superview of the hit view holds the viewport's visible part, §9.3): an untracked touch-down walks nothing.
    static func tracks(touches: Int, eventTouches: Int?, inViewport: Bool, control: Control?) -> Bool {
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

// MARK: - Route A in sheets (17.x; D102, design §9.3; D103, design §10)

extension ControlClaimCore {
    /// Where the claim's recognizer finds its window and the viewport.
    enum Route: String, Equatable, Sendable {
        /// The anchor representable in the view's background (§8): it knows its window, and its bounds are the viewport.
        case anchor
        /// Route A's pure SwiftUI leaf first (§9). One run-loop hop after it appears, the view's window is found (§10.2) and
        /// D89's attribution places the view: in a sheet it keeps route A, anywhere else it switches to the anchor once.
        case sheetCheck
    }

    /// 17.x checks for a sheet, because there a UIKit view in a `TabView(.page)` page makes the sheet large-only (§9). App
    /// extensions too: their windows come from the library's registry (§10.3). The anchor everywhere else: 15–16 have D31's
    /// anchor in every view already, and 18+ has no large-only sheet.
    static func route(osMajor: Int) -> Route {
        osMajor == 17 ? .sheetCheck : .anchor
    }

    /// The attribution can run: the stored frame is not empty and its centre lies in the window. An off-screen pager page and
    /// 17.5's first zero-height sheet frame wait for a later frame report.
    static func isResolvable(frame: CGRect, windowBounds: CGRect) -> Bool {
        frame.width > 0 && frame.height > 0 && windowBounds.contains(CGPoint(x: frame.midX, y: frame.midY))
    }

    /// Route A's frame report while the view waits unplaced: check again, unless the last check found the frame unresolvable in
    /// its window (`offscreenBounds`, read now) and it still is. An off-screen pager page moving with its pager then costs one
    /// stored frame per frame, not a scene walk. Other waits (no scene, a pending identity, a dismissing presentation) end on
    /// their own triggers or within a transition, and check again at each report.
    static func rechecks(frame: CGRect, offscreenBounds: CGRect?) -> Bool {
        guard let offscreenBounds else { return true }
        return isResolvable(frame: frame, windowBounds: offscreenBounds)
    }

    /// What the view's leaf knows of its window (W1, §10.2). SwiftUI's `undoManager` is the window's own: distinct per window
    /// and the same through sheets, pager pages and covers (17.5). A sheet's root content reads nil at its first appearance
    /// and the window's one update later (5 to 12 ms).
    enum Identity: Equatable, Sendable {
        /// The leaf holds an undo manager: the candidate windows that answer it are the view's.
        case known
        /// None yet: wait for it, at most `identityWait`.
        case pending
        /// Still none after `identityWait` (a context without undo): D102's rule, the one scene's windows.
        case unavailable
    }

    /// How long a view waits for its identity before D102's rule applies.
    static let identityWait: TimeInterval = 0.5

    /// Where the view's window is, before the attribution.
    enum Placement<W> {
        /// Checked again at the next appearance, frame report or identity change, or once a scene activates while none held a
        /// window (`waitsForScene`); meanwhile route A, with no recognizer.
        case wait
        /// The anchor, once: the view's window cannot be told (§10.2), or an app extension knows no window yet (E1, §10.3).
        case anchor
        /// The windows the view may be in, key window first: one when the identity found it.
        case windows([W])
    }

    /// One foreground window scene's windows, key window first (D91). `interactive`: its session's role is
    /// `.windowApplication` (an external display's is not).
    struct SceneWindows<W> {
        var windows: [W]
        var interactive = true
    }

    /// §10.2. `scenes`: the foreground window scenes, or nil in an app extension that knows no window (E1). `answers`: the
    /// window, or a controller in its presentation chain, answers the view's identity.
    /// - One window in all: it (nothing to tell apart).
    /// - A known identity: the windows that answer it, which must lie in one scene (one undo manager shared across scenes:
    ///   the anchor). None answers (an undo manager of the app's own below the window): D102's rule.
    /// - A pending identity waits.
    /// - D102's rule, for an unavailable identity too: the windows of the one interactive scene, else the anchor.
    static func place<W>(scenes: [SceneWindows<W>]?, identity: Identity, answers: (W) -> Bool) -> Placement<W> {
        guard let scenes else { return .anchor }
        let present = scenes.filter { !$0.windows.isEmpty }
        guard !present.isEmpty else { return .wait }
        if present.count == 1, present[0].windows.count == 1 { return .windows(present[0].windows) }
        switch identity {
        case .known:
            let owned = present.map { $0.windows.filter(answers) }.filter { !$0.isEmpty }
            if owned.count == 1 { return .windows(owned[0]) }
            if owned.count > 1 { return .anchor }
        case .pending:
            return .wait
        case .unavailable:
            break
        }
        let interactive = present.filter(\.interactive)
        return interactive.count == 1 ? .windows(interactive[0].windows) : .anchor
    }

    /// Residue 2 of §10 (D103): in an app, no foreground window scene holds a window yet (the app is in the background, or its
    /// scene is still connecting). `place` waits then, and no leaf report may follow, so the finder checks again once a scene
    /// activates. An app extension (nil) never waits for a scene: it takes the anchor (E1).
    static func waitsForScene<W>(_ scenes: [SceneWindows<W>]?) -> Bool {
        scenes?.allSatisfy { $0.windows.isEmpty } ?? false
    }

    /// D88's probe (§10.4) needs its window only, never the attribution: exactly one window, or the anchor.
    static func probePlacement<W>(_ placement: Placement<W>) -> Placement<W> {
        guard case let .windows(windows) = placement, windows.count != 1 else { return placement }
        return .anchor
    }

    enum SheetCheck: Equatable, Sendable {
        /// Checked again one hop after the next appearance or frame report (an unresolvable frame: the first report that is
        /// resolvable, `rechecks`); meanwhile route A, with no recognizer.
        case wait
        /// In a sheet, or in a cover or popover presented from one: route A's recognizer goes on that window.
        case sheet
        /// Anywhere else: the anchor, once. It runs nothing per frame.
        case anchor
    }

    /// The attribution in the view's windows (D89): a sheet → `.sheet`; a cover or a popover with a sheet below it in its
    /// chain → `.sheet` too (§10.1: the view is in that cover, or under it in the sheet); outside any sheet → `.anchor`; a
    /// dismissing presentation, no root claiming the viewport, or a frame that is not resolvable → wait. A view in doubt
    /// keeps route A, which puts no UIKit view in the content: a wrong `.sheet` costs one stored frame per frame of ancestor
    /// motion, a wrong `.anchor` in a 17.x pager sheet would cost its detents. `provisional` (D116): a presentation above the
    /// view was still in flight, so an `.outside` that would take the anchor waits for its end instead.
    static func sheetCheck(resolvable: Bool, outcome: SheetAttribution.Outcome?, sheetBelow: Bool,
                           provisional: Bool = false) -> SheetCheck {
        guard resolvable, let outcome else { return .wait }
        switch outcome {
        case .sheet: return .sheet
        case .outside: return sheetBelow ? .sheet : provisional ? .wait : .anchor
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

extension ControlClaimCore.Placement: Equatable where W: Equatable {}
