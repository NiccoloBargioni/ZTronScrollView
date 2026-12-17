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
    /// Stamps the sequence's first touch (time and start point) for the gate. It lives wherever the pan lives (`movePan`).
    private let stamp = SheetTouchStamp()
    /// `SheetMarkSource.source(osMajor:)`; `.none` until a mark exists.
    var markSource = SheetMarkSource.none
    /// Re-attribution (§5 item 1): false declines the drag, because the proxy's host or sheet is stale. Step 5 fills it.
    var reattribute: (() -> Bool)?
    /// The push gate (D94), asked with the pan's translation once the drag is accepted and before UIKit's sheet looks. It
    /// opens the gate by writing the top inset; it never vetoes the drag. A drag that a later recognizer vetoes leaves the gate
    /// open, so `closePushGate` runs at the pan's `.ended` and `.cancelled`, in our own `shouldBegin` veto, at the next
    /// sequence's first touch and at teardown, besides the idle write that restores the room (`SheetProxySync.write`). UIKit
    /// never delivers `.failed` to a target-action. Step 3 fills it.
    var pushGate: ((CGPoint) -> Void)?
    /// Rewrites the top inset from the room when the gate is open. Called at a sequence's first touch, at `.ended` and `.cancelled`
    /// of the pan, in `shouldBegin`'s veto, and by teardown (the shell fills it).
    var closePushGate: (() -> Void)?
    /// Runs first at each sequence's first touch, before the gate reads `touch.location(in:)`: the placement puts the proxy's frame on
    /// the viewport as the leaf last reported it (a stored frame per touch-down, not a conversion per frame of motion).
    var beforeFirstTouch: (() -> Void)?
    /// The pan's target action, for every state it reports (`SheetMoveWatch` samples, step 4).
    var onPanState: ((UIGestureRecognizer.State) -> Void)?
    /// A sequence's first touch went down inside the proxy's frame (the gate accepted it), before the pan decides anything: its place
    /// in viewport space. The owner's catch at touch-down (step 6) starts here.
    var onTouchDown: ((CGPoint) -> Void)?
    /// The sequence's last finger lifted or the touches were cancelled, while the stamp was still undecided (a tap, or a pan that
    /// never began). Never called for a sequence whose pan began: UIKit fails the stamp then, and the pan reports the end.
    var onTouchEnd: (() -> Void)?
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
        stamp.proxy = self
        stamp.onFirstTouch = { [weak self] time, point, window in self?.touchStamped(at: time, in: point, window: window) ?? false }
        stamp.onLaterTouch = { [weak self] time, window in
            _ = self?.receive(touchDownAt: time, location: .zero, isFirstTouch: false, windowPoint: window)
        }
        stamp.beforeFirstTouch = { [weak self] in self?.beforeFirstTouch?() }
        // The end of an accepted sequence (a tap, or a pan that never began): the push gate may have been opened for it, and no pan
        // state will say so (UIKit never delivers `.failed` to a target-action).
        stamp.onEnd = { [weak self] in
            self?.closePushGate?()
            self?.onTouchEnd?()
        }
    }

    /// Safety net for a proxy released while its pan still sits on a host: UIKit keeps the target unretained, so the host would
    /// keep a recognizer aimed at a freed object. `SheetProxyShell.teardown` is the normal path. A last release off the main
    /// thread removes them on the main queue, through the stamp that holds the pan (`movePan`): `self` is not captured. Releases
    /// are on the main thread in practice (the placement and the shell are `@MainActor`); the off-main hop is best effort.
    deinit {
        let stamp = stamp
        Self.onMain { stamp.detach() }
    }

    /// Runs `body` at once on the main thread, else on the main queue.
    nonisolated static func onMain(_ body: @escaping @MainActor () -> Void) {
        if Thread.isMainThread {
            MainActor.assumeIsolated(body)
        } else {
            DispatchQueue.main.async(execute: body)
        }
    }

    /// Nothing hit-tests the proxy: it is the drag source, never a touch target (§5 item 3). Nested proxies are its only subviews,
    /// and they take touches through their own pans.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? { nil }

    /// As SwiftUI's own scroll view answers (K2-K9): a vertical drag that starts on a control scrolls.
    override func touchesShouldCancel(in view: UIView) -> Bool { SheetTouchGate.touchesShouldCancel }

    // MARK: The pan's gate

    /// The first touch of a sequence must start in the proxy's frame (the root-view pan's viewport filter, §5 item 3). The proxy
    /// does not implement `gestureRecognizer(_:shouldReceive:)`: on a `UIScrollView` subclass that would shadow UIKit's own
    /// (private) answer, with no `super` to call. `SheetTouchStamp`, a passive recognizer beside the pan, hands the gate the
    /// first touch instead; `touch.location(in: self)` is in the proxy's bounds whichever view the pan lives on.
    private func touchStamped(at time: TimeInterval, in point: CGPoint, window: CGPoint) -> Bool {
        closePushGate?()
        // `point` is in the proxy's bounds, whose origin is the content offset: the viewport-space point subtracts it.
        guard receive(touchDownAt: time, location: point, isFirstTouch: true, windowPoint: window) else { return false }
        onTouchDown?(CGPoint(x: point.x - bounds.minX, y: point.y - bounds.minY))
        return true
    }

    /// A control claimed this sequence (the owner's `controlClaimed`): the proxy's own pan must not move the proxy, because the sheet
    /// would follow it. The claim lands at 4 pt, before the pan recognizes (10 pt), so `shouldBegin` declines it; a pan that began
    /// first is cancelled by toggling its `isEnabled`. Cleared when the claim ends (`controlClaimEnded`).
    var isClaimedByControl = false {
        didSet {
            guard isClaimedByControl, !oldValue else { return }
            // Off and on again: a pan that began is cancelled, one still possible is reset; the touches stay the control's.
            let pan = panGestureRecognizer
            pan.isEnabled = false
            pan.isEnabled = true
        }
    }

    func receive(touchDownAt time: TimeInterval, location: CGPoint, isFirstTouch: Bool, windowPoint: CGPoint? = nil) -> Bool {
        gate.receive(touchDownAt: time, location: location, proxyFrame: bounds, isFirstTouch: isFirstTouch, windowPoint: windowPoint)
    }

    /// The mark recognizer's output (step 7): a touch began on the viewport.
    func mark(touchDownAt time: TimeInterval, at point: CGPoint? = nil) { gate.mark(touchDownAt: time, at: point) }

    /// Order (§14.2): the gate, then re-attribution, then UIKit's own answer (scroll enabled, axes), then the push gate. A
    /// veto ends the sequence's gate state and closes the push gate: UIKit never delivers `.failed` to a target-action, so a
    /// failed pan is observable only here (and at the next sequence's first touch, `touchStamped`).
    override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard g === panGestureRecognizer else { return super.gestureRecognizerShouldBegin(g) }
        guard !isClaimedByControl, gate.shouldBegin(source: markSource), reattribute?() ?? true,
              super.gestureRecognizerShouldBegin(g) else {
            gate.sequenceEnded()
            closePushGate?()
            return false
        }
        pushGate?(panGestureRecognizer.translation(in: self))
        return true
    }

    @objc func panFired(_ g: UIPanGestureRecognizer) {
        if g.state == .ended || g.state == .cancelled {
            gate.sequenceEnded()
            closePushGate?()
        }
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
        stamp.view?.removeGestureRecognizer(stamp)
        stamp.pan = panGestureRecognizer
        host.addGestureRecognizer(panGestureRecognizer)
        host.addGestureRecognizer(stamp)
    }

    /// The pan back on the proxy, where UIKit made it.
    func restorePan() {
        guard panGestureRecognizer.view !== self else { return }
        movePan(to: self)
    }
}

