#if canImport(UIKit) && os(iOS)
import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

// The control claim's UIKit shell (open item 47, option B2; SPEC S2 amendment 2026-11-16; design
// docs/design/UIKIT-control-claim.md §2). Below D60's N, in the outermost `ZTronScrollView` that opted into
// `.inNativeScrollView`: one window recognizer keeps a mostly horizontal drag that starts on a `UISlider` or a `UISwitch` for
// the control, so SwiftUI's vertical `ScrollView` around the view no longer takes it from the control. The rules live in
// `ControlClaimCore`; this file reads public UIKit values, forwards them and sets the recognizer's state. The anchor runs
// nothing per frame. On 17.x a sheet keeps route A instead (D102, design §9.3): no UIKit view in SwiftUI's content, a SwiftUI
// leaf's stored frame per frame of ancestor motion.

/// What the claim reports to: the outermost opted-in view's `PanCoordinator` (a test's stand-in in the shell tests).
@MainActor protocol ControlClaimOwner: AnyObject {
    /// Whether the view, or a `ZTronScrollView` nested in it, scrolls horizontally under a viewport point: then a horizontal
    /// drag there is a scroll view's, never claimed. Read once, at a touch-down on a control.
    func scrollsHorizontally(under local: CGPoint) -> Bool
    /// The claim took the sequence that went down at `local` (viewport space): its drag is the control's, not the views'.
    func controlClaimed(under local: CGPoint)
    /// The claimed sequence is over (the recognizer reset).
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
        tip = place?.tip(above: touch.view)
        guard ControlClaimCore.tracks(touches: touches.count, eventTouches: event.allTouches?.count ?? 0,
                                      inViewport: inViewport, hasTip: tip != nil, control: control) else {
            state = .failed
            return
        }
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

// MARK: - Route A in sheets (17.x; D102, design §9 / §9.3)

/// Route A: a pure SwiftUI leaf stores the viewport's `.global` frame (window space, S1), so the content holds no UIKit view.
/// One run-loop hop after the leaf appears, never inside SwiftUI's update, D89's attribution places the view: in a sheet
/// the recognizer goes on the sheet's window; anywhere else `usesAnchor` switches the host to the anchor, once. The tip comes
/// from the touch's own hit view, so nothing is inserted anywhere.
@MainActor final class ControlClaimRoute: ObservableObject, ControlClaimPlace {
    /// Each foreground window scene's windows: `UIApplication.shared.connectedScenes` (D91's app source). The unit tests,
    /// which run without an app, replace it.
    static var sceneSource: @MainActor () -> [[UIWindow]] = SheetSceneWalk.foregroundSceneWindows

    /// Set once, when the view turns out to be outside any sheet: the host then shows the anchor.
    @Published private(set) var usesAnchor = false
    private(set) lazy var recognizer = ControlClaimRecognizer(place: self)
    /// The viewport's frame in SwiftUI's `.global` space: the leaf's last report.
    private(set) var global: CGRect = .zero
    private var appeared = false
    private var checkPending = false

    init() {
        #if DEBUG
        ZTronRenderCounters.increment("claim.made")
        #endif
    }

    /// The leaf's report, in each frame in which an ancestor moves: one stored frame, and a check while the view is unplaced.
    func note(_ frame: CGRect) {
        global = frame
        #if DEBUG
        ZTronRenderCounters.increment("claim.route.action")
        #endif
        if appeared, recognizer.view == nil { scheduleCheck() }
    }

    func appear(owner: any ControlClaimOwner) {
        recognizer.owner = owner
        appeared = true
        scheduleCheck()
    }

    func disappear() {
        appeared = false
        recognizer.install(on: nil)
    }

    /// A run-loop hop (as `HeaderMeasure`): out of SwiftUI's update, in every mode (a scroll's tracking mode too), and one that a
    /// synchronous unit test's run-loop pump runs, which `DispatchQueue.main.async` is not.
    private func scheduleCheck() {
        guard !checkPending else { return }
        checkPending = true
        RunLoop.main.perform(inModes: [.common]) { [weak self] in MainActor.assumeIsolated { self?.check() } }
    }

