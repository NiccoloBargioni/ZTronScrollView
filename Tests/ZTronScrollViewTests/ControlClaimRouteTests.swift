#if canImport(UIKit) && os(iOS)
import SwiftUI
import Testing
import UIKit
import UIKit.UIGestureRecognizerSubclass
@testable import ZTronScrollView

// D102 (item 47, route A in sheets on 17.x; design docs/design/UIKIT-control-claim.md §9.3): the scene walk's adapter and hit
// test (`SheetSceneWalk.swift`), route A's sheet check with an injected scene source, its touch-down place and tip, the
// one-time switch to the anchor (the content's body does not run again) and the per-process policy. D103 (§10): the cover on a
// sheet, the view's own window by its undo manager (an overlay window, two scenes, the identity wait), an app extension's
// registry and E3's root. The unit tests run without an app, so presentations are faked through UIKit's public, overridable
// properties.

/// A controller UIKit would report as presented, without a presentation. It may present one in turn, and answer an undo
/// manager of its own (W1's controller case).
final class FakePresentedController: UIViewController {
    weak var presenter: UIViewController?
    var controller: UIPresentationController?
    var dismissing = false
    var presenting = false
    var coordinator: (any UIViewControllerTransitionCoordinator)?
    var presented: UIViewController?
    var manager: UndoManager?
    override var presentingViewController: UIViewController? { presenter }
    override var presentationController: UIPresentationController? { controller }
    override var isBeingDismissed: Bool { dismissing }
    override var isBeingPresented: Bool { presenting }
    override var transitionCoordinator: (any UIViewControllerTransitionCoordinator)? { coordinator }
    override var presentedViewController: UIViewController? { presented }
    override var undoManager: UndoManager? { manager ?? super.undoManager }
}

/// A presentation's transition coordinator (D116): it keeps the completions it is given and runs them when the test ends the
/// transition. `queues` false: it refuses them, as UIKit's does when it cannot queue them.
@MainActor final class FakeTransitionCoordinator: NSObject, UIViewControllerTransitionCoordinator {
    var queues = true
    private var pending: [(any UIViewControllerTransitionCoordinatorContext) -> Void] = []
    var completions: Int { pending.count }

    func animate(alongsideTransition animation: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?,
                 completion: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?) -> Bool {
        guard queues else { return false }
        if let completion { pending.append(completion) }
        return true
    }
    func animateAlongsideTransition(in view: UIView?, animation: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?,
                                    completion: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?) -> Bool { false }
    func notifyWhenInteractionEnds(_ handler: @escaping (any UIViewControllerTransitionCoordinatorContext) -> Void) {}
    func notifyWhenInteractionChanges(_ handler: @escaping (any UIViewControllerTransitionCoordinatorContext) -> Void) {}

    /// The transition ends: every queued completion runs once.
    func finish() {
        let run = pending
        pending = []
        run.forEach { $0(self) }
    }

    var isAnimated: Bool { true }
    var presentationStyle: UIModalPresentationStyle { .pageSheet }
    var initiallyInteractive: Bool { false }
    var isInterruptible: Bool { false }
    var isInteractive: Bool { false }
    var isCancelled: Bool { false }
    var transitionDuration: TimeInterval { 0.5 }
    var percentComplete: CGFloat { 1 }
    var completionVelocity: CGFloat { 1 }
    var completionCurve: UIView.AnimationCurve { .easeInOut }
    func viewController(forKey key: UITransitionContextViewControllerKey) -> UIViewController? { nil }
    func view(forKey key: UITransitionContextViewKey) -> UIView? { nil }
    var containerView: UIView { UIView() }
    var targetTransform: CGAffineTransform { .identity }
}

/// A window's root controller that reports `presented` as what it presents.
final class FakePresenterController: UIViewController {
    var presented: UIViewController?
    override var presentedViewController: UIViewController? { presented }
}

/// A window with an undo manager of its own, as UIKit gives every app window (W1). The unit tests run without an app.
final class IdentityWindow: UIWindow {
    let manager = UndoManager()
    override var undoManager: UndoManager? { manager }
}

/// A 400 × 800 window whose root presents a 400 × 400 "sheet" in its lower half (the sheet's view above the root's). The
/// window and the sheet proxies it holds at a `pump()` stay allocated on 26+ (``ScrollViewWindows/keep(_:)``, DBG-s9).
@MainActor struct SceneRig {
    let window = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
    let root = FakePresenterController()
    let sheet = FakePresentedController()

    init(_ presentation: (UIViewController, UIViewController) -> UIPresentationController) {
        ScrollViewWindows.keep(window)
        window.rootViewController = root
        window.makeKeyAndVisible()
        root.view.frame = window.bounds
        sheet.presenter = root
        sheet.controller = presentation(sheet, root)
        sheet.view.frame = CGRect(x: 0, y: 400, width: 400, height: 400)
        window.addSubview(sheet.view)
        root.presented = sheet
    }

    static func sheet() -> SceneRig {
        SceneRig { UISheetPresentationController(presentedViewController: $0, presenting: $1) }
    }

