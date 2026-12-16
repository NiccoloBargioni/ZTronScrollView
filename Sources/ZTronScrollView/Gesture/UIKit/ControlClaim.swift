#if canImport(UIKit) && os(iOS)
import Combine
import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

// The control claim's UIKit shell (open item 47, option B2; SPEC S2 amendment 2026-11-16; design
// docs/design/UIKIT-control-claim.md §2). Below D60's N, in the outermost `ZTronScrollView` that opted into
// `.inNativeScrollView`: one window recognizer keeps a mostly horizontal drag that starts on a `UISlider` or a `UISwitch` for
// the control, so SwiftUI's vertical `ScrollView` around the view no longer takes it from the control. The rules live in
// `ControlClaimCore`; this file reads public UIKit values, forwards them and sets the recognizer's state. The anchor runs
// nothing per frame. On 17.x a sheet keeps route A instead (D102, design §9.3): no UIKit view in SwiftUI's content, a SwiftUI
// leaf's stored frame per frame of ancestor motion; the leaf finds its own window by SwiftUI's `undoManager` (D103, §10).

/// What the claim reports to: the outermost opted-in view's `PanCoordinator` (a test's stand-in in the shell tests).
@MainActor protocol ControlClaimOwner: AnyObject {
    /// Whether the view, or a `ZTronScrollView` nested in it, scrolls horizontally under a viewport point: then a horizontal
    /// drag there is a scroll view's, never claimed. Read once, at a touch-down on a control.
    func scrollsHorizontally(under local: CGPoint) -> Bool
    /// The claim took the sequence that went down at `local` (viewport space): its drag is the control's, not the views'.
    func controlClaimed(under local: CGPoint)
    /// The claimed sequence is over (the recognizer reset, or moved or was removed mid-claim).
    func controlClaimEnded()
}

extension PanCoordinator: ControlClaimOwner {}

/// Where the claim finds the view's viewport at a touch-down: the anchor's bounds, or the frame route A's leaf stored.
@MainActor protocol ControlClaimPlace: AnyObject {
    /// The touch's point in viewport space, and whether it lies in the viewport.
    func locate(_ touch: UITouch) -> (local: CGPoint, inViewport: Bool)
    /// The deepest view known to hold the viewport, from the touch's hit view: B2's host stop tests its ancestors. nil: none.
    func tip(above hit: UIView?) -> UIView?
}

/// Installed on the window by `ControlClaimAnchorView` or `ControlClaimRoute`. It cancels and delays no touches and cannot be
/// prevented.
final class ControlClaimRecognizer: UIGestureRecognizer {
    /// Where the viewport is: the anchor, or route A's frame store.
    weak var place: (any ControlClaimPlace)?
    /// The outermost opted-in view's coordinator, set by `ControlClaimAnchor`.
    weak var owner: (any ControlClaimOwner)?
    /// The owner's `scrollsHorizontally(under:)` at the sequence's touch-down.
    private var startScrollsX = false
    /// Where the sequence's touch went down, in window and viewport coordinates; nil before touch-down.
    private var start: (window: CGPoint, local: CGPoint)?
    /// The control under the sequence's touch.
    private(set) var claimed: ControlClaimCore.Control?
    /// This sequence was claimed: its end is reported to the owner.
    private var claimedSequence = false
    /// The sequence's `place.tip(above:)`, read at touch-down: B2's host stop.
    private weak var tip: UIView?

    init(place: any ControlClaimPlace) {
        self.place = place
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
    }

    func install(on window: UIWindow?) {
        guard view !== window else { return }
        // A claimed sequence ends with the recognizer's move or removal (the view disappeared mid-claim), whether or not UIKit
        // resets the recognizer then: the views it marked take drags again. `reset()` then reports nothing twice.
        if claimedSequence { owner?.controlClaimEnded() }
        claimedSequence = false
        view?.removeGestureRecognizer(self)
        window?.addGestureRecognizer(self)
    }