    /// The hop: the one foreground window scene's windows, and the frame's centre hit-tested into their presentation chains.
    func check() {
        checkPending = false
        guard appeared, !usesAnchor, recognizer.view == nil else { return }
        let scenes = Self.sceneSource()
        let windows = scenes.count == 1 ? ControlClaimCore.keyFirst(scenes[0], isKey: \.isKeyWindow) : []
        let resolvable = ControlClaimCore.isResolvable(frame: global, windowBounds: windows.first?.bounds ?? .zero)
        let centre = CGPoint(x: global.midX, y: global.midY)
        let attribution = resolvable ? SheetSceneWalk.attribute(windowPoint: centre, windows: windows) : nil
        switch ControlClaimCore.sheetCheck(foregroundScenes: scenes.count, resolvable: resolvable,
                                           outcome: attribution?.outcome) {
        case .wait:
            #if DEBUG
            ZTronRenderCounters.increment("claim.route.wait")
            #endif
        case .sheet:
            recognizer.install(on: (attribution?.node as? UIViewController)?.viewIfLoaded?.window)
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

    func locate(_ touch: UITouch) -> (local: CGPoint, inViewport: Bool) {
        ControlClaimCore.locate(windowPoint: touch.location(in: nil), frame: global)
    }

    /// The deepest superview of the hit view whose bounds hold the viewport's visible part (S1's walk, from the touch).
    /// `convert(_:to:)` and the superview walk are read for this check only (SPEC S2, D102).
    func tip(above hit: UIView?) -> UIView? {
        guard let window = hit?.window,
              let visible = ControlClaimCore.visiblePart(frame: global, windowBounds: window.bounds) else { return nil }
        var view = hit
        while let v = view, v !== window {
            if v.convert(v.bounds, to: nil).contains(visible) { return v }
            view = v.superview
        }
        return nil
    }
}

/// Route A's leaf: pure SwiftUI, so the content holds no UIKit view.
@available(iOS 16.0, *)
struct ControlClaimRouteLeaf: View {
    let owner: any ControlClaimOwner
    /// Owned by `ControlClaimSheetHost`; the leaf never observes it.
    let route: ControlClaimRoute

    var body: some View {
        Color.clear
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { route.note($0) }
            .onAppear { route.appear(owner: owner) }
            .onDisappear { route.disappear() }
    }
}

/// 17.x: route A's leaf until the attribution places the view, then the leaf (in a sheet) or the anchor (anywhere else). The
/// switch runs this host's body once, never the content's.
@available(iOS 16.0, *)
struct ControlClaimSheetHost: View {
    let owner: any ControlClaimOwner
    @StateObject private var route = ControlClaimRoute()

    var body: some View {
        if route.usesAnchor {
            ControlClaimAnchor(owner: owner, countsMade: false)
        } else {
            ControlClaimRouteLeaf(owner: owner, route: route)
        }
    }
}

/// The claim in the view's background (`ControlClaimBackground`, `PanGestureAdapter.swift`): the sheet check on 17.x, the
/// anchor elsewhere.
@available(iOS 16.0, *)
struct ControlClaimHost: View {
    let owner: any ControlClaimOwner

    var body: some View {
        if ControlClaimRoutePolicy.route == .sheetCheck {
            ControlClaimSheetHost(owner: owner)
        } else {
            ControlClaimAnchor(owner: owner)
        }
    }
}

/// Per process: the OS and the bundle are constant. DEBUG `-ZTronClaimRoute anchor|sheetCheck` forces one (the demo's A/B
/// rows); the unit tests set `override`.
enum ControlClaimRoutePolicy {
    @MainActor static var override: ControlClaimCore.Route?
    @MainActor static var route: ControlClaimCore.Route { override ?? launch }
    static let launch: ControlClaimCore.Route = {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-ZTronClaimRoute"), i + 1 < args.count,
           let forced = ControlClaimCore.Route(rawValue: args[i + 1]) { return forced }
        #endif
        return ControlClaimCore.route(osMajor: ZTronDragPathSelector.osMajor,
                                      isAppExtension: SheetSceneSource.isAppExtension(bundleURL: Bundle.main.bundleURL))
    }()
}
#endif