    /// §10.1: the sheet presents a full-window cover (its view above the sheet's).
    func presentCover() -> FakePresentedController {
        let cover = FakePresentedController()
        cover.presenter = sheet
        cover.controller = UIPresentationController(presentedViewController: cover, presenting: sheet)
        cover.view.frame = window.bounds
        window.addSubview(cover.view)
        sheet.presented = cover
        return cover
    }

    /// The scene source of one scene with these windows (the rig's when none).
    func scene(_ windows: [UIWindow]? = nil) -> @MainActor () -> [ControlClaimCore.SceneWindows<UIWindow>]? {
        let all = windows ?? [window]
        return { [ControlClaimCore.SceneWindows(windows: all)] }
    }
}

/// §10 (c): a key window above the app's whose root view hit-tests every point (a pass-through overlay window).
@MainActor func overlayWindow() -> IdentityWindow {
    let overlay = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
    overlay.rootViewController = UIViewController()
    overlay.rootViewController?.view.frame = overlay.bounds
    overlay.makeKeyAndVisible()
    return overlay
}

@MainActor
@Suite(.serialized, .claimHooks)
struct ControlClaimRouteTests {
    init() {
        ControlClaimRoutePolicy.override = .sheetCheck
        ViewWindowFinder.sceneSource = { [] }
    }

    // MARK: The scene walk (D89's attribution in UIKit)

    @Test func theAdapterReadsPresentationsFromPublicUIKit() {
        let rig = SceneRig.sheet()
        #expect(rig.root.sheetNodePresentation == .notPresented)
        #expect(rig.root.sheetNodePresented === rig.sheet && rig.root.sheetNodeParent == nil)
        #expect(rig.sheet.sheetNodePresentation == .sheet && rig.sheet.sheetNodePresented == nil)
        let child = UIViewController()
        rig.root.addChild(child)
        #expect(child.sheetNodeParent === rig.root)
        #expect(!rig.sheet.sheetNodeIsBeingDismissed && !rig.sheet.sheetNodeIsBeingPresented)
        rig.sheet.dismissing = true
        rig.sheet.presenting = true
        #expect(rig.sheet.sheetNodeIsBeingDismissed && rig.sheet.sheetNodeIsBeingPresented)

        let popover = SceneRig { UIPopoverPresentationController(presentedViewController: $0, presenting: $1) }
        let compact = popover.window.traitCollection.horizontalSizeClass == .compact
        #expect(popover.sheet.sheetNodePresentation == .popover(adaptsToSheet: compact))
        let cover = SceneRig { UIPresentationController(presentedViewController: $0, presenting: $1) }
        #expect(cover.sheet.sheetNodePresentation == .other)
    }

    /// D94's push gate asks the sheet's public detents (S3 step 3): the selected one against the largest.
    @Test func aControllerAnswersWhetherItsSheetCanExpand() throws {
        let rig = SceneRig.sheet()
        let sheet = try #require(rig.sheet.controller as? UISheetPresentationController)
        #expect(!rig.root.sheetNodeCanExpand, "not presented")
        sheet.prefersScrollingExpandsWhenScrolledToEdge = true
        guard #available(iOS 16, *) else { return }
        sheet.detents = [.medium(), .large()]
        sheet.selectedDetentIdentifier = .medium
        #expect(rig.sheet.sheetNodeCanExpand)
        sheet.selectedDetentIdentifier = .large
        #expect(!rig.sheet.sheetNodeCanExpand)
        sheet.selectedDetentIdentifier = nil
        #expect(rig.sheet.sheetNodeCanExpand, "none selected: the smallest")
        // A node is the presented root: a child controller of the sheet is not one.
        let child = UIViewController()
        rig.sheet.addChild(child)
        #expect(!child.sheetNodeCanExpand, "UIKit reports the sheet for a child's presentation, but only the presented root answers")
        sheet.detents = [.large()]
        #expect(!rig.sheet.sheetNodeCanExpand, "one detent is the largest")
        sheet.detents = [.custom(identifier: .init("ztron.custom")) { _ in 100 }, .large()]
        sheet.selectedDetentIdentifier = .init("ztron.custom")
        #expect(rig.sheet.sheetNodeCanExpand, "a custom detent ranks below the large one")
        // Two custom detents (the header's order: smallest to largest): the last one is the largest.
        sheet.detents = [.custom(identifier: .init("ztron.a")) { _ in 100 }, .custom(identifier: .init("ztron.b")) { _ in 300 }]
        sheet.selectedDetentIdentifier = .init("ztron.a")
        #expect(rig.sheet.sheetNodeCanExpand)
        sheet.selectedDetentIdentifier = .init("ztron.b")
        #expect(!rig.sheet.sheetNodeCanExpand)
        sheet.detents = [.custom(identifier: .init("ztron.custom")) { _ in 100 }, .large()]
        sheet.selectedDetentIdentifier = .init("ztron.custom")
        sheet.prefersScrollingExpandsWhenScrolledToEdge = false
        #expect(!rig.sheet.sheetNodeCanExpand)
        // iOS 15 reads no detent identifiers: the sheet counts as the largest.
        sheet.prefersScrollingExpandsWhenScrolledToEdge = true
        #expect(!SheetSceneWalk.canExpand(sheet, supportsDetentIdentifiers: false))
        #expect(SheetSceneWalk.canExpand(sheet, supportsDetentIdentifiers: true))
        // A popover's adapted sheet and a cover.
        let popover = SceneRig { UIPopoverPresentationController(presentedViewController: $0, presenting: $1) }
        _ = popover.sheet.sheetNodeCanExpand
        let cover = SceneRig { UIPresentationController(presentedViewController: $0, presenting: $1) }
        #expect(!cover.sheet.sheetNodeCanExpand)
        #expect(SheetSceneWalk.sheet(of: nil) == nil && SheetSceneWalk.sheet(of: sheet) === sheet)
    }

