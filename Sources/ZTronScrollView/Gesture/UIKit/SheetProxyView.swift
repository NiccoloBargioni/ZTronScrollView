#if canImport(UIKit) && os(iOS)
import UIKit

// D87's sheet drag source, the UIKit shell's view and delegate (design docs/design/SHEET-parity.md §5 items 2, 4, 5, 8 and 9; build
// plan §14.2 step 2). The decisions are `SheetProxyCore`'s (pure, 100 % in `SheetProxyCoreTests`); this file reads UIKit into them
// and applies what they return. No `PanCoordinator` wiring and no placement yet (steps 3 to 5): the hooks are closures the later
// steps fill. Public UIKit only. Nothing creates a proxy while `SheetProxyGate.isLive` is false.

/// The proxy: a clear `UIScrollView` that nothing hit-tests, whose pan is the drag source in a sheet.
///
/// Because `hitTest` returns nil, a pan that stays on the proxy never receives a touch: the pan must live on a host view
/// (`movePan(to:)`, the sheet's root view or the deepest view that holds the viewport) for any drag to begin. UIKit made the
/// pan on the proxy; `restorePan()` puts it back for teardown.
@MainActor
final class SheetProxyView: UIScrollView, UIGestureRecognizerDelegate {
    /// The proxy pan's per-sequence gate (viewport filter and the touch-down mark).
    private(set) var gate = SheetTouchGate()
    /// `SheetMarkSource.source(osMajor:)`; `.none` until a mark exists.
    var markSource = SheetMarkSource.none
    /// Re-attribution (§5 item 1): false declines the drag, because the proxy's host or sheet is stale. Step 5 fills it.
    var reattribute: (() -> Bool)?
    /// The push gate (D94), asked with the pan's translation once the drag is accepted and before UIKit's sheet looks. It
    /// opens the gate by writing the top inset; it never vetoes the drag. A drag that fails after this leaves the gate open
    /// until the next idle write, which restores the room (`SheetProxySync.write` writes the wanted inset whenever it
    /// differs), so no `.failed` cleanup exists (target actions never report `.failed`). Step 3 fills it.
    var pushGate: ((CGPoint) -> Void)?
    /// The pan's target action, for every state it reports (`SheetMoveWatch` samples, step 4).
    var onPanState: ((UIGestureRecognizer.State) -> Void)?
    /// UIKit's own `maximumNumberOfTouches`, restored when zoom is off.
    private static let defaultMaximumTouches = UIScrollView(frame: .zero).panGestureRecognizer.maximumNumberOfTouches

    /// The constants of the shell. Called once, by `SheetProxyShell`.
    func configure() {
        contentInsetAdjustmentBehavior = .never
        scrollsToTop = false
        showsHorizontalScrollIndicator = false
        showsVerticalScrollIndicator = false
        backgroundColor = .clear
        isOpaque = false
        isAccessibilityElement = false
        accessibilityElementsHidden = true
        canCancelContentTouches = true
        panGestureRecognizer.addTarget(self, action: #selector(panFired(_:)))
    }

    /// Safety net for a proxy released while its pan still sits on a host: UIKit keeps the target unretained, so the host would
    /// keep a recognizer aimed at a freed object. `SheetProxyShell.teardown` is the normal path.
    deinit {
        MainActor.assumeIsolated { panGestureRecognizer.view?.removeGestureRecognizer(panGestureRecognizer) }
    }

    /// Nothing hit-tests the proxy: it is the drag source, never a touch target (§5 item 3). Nested proxies are its only subviews,
    /// and they take touches through their own pans.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? { nil }

    /// As SwiftUI's own scroll view answers (K2-K9): a vertical drag that starts on a control scrolls.
    override func touchesShouldCancel(in view: UIView) -> Bool { SheetTouchGate.touchesShouldCancel }

    // MARK: The pan's gate

    /// The first touch of a sequence must start in the proxy's frame (the root-view pan's viewport filter, §5 item 3);
    /// `touch.location(in: self)` is in the proxy's bounds whichever view the pan lives on. Scoped to the pan: any other
    /// recognizer UIKit delegates to the proxy is not filtered and does not touch the gate.
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard g === panGestureRecognizer else { return true }
        return receive(touchDownAt: touch.timestamp, location: touch.location(in: self), isFirstTouch: g.numberOfTouches == 0)
    }

    func receive(touchDownAt time: TimeInterval, location: CGPoint, isFirstTouch: Bool) -> Bool {
        gate.receive(touchDownAt: time, location: location, proxyFrame: bounds, isFirstTouch: isFirstTouch)
    }

    /// The mark recognizer's output (step 7): a touch began on the viewport.
    func mark(touchDownAt time: TimeInterval) { gate.mark(touchDownAt: time) }