    override func reset() {
        super.reset()
        if claimedSequence { owner?.controlClaimEnded() }
        claimedSequence = false
        start = nil
        claimed = nil
        tip = nil
        startScrollsX = false
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesBegan(touches, with: event)
        guard state == .possible else { return }
        // A second finger before the decision: the claim steps aside for the sequence.
        guard start == nil, let touch = touches.first else {
            state = .failed
            return
        }
        let control = Self.control(at: touch.view)
        let (local, inViewport) = place?.locate(touch) ?? (.zero, false)
        // The tip's superview walk runs for a tracked touch only.
        guard ControlClaimCore.tracks(touches: touches.count, eventTouches: event.allTouches?.count,
                                      inViewport: inViewport, control: control),
              let tip = place?.tip(above: touch.view) else {
            state = .failed
            return
        }
        self.tip = tip
        claimed = control
        start = (touch.location(in: nil), local)
        startScrollsX = owner?.scrollsHorizontally(under: local) == true
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesMoved(touches, with: event)
        switch state {
        case .possible:
            guard let start, let touch = touches.first else { return }
            let p = touch.location(in: nil)
            switch ControlClaimCore.decide(dx: p.x - start.window.x, dy: p.y - start.window.y, viewScrollsX: startScrollsX) {
            case .undecided:
                break
            case .claim:
                #if DEBUG
                ZTronRenderCounters.increment("claim.began")
                #endif
                state = .began
                // At 4 pt, before the views' pans recognize (10 pt): they drop the sequence (`PanCoordinator.controlClaimed`).
                claimedSequence = true
                owner?.controlClaimed(under: start.local)
            case .fail:
                state = .failed
            }
        case .began, .changed:
            state = .changed
        default:
            break
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesEnded(touches, with: event)
        finish(cancelled: false)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesCancelled(touches, with: event)
        finish(cancelled: true)
    }

    private func finish(cancelled: Bool) {
        switch ControlClaimCore.finish(recognized: state == .began || state == .changed, cancelled: cancelled) {
        case .ended: state = .ended
        case .cancelled: state = .cancelled
        case .failed: state = .failed
        }
    }

    override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool { false }

    override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool {
        ControlClaimCore.prevents(classify(preventedGestureRecognizer.view), claimed: claimed)
    }

    /// The recognizer's view as the core's rule needs it, from public properties only.
    private func classify(_ view: UIView?) -> ControlClaimCore.Other {
        if let scroll = view as? UIScrollView {
            return .scrollView(scrollsX: ControlClaimCore.scrollsHorizontally(
                contentWidth: scroll.contentSize.width, boundsWidth: scroll.bounds.width,
                bouncesHorizontally: scroll.alwaysBounceHorizontal))
        }
        if view is UIWindow { return .window }
        // B2's host stop: `isDescendant(of:)` only for a claimed switch (SPEC S2 allows it for this check only).
        if claimed == .toggle, let view, let tip, tip.isDescendant(of: view) { return .anchorAncestor }
        return .unrelated
    }

    /// The hit view and its first four superviews, read for this check only (S2): an enabled `UISlider` or `UISwitch`.
    static func control(at hit: UIView?) -> ControlClaimCore.Control? {
        var kinds: [ControlClaimCore.Control?] = []
        var view = hit
        while let v = view, kinds.count < ControlClaimCore.walkLength {
            let enabled = (v as? UIControl)?.isEnabled == true
            kinds.append(!enabled ? nil : v is UISlider ? .slider : v is UISwitch ? .toggle : nil)
            view = v.superview
        }
        return ControlClaimCore.control(onWalk: kinds)
    }
}

/// The claim's anchor: viewport-sized and non-interactive in the view's background; it installs the recognizer on its window.
final class ControlClaimAnchorView: UIView, ControlClaimPlace {
    private(set) lazy var recognizer = ControlClaimRecognizer(place: self)

    override func didMoveToWindow() {
        super.didMoveToWindow()
        recognizer.install(on: window)
        ZTronWindowRegistry.note(window)
    }

    func locate(_ touch: UITouch) -> (local: CGPoint, inViewport: Bool) {
        let p = touch.location(in: self)
        return (p, bounds.contains(p))
    }

    /// The anchor itself: every ancestor of it holds the viewport.
    func tip(above hit: UIView?) -> UIView? { self }
}

/// Hosts the anchor. Attached by `ControlClaimAttach` (`PanGestureAdapter.swift`) only where the claim is built.
struct ControlClaimAnchor: UIViewRepresentable {
    /// A class reference: stable across body evaluations, so SwiftUI never updates the anchor for it.
    let owner: any ControlClaimOwner
    /// DEBUG `claim.made` counts claims, one per view: a route A switch counted it already (`ControlClaimRoute.init`).
    var countsMade = true