    @Test func theWalkHitTestsTheCentreTopDown() {
        let rig = SceneRig.sheet()
        let inSheet = SheetSceneWalk.attribute(windowPoint: CGPoint(x: 200, y: 600), windows: [rig.window])
        #expect(inSheet.outcome == .sheet && inSheet.node === rig.sheet)
        let above = SheetSceneWalk.attribute(windowPoint: CGPoint(x: 200, y: 200), windows: [rig.window])
        #expect(above.outcome == .outside && above.node === rig.root)
        let off = SheetSceneWalk.attribute(windowPoint: CGPoint(x: 600, y: 200), windows: [rig.window])
        #expect(off.outcome == .unresolved)
        rig.sheet.dismissing = true
        #expect(SheetSceneWalk.attribute(windowPoint: CGPoint(x: 200, y: 600), windows: [rig.window]).outcome == .dismissing)
        #expect(SheetSceneWalk.attribute(windowPoint: CGPoint(x: 200, y: 600), windows: []).outcome == .unresolved)

        #expect(!SheetSceneWalk.hitTests(FakeSheetNode("fake"), at: CGPoint(x: 1, y: 1)))     // not a controller
        #expect(!SheetSceneWalk.hitTests(UIViewController(), at: CGPoint(x: 1, y: 1)))        // its view never loaded
        let detached = UIViewController()
        _ = detached.view
        #expect(!SheetSceneWalk.hitTests(detached, at: CGPoint(x: 1, y: 1)))                  // loaded, in no window
    }

    // MARK: Route A's sheet check

    /// A route that appeared with `frame` stored and `identity` read, then had one hop.
    private func placed(_ frame: CGRect, owner: FakeClaimOwner = FakeClaimOwner(),
                        identity: UndoManager? = nil) -> ControlClaimRoute {
        let route = ControlClaimRoute()
        route.note(frame)                       // before the appearance: stored, no check
        route.appear(owner: owner, identity: identity)
        pump(0.05)
        return route
    }

    @Test func aViewInASheetKeepsRouteAOnTheSheetsWindow() {
        ZTronRenderCounters.reset()
        let rig = SceneRig.sheet()
        ViewWindowFinder.sceneSource = rig.scene()
        let owner = FakeClaimOwner()
        let route = placed(CGRect(x: 0, y: 500, width: 400, height: 200), owner: owner)
        #expect(route.recognizer.view === rig.window && !route.usesAnchor && route.recognizer.owner === owner)
        #expect(ZTronRenderCounters.value("claim.route.sheet") == 1 && ZTronRenderCounters.value("claim.made") == 1)
        route.note(CGRect(x: 0, y: 520, width: 400, height: 200))   // ancestor motion: a stored frame, no further check
        pump(0.05)
        #expect(ZTronRenderCounters.value("claim.route.sheet") == 1 && ZTronRenderCounters.value("claim.route.action") == 2)
        #expect(route.global == CGRect(x: 0, y: 520, width: 400, height: 200))
        route.disappear()
        #expect(route.recognizer.view == nil)
        route.appear(owner: owner, identity: nil)                   // each appearance checks again
        pump(0.05)
        #expect(route.recognizer.view === rig.window && ZTronRenderCounters.value("claim.route.sheet") == 2)
    }

    @Test func aViewOutsideAnySheetSwitchesToTheAnchorOnce() {
        ZTronRenderCounters.reset()
        let rig = SceneRig.sheet()
        ViewWindowFinder.sceneSource = rig.scene()
        let route = placed(CGRect(x: 0, y: 100, width: 400, height: 200))   // the presenter's part, above the sheet
        #expect(route.usesAnchor && route.recognizer.view == nil && ZTronRenderCounters.value("claim.route.anchor") == 1)
        route.note(CGRect(x: 0, y: 110, width: 400, height: 200))
        pump(0.05)
        route.check()                                                       // decided: nothing runs again
        #expect(ZTronRenderCounters.value("claim.route.anchor") == 1 && route.recognizer.view == nil)
    }