    /// Order (§14.2): the gate, then re-attribution, then UIKit's own answer (scroll enabled, axes), then the push gate. A
    /// veto ends the sequence's gate state.
    override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard g === panGestureRecognizer else { return super.gestureRecognizerShouldBegin(g) }
        guard gate.shouldBegin(source: markSource), reattribute?() ?? true, super.gestureRecognizerShouldBegin(g) else {
            gate.sequenceEnded()
            return false
        }
        pushGate?(panGestureRecognizer.translation(in: self))
        return true
    }

    @objc func panFired(_ g: UIPanGestureRecognizer) {
        if g.state == .ended || g.state == .cancelled { gate.sequenceEnded() }
        onPanState?(g.state)
    }

    // MARK: Geometry

    /// The proxy's geometry as the core reads it back. Before 17.4 `bounces` bounces both axes, so both per-axis flags read as it.
    func geometry(supportsPerAxisBounce: Bool) -> SheetProxyGeometry {
        var g = SheetProxyGeometry()
        g.size = bounds.size
        g.contentSize = contentSize
        g.contentInset = SheetProxyInsets(top: contentInset.top, left: contentInset.left,
                                          bottom: contentInset.bottom, right: contentInset.right)
        g.bounces = bounces
        g.bouncesHorizontally = bounces
        g.bouncesVertically = bounces
        if supportsPerAxisBounce, #available(iOS 17.4, *) {
            g.bouncesHorizontally = bouncesHorizontally
            g.bouncesVertically = bouncesVertically
            g.bounces = bouncesHorizontally || bouncesVertically   // 17.4+: `bounces` reads true only when both axes bounce
        }
        g.alwaysBounceHorizontal = alwaysBounceHorizontal
        g.alwaysBounceVertical = alwaysBounceVertical
        g.isScrollEnabled = isScrollEnabled
        g.isDirectionalLockEnabled = isDirectionalLockEnabled
        let touches = panGestureRecognizer.maximumNumberOfTouches
        g.maximumTouches = touches == Self.defaultMaximumTouches ? nil : touches
        return g
    }

    /// `wanted` as `geometry(supportsPerAxisBounce:)` will read it back, so the core's diff sees no change.
    static func comparable(_ wanted: SheetProxyGeometry, supportsPerAxisBounce: Bool) -> SheetProxyGeometry {
        guard !supportsPerAxisBounce else { return wanted }
        var g = wanted
        g.bouncesHorizontally = wanted.bounces
        g.bouncesVertically = wanted.bounces
        return g
    }

    /// Applies what `SheetProxySync.write` marked, and nothing else: UIKit adjusts or clamps the offset when an inset or the
    /// content size is set, even to the value it holds, and calls `didScroll` at once. `supportsPerAxisBounce`: the OS has
    /// `bouncesHorizontally` and `bouncesVertically` (17.4+), decided by the caller so that both branches run on every lane.
    func apply(_ write: SheetProxyWrite, supportsPerAxisBounce: Bool) {
        if let g = write.geometry { setGeometry(g, supportsPerAxisBounce: supportsPerAxisBounce) }
        if let offset = write.offset { setContentOffset(offset, animated: false) }
    }

    private func setGeometry(_ g: SheetProxyGeometry, supportsPerAxisBounce: Bool) {
        if bounds.size != g.size { frame.size = g.size }
        contentInset = UIEdgeInsets(top: g.contentInset.top, left: g.contentInset.left,
                                    bottom: g.contentInset.bottom, right: g.contentInset.right)
        contentSize = g.contentSize
        bounces = g.bounces
        alwaysBounceHorizontal = g.alwaysBounceHorizontal
        alwaysBounceVertical = g.alwaysBounceVertical
        if supportsPerAxisBounce, #available(iOS 17.4, *) {
            bouncesHorizontally = g.bouncesHorizontally
            bouncesVertically = g.bouncesVertically
        }
        isScrollEnabled = g.isScrollEnabled
        isDirectionalLockEnabled = g.isDirectionalLockEnabled
        panGestureRecognizer.maximumNumberOfTouches = g.maximumTouches ?? Self.defaultMaximumTouches
    }

    /// The proxy's state as the core reads it. `isAnimatingRefreshInset` belongs to the shell.
    func phase(isAnimatingRefreshInset: Bool) -> SheetProxyPhase {
        SheetProxyPhase(isTracking: isTracking, isDragging: isDragging, isDecelerating: isDecelerating,
                        isAnimatingRefreshInset: isAnimatingRefreshInset, isRefreshing: refreshControl?.isRefreshing ?? false)
    }

    // MARK: Where the pan lives

    /// The pan on a host: the sheet's root view or the deepest view that holds the viewport (§5 item 3). `receive` filters its
    /// touches to the proxy's frame.
    func movePan(to host: UIView) {
        panGestureRecognizer.view?.removeGestureRecognizer(panGestureRecognizer)
        host.addGestureRecognizer(panGestureRecognizer)
    }

    /// The pan back on the proxy, where UIKit made it.
    func restorePan() {
        guard panGestureRecognizer.view !== self else { return }
        movePan(to: self)
    }
}