    func makeUIView(context: Context) -> ControlClaimAnchorView {
        let view = ControlClaimAnchorView()
        view.isUserInteractionEnabled = false
        #if DEBUG
        if countsMade { ZTronRenderCounters.increment("claim.made") }
        #endif
        return view
    }

    func updateUIView(_ view: ControlClaimAnchorView, context: Context) { view.recognizer.owner = owner }

    static func dismantleUIView(_ view: ControlClaimAnchorView, coordinator: ()) { view.recognizer.install(on: nil) }
}

// MARK: - Route A in sheets (17.x; D102, design §9 / §9.3; the view's own window, D103, design §10)

/// The leaf's SwiftUI `undoManager` as an `onChange` value: compared by identity, the object held weakly.
struct ViewWindowIdentity: Equatable {
    weak var manager: UndoManager?
    let id: ObjectIdentifier?

    init(_ manager: UndoManager?) {
        self.manager = manager
        id = manager.map(ObjectIdentifier.init)
    }

    static func == (l: ViewWindowIdentity, r: ViewWindowIdentity) -> Bool { l.id == r.id }
}

/// What a route A leaf knows of its window, and where that places it (design §10.2, W1): SwiftUI's `undoManager` is the
/// window's own, so among several candidate windows the ones that answer it are the view's. Shared by the claim's route and
/// D88's probe route.
@MainActor final class ViewWindowFinder {
    /// The candidate windows (`SheetSceneWalk.candidateScenes`). The unit tests, which run without an app, replace it.
    static var sceneSource: @MainActor () -> [ControlClaimCore.SceneWindows<UIWindow>]? = { SheetSceneWalk.candidateScenes() }
    /// What a scene posts when it activates. The unit tests, which run without an app, replace it.
    static var activation: Notification.Name = UIScene.didActivateNotification

    /// The leaf's last report.
    weak var identity: UndoManager?
    /// Called when a wait ends that no leaf report would end: `identityWait` ran out with no identity (D102's rule applies
    /// then), or a scene activated while none held a window (residue 2). The owner checks again.
    var onRecheck: (@MainActor () -> Void)?
    private var timedOut = false
    private var waiting = false
    /// The one observation of `activation`, while no foreground window scene holds a window.
    private var sceneWait: AnyCancellable?

    var identityState: ControlClaimCore.Identity { identity != nil ? .known : timedOut ? .unavailable : .pending }

    /// One placement. A wait on a pending identity starts the one `identityWait` timer; a wait for a scene observes the next
    /// activation once.
    func placement() -> ControlClaimCore.Placement<UIWindow> {
        let state = identityState
        let scenes = Self.sceneSource()
        let placement = ControlClaimCore.place(scenes: scenes, identity: state) { [identity] window in
            identity.map { SheetSceneWalk.answers(window, identity: $0) } == true
        }
        if ControlClaimCore.waitsForScene(scenes), sceneWait == nil {
            sceneWait = NotificationCenter.default.publisher(for: Self.activation).first().sink { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.sceneWait = nil
                    self?.onRecheck?()
                }
            }
        }
        if case .wait = placement, state == .pending, !waiting {
            waiting = true
            let timer = Timer(timeInterval: ControlClaimCore.identityWait, repeats: false) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.timedOut = true
                    self?.onRecheck?()
                }
            }
            RunLoop.main.add(timer, forMode: .common)
        }
        return placement
    }
}

/// Route A: a pure SwiftUI leaf stores the viewport's `.global` frame (window space, S1) and its window's identity, so the
/// content holds no UIKit view. One run-loop hop after the leaf appears, never inside SwiftUI's update, the view's window is
/// found (§10.2) and D89's attribution places the view there: in a sheet, or in a cover or popover presented from one (§10.1),
/// the recognizer goes on that window; anywhere else `usesAnchor` switches the host to the anchor, once. The tip comes from the
/// touch's own hit view, so nothing is inserted anywhere.
@MainActor final class ControlClaimRoute: ObservableObject, ControlClaimPlace {
    /// Set once, when the view turns out to be outside any sheet: the host then shows the anchor.
    @Published private(set) var usesAnchor = false
    private(set) lazy var recognizer = ControlClaimRecognizer(place: self)
    let finder = ViewWindowFinder()
    /// The viewport's frame in SwiftUI's `.global` space: the leaf's last report.
    private(set) var global: CGRect = .zero
    private var appeared = false
    private var checkPending = false
    /// The window in which the last check found the frame unresolvable: until the frame is resolvable there again, frame
    /// reports only store it (`ControlClaimCore.rechecks`).
    private weak var offscreenWindow: UIWindow?