/// A passive recognizer that reports the first touch of each sequence (its timestamp and its place in the proxy) and the end of a
/// sequence the pan never took. It never begins, never delays or cancels a touch, and needs no delegate. It exists because the
/// proxy cannot answer `shouldReceive` for its pan (see `SheetProxyView.touchStamped`), and because a touch that only lands (a tap
/// on a moving sheet's content, a finger that lifts before the pan's 10 pt) has no pan state to say it ended. Both recognizers get
/// the same touch from the same event, so the timestamps match the mark's (`SheetTouchGate.timeTolerance`). It stays `.possible`
/// until the last finger lifts and then fails: a pan that begins makes UIKit fail it (the pan reports its own end), and it blocks
/// nothing, because nothing requires its failure. The first touch of a sequence is reported by `onFirstTouch`, every later one by `onLaterTouch`.
final class SheetTouchStamp: UIGestureRecognizer {
    /// The view the reported point is in.
    weak var proxy: UIView?
    /// The proxy's pan, once it has been put on a host: the proxy's `deinit` cannot read it, so the stamp keeps it to take both off.
    var pan: UIPanGestureRecognizer?
    /// This sequence's first touch was reported.
    private var started = false
    /// The proxy accepted this sequence's first touch.
    private var accepted = false

    /// Both recognizers off their host (the proxy's `deinit` net).
    func detach() {
        if let pan { pan.view?.removeGestureRecognizer(pan) }
        view?.removeGestureRecognizer(self)
    }
    /// The sequence's first touch and its place in the proxy; true = the proxy accepted it (inside its frame). Only an accepted
    /// sequence reports its end.
    var onFirstTouch: ((_ time: TimeInterval, _ inProxy: CGPoint, _ inWindow: CGPoint) -> Bool)?
    /// Every other touch of an accepted sequence, as it goes down (M3a: a later finger can be the one on the viewport): its time and
    /// its place in the window. The gate keeps it by identity; a sequence whose first touch was refused ignores it.
    var onLaterTouch: ((_ time: TimeInterval, _ inWindow: CGPoint) -> Void)?
    /// Called before the first touch's place in the proxy is read.
    var beforeFirstTouch: (() -> Void)?
    /// The last finger lifted, or the touches were cancelled, before the pan began; only for a sequence whose first touch was accepted.
    var onEnd: (() -> Void)?