    @Test func anUnresolvableFrameWaitsForTheNextReport() {
        ZTronRenderCounters.reset()
        let rig = SceneRig.sheet()
        ViewWindowFinder.sceneSource = rig.scene()
        let route = placed(CGRect(x: 0, y: 700, width: 72, height: 0))       // 17.5's first sheet frame
        #expect(route.recognizer.view == nil && !route.usesAnchor && ZTronRenderCounters.value("claim.route.wait") == 1)
        route.note(CGRect(x: 400, y: 500, width: 400, height: 200))          // a pager page off screen: stored, no check
        route.note(CGRect(x: 300, y: 500, width: 400, height: 200))          // moving with its pager, its centre still off
        pump(0.05)
        #expect(route.recognizer.view == nil && ZTronRenderCounters.value("claim.route.wait") == 1)       // review item 97 (1)
        #expect(route.global == CGRect(x: 300, y: 500, width: 400, height: 200))
        route.note(CGRect(x: 0, y: 500, width: 400, height: 200))            // swiped in
        pump(0.05)
        #expect(route.recognizer.view === rig.window && ZTronRenderCounters.value("claim.route.sheet") == 1)
    }

    /// Other waits check again at each report (review item 97 (1) skips only a frame that stays unresolvable).
    @Test func aDismissingSheetChecksAgainAtEachReport() {
        ZTronRenderCounters.reset()
        let rig = SceneRig.sheet()
        rig.sheet.dismissing = true
        ViewWindowFinder.sceneSource = rig.scene()
        let route = placed(CGRect(x: 0, y: 500, width: 400, height: 200))
        #expect(route.recognizer.view == nil && ZTronRenderCounters.value("claim.route.wait") == 1)
        route.note(CGRect(x: 0, y: 540, width: 400, height: 200))            // the sheet slides down
        pump(0.05)
        #expect(ZTronRenderCounters.value("claim.route.wait") == 2)
    }

    // MARK: A presentation in flight (D116, item 99)

    /// The rig's sheet as 18.x shows it right after a large-then-detent layout: being presented, its view taking no hit test yet.
    private func presenting(_ rig: SceneRig, coordinator: FakeTransitionCoordinator?) {
        rig.sheet.presenting = true
        rig.sheet.coordinator = coordinator
        rig.sheet.view.isUserInteractionEnabled = false
    }

    private func presented(_ rig: SceneRig) {
        rig.sheet.presenting = false
        rig.sheet.view.isUserInteractionEnabled = true
    }

    /// The route's DEBUG counters as deltas from now. These tests leave the global counters alone: an async hosted test elsewhere
    /// may be reading the event log meanwhile (`RefreshRetractTests`).
    @MainActor private struct Counts {
        let base: [String: Int]
        init() {
            base = Dictionary(uniqueKeysWithValues: ["wait", "sheet", "anchor", "presentationWait"]
                .map { ("claim.route.\($0)", ZTronRenderCounters.value("claim.route.\($0)")) })
        }
        func callAsFunction(_ name: String) -> Int { ZTronRenderCounters.value("claim.route.\(name)") - (base["claim.route.\(name)"] ?? 0) }
    }

    /// The presenter claimed the viewport: no anchor and no settle, one completion queued; the check at the end finds the sheet.
    @Test func aViewInASheetStillBeingPresentedDecidesWhenThePresentationEnds() {
        let n = Counts()
        let rig = SceneRig.sheet()
        let coordinator = FakeTransitionCoordinator()
        presenting(rig, coordinator: coordinator)
        ViewWindowFinder.sceneSource = rig.scene()
        let route = placed(CGRect(x: 0, y: 500, width: 400, height: 200))
        #expect(!route.usesAnchor && route.recognizer.view == nil && n("wait") == 1)
        #expect(coordinator.completions == 1 && n("presentationWait") == 1)
        route.check()                                                        // checked again meanwhile: nothing more is queued
        #expect(coordinator.completions == 1 && n("presentationWait") == 1)
        presented(rig)
        coordinator.finish()
        pump(0.05)
        #expect(route.recognizer.view === rig.window && !route.usesAnchor && n("sheet") == 1)
        #expect(n("anchor") == 0)
    }

    /// A view outside the sheet decides at the end too: then it takes the anchor, once.
    @Test func aViewOutsideTheSheetTakesTheAnchorOnlyOnceThePresentationEnded() {
        let n = Counts()
        let rig = SceneRig.sheet()
        let coordinator = FakeTransitionCoordinator()
        presenting(rig, coordinator: coordinator)
        ViewWindowFinder.sceneSource = rig.scene()
        let route = placed(CGRect(x: 0, y: 100, width: 400, height: 200))   // the presenter's part
        #expect(!route.usesAnchor && coordinator.completions == 1)
        presented(rig)
        coordinator.finish()
        pump(0.05)
        #expect(route.usesAnchor && n("anchor") == 1)
        coordinator.finish()                                                 // nothing queued any more
        pump(0.05)
        #expect(n("anchor") == 1 && n("presentationWait") == 1)
    }

    /// No coordinator, or one that does not queue the completion: the next hops check again, a bounded number of times per appearance;
    /// then the leaf's reports check, as for any other wait.
    @Test func withoutACoordinatorAFewHopsCheckAgain() {
        let n = Counts()
        let rig = SceneRig.sheet()
        let refusing = FakeTransitionCoordinator()
        refusing.queues = false
        presenting(rig, coordinator: refusing)
        ViewWindowFinder.sceneSource = rig.scene()
        let frame = CGRect(x: 0, y: 500, width: 400, height: 200)
        let route = placed(frame)
        let checks = 1 + ControlClaimRoute.maximumPresentationHops
        #expect(n("wait") == checks && n("presentationWait") == checks)
        #expect(!route.usesAnchor && route.recognizer.view == nil)
        rig.sheet.coordinator = nil                                          // none at all: the same, from the next appearance
        route.appear(owner: FakeClaimOwner(), identity: nil)
        pump(0.05)
        #expect(n("wait") == 2 * checks && !route.usesAnchor)
        presented(rig)
        route.note(frame)                                                    // the next report finds the sheet
        pump(0.05)
        #expect(route.recognizer.view === rig.window && n("sheet") == 1)
    }