    /// D87's proxy placement (S3 step 5), built only while `SheetProxyGate.isLive`: the same leaf, the same walk and the same
    /// hop serve it. With the gate off the route is what it was.
    let placement: SheetProxyPlacement?
    /// The route serves the control claim (the default: the claim installs its recognizer at the first `.sheet` decision). False on
    /// the proxy's own route (S3 step 6, D89: the hit route on every OS): the leaf and the walk serve the placement alone, and
    /// the claim's recognizer is never installed. The claim's host sets it back when it shares the route (`ControlClaimSheetHost`).
    private(set) var claims: Bool
    /// The view lies in no sheet (the walk said `.outside`, with no sheet below it and no presentation in flight above it, D116):
    /// nothing is checked again until the next appearance, so a view outside every sheet costs no walk per frame report.
    private var settledOutside = false
    /// D116: a check found a presentation in flight above the view, and its transition coordinator will call back at its end.
    private var awaitingPresentation = false
    /// The hops this appearance spent waiting for a presentation without a coordinator that calls back (`awaitPresentation`).
    private var presentationHops = 0
    /// At most this many such hops per appearance; after them the leaf's frame reports check, as for any other wait.
    static let maximumPresentationHops = 3

    init(placesProxy: Bool = SheetProxyGate.isLive, claims: Bool = true) {
        self.claims = claims
        #if DEBUG
        if claims { ZTronRenderCounters.increment("claim.made") }
        #endif
        placement = placesProxy ? SheetProxyPlacement() : nil
        finder.onRecheck = { [weak self] in self?.scheduleCheck() }
        placement?.viewport = { [weak self] in self?.global ?? .zero }
        placement?.resolve = { [weak self] in self?.walk().attribution }
        placement?.onStale = { [weak self] in self?.scheduleCheck() }
    }

    /// The control claim joins this (the proxy's) route: it decides on the same walks from now on (`ControlClaimSheetHost`).
    func joinClaim() {
        guard !claims else { return }
        claims = true
        #if DEBUG
        ZTronRenderCounters.increment("claim.made")
        #endif
    }

    /// The leaf's report, in each frame in which an ancestor moves: one stored frame, and a check while the view is unplaced
    /// (not while its frame stays outside the window the last check found it outside of).
    func note(_ frame: CGRect) {
        global = frame
        // Outside every sheet nothing checks again until the next appearance (`appear` clears the settle, and reads the frame
        // stored here): the report costs one store.
        guard !settledOutside else { return }
        #if DEBUG
        ZTronRenderCounters.increment("claim.route.action")
        #endif
        if appeared, isUnplaced,
           ControlClaimCore.rechecks(frame: frame, offscreenBounds: offscreenWindow?.bounds) { scheduleCheck() }
    }

    /// The leaf's `undoManager`, at its appearance and at each change (a sheet's root content gets it one update late).
    func noteIdentity(_ identity: UndoManager?) {
        finder.identity = identity
        if appeared, isUnplaced { scheduleCheck() }
    }

    /// Something the leaf's reports must still resolve: the claim has not decided (its recognizer is not installed), or the proxy
    /// was placed and dropped (a dismissing presentation, an unresolved frame) while the claim stayed installed. Its hops are asked
    /// for again at the leaf's reports, with the claim's own throttle, until it is placed again; a view outside every sheet is
    /// settled and asks no more.
    private var isUnplaced: Bool { claimPending || isDropped }
    private var claimPending: Bool { claims && recognizer.view == nil }
    private var isDropped: Bool { placement != nil && placement?.isPlaced == false && !settledOutside }

    func appear(owner: any ControlClaimOwner, identity: UndoManager?) {
        recognizer.owner = owner
        finder.identity = identity
        appeared = true
        settledOutside = false
        presentationHops = 0
        scheduleCheck()
    }

    func disappear() {
        appeared = false
        settledOutside = false
        recognizer.install(on: nil)
        placement?.disappear()
    }

