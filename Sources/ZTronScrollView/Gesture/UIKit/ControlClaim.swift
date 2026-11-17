#if canImport(UIKit) && os(iOS)
import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

// The control claim's UIKit shell (open item 47, option B2; SPEC S2 amendment 2026-11-16; design
// docs/design/UIKIT-control-claim.md §2). Below D60's N, in the outermost `ZTronScrollView` that opted into
// `.inNativeScrollView`: one window recognizer keeps a mostly horizontal drag that starts on a `UISlider` or a `UISwitch` for
// the control, so SwiftUI's vertical `ScrollView` around the view no longer takes it from the control. The rules live in
// `ControlClaimCore`; this file reads public UIKit values, forwards them and sets the recognizer's state. Nothing runs per
// frame: touch time only.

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

/// Where the claim finds the view's viewport at a touch-down: the anchor's bounds (the representable) or the frame route A's
/// leaf stored (17.x, SPIKE).
@MainActor protocol ControlClaimPlace: AnyObject {
    /// The touch's point in viewport space, and whether it lies in the viewport.
    func locate(_ touch: UITouch) -> (local: CGPoint, inViewport: Bool)
    /// The deepest view known to hold the viewport, from the touch's hit view: B2's host stop tests its ancestors.
    func tip(above hit: UIView?) -> UIView?
}

/// Installed on the window by `ControlClaimAnchorView`. It cancels and delays no touches and cannot be prevented.
final class ControlClaimRecognizer: UIGestureRecognizer {
    /// Where the viewport is: the anchor, or route A's frame store.
    weak var place: (any ControlClaimPlace)?
    /// The sequence's `place.tip(above:)`, read at touch-down.
    private weak var tip: UIView?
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
        guard ControlClaimCore.tracks(touches: touches.count, eventTouches: event.allTouches?.count ?? 0,
                                      inViewport: inViewport, control: control) else {
            state = .failed
            return
        }
        claimed = control
        tip = place?.tip(above: touch.view)
        #if DEBUG
        ZTronRenderCounters.increment(tip == nil ? "claim.tip.none" : tip is UIScrollView ? "claim.tip.scroll" : "claim.tip.view")
        #endif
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

    func tip(above hit: UIView?) -> UIView? { self }
}

// MARK: - SPIKE: route A (17.x): no UIKit view in SwiftUI's content (design §9)

/// Route A: a pure SwiftUI leaf stores the viewport's `.global` frame (window space, S1); one main-queue hop after it
/// appears the recognizer goes on the key window. No view is inserted anywhere: the touch's own hit view gives B2's tip.
@MainActor final class ControlClaimRoute: ObservableObject, ControlClaimPlace {
    private(set) lazy var recognizer = ControlClaimRecognizer(place: self)
    private(set) var global: CGRect = .zero
    private var wanted = false
    private var pending = false

    init() {
        #if DEBUG
        ZTronRenderCounters.increment("claim.made")
        #endif
    }

    func note(_ frame: CGRect) {
        global = frame
        #if DEBUG
        ZTronRenderCounters.increment("claim.route.action")
        #endif
    }

    func appear(owner: any ControlClaimOwner) {
        recognizer.owner = owner
        wanted = true
        guard !pending else { return }
        pending = true
        DispatchQueue.main.async {
            MainActor.assumeIsolated {
                self.pending = false
                guard self.wanted else { return }
                let window = Self.keyWindow()
                self.recognizer.install(on: window)
                #if DEBUG
                ZTronRenderCounters.increment(window == nil ? "claim.route.nowindow" : "claim.route.installed")
                #endif
            }
        }
    }

    func disappear() {
        wanted = false
        recognizer.install(on: nil)
        #if DEBUG
        ZTronRenderCounters.increment("claim.route.removed")
        #endif
    }

    static func keyWindow() -> UIWindow? {
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        return windows.first(where: \.isKeyWindow) ?? windows.first
    }

    func locate(_ touch: UITouch) -> (local: CGPoint, inViewport: Bool) {
        let p = touch.location(in: nil)
        return (CGPoint(x: p.x - global.minX, y: p.y - global.minY), global.contains(p))
    }

    /// The deepest superview of the hit view whose bounds hold the viewport's visible part (S1's walk, from the touch).
    func tip(above hit: UIView?) -> UIView? {
        guard let window = hit?.window else { return nil }
        let visible = global.intersection(window.bounds).insetBy(dx: 1, dy: 1)
        guard !visible.isNull, !visible.isEmpty else { return nil }
        var v = hit
        while let x = v, x !== window {
            if x.convert(x.bounds, to: nil).contains(visible) { return x }
            v = x.superview
        }
        return nil
    }
}

/// Route A's leaf: pure SwiftUI, so the page holds no UIKit view.
@available(iOS 16.0, *)
struct ControlClaimRouteLeaf: View {
    let owner: any ControlClaimOwner
    @StateObject private var route = ControlClaimRoute()

    var body: some View {
        Color.clear
            .onGeometryChange(for: CGRect.self) { proxy in
                #if DEBUG
                MainActor.assumeIsolated { ZTronRenderCounters.increment("claim.route.transform") }
                #endif
                return proxy.frame(in: .global)
            } action: { route.note($0) }
            .onAppear { route.appear(owner: owner) }
            .onDisappear { route.disappear() }
            .allowsHitTesting(false)
    }
}

/// SPIKE: route A on 17.x, or anywhere with `-ZTronClaimRouteA`; the representable elsewhere.
enum ControlClaimRoutePolicy {
    static let usesRouteA: Bool = {
        if ProcessInfo.processInfo.arguments.contains("-ZTronClaimRouteA") { return true }
        if ProcessInfo.processInfo.arguments.contains("-ZTronClaimRouteRepresentable") { return false }
        if #available(iOS 18.0, *) { return false }
        if #available(iOS 17.0, *) { return true }
        return false
    }()
}

/// The claim in the view's background (`ControlClaimAttach`): route A's leaf or the representable.
struct ControlClaimHost: View {
    let owner: any ControlClaimOwner

    var body: some View {
        if ControlClaimRoutePolicy.usesRouteA {
            if #available(iOS 16.0, *) {
                ControlClaimRouteLeaf(owner: owner)
            } else {
                ControlClaimAnchor(owner: owner).allowsHitTesting(false)
            }
        } else {
            ControlClaimAnchor(owner: owner).allowsHitTesting(false)
        }
    }
}

/// Hosts the anchor. Attached by `ControlClaimAttach` (`PanGestureAdapter.swift`) only where the claim is built.
struct ControlClaimAnchor: UIViewRepresentable {
    /// A class reference: stable across body evaluations, so SwiftUI never updates the anchor for it.
    let owner: any ControlClaimOwner

    func makeUIView(context: Context) -> ControlClaimAnchorView {
        let view = ControlClaimAnchorView()
        view.isUserInteractionEnabled = false
        #if DEBUG
        ZTronRenderCounters.increment("claim.made")
        #endif
        return view
    }

    func updateUIView(_ view: ControlClaimAnchorView, context: Context) { view.recognizer.owner = owner }

    static func dismantleUIView(_ view: ControlClaimAnchorView, coordinator: ()) { view.recognizer.install(on: nil) }
}
#endif