    @Test func noForegroundSceneWaitsAndAnExtensionWithNoWindowTakesTheAnchor() {
        ZTronRenderCounters.reset()
        let frame = CGRect(x: 0, y: 500, width: 400, height: 200)
        let none = placed(frame)                                             // the suite's source: no scene
        #expect(none.recognizer.view == nil && !none.usesAnchor && ZTronRenderCounters.value("claim.route.wait") == 1)
        ViewWindowFinder.sceneSource = { nil }                               // E1 (§10.3)
        let unknown = placed(frame)
        #expect(unknown.usesAnchor && unknown.recognizer.view == nil)
    }

    // MARK: The view's own window (D103, design §10)

    /// §10.1: a view under a cover presented from its sheet, or in that cover, keeps route A on the window.
    @Test func aCoverPresentedFromTheSheetKeepsRouteA() {
        ZTronRenderCounters.reset()
        let rig = SceneRig.sheet()
        _ = rig.presentCover()
        ViewWindowFinder.sceneSource = rig.scene()
        let route = placed(CGRect(x: 0, y: 500, width: 400, height: 200))
        #expect(route.recognizer.view === rig.window && !route.usesAnchor && ZTronRenderCounters.value("claim.route.sheet") == 1)
        let root = SceneRig.sheet()                                          // a cover presented from the root: outside
        let cover = FakePresentedController()
        cover.presenter = root.root
        cover.controller = UIPresentationController(presentedViewController: cover, presenting: root.root)
        cover.view.frame = root.window.bounds
        root.window.addSubview(cover.view)
        root.root.presented = cover
        ViewWindowFinder.sceneSource = root.scene()
        #expect(placed(CGRect(x: 0, y: 500, width: 400, height: 200)).usesAnchor)
    }

    /// §10 (c): a key overlay window whose root view hit-tests the centre no longer decides: the identity finds the view's
    /// window. With no identity the view waits `identityWait`, then D102's rule lets the overlay decide (the anchor).
    @Test func theKeyOverlayWindowNoLongerDecides() {
        ZTronRenderCounters.reset()
        let rig = SceneRig.sheet()
        let overlay = overlayWindow()
        ViewWindowFinder.sceneSource = rig.scene([overlay, rig.window])
        let frame = CGRect(x: 0, y: 500, width: 400, height: 200)
        let known = placed(frame, identity: rig.window.manager)
        #expect(known.recognizer.view === rig.window && !known.usesAnchor)

        let late = placed(frame)                                             // a sheet root's first appearance
        #expect(late.recognizer.view == nil && !late.usesAnchor && late.finder.identityState == .pending)
        late.noteIdentity(rig.window.manager)                                // one update later
        pump(0.05)
        #expect(late.recognizer.view === rig.window)
        late.noteIdentity(overlay.manager)                                   // placed: nothing runs again
        pump(0.05)
        #expect(late.recognizer.view === rig.window)

        let never = placed(frame)
        #expect(never.recognizer.view == nil && !never.usesAnchor)
        pump(ControlClaimCore.identityWait + 0.15)
        #expect(never.finder.identityState == .unavailable && never.usesAnchor)  // D102's rule: the overlay's root decides
        never.noteIdentity(nil)                                              // decided: no check
        #expect(never.usesAnchor)
        _ = overlay
    }

    /// §10 (b): two foreground scenes. The identity finds the view's; one that no window answers takes D102's rule (here the
    /// anchor: two interactive scenes).
    @Test func twoScenesFindTheViewsWindowByItsIdentity() {
        let rig = SceneRig.sheet()
        let other = IdentityWindow(frame: rig.window.frame)
        ViewWindowFinder.sceneSource = {
            [ControlClaimCore.SceneWindows(windows: [other]), ControlClaimCore.SceneWindows(windows: [rig.window])]
        }
        let frame = CGRect(x: 0, y: 500, width: 400, height: 200)
        #expect(placed(frame, identity: rig.window.manager).recognizer.view === rig.window)
        #expect(placed(frame, identity: UndoManager()).usesAnchor)
    }

    @Test func aWindowOrAControllerOfItsChainAnswersTheIdentity() {
        let rig = SceneRig.sheet()
        let own = UndoManager()
        #expect(SheetSceneWalk.answers(rig.window, identity: rig.window.manager))
        #expect(!SheetSceneWalk.answers(rig.window, identity: own))
        rig.sheet.manager = own                                              // the presented controller's own
        #expect(SheetSceneWalk.answers(rig.window, identity: own))
        let bare = IdentityWindow(frame: rig.window.frame)
        #expect(!SheetSceneWalk.answers(bare, identity: own))                // no root controller
    }