    /// A run-loop hop (as `HeaderMeasure`): out of SwiftUI's update, in every mode (a scroll's tracking mode too), and one that a
    /// synchronous unit test's run-loop pump runs, which `DispatchQueue.main.async` is not.
    private func scheduleCheck() {
        guard !checkPending else { return }
        checkPending = true
        RunLoop.main.perform(inModes: [.common]) { [weak self] in MainActor.assumeIsolated { self?.check() } }
    }

    /// One scene walk: the view's windows (§10.2), then the frame's centre hit-tested into their presentation chains (D89,
    /// §10.1). `attribution` is nil while the view waits or its frame is not resolvable. Serves the claim's decision and the
    /// proxy's placement alike.
    private func walk() -> (decision: ControlClaimCore.SheetCheck, attribution: SheetAttribution?, window: UIWindow?) {
        offscreenWindow = nil
        let found = finder.placement()
        guard case let .windows(windows) = found else {
            return (found == .anchor ? .anchor : .wait, nil, nil)
        }
        let resolvable = ControlClaimCore.isResolvable(frame: global, windowBounds: windows[0].bounds)
        if !resolvable { offscreenWindow = windows[0] }
        let centre = CGPoint(x: global.midX, y: global.midY)
        let attribution = resolvable ? SheetSceneWalk.attribute(windowPoint: centre, windows: windows) : nil
        let decision = ControlClaimCore.sheetCheck(resolvable: resolvable, outcome: attribution?.outcome,
                                                   sheetBelow: attribution?.sheetBelow == true,
                                                   provisional: attribution?.pendingPresentation != nil)
        return (decision, attribution, (attribution?.node as? UIViewController)?.viewIfLoaded?.window)
    }

    /// The hop. The claim decides once (until its recognizer leaves); a placed proxy is checked again at each hop that asks
    /// (an appearance's, a stale touch-down's).
    func check() {
        checkPending = false
        let claimPending = self.claimPending
        guard appeared, !usesAnchor, claimPending || placement != nil else { return }
        let walked = walk()
        placement?.update(walked.attribution)
        let inFlight = walked.attribution?.pendingPresentation
        settledOutside = walked.attribution?.outcome == .outside && walked.attribution?.sheetBelow == false && inFlight == nil
        if let inFlight { awaitPresentation(inFlight) }
        guard claimPending else { return }
        switch walked.decision {
        case .wait:
            #if DEBUG
            ZTronRenderCounters.increment("claim.route.wait")
            #endif
        case .sheet:
            recognizer.install(on: walked.window)
            #if DEBUG
            ZTronRenderCounters.increment("claim.route.sheet")
            #endif
        case .anchor:
            usesAnchor = true
            #if DEBUG
            ZTronRenderCounters.increment("claim.route.anchor")
            #endif
        }
    }

    /// D116 (item 99): the walk answered while a presentation above the view was in flight, whose views may not take hit tests yet
    /// (18.x: a sheet laid out at the large size and then at its detent refuses them for 50-100 ms, so the presenter claimed the
    /// viewport). The verdict settled nothing; one more check runs when that presentation ends, at the completion of its transition
    /// coordinator (`transitionCoordinator`, `animate(alongsideTransition:completion:)`, public UIKit). Without a coordinator that
    /// queues it, the next hop checks, at most `maximumPresentationHops` times per appearance.
    private func awaitPresentation(_ node: any SheetPresentationNode) {
        guard !awaitingPresentation else { return }
        #if DEBUG
        ZTronRenderCounters.increment("claim.route.presentationWait")
        #endif
        let coordinator = (node as? UIViewController)?.transitionCoordinator
        if coordinator?.animate(alongsideTransition: nil, completion: { [weak self] _ in self?.presentationEnded() }) == true {
            awaitingPresentation = true
            return
        }
        guard presentationHops < Self.maximumPresentationHops else { return }
        presentationHops += 1
        scheduleCheck()
    }

    private func presentationEnded() {
        awaitingPresentation = false
        scheduleCheck()
    }

    func locate(_ touch: UITouch) -> (local: CGPoint, inViewport: Bool) {
        ControlClaimCore.locate(windowPoint: touch.location(in: nil), frame: global)
    }

    /// The deepest superview of the hit view whose bounds hold the viewport's visible part (S1's walk, from the touch).
    /// `convert(_:to:)` and the superview walk are read for this check only (SPEC S2, D102).
    func tip(above hit: UIView?) -> UIView? { Self.tip(above: hit, frame: global) }