    override init(target: Any?, action: Selector?) {
        super.init(target: target, action: action)
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
    }

    convenience init() { self.init(target: nil, action: nil) }

    override func reset() {
        super.reset()
        started = false
        accepted = false
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        var rest = ArraySlice(touches.sorted(by: { $0.timestamp < $1.timestamp }))
        if !started {
            started = true
            if let first = rest.popFirst() {
                beforeFirstTouch?()
                accepted = onFirstTouch?(first.timestamp, first.location(in: proxy), first.location(in: nil)) ?? false
            }
        }
        for touch in rest { onLaterTouch?(touch.timestamp, touch.location(in: nil)) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        guard !(event.allTouches ?? []).contains(where: { $0.phase != .ended && $0.phase != .cancelled }) else { return }
        finish()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { finish() }

    private func finish() {
        state = .failed
        // A sequence the proxy did not accept (a touch outside its frame) is none of its business.
        if accepted { onEnd?() }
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
    /// UIKit's own deceleration ended (it owned the offset until now).
    var onDidEndDecelerating: (() -> Void)?
    /// The sheet's presented controller (step 5 sets it), for the push gate's `sheetNodeCanExpand`. Without one the sheet cannot expand.
    weak var sheetNode: (any SheetPresentationNode)?
    /// The header's room as the last idle sync set it (D94): the push gate's edge. Nil without a room.
    private(set) var room: SheetHeaderRoom?
    /// The top inset the last idle sync wanted: what `closePushGate` restores, and the "inset we wrote" the refresh control's hold is
    /// read against (UIKit's control adds its own inset to `contentInset` itself under `.never`).
    private(set) var wantedTopInset: CGFloat?
    /// The last idle sync's input and the geometry it wrote, while nothing else has touched the proxy's geometry since: an idle sync
    /// with an unchanged input then skips reading and diffing the geometry (only the offset is compared). Cleared by anything that
    /// writes the proxy's geometry outside `sync` (the push gate, the placement's frame, a refresh) and while UIKit owns the offset.
    private var cached: (input: SheetMirrorInput, perAxis: Bool, geometry: SheetProxyGeometry)?
    /// The OS has `bouncesHorizontally` and `bouncesVertically` (17.4+). `sync`'s default; the parameter lets tests run both
    /// branches on every lane.
    static var supportsPerAxisBounce: Bool {
        ProcessInfo.processInfo.isOperatingSystemAtLeast(OperatingSystemVersion(majorVersion: 17, minorVersion: 4, patchVersion: 0))
    }

    init(view: SheetProxyView = SheetProxyView(frame: .zero)) {
        self.view = view
        super.init()
        view.configure()
        view.delegate = self
        view.pushGate = { [weak self] translation in self?.openPushGate(translation: translation) }
        view.closePushGate = { [weak self] in self?.closePushGate() }
    }

    /// The owner calls `teardown()` at dismantle; this is the net for an owner that forgot (on the main queue when the last
    /// release is off the main thread). It undoes what `teardown` does to the view; the shell's own fields die with it.
    deinit {
        let view = view
        SheetProxyView.onMain { Self.dismantle(view) }
    }

    /// Tests set `phaseOverride`: a UIScrollView's `isTracking` cannot be written without a real touch.
    var phaseOverride: SheetProxyPhase?
    var phase: SheetProxyPhase { phaseOverride ?? view.phase(isAnimatingRefreshInset: isAnimatingRefreshInset) }

    // MARK: Idle sync and the push gate (§14.2 step 3)

    /// The idle write: the proxy follows our geometry and offset, only while UIKit does not own the offset
    /// (`SheetProxySync.write`: no write while tracking, dragging, decelerating or animating the refresh inset, and none of the
    /// offset or the inset while refreshing). `mirror` is built from `PanCoordinator.peekEnvironment()` (`SheetMirrorInput.init(environment:…)`);
    /// `room` decides its `headerRoom` here, so the two cannot disagree. The write's `didScroll` comes while UIKit does not own the
    /// offset, and `scrollViewDidScroll` drops it. `supportsPerAxisBounce` is the OS's (17.4+) unless a test says otherwise, so
    /// that both branches run on every lane. Returns what was written.
    @discardableResult
    func sync(_ mirror: SheetMirrorInput, ourOffset: CGPoint, room: SheetHeaderRoom?,
              supportsPerAxisBounce: Bool = SheetProxyShell.supportsPerAxisBounce, atTouchDown: Bool = false) -> SheetProxyWrite {
        self.room = room
        var input = mirror
        input.headerRoom = room != nil
        var phase = self.phase
        // A touch-down sync (before the pan decides anything): the touch makes `isTracking` true, but nothing is dragging yet.
        if atTouchDown { phase.isTracking = false }
        #if DEBUG
        ZTronRenderCounters.increment("uikit.sheet.sync")
        #endif
        // UIKit may own more than the offset while it animates or refreshes: the next sync reads the geometry afresh.
        if phase.ownsOffset || phase.isRefreshing { cached = nil }
        let write: SheetProxyWrite
        if let cached, cached.input == input, cached.perAxis == supportsPerAxisBounce, !phase.ownsOffset, !phase.isRefreshing {
            write = SheetProxySync.write(wanted: cached.geometry, ourOffset: ourOffset, current: cached.geometry,
                                         proxyOffset: view.contentOffset, phase: phase, room: room)
        } else {
            #if DEBUG
            ZTronRenderCounters.increment("uikit.sheet.sync.geometry")
            #endif
            let wanted = SheetProxyView.comparable(SheetProxyMirror.geometry(input), supportsPerAxisBounce: supportsPerAxisBounce)
            wantedTopInset = wanted.contentInset.top
            write = SheetProxySync.write(wanted: wanted, ourOffset: ourOffset,
                                         current: view.geometry(supportsPerAxisBounce: supportsPerAxisBounce),
                                         proxyOffset: view.contentOffset, phase: phase, room: room)
            cached = phase.ownsOffset || phase.isRefreshing ? nil : (input, supportsPerAxisBounce, wanted)
        }
        if write.geometry != nil { pushGateIsOpen = false }   // the idle write restores the wanted inset
        view.apply(write, supportsPerAxisBounce: supportsPerAxisBounce)
        return write
    }

    /// Something outside `sync` wrote the proxy's geometry (the placement's frame): the next sync reads it afresh.
    func invalidateGeometryCache() { cached = nil }

    /// D94's push gate, asked from the pan's `shouldBegin` with the pan's translation: with the header collapsed, a push up on a
    /// sheet that can still expand moves the proxy's top edge to where the proxy stands, so UIKit's sheet finds it at its top and
    /// expands. It writes only `contentInset.top`; the next idle `sync` restores the room (it writes the wanted inset whenever it
    /// differs). A drag that fails after this leaves the gate open until that write, because target actions never report `.failed`.
    func openPushGate(translation: CGPoint) {
        guard let room else { return }
        let y = view.contentOffset.y
        guard room.opensPushGate(proxyY: y, translation: translation, sheetCanExpand: sheetNode?.sheetNodeCanExpand ?? false) else { return }
        view.contentInset.top = SheetHeaderRoom.pushGateTopInset(proxyY: y)
        pushGateIsOpen = true
        cached = nil
    }

    /// Closes the push gate: the top inset back to what the last idle sync wanted, whenever it differs (a drag that a later
    /// recognizer vetoed or that failed leaves it open, and the idle write waits for UIKit to be done with the offset).
    func closePushGate() {
        // Only an inset this gate wrote: the refresh control adds its own to `contentInset` (measured under `.never`), and a pan's
        // end must not take it away (UIKit would then subtract it again at `endRefreshing`).
        guard pushGateIsOpen else { return }
        pushGateIsOpen = false
        guard let wantedTopInset, view.contentInset.top != wantedTopInset else { return }
        view.contentInset.top = wantedTopInset
        cached = nil
    }
    /// The gate wrote `contentInset.top` and nothing has restored it yet (`closePushGate`, or an idle sync's write of the wanted inset).
    private var pushGateIsOpen = false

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

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) { onDidEndDecelerating?() }

    /// Dismantle: the pan back on the proxy and out of the host, the proxy out of its superview, no delegate and no hooks, so
    /// nothing of ours stays in the sheet's views.
    func teardown() {
        closePushGate()
        Self.dismantle(view)
        onBeginDragging = nil
        onDidScroll = nil
        onWillEndDragging = nil
        onDidEndDragging = nil
        onDidEndDecelerating = nil
        sheetNode = nil
        room = nil
        wantedTopInset = nil
        cached = nil
    }

    /// The view's part of the dismantle.
    private static func dismantle(_ view: SheetProxyView) {
        view.restorePan()
        view.removeFromSuperview()
        view.delegate = nil
        view.reattribute = nil
        view.pushGate = nil
        view.closePushGate = nil
        view.onPanState = nil
        view.onTouchDown = nil
        view.onTouchEnd = nil
        view.beforeFirstTouch = nil
    }
}
#endif