    /// PICKER-s4 S1 (gap 3): a process that is neither an app nor an app extension (this test process, a command-line host)
    /// has no candidate window, as an extension that has seen none: no `UIApplication.shared` read, which would trap here.
    @Test func aProcessWithoutAnAppHasNoCandidateWindow() {
        ZTronWindowRegistry.reset()
        defer { ZTronWindowRegistry.reset() }
        #expect(!SheetSceneWalk.isApp && !SheetSceneWalk.isAppExtension)
        #expect(SheetSceneWalk.candidateScenes(inExtension: false, inApp: false) == nil)
        #expect(SheetSceneWalk.candidateScenes() == nil, "the defaults read this process's bundle")
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        window.isHidden = false
        ZTronWindowRegistry.note(window)
        #expect(SheetSceneWalk.candidateScenes() == nil, "the registry is an extension's source only")
        #expect(SheetSceneWalk.candidateScenes(inExtension: true).map { $0[0].windows.contains { $0 === window } } == true)
        // nil places the claim's and the probe's routes as in an extension that has seen no window: the anchor, no scene wait.
        #expect(ControlClaimCore.place(scenes: SheetSceneWalk.candidateScenes(), identity: .known,
                                       answers: { (_: UIWindow) in true }) == .anchor)
        #expect(!ControlClaimCore.waitsForScene(SheetSceneWalk.candidateScenes()))
    }

    @Test func anExtensionsWindowsAreTheOnesTheLibrarySaw() {
        ZTronWindowRegistry.reset()
        defer { ZTronWindowRegistry.reset() }
        #expect(SheetSceneWalk.candidateScenes(inExtension: true) == nil && !SheetSceneWalk.isAppExtension)
        let a = UIWindow(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        let b = UIWindow(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        // Other suites' anchors note their windows too: only `a` and `b` are read below.
        func mine(_ windows: [UIWindow]) -> [UIWindow] { windows.filter { $0 === a || $0 === b } }
        a.isHidden = false
        b.makeKeyAndVisible()
        ZTronWindowRegistry.note(a)
        ZTronWindowRegistry.note(b)
        ZTronWindowRegistry.note(a)                                          // once
        ZTronWindowRegistry.note(nil)
        #expect(SheetSceneWalk.candidateScenes(inExtension: true).map { mine($0[0].windows) } == [b, a])   // key first
        a.isHidden = true
        #expect(mine(ZTronWindowRegistry.windows) == [b])
        autoreleasepool {
            var gone: UIWindow? = UIWindow(frame: .zero)
            gone?.isHidden = false
            ZTronWindowRegistry.note(gone)
            gone?.isHidden = true
            gone = nil
        }
        ZTronWindowRegistry.note(b)                                          // drops the released window
        #expect(mine(ZTronWindowRegistry.windows) == [b])
    }

    @Test func theFinderWaitsForTheIdentityOnce() {
        let finder = ViewWindowFinder()
        var timeouts = 0
        finder.onRecheck = { timeouts += 1 }
        let a = IdentityWindow(frame: .zero), b = IdentityWindow(frame: .zero)
        ViewWindowFinder.sceneSource = { [ControlClaimCore.SceneWindows(windows: [a, b])] }
        #expect(finder.identityState == .pending && finder.placement() == .wait)
        #expect(finder.placement() == .wait)                                 // one timer
        pump(ControlClaimCore.identityWait + 0.15)
        #expect(timeouts == 1 && finder.identityState == .unavailable && finder.placement() == .windows([a, b]))
        finder.identity = b.manager
        #expect(finder.identityState == .known && finder.placement() == .windows([b]))
    }

    /// Residue 2: no foreground scene holds a window, so nothing would report again. The finder observes one activation.
    @Test func theFinderChecksAgainOnceASceneActivates() {
        let activation = Notification.Name("ControlClaimRouteTests.activation")
        ViewWindowFinder.activation = activation
        defer { ViewWindowFinder.activation = UIScene.didActivateNotification }
        let finder = ViewWindowFinder()
        var rechecks = 0
        finder.onRecheck = { rechecks += 1 }
        ViewWindowFinder.sceneSource = { [] }
        #expect(finder.placement() == .wait && finder.placement() == .wait)  // one observation
        NotificationCenter.default.post(name: activation, object: nil)
        NotificationCenter.default.post(name: activation, object: nil)
        #expect(rechecks == 1)                                               // once
        let window = IdentityWindow(frame: .zero)
        ViewWindowFinder.sceneSource = { [ControlClaimCore.SceneWindows(windows: [window])] }
        #expect(finder.placement() == .windows([window]))
        ViewWindowFinder.sceneSource = { nil }                               // an app extension: no scene to wait for
        #expect(finder.placement() == .anchor)
        NotificationCenter.default.post(name: activation, object: nil)
        #expect(rechecks == 1)
        var gone: ViewWindowFinder? = ViewWindowFinder()                    // released while it waits: no recheck
        gone?.onRecheck = { rechecks += 1 }
        ViewWindowFinder.sceneSource = { [] }
        #expect(gone?.placement() == .wait)
        gone = nil
        NotificationCenter.default.post(name: activation, object: nil)
        #expect(rechecks == 1)
    }

    #if DEBUG
    @Test func theDemoArgumentForcesARoute() {
        #expect(ControlClaimRoutePolicy.forcedRoute(arguments: ["app", "-ZTronClaimRoute", "anchor"]) == .anchor)
        #expect(ControlClaimRoutePolicy.forcedRoute(arguments: ["-ZTronClaimRoute", "sheetCheck"]) == .sheetCheck)
        #expect(ControlClaimRoutePolicy.forcedRoute(arguments: ["-ZTronClaimRoute", "other"]) == nil)
        #expect(ControlClaimRoutePolicy.forcedRoute(arguments: ["-ZTronClaimRoute"]) == nil)
        #expect(ControlClaimRoutePolicy.forcedRoute(arguments: ["app"]) == nil)
    }
    #endif

    @Test func theIdentityComparesTheUndoManager() {
        let a = UndoManager(), b = UndoManager()
        #expect(ViewWindowIdentity(a) == ViewWindowIdentity(a) && ViewWindowIdentity(a) != ViewWindowIdentity(b))
        #expect(ViewWindowIdentity(nil) == ViewWindowIdentity(nil) && ViewWindowIdentity(a) != ViewWindowIdentity(nil))
        #expect(ViewWindowIdentity(a).manager === a)
    }

    /// E3 (§10.3): the root anchor notes its window, only where the registry is read (an app extension on 17.x).
    @Test func theWindowRootNotesItsWindowWhereTheRegistryIsRead() {
        ZTronWindowRegistry.reset()
        defer { ZTronWindowRegistry.reset(); ZTronWindowRootPolicy.override = nil }
        #expect(!ZTronWindowRootPolicy.launch && ZTronWindowRootPolicy.builds == ZTronWindowRootPolicy.launch)
        #expect(ZTronWindowRootPolicy.isNeeded(inExtension: true, route: .sheetCheck))
        #expect(!ZTronWindowRootPolicy.isNeeded(inExtension: true, route: .anchor))
        #expect(!ZTronWindowRootPolicy.isNeeded(inExtension: false, route: .sheetCheck))
        ZTronWindowRootPolicy.override = false
        let off = host(Color.clear.ztronScrollWindowRoot())
        #expect(Self.roots(in: off).isEmpty && !ZTronWindowRegistry.windows.contains(off))
        ZTronWindowRootPolicy.override = true
        let on = host(Color.clear.ztronScrollWindowRoot())
        #expect(Self.roots(in: on).count == 1 && ZTronWindowRegistry.windows.contains(on))
        #expect(Self.roots(in: on).first?.isUserInteractionEnabled == false)
    }

    private static func roots(in view: UIView) -> [ZTronWindowRootView] {
        ((view as? ZTronWindowRootView).map { [$0] } ?? []) + view.subviews.flatMap { roots(in: $0) }
    }

    @Test func aHopAfterTheViewDisappearedDoesNothing() {
        ZTronRenderCounters.reset()
        let rig = SceneRig.sheet()
        ViewWindowFinder.sceneSource = rig.scene()
        let route = ControlClaimRoute()
        route.appear(owner: FakeClaimOwner(), identity: nil)
        route.note(CGRect(x: 0, y: 500, width: 400, height: 200))           // the hop is pending: one check only
        route.disappear()
        pump(0.05)
        #expect(route.recognizer.view == nil && ZTronRenderCounters.value("claim.route.sheet") == 0
                && ZTronRenderCounters.value("claim.route.wait") == 0)
    }

    // MARK: Route A at touch-down

    /// Route A placed on a window that holds a host view (as SwiftUI's hosting view), a slider and a switch whose hit view is
    /// three levels inside it; the viewport's frame at (10, 20), 300 × 500.
    @MainActor struct TouchRig {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        let host = UIView(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        let slider = UISlider(frame: CGRect(x: 20, y: 100, width: 200, height: 30))
        let toggle = UISwitch(frame: CGRect(x: 20, y: 200, width: 60, height: 30))
        let switchHit = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        let owner = FakeClaimOwner()
        let route = ControlClaimRoute()
        var claim: ControlClaimRecognizer { route.recognizer }

        init(frame: CGRect = CGRect(x: 10, y: 20, width: 300, height: 500)) {
            window.addSubview(host)
            host.addSubview(slider)
            host.addSubview(toggle)
            let a = UIView(), b = UIView()
            toggle.addSubview(a)
            a.addSubview(b)
            b.addSubview(switchHit)
            route.note(frame)
            route.recognizer.owner = owner
            route.recognizer.install(on: window)
        }

        func drag(_ hit: UIView?, at p: CGPoint, by d: CGVector) {
            let t = ClaimTouch()
            t.hit = hit
            t.at = p
            let e = ScriptedEvent()
            e.touchSet = [t]
            claim.touchesBegan([t], with: e)
            t.at = CGPoint(x: p.x + d.dx, y: p.y + d.dy)
            claim.touchesMoved([t], with: e)
        }
    }

    private static let statesMove: Bool = {
        if #available(iOS 26, *) { return false } else { return true }
    }()

    @Test func routeALocatesTheTouchInTheStoredFrameAndFindsTheTip() {
        let rig = TouchRig()
        #expect(rig.route.locate(ClaimTouchAt(CGPoint(x: 60, y: 120))).local == CGPoint(x: 50, y: 100))
        #expect(rig.route.tip(above: rig.slider) === rig.host)                 // the slider's frame does not hold it
        #expect(rig.route.tip(above: rig.switchHit) === rig.host)
        rig.drag(rig.slider, at: CGPoint(x: 60, y: 115), by: CGVector(dx: 6, dy: 0))
        #expect(rig.claim.claimed == .slider && (!Self.statesMove || rig.claim.state == .began))
        #expect(rig.owner.claimedAt == [CGPoint(x: 50, y: 95)])               // viewport space

        let toggle = TouchRig()
        let hostPan = UIPanGestureRecognizer()
        toggle.host.addGestureRecognizer(hostPan)
        toggle.drag(toggle.switchHit, at: CGPoint(x: 25, y: 205), by: CGVector(dx: 6, dy: 0))
        #expect(toggle.claim.claimed == .toggle && toggle.claim.canPrevent(hostPan))   // B2's host stop through the tip
    }

    @Test func noTipFailsTheClaim() {
        let wide = TouchRig(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        wide.host.frame = CGRect(x: 0, y: 0, width: 400, height: 600)                 // only the window holds the viewport
        #expect(wide.route.tip(above: wide.slider) == nil)
        wide.drag(wide.slider, at: CGPoint(x: 60, y: 115), by: CGVector(dx: 6, dy: 0))
        #expect(wide.claim.claimed == nil && (!Self.statesMove || wide.claim.state == .failed))

        let off = TouchRig(frame: CGRect(x: 400, y: 0, width: 300, height: 500))      // off screen: nothing visible
        #expect(off.route.tip(above: off.slider) == nil)
        #expect(TouchRig().route.tip(above: UISlider()) == nil)                       // a hit view in no window
        #expect(TouchRig().route.tip(above: nil) == nil)
    }

    // MARK: The host and the policy

    /// The content's body runs as often with the switch to the anchor as with the anchor from the start: the switch runs the
    /// host's body only (S4).
    @Test func theSwitchToTheAnchorNeverRunsTheContentsBody() {
        guard !ZTronDragPathSelector.nativePageSupported else { return }             // no claim from 26 (N)
        func run(_ route: ControlClaimCore.Route) -> (bodies: Int, anchors: Int, made: Int, switched: Int) {
            ZTronRenderCounters.reset()
            ControlClaimRoutePolicy.override = route
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
            ViewWindowFinder.sceneSource = { [ControlClaimCore.SceneWindows(windows: [window])] }
            _ = host(ZTronScrollView(.vertical) { ClaimCountedContent() }
                .ztronScrollUIKitPan([.inSheet, .inNativeScrollView], controlDrags: .control), in: window)
            pump(0.2)
            defer { ViewWindowFinder.sceneSource = { [] } }
            return (ZTronRenderCounters.value("test.claim.content"), Self.anchors(in: window).count,
                    ZTronRenderCounters.value("claim.made"), ZTronRenderCounters.value("claim.route.anchor"))
        }
        let anchor = run(.anchor)
        let switched = run(.sheetCheck)
        #expect(anchor.anchors == 1 && anchor.made == 1 && anchor.switched == 0)
        #expect(switched.anchors == 1 && switched.made == 1 && switched.switched == 1)
        #expect(switched.bodies == anchor.bodies && anchor.bodies >= 1)
    }

    @Test func theHostShowsTheLeafUntilTheCheckAndThePolicyFollowsTheOverride() {
        guard #available(iOS 16.0, *) else { return }
        ZTronRenderCounters.reset()
        let window = host(ControlClaimHost(owner: FakeClaimOwner()))               // the suite's source: no scene, wait
        #expect(Self.anchors(in: window).isEmpty && ZTronRenderCounters.value("claim.route.wait") >= 1)
        ControlClaimRoutePolicy.override = .anchor
        #expect(ControlClaimRoutePolicy.route == .anchor)
        let anchored = host(ControlClaimHost(owner: FakeClaimOwner()))
        #expect(Self.anchors(in: anchored).count == 1)
        ControlClaimRoutePolicy.override = nil
        #expect(ControlClaimRoutePolicy.route == ControlClaimRoutePolicy.launch)
        #expect(ControlClaimRoutePolicy.launch == ControlClaimCore.route(osMajor: ZTronDragPathSelector.osMajor))
    }

    private static func anchors(in view: UIView) -> [ControlClaimAnchorView] {
        ((view as? ControlClaimAnchorView).map { [$0] } ?? []) + view.subviews.flatMap { anchors(in: $0) }
    }
}

/// A touch at a window point (route A reads `location(in: nil)`).
@MainActor func ClaimTouchAt(_ p: CGPoint) -> ClaimTouch {
    let t = ClaimTouch()
    t.at = p
    return t
}

/// Content that counts its body evaluations.
struct ClaimCountedContent: View {
    var body: some View {
        ZTronRenderCounters.increment("test.claim.content")
        return Color.red.frame(height: 400)
    }
}
#endif