    /// The same walk for a given viewport frame: the proxy's placement starts it from the hit view of the sheet's root view.
    static func tip(above hit: UIView?, frame: CGRect) -> UIView? {
        guard let window = hit?.window,
              let visible = ControlClaimCore.visiblePart(frame: frame, windowBounds: window.bounds) else { return nil }
        var view = hit
        while let v = view, v !== window {
            if v.convert(v.bounds, to: nil).contains(visible) { return v }
            view = v.superview
        }
        return nil
    }
}

/// Route A's leaf: pure SwiftUI, so the content holds no UIKit view. It reads the frame and SwiftUI's `undoManager` only.
@available(iOS 16.0, *)
struct ControlClaimRouteLeaf: View {
    let owner: any ControlClaimOwner
    /// Owned by `ControlClaimSheetHost`; the leaf never observes it.
    let route: ControlClaimRoute
    @Environment(\.undoManager) private var undoManager

    var body: some View {
        Color.clear
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { route.note($0) }
            .onAppear { route.appear(owner: owner, identity: undoManager) }
            .onDisappear { route.disappear() }
            .onChangeCompat(of: ViewWindowIdentity(undoManager)) { route.noteIdentity($0.manager) }
    }
}

/// 17.x: route A's leaf until the attribution places the view, then the leaf (in a sheet) or the anchor (anywhere else). The
/// switch runs this host's body once, never the content's.
@available(iOS 16.0, *)
struct ControlClaimSheetHost: View {
    let owner: any ControlClaimOwner
    @StateObject private var route: ControlClaimRoute
    private let shared: ControlClaimRoute?

    /// `shared`: the proxy's route (`SheetProxyBinding.route`, D89: one scene walk serves both). The claim then decides on it too,
    /// and its leaf is the proxy's leaf. Without one the claim has a route of its own, with no placement.
    init(owner: any ControlClaimOwner, shared: ControlClaimRoute? = nil) {
        self.owner = owner
        self.shared = shared
        _route = StateObject(wrappedValue: shared ?? ControlClaimRoute(placesProxy: false))
    }

    var body: some View {
        // The claim joins the shared route when the host appears, not in the initializer (a View's init has no side effects): the
        // leaf's own appearance only schedules the hop that decides, so the join precedes the first decision.
        Group {
            if route.usesAnchor {
                ControlClaimAnchor(owner: owner, countsMade: false)
            } else {
                ControlClaimRouteLeaf(owner: owner, route: route)
            }
        }
        .onAppear { shared?.joinClaim() }
    }
}

/// The claim in the view's background (`ControlClaimBackground`, `PanGestureAdapter.swift`): the sheet check on 17.x, the
/// anchor elsewhere.
@available(iOS 16.0, *)
struct ControlClaimHost: View {
    let owner: any ControlClaimOwner
    /// The proxy's route, when the view has one (`SheetProxyBinding.route`).
    var shared: ControlClaimRoute?

    var body: some View {
        if ControlClaimRoutePolicy.route == .sheetCheck {
            ControlClaimSheetHost(owner: owner, shared: shared)
        } else {
            ControlClaimAnchor(owner: owner)
        }
    }
}

/// Per process: the OS is constant. DEBUG `-ZTronClaimRoute anchor|sheetCheck` forces one (the demo's A/B rows); the unit
/// tests set `override`. D88's probe route (`PickerProbeRoute.swift`) follows the same policy.
enum ControlClaimRoutePolicy {
    @MainActor static var override: ControlClaimCore.Route?
    @MainActor static var route: ControlClaimCore.Route { override ?? launch }
    static let launch: ControlClaimCore.Route = {
        #if DEBUG
        let forced = forcedRoute(arguments: ProcessInfo.processInfo.arguments)
        return forced ?? ControlClaimCore.route(osMajor: ZTronDragPathSelector.osMajor)
        #else
        return ControlClaimCore.route(osMajor: ZTronDragPathSelector.osMajor)
        #endif
    }()

    #if DEBUG
    /// The route `-ZTronClaimRoute <route>` forces, if the arguments carry a valid one.
    static func forcedRoute(arguments args: [String]) -> ControlClaimCore.Route? {
        guard let i = args.firstIndex(of: "-ZTronClaimRoute"), i + 1 < args.count else { return nil }
        return ControlClaimCore.Route(rawValue: args[i + 1])
    }
    #endif
}
#endif