/// The proxy's delegate: UIKit's calls mapped to the core, outputs as closures (the coordinator's proxy entries, step 4).
@MainActor
final class SheetProxyShell: NSObject, UIScrollViewDelegate {
    let view: SheetProxyView
    /// The refresh control's begin and end inset animation (§5 item 6), until it settles. Set by the refresh host (step 8).
    var isAnimatingRefreshInset = false
    var onBeginDragging: (() -> Void)?
    /// An accepted `didScroll`: UIKit owns the offset (`SheetProxySync.acceptsDidScroll`), the proxy's offset as is.
    var onDidScroll: ((CGPoint) -> Void)?
    /// `willEndDragging`: its velocity (pt/ms, content direction) and the proxy's offset. The shell then stops UIKit's deceleration
    /// (R2).
    var onWillEndDragging: ((_ velocity: CGPoint, _ offset: CGPoint) -> Void)?
    var onDidEndDragging: ((_ willDecelerate: Bool) -> Void)?
    /// The sheet's presented controller (step 5 sets it), for the push gate's `sheetNodeCanExpand`. Without one the sheet cannot expand.
    weak var sheetNode: (any SheetPresentationNode)?
    /// The header's room as the last idle sync set it (D94): the push gate's edge. Nil without a room.
    private(set) var room: SheetHeaderRoom?

    init(view: SheetProxyView = SheetProxyView(frame: .zero)) {
        self.view = view
        super.init()
        view.configure()
        view.delegate = self
        view.pushGate = { [weak self] translation in self?.openPushGate(translation: translation) }
    }

    /// The owner calls `teardown()` at dismantle; this is the net for an owner that forgot.
    deinit { MainActor.assumeIsolated { teardown() } }

    var phase: SheetProxyPhase { view.phase(isAnimatingRefreshInset: isAnimatingRefreshInset) }

    // MARK: Idle sync and the push gate (§14.2 step 3)

    /// The idle write: the proxy follows our geometry and offset, only while UIKit does not own the offset
    /// (`SheetProxySync.write`: no write while tracking, dragging, decelerating or animating the refresh inset, and none of the
    /// offset or the inset while refreshing). `mirror` is built from `PanCoordinator.peekEnvironment()` (`SheetMirrorInput.init(environment:…)`);
    /// `room` decides its `headerRoom` here, so the two cannot disagree. The write's `didScroll` comes while UIKit does not own the
    /// offset, and `scrollViewDidScroll` drops it. `supportsPerAxisBounce`: the OS has per-axis bounce (17.4+), decided by the
    /// caller so that both branches run on every lane. Returns what was written.
    @discardableResult
    func sync(_ mirror: SheetMirrorInput, ourOffset: CGPoint, room: SheetHeaderRoom?, supportsPerAxisBounce: Bool) -> SheetProxyWrite {
        self.room = room
        var input = mirror
        input.headerRoom = room != nil
        let wanted = SheetProxyView.comparable(SheetProxyMirror.geometry(input), supportsPerAxisBounce: supportsPerAxisBounce)
        let write = SheetProxySync.write(wanted: wanted, ourOffset: ourOffset,
                                         current: view.geometry(supportsPerAxisBounce: supportsPerAxisBounce),
                                         proxyOffset: view.contentOffset, phase: phase, room: room)
        view.apply(write, supportsPerAxisBounce: supportsPerAxisBounce)
        return write
    }

    /// D94's push gate, asked from the pan's `shouldBegin` with the pan's translation: with the header collapsed, a push up on a
    /// sheet that can still expand moves the proxy's top edge to where the proxy stands, so UIKit's sheet finds it at its top and
    /// expands. It writes only `contentInset.top`; the next idle `sync` restores the room (it writes the wanted inset whenever it
    /// differs). A drag that fails after this leaves the gate open until that write, because target actions never report `.failed`.
    func openPushGate(translation: CGPoint) {
        guard let room else { return }
        let y = view.contentOffset.y
        guard room.opensPushGate(proxyY: y, translation: translation, sheetCanExpand: sheetNode?.sheetNodeCanExpand ?? false) else { return }
        view.contentInset.top = SheetHeaderRoom.pushGateTopInset(proxyY: y)
    }

    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) { onBeginDragging?() }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard SheetProxySync.acceptsDidScroll(phase) else { return }
        onDidScroll?(scrollView.contentOffset)
    }

    func scrollViewWillEndDragging(_ scrollView: UIScrollView, withVelocity velocity: CGPoint,
                                   targetContentOffset: UnsafeMutablePointer<CGPoint>) {
        onWillEndDragging?(velocity, scrollView.contentOffset)
        targetContentOffset.pointee = SheetRelease.uikitTarget(contentOffset: scrollView.contentOffset)
    }

    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        onDidEndDragging?(decelerate)
    }

    /// Dismantle: the pan back on the proxy and out of the host, the proxy out of its superview, no delegate and no hooks, so
    /// nothing of ours stays in the sheet's views.
    func teardown() {
        view.restorePan()
        view.removeFromSuperview()
        view.delegate = nil
        view.reattribute = nil
        view.pushGate = nil
        view.onPanState = nil
        onBeginDragging = nil
        onDidScroll = nil
        onWillEndDragging = nil
        onDidEndDragging = nil
        sheetNode = nil
        room = nil
    }
}
#endif
