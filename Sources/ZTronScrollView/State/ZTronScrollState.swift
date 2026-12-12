import SwiftUI
import ZTronScrollPhysics

/// Single source of truth for a scroll view (SPEC S11, design §1-2). Deliberately **not** `ObservableObject` (R1):
/// observing it as a whole would wake every reader every frame. On 17+ direct reads inside any body track the one
/// property read; on 15-16 use `ZTronScrollReader` (same granularity).
@MainActor
public final class ZTronScrollState {
    let storage: any StateStorage
    let usesLayoutProtocol: Bool
    let usesNamedCoordinateSpace: Bool
    let usesGeometryChange: Bool
    /// The content's and the header's layer group (M8b-3 seamless header): `geometryGroup()` (17+) or
    /// `compositingGroup()`. Fixed here like the other render paths (R6): the branch never changes the identity.
    let usesGeometryGroup: Bool
    /// Gesture and completion paths, fixed here like the render paths (R6): a body that read the switch would flip
    /// branch when it re-evaluates under another forced set and rebuild the content (DBG-s1).
    let usesSpatialEvents: Bool
    /// The iOS 15-16 UIKit touch observer feeds the observer stream (SPEC S2 amendment, D31); fixed here like the others.
    /// Never together with `SpatialEventGesture`.
    let usesUIKitTouchObserver: Bool
    let usesMagnifyGesture: Bool
    let usesAnimationCompletion: Bool
    let probe = PresentationBox()

    public weak var delegate: (any ZTronScrollViewDelegate)?
    /// M7: geometry / phase / visibility observers; they run inside `deliverPending` after the delegate (cold).
    let observers = ObserverHub()

    // UIKit knobs (cold, not observed; the pan reads them per event).
    public var isScrollEnabled = true
    public var isPagingEnabled = false
    public var bounces = true
    public var alwaysBounceVertical = false
    public var alwaysBounceHorizontal = false
    public var isDirectionalLockEnabled = false
    public var decelerationRate: ZTronDecelerationRate = .normal
    /// Past the zoom limits a pinch rubber-bands (log space) and springs back on release (SPEC S6).
    public var bouncesZoom = true
    /// Zoom limits as set by the container (`zoomRange`); resolved against the geometry on every resize.
    var zoomLimits = ZoomLimits() { didSet { if zoomLimits != oldValue { resolveZoomLimits() } } }
    private(set) var resolvedZoom: ClosedRange<CGFloat> = 1...1
    public var minimumZoomScale: CGFloat { resolvedZoom.lowerBound }
    public var maximumZoomScale: CGFloat { resolvedZoom.upperBound }
    /// Zooming is enabled iff max > min (default 1...1, as in UIKit).
    public var isZoomEnabled: Bool { ZoomLimits.isZoomEnabled(resolvedZoom) }
    /// Developer inset on top of the safe area (UIKit `contentInset`); changes follow the inset-only rule (M5 section 6).
    public var contentInset = EdgeInsets() { didSet { if contentInset != oldValue { adjustedInputsChanged() } } }
    /// Which safe-area edges are added to the inset; `.automatic` = the scrollable axes' edges. Set before the view appears.
    public var contentInsetAdjustmentBehavior = ZTronContentInsetAdjustmentBehavior.automatic {
        didSet { if contentInsetAdjustmentBehavior != oldValue { adjustedInputsChanged() } }
    }
    /// `contentInset` + the safe area on the adjusted edges + the refresh hold (cold: publishes on the metrics channel).
    public var adjustedContentInset: EdgeInsets { storage.metrics.adjustedContentInset }
    /// The inset a refreshing edge keeps open for its indicator (M8b), already part of `adjustedContentInset`.
    var refreshHoldInset: EdgeInsets { storage.metrics.refreshHold }
    /// The refresh coordinator that answers `beginRefreshing` / `endRefreshing` (the container owns it, M8b).
    weak var refresh: RefreshCoordinator?
    /// The scroll indicators' fade controller (M8-1): the container's overlay attaches it while it is on screen;
    /// `flashScrollIndicators()` asks it.
    weak var indicatorController: IndicatorController?
    /// A `didScroll` flush happened (the end of `deliverPending`, ≤ 1 per frame while a finger or a motion writes): the
    /// pan hands it to the refresh engine as a sample.
    var onFlush: (() -> Void)?
    /// `setRefreshHold(_:followsOffset: true)` runs the inset-only path with this hold instead of the stored one.
    private var holdOverride: EdgeInsets?
    /// The animation of the run-loop turn of the last inset-only viewport change (an app's `withAnimation` around a
    /// `.safeAreaInset` or a bar: SwiftUI animates the container's frame, the report arrives after layout) and the adjusted
    /// inset it wrote; nil when that change had none. Cold, never published: the refresh indicator moves its base with it
    /// (`RefreshBaseFollow`, fix round 2 of M8b-s6).
    private(set) var insetFollow: InsetFollow?
    private var insetFollowSerial: UInt64 = 0
    struct InsetFollow {
        var serial: UInt64
        var animation: Animation
        var insets: EdgeInsets
    }
    /// The `onZTronScrollReachEdge` registrations, evaluated at every flush and metrics change (M8b).
    private(set) var reachEdgeWatchers: [ReachEdgeWatcher] = []
    private var isEvaluatingReachEdges = false
    /// Scrollable axes (set by the container); decides the adjusted edges and the paging axes.
    var scrollAxes: Axis.Set = .vertical
    /// A developer `defaultScrollAnchor(_:for: .sizeChanges)` replaces the center rule (the only override of SPEC S7).
    var sizeChangesAnchor: UnitPoint?
    /// `defaultScrollAnchor(_:for: .initialOffset)`: where the content starts, applied once at the first layout (M6 s3).
    var initialOffsetAnchor: UnitPoint?
    /// `defaultScrollAnchor(_:for: .alignment)`: where content that fits sits, and the point of a view-aligned item that meets the container.
    /// A write publishes the content's alignment (`alignmentChanged()`); the container's body writes
    /// `alignmentAnchorCold` instead (no publish during a body) and publishes from its hooks.
    var alignmentAnchor: UnitPoint? {
        get { alignmentAnchorCold }
        set {
            alignmentAnchorCold = newValue
            alignmentChanged()
        }
    }
    /// The anchor's cold value (the container's body writes it; `alignmentChanged()` reads it).
    var alignmentAnchorCold: UnitPoint?
    /// cost4-A: the container's header slots (`HeaderOverlay` with its lift) are attached from the first evaluation that
    /// has a header and kept from then on (a cold latch, written by the container's body, never published). Before that
    /// they drew nothing; leaving them out keeps their view types off a header-less container's first appearance.
    var headerSlotsAttached = false
    private var alignmentTicketKey: AlignmentKey?
    private var alignmentTicketValue: Double = 0
    /// Keeps a `scrollPosition` binding and this view in step (M6 s3); cold.
    let positionDriver = PositionDriver()
    weak var targetRegistry: (any ScrollTargetRegistry)?
    /// The scroll targets (`ztronScrollID`) registered inside this view (M6): owned here, searched by the proxy.
    let targets: TargetRegistry
    /// What decides where a release lands (member or environment twin, resolved by the container; M6). Cold.
    var targetBehavior: AnyZTronScrollTargetBehavior?
    /// `targetBehavior`, else paging while the `isPagingEnabled` knob is set: the knob is the paging behavior with
    /// UIKit's page length (the viewport; public `.paging` pages by the unobscured container, D27), and an explicit
    /// behavior wins over it.
    var effectiveTargetBehavior: AnyZTronScrollTargetBehavior? {
        targetBehavior ?? (isPagingEnabled ? AnyZTronScrollTargetBehavior.pagingKnob : nil)
    }
    /// Called once per release with the offset its motion lands at (the position driver's write-back hook, M6).
    var onReleaseTargetDecided: ((CGPoint) -> Void)?
    /// The environment of the container, captured cold by its leaf: what `ZTronScrollTargetBehaviorContext` reads. The
    /// environment carries this state (and the scope that lists it), so the leaf owns the box and the state only
    /// points at it: a strong copy here would make the state own itself.
    private weak var environmentBox: TargetEnvironmentBox?
    var targetEnvironment: EnvironmentValues { environmentBox?.values ?? EnvironmentValues() }
    func adoptEnvironment(_ box: TargetEnvironmentBox) { environmentBox = box }
    /// Velocity (pt/s) of the motion the last `interrupt()` stopped; zero if nothing was running (fling acceleration).
    private(set) var lastInterruptedVelocity = CGVector.zero

    /// Clock source for motion start times; tests inject a deterministic one. Same timebase as `step(to:)` dates.
    var now: () -> TimeInterval = { Date().timeIntervalSinceReferenceDate }

    // Non-observed motion state.
    private enum MotionKind { case animation, deceleration, zoomBounce }
    /// Programmatic zoom: `timing` (UIKit's fixed-duration ease-in-out, D22) runs the progress f 0 -> 1;
    /// scale = z0 + (z1 - z0)·f, and the unscaled point `u` slides from viewport point `p0` to `p1` (the visible
    /// center), so there is no jump at the start. Native interpolates the scale and the offset the same way.
    private struct ZoomAnimation {
        var timing: ZoomTiming
        var u: CGPoint, p0: CGPoint, p1: CGPoint
        var z0: CGFloat, z1: CGFloat
        var endOffset: CGPoint
    }
    private struct ClockMotion {
        var x: AxisMotion, y: AxisMotion
        var zoomAnimation: ZoomAnimation?
        var bounce: ZoomMotion?
        var kind: MotionKind = .animation
        /// Display scale for the pixel snap at the end of a deceleration (0 = no snap).
        var snapScale: CGFloat = 0
    }
    private var motion: ClockMotion?
    private var transactionToken: UInt64?
    private var generation: UInt64 = 0
    /// Item 64 (header-first-use): an app's offset command made before the first layout (`onAppear` runs before the
    /// viewport's first report: the appear-time `withAnimation { scroll(to:) }` idiom), which the first layout carries out
    /// with its metrics. Nothing is drawn before it, so `TransformHost` draws a transaction motion in its spare scalar
    /// only (`preLayoutTicket`); the first layout keeps the app's offset (`firstLayoutTarget`, not clamped: the content's
    /// size may not be known yet) and starts an animated command from where the content first appears
    /// (`resumeFirstLayoutMotion`). A newer command or a finger drops it (`beginIntervention`).
    private struct FirstLayoutMotion {
        /// The command's offset, as the app passed it.
        let target: CGPoint
        /// `scroll(to:)`: its transaction motion's token; nil for `setContentOffset`.
        var token: UInt64?
        /// `scroll(to:)`: the animation of the transaction it was made in, as the container's `.transaction` hook first
        /// sees it after the call (`noteAnimatedTransaction(_:)`); nil: none (drawn at its target from the first frame).
        var animation: Animation?
        /// `setContentOffset(_:animated: true)`: its clock spring (re-planned by the first layout).
        var clock = false
    }
    private var firstLayoutMotion: FirstLayoutMotion?
    /// Item 89: the presentation when the first command was made before the first layout (the start edge, as a rule). An
    /// animated motion starts from it at the layout, not from where a pre-layout clock tick left the presentation (a first
    /// layout 0.45 s late drew a spring 80 % of its way), and not from an earlier command's unanimated write either (a
    /// newer command supersedes it: it starts from where the content first appears, as before).
    private var preLayoutOrigin: CGPoint?
    private var settleTicks = 0
    private var batchDepth = 0
    private var batchStart: (CGPoint, CGFloat)?
    private var pendingEndNotification = false
    private var pendingEndDecelerating = false
    /// `scrollToTop(animated:)` was accepted: `didScrollToTop` follows the end-of-motion callbacks.
    private var pendingDidScrollToTop = false
    private var didScrollPending = false
    private var didZoomPending = false
    private var pendingEndZoomScale: CGFloat?
    /// The zoom bounce settled; the coordinator rebases a still-running pan onto the settled offset.
    var onZoomBounceSettled: (() -> Void)?
    /// `beginZooming()` ran but no scale change was written yet (willBeginZooming is deferred to the first change).
    private var willBeginZoomingPending = false
    private var didBeginZooming = false
    private var deferScroll = false
    // Resize watch (M5 section 8).
    private var isResizeOpen = false
    private var resizeSawAnimation = false
    private var resizeIdleTicks = 0
    private var resizeStableTicks = 0
    private var resizeLast: (CGPoint, CGFloat)?
    /// Sticky resize intent (D17): captured from the last user/programmatic state before the first resize and reused
    /// for every following resize until the user or code moves the view (`beginIntervention()`). Never re-derived
    /// from a clamped post-resize state, so an even number of rotations restores the offset and scale exactly.
    private(set) var resizeIntent: ResizeIntent?
    /// What was actually DRAWN before the first idle geometry mutation of the current run-loop turn (ZTronMapKit
    /// discipline, D16/D17). SwiftUI can deliver one rotation as several updates in ONE turn (the new safe area on the
    /// old size, the GeometryReader's reflowed content, then the size): a resize opening later in that turn captures
    /// its intent from this origin, not from the half-mutated metrics. Cleared by `endOfTurn()` (main-queue hop).
    private struct TurnOrigin {
        var snapshot: ResizeCommit.Snapshot
        var header: CGFloat
        var offset: CGPoint
        var zoom: CGFloat
        /// R1-RC1-2: the turn's content-size change was adopted in an animation that moves the drawn padding: the
        /// shape effects (`ContentShapeShift`) carry it, so a resize opened later in the turn does not interpolate it again.
        var shapeAnimated = false
    }
    private var turnOrigin: TurnOrigin?
    private var turnHopPending = false
    private var resizeOpenedThisTurn = false
    private var idleGeometryChangedThisTurn = false
    /// Post-resize settle window (D19), counted in run-loop turns from `closeResize()`: a content size or inset that
    /// lands a frame after the viewport (slow reflow, M5 section 9; a late safe-area settle) is still part of the
    /// resize, so it realises the sticky intent (ZTronMapKit: restore the normalized centre on every bounds change)
    /// instead of following the idle `.sizeChanges` rule, and does not drop the intent.
    private var postResizeTurns = 0
    /// M5 hook for view-aligned targets (M6 s2, M5 §6): the registered item that was aligned before a resize, per axis
    /// (the paging index of the view-aligned case). Re-aligned when the resize closes and while the settle window is open.
    private var resizeAlignedIDs: (x: AnyHashable?, y: AnyHashable?)?
    private var settledThisTurn = false
    /// Scaling header (M8b-3, cold): the container's `withScalingHeader` values and the measured `.fit` height; resolved
    /// against the viewport width in `applyViewport`, so a rotation's new resting height is part of the same commit.
    var headerSpec: HeaderSizing?
    var headerNatural: CGFloat?
    /// The latest `.fit` measurement and the width it was taken at, recorded synchronously by the header's layout pass
    /// (16+ `HeaderSlotLayout`, 15 the measuring pass): a viewport commit at that width adopts it in the same update, so
    /// the state's `R` and the layout's agree in the commit (a rotation or an animated resize moves both together).
    var headerNaturalLive: (width: CGFloat, height: CGFloat)?
    /// A viewport resize commit is open (the 15-path `.fit` measuring pass joins it in the same update).
    var isResizeInFlight: Bool { isResizeOpen }
    /// How many `.fit` measurements changed the natural height (per state; the tests' counter).
    var headerMeasurements = 0
    /// A `snapHeader(to:)` made before the header metrics exist, applied unanimated by the first `setHeaderMetrics`.
    var pendingHeaderSnap: ZTronHeaderSnapTarget?
    /// `.fit`: the transaction of the latest update that reached the header's content (`HeaderHost`'s `.transaction`
    /// reader) and the run-loop turn it was seen in (`headerTurn`). A re-measurement made in the same turn is adopted in
    /// it, so the content's inset and the header's frame move in the change's own animation (review d16: an animated
    /// content change landed the new `R` in one unanimated frame, a 150 pt jump of the whole content).
    var headerContentTransaction: (transaction: Transaction, turn: Int)?
    /// Advanced once per run-loop turn that saw a header transaction (a measurement compares turns, never times).
    var headerTurn = 0
    var headerTurnAdvanceScheduled = false
    private var headerOverride: HeaderMetrics??
    /// D64: the keyboard probe's latest value (`setKeyboardExtension`), committed by the next viewport report.
    private var keyboardProbe: CGFloat = 0
    private var keyboardCommitScheduled = false
    /// A deceleration ended in this flush: `.afterFinishAccelerating` looks at the rest once the flush is over.
    private var headerSettlePending = false

    /// Chooses the storage once; the path never flips afterwards (R6).
    public init() {
        if ZTronAvailability.isAvailable(.perPropertyObservation), #available(iOS 17, *) {
            storage = ObservationStorage()
        } else {
            storage = ChannelStorage()
        }
        usesLayoutProtocol = ZTronAvailability.isAvailable(.layoutProtocol)
        usesNamedCoordinateSpace = ZTronAvailability.isAvailable(.namedCoordinateSpace)
        usesGeometryGroup = ZTronAvailability.isAvailable(.geometryGroup)
        usesGeometryChange = ZTronAvailability.isAvailable(.geometryChange)
        usesSpatialEvents = ZTronAvailability.isAvailable(.spatialEvents)
        usesUIKitTouchObserver = ZTronAvailability.isAvailable(.uikitTouchObserver) && !usesSpatialEvents
        usesMagnifyGesture = ZTronAvailability.isAvailable(.magnifyGesture)
        usesAnimationCompletion = ZTronAvailability.isAvailable(.animationCompletion)
        targets = TargetRegistry(usesGeometryChange: usesGeometryChange)
        targets.state = self
        targetRegistry = targets
        observers.requestDelivery = { [weak self] in self?.deliverObservers() }
        positionDriver.state = self
        onReleaseTargetDecided = { [positionDriver] landing in positionDriver.releaseDecided(landing) }
    }

    /// State used by readers created outside any scroll view.
    static let orphan = ZTronScrollState()

    // MARK: Public reads (hot: presentation values; each tracks only itself)

    public var contentOffset: CGPoint { storage.presentationOffset }
    public var zoomScale: CGFloat { storage.presentationZoom }
    public var phase: ZTronScrollPhase { storage.phase }
    public var isTracking: Bool { storage.isTracking }
    public var isDragging: Bool { storage.isDragging }
    public var isDecelerating: Bool { storage.isDecelerating }
    public var isScrollAnimating: Bool { storage.isScrollAnimating }
    public var isZoomAnimating: Bool { storage.isZoomAnimating }
    public var isZooming: Bool { storage.isZooming }
    public var isZoomBouncing: Bool { storage.isZoomBouncing }
    public var geometry: ZTronScrollGeometry { ZTronScrollGeometry(storage: storage) }

    // MARK: Internal reads

    func peekGeometry() -> ZTronScrollGeometry { ZTronScrollGeometry(storage: storage, isTracked: false) }
    var peek: StorageSnapshot { storage.snapshot() }
    var isClockRunning: Bool { storage.isClockRunning }
    var activeTransactionToken: UInt64? { transactionToken }

    /// Runs `transform` against a recording geometry and returns the channels it touched (fallback path only).
    func discoverChannels<V>(_ transform: (ZTronScrollGeometry) -> V) -> Set<StateChannel>? {
        guard let channelStorage = storage as? ChannelStorage else { return nil }
        let recorder = ChannelRecorder()
        channelStorage.recorder = recorder
        defer { channelStorage.recorder = nil }
        _ = transform(ZTronScrollGeometry(storage: storage))
        return recorder.touched
    }

    // MARK: Batches

    /// Everything that writes runs in a batch: at most one publish per channel and one `didScroll` per batch.
    /// `deferScroll`: the outermost batch only marks `didScroll` pending (finger writes, clock ticks); the caller flushes
    /// with `deliverPending()` once per frame.
    func batch(deferScroll defer_: Bool = false, _ body: () -> Void) {
        if batchDepth == 0 {
            let s = storage.snapshot()
            batchStart = (s.presentationOffset, s.presentationZoom)
            deferScroll = defer_
        }
        batchDepth += 1
        storage.beginBatch()
        body()
        storage.endBatch()
        batchDepth -= 1
        guard batchDepth == 0 else { return }
        let s = storage.snapshot()
        if let b = batchStart, b.1 != s.presentationZoom { didZoomPending = true }
        let moved = batchStart.map { $0.0 != s.presentationOffset || $0.1 != s.presentationZoom } ?? false
        batchStart = nil
        if moved { didScrollPending = true }
        if !deferScroll { deliverPending() }
    }

    /// Delegate notifications collected by batches, in UIKit order: didScroll, then the end-of-motion callbacks.
    func deliverPending() {
        if didZoomPending {
            didZoomPending = false
            #if DEBUG
            ZTronRenderCounters.increment("didZoom")
            #endif
            notifyDidZoom()
        }
        if didScrollPending {
            didScrollPending = false
            #if DEBUG
            ZTronRenderCounters.increment("didScroll")
            #endif
            notifyDidScroll()
        }
        if pendingEndDecelerating {
            pendingEndDecelerating = false
            notifyDidEndDecelerating()
            headerSettlePending = true
        }
        if pendingEndNotification {
            pendingEndNotification = false
            notifyDidEndScrollingAnimation()
        }
        if let scale = pendingEndZoomScale {
            pendingEndZoomScale = nil
            notifyDidEndZooming(atScale: scale)
        }
        if pendingDidScrollToTop, motion == nil, transactionToken == nil {
            pendingDidScrollToTop = false
            notifyDidScrollToTop()
        }
        deliverObservers()
        evaluateReachEdges()
        onFlush?()
        if headerSettlePending {
            headerSettlePending = false
            settleHeaderSnap()
        }
    }

    /// Finger / clock writes are unanimated (cancels an in-flight SwiftUI animation without a jump).
    /// `body` in a transaction with `animation`, or as is when there is none.
    func withAnimationIfAny(_ animation: Animation?, _ body: () -> Void) {
        if let animation { withAnimation(animation, body) } else { body() }
    }

    func unanimated(_ body: () -> Void) {
        if ZTronAvailability.isAvailable(.keyPathTransaction), #available(iOS 17, *) {
            withTransaction(\.disablesAnimations, true, body)
        } else {
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t, body)
        }
    }

    // MARK: Writers (design §2)

    /// Finger (M3): target and presentation.
    func track(offset: CGPoint, zoom: CGFloat) {
        beginIntervention()
        batch { unanimated { writeBoth(offset: offset, zoom: zoom) } }
    }

    /// The user or code is about to move the view: any resize in flight commits and the sticky intent is dropped.
    private func beginIntervention() {
        if let h = storage.snapshot().metrics.header, h.keepsLiftConsumed || h.keepsBounce { releaseLiftLatch() }   // D100, before the window closes
        drawnMotionOpen = false                // D79: the user or code moves the view: no SwiftUI-drawn motion to catch
        pendingDidScrollToTop = false          // a newer command or a finger supersedes a scroll to top in flight
        positionDriver.interventionBegan()
        resizeIntent = nil
        turnOrigin = nil                      // the new offset is the truth for the rest of this turn
        idleGeometryChangedThisTurn = false
        settledThisTurn = false
        postResizeTurns = 0
        resizeAlignedIDs = nil
        #if DEBUG
        closeReason = "intervention"
        #endif
        if isResizeOpen { closeResize() }
        firstLayoutMotion = nil                // item 64: a newer command or a finger supersedes one held for the first layout
    }

    // MARK: Turn origin (D16/D17: the resize intent is captured from the drawn geometry)

    /// Called BEFORE an idle geometry mutation (content size or insets while no resize is open, whether or not motion
    /// runs): remembers the drawn geometry and presentation once per turn, so a viewport size change later in the same
    /// turn captures its intent from what is on screen, and schedules the end-of-turn hop.
    private func noteIdleGeometryChange(before old: StorageSnapshot) {
        let m = old.metrics
        guard !isResizeOpen, m.viewportSize.width > 0, m.viewportSize.height > 0 else { return }
        if turnOrigin == nil, m.contentSize.width > 0, m.contentSize.height > 0 {
            turnOrigin = TurnOrigin(snapshot: m.resize.current, header: m.headerObscured,
                                    offset: old.presentationOffset, zoom: old.presentationZoom)
            #if DEBUG
            dbg("origin captured vp:\(f(m.resize.current.viewport)) content:\(f(m.resize.current.contentSize)) insets:\(f(m.resize.current.insets)) o:\(f(old.presentationOffset)) z:\(f(old.presentationZoom))")
            #endif
        }
        idleGeometryChangedThisTurn = true
        scheduleTurnHop()
    }

    /// One main-queue hop per turn: everything SwiftUI delivers synchronously in this turn runs before `endOfTurn()`.
    private func scheduleTurnHop() {
        guard !turnHopPending else { return }
        turnHopPending = true
        DispatchQueue.main.async { [weak self] in MainActor.assumeIsolated { self?.endOfTurn() } }
    }

    /// The run-loop turn ended: the origin is gone (the next turn draws the mutated geometry). An idle geometry change
    /// that was NOT part of a resize is an app action (a list grew, bars changed): the sticky intent is stale and the
    /// next resize captures from the drawn state; the offset itself followed the `.sizeChanges` rule (kept / clamped, D16).
    func endOfTurn() {
        turnHopPending = false
        turnOrigin = nil
        if idleGeometryChangedThisTurn, !resizeOpenedThisTurn, !isResizeOpen, resizeIntent != nil,
           postResizeTurns == 0, !settledThisTurn {
            resizeIntent = nil
            #if DEBUG
            dbg("intent dropped at end of turn")
            #endif
        }
        idleGeometryChangedThisTurn = false
        resizeOpenedThisTurn = false
        settledThisTurn = false
        if postResizeTurns > 0 {
            postResizeTurns -= 1
            if postResizeTurns > 0 { scheduleTurnHop() } else { resizeAlignedIDs = nil }
        }
    }

    /// The settle window is open: a few turns after a close, with the sticky intent still valid, no resize open and
    /// nothing moving. An idle geometry change arriving now realises the intent (`settleOffset`).
    private var isInSettleWindow: Bool {
        postResizeTurns > 0 && resizeIntent != nil && !isResizeOpen
            && motion == nil && transactionToken == nil && !storage.isTracking && !storage.isZooming
    }

    /// `intent` realised in the geometry of `m` (ZTronMapKit `contentOffset(normalizedCenter:)`), clamped in the
    /// library geometry. Marks the turn as settling, so `endOfTurn()` keeps the intent.
    private func settleOffset(_ intent: ResizeIntent, in m: ScrollMetrics) -> (offset: CGPoint, scale: CGFloat) {
        settledThisTurn = true
        let r = ResizeMath.realize(intent, viewport: m.viewportSize, content: m.contentSize, insets: m.adjustedContentInset,
                                   header: m.headerObscured, focus: sizeChangesAnchor ?? .center, limits: zoomLimits,
                                   alignment: contentAlignment, headerGeometry: HeaderMath.resizeGeometry(m))
        let g = ResizeMath.geometry(viewport: m.viewportSize, content: m.contentSize, insets: m.adjustedContentInset,
                                    alignment: contentAlignment, reach: HeaderMath.resizeReach(m))   // D100: the settle clamp
        return (g.clamped(r.offset, at: r.scale), r.scale)
    }

    #if DEBUG
    // DEBUG event-log instrumentation (resize ordering probe; temporary).
    private var closeReason = "?"
    private func dbg(_ s: String) { ZTronRenderCounters.event(s) }
    private func f(_ v: CGFloat) -> String { String(format: "%.1f", v) }
    private func f(_ s: CGSize) -> String { "\(f(s.width))x\(f(s.height))" }
    private func f(_ p: CGPoint) -> String { "(\(f(p.x)),\(f(p.y)))" }
    private func f(_ e: EdgeInsets) -> String { "[\(f(e.top)),\(f(e.leading)),\(f(e.bottom)),\(f(e.trailing))]" }
    #endif

    private func writeBoth(offset: CGPoint, zoom: CGFloat) {
        awaitsFirstSample = false
        if let t = liftTransition, abs(offset.y - t.end) < 0.5 { liftTransition = nil }
        storage.targetOffset = offset
        storage.presentationOffset = offset
        storage.targetZoom = zoom
        storage.presentationZoom = zoom
    }

    /// Item 84 (d100-seams2): a clock motion started by a call outside a tick (`setContentOffset(_:animated: true)`) holds
    /// its END as the target from the call (the contract: `TargetPresentationTests`, `ScrollToTests`) and gets its first
    /// sample at the next tick. A frame rendered between the two drew the end (27.0 preferred, once, under load: 157 → 700
    /// → 145). While this is set the hosts draw the presentation (the motion's origin, no movement) where they read the
    /// target (`drawnTargetOffset`); the first sample's write (`writeBoth`) or a cancel clears it.
    private(set) var awaitsFirstSample = false

    /// The target the hosts draw: the target offset, or the presentation while a clock motion awaits its first sample.
    var drawnTargetOffset: CGPoint { awaitsFirstSample ? storage.presentationOffset : storage.targetOffset }

    func setMetrics(_ metrics: ScrollMetrics) {
        batch {
            var m = metrics
            m.alignment = storage.snapshot().metrics.alignment   // the state's own (D75: `alignmentChanged()`)
            m.adjustedContentInset = Self.adjusted(contentInset: m.contentInset, safe: m.safeAreaInsets,
                                                   behavior: contentInsetAdjustmentBehavior, axes: scrollAxes,
                                                   hold: m.refreshHold, header: m.header)
            syncCommit(&m, open: false)
            storage.metrics = m
        }
        resolveZoomLimits()
        positionDriver.layoutChanged()
    }

    static func adjusted(contentInset: EdgeInsets, safe: EdgeInsets, behavior: ZTronContentInsetAdjustmentBehavior,
                         axes: Axis.Set, hold: EdgeInsets = EdgeInsets(), header: HeaderMetrics? = nil) -> EdgeInsets {
        let e = behavior.edges(for: axes)
        return EdgeInsets(top: contentInset.top + (e.contains(.top) ? safe.top : 0) + hold.top + (header?.resting ?? 0),
                          leading: contentInset.leading + (e.contains(.leading) ? safe.leading : 0) + hold.leading,
                          bottom: contentInset.bottom + (e.contains(.bottom) ? safe.bottom : 0) + hold.bottom,
                          trailing: contentInset.trailing + (e.contains(.trailing) ? safe.trailing : 0) + hold.trailing)
    }

    /// Keeps the committed geometry equal to the metrics unless a resize is in flight (then only `current` moves).
    private func syncCommit(_ m: inout ScrollMetrics, open: Bool) {
        let snap = ResizeCommit.Snapshot(viewport: m.viewportSize, contentSize: m.contentSize, insets: m.adjustedContentInset,
                                         header: HeaderMath.resizeGeometry(m))
        m.resize.current = snap
        m.resize.header = m.headerObscured
        if !open { m.resize.previous = snap; m.resize.stepFallback = nil; m.resize.outer = nil }
    }

    /// Measured, unscaled content size (cold, `!=`-guarded by the storage). A change with the viewport unchanged follows
    /// the `.sizeChanges` rule; during a resize it re-derives the committed target (slow reflow, M5 section 9).
    func setContentSize(_ size: CGSize) {
        let old = storage.snapshot()
        guard size != old.metrics.contentSize else { return }
        let hadContent = old.metrics.contentSize.width > 0 && old.metrics.contentSize.height > 0
        let idle = motion == nil && transactionToken == nil && !storage.isTracking && !storage.isZooming
            && old.metrics.viewportSize.width > 0
        batch {
            var m = old.metrics
            m.contentSize = size
            if isResizeOpen {
                let before = m.shape
                syncCommit(&m, open: true)
                m.shapeBase = m.shapeBase + (m.shape - before)   // R1-RC1-1: the reflow is no write of the shape's animation
                // The reflowed content size is placed by the same intent (D17): the normalized centre is relative to
                // the zoomed content, so the drawn centre follows the reflow; at fit stays at fit.
                let r = ResizeMath.resolve(size: m.resize.current.viewport, offset: old.targetOffset, scale: old.targetZoom,
                                           insetsAnimated: m.resize.current.insets, commit: m.resize, limits: zoomLimits,
                                           alignment: contentAlignment, paging: isPagingEnabled ? scrollAxes : [])
                // Commit and target in ONE unanimated write: the measurement arrives inside the system's rotation
                // transaction, and a metrics publish made there would let the offset animate behind the commit (a
                // frame drawn with the new content size and the old offset, D16).
                unanimated {
                    storage.metrics = m
                    storage.targetOffset = r.offset
                    storage.targetZoom = r.scale
                }
                #if DEBUG
                dbg("cs open \(f(old.metrics.contentSize))->\(f(size)) vp:\(f(old.metrics.viewportSize)) wroteTarget:\(r.offset != old.targetOffset || r.scale != old.targetZoom) o:\(f(r.offset)) z:\(f(r.scale))")
                #endif
                return
            }
            noteIdleGeometryChange(before: old)
            syncCommit(&m, open: false)
            // D75: the measurement is adopted in the animation of the transaction its change came in (the container's
            // and the content's `.transaction` hooks, `animationInTurn`): the content's shape (`ContentShapeShift`) and
            // the clamped offset below move on the change's curve, as the content's own rows do. None: instantaneous.
            // Not in a resize's settle window (the slow reflow below is the resize's: unanimated, D17).
            let settling = size.width > 0 && size.height > 0 && isInSettleWindow && resizeIntent != nil
            let follow = hadContent && !settling ? positionDriver.animationInTurn : nil
            // The keep / clamp rule's offset (idle, not settling), resolved before the metrics publish.
            let kept: CGPoint? = idle && hadContent && !settling ? keptOffset(old: old, new: m) : nil
            let offsetMoves = kept.map { $0 != old.presentationOffset } ?? false
            // The metrics are written in it when the shape's drawn padding moves (content that fits), on its plain curve: a
            // catch must not cut the shape (C10). When only the offset moves with them (no pad change), they go out in the
            // clamp's own catchable write: the 15–16 header reads both in one animatable input, and an unanimated metrics
            // write in the turn of an animated clamp lands that clamp in one frame there (27.0 forced, bottom shrink),
            // while a second animation for the metrics in that turn (plain beside catchable) drops its frames.
            let z0 = old.presentationZoom
            let padOld = ResizeMath.geometry(viewport: old.metrics.viewportSize, content: old.metrics.contentSize,
                                             insets: old.metrics.adjustedContentInset, alignment: old.metrics.alignment.content,
                                             reach: nil)
                .alignmentPadding(at: z0)
            let padNew = ResizeMath.geometry(viewport: m.viewportSize, content: m.contentSize, insets: m.adjustedContentInset,
                                             alignment: m.alignment.content, reach: nil).alignmentPadding(at: z0)
            let together = offsetMoves && follow != nil && padOld == padNew
            // R1-RC1-1: a resize's slow reflow is unanimated (D17): it moves the shape's base, not its animatable data.
            if settling { m.shapeBase = m.shapeBase + (m.shape - old.metrics.shape) }
            if !together { withAnimationIfAny(padOld != padNew ? follow : nil) { storage.metrics = m } }
            if padOld != padNew, follow != nil { turnOrigin?.shapeAnimated = true }
            #if DEBUG
            if follow != nil { dbg("cs follow \(f(old.metrics.contentSize))->\(f(size))") }
            if !(idle && hadContent) { dbg("cs idle-skip \(f(old.metrics.contentSize))->\(f(size)) vp:\(f(old.metrics.viewportSize)) idle:\(idle) hadContent:\(hadContent) wroteOffset:false") }
            #endif
            guard idle, hadContent else { return }
            #if DEBUG
            ZTronRenderCounters.increment("resize.contentSizeIdle")   // a content-size change with no resize open
            #endif
            if size.width > 0, size.height > 0, isInSettleWindow, let intent = resizeIntent {
                // Slow reflow (M5 section 9): the content size landed a frame after the resize closed. Still the resize:
                // the sticky intent is realised in the new geometry (presentation + target, unanimated), never the
                // keep / clamp rule, and the intent survives the turn.
                let r = settleOffset(intent, in: m)
                if r.offset != old.presentationOffset || r.scale != old.presentationZoom {
                    unanimated { writeBoth(offset: r.offset, zoom: r.scale) }
                }
                #if DEBUG
                dbg("cs settle \(f(old.metrics.contentSize))->\(f(size)) vp:\(f(old.metrics.viewportSize)) turns:\(postResizeTurns) \(f(old.presentationOffset))->\(f(r.offset)) z:\(f(r.scale))")
                #endif
                return
            }
            let z = old.presentationZoom
            let o = kept ?? old.presentationOffset
            if o != old.presentationOffset {
                if let follow {
                    // D75: the clamp on the change's curve; a SwiftUI-drawn library motion, so a touch catches it where
                    // it is drawn (D79). The shape is not pinned by such a catch (C10).
                    noteSwiftUIDrawnMotion()
                    withAnimation(catchable(follow)) {
                        if together { storage.metrics = m }
                        writeBoth(offset: o, zoom: z)
                    }
                } else {
                    unanimated { writeBoth(offset: o, zoom: z) }
                }
            }
            #if DEBUG
            dbg("cs idle \(f(old.metrics.contentSize))->\(f(size)) vp:\(f(old.metrics.viewportSize)) wroteOffset:\(o != old.presentationOffset) \(f(old.presentationOffset))->\(f(o)) z:\(f(z))")
            #endif
        }
        resolveZoomLimits()
        positionDriver.layoutChanged()
        applyPendingHeaderSnap()
    }

    /// The `.sizeChanges` rule's offset for a content-size change with no resize open: the anchor's content point kept, or
    /// the old offset clamped to the new geometry, at the drawn zoom.
    private func keptOffset(old: StorageSnapshot, new m: ScrollMetrics) -> CGPoint {
        let z = old.presentationZoom
        let o = old.presentationOffset
        guard let a = sizeChangesAnchor else {
            let gNew = makeZoomGeometry(m)
            var kept = gNew.clamped(o, at: z)
            // D100: the header's place in the travel (dead zone, band progress, collapsed) is kept, then clamped.
            if let y = HeaderMath.keepTravel(offsetY: o.y, old: old.metrics, new: m, zoom: z) {
                kept.y = gNew.y.bounds(at: z).clamped(y)
            }
            return kept
        }
        // D100: the `.sizeChanges` anchor places by the content's own bounds (Q7), inside the motion range.
        let gOld = makeZoomGeometry(old.metrics, reach: false), gNew = makeZoomGeometry(m, reach: false)
        let pOld = CGPoint(x: gOld.x.insets.start + (gOld.x.viewportLength - gOld.x.insets.total) * a.x,
                           y: gOld.y.insets.start + (gOld.y.viewportLength - gOld.y.insets.total) * a.y)
        let u = ZoomSolver.contentPoint(under: pOld, offset: o, scale: z, geometry: gOld)
        return ZoomSolver.offset(keeping: u, under: pOld, scale: z, geometry: gNew, clamped: true)
    }

    /// Where content sits on an axis where it is smaller than the viewport (design M2 section 5): the published value
    /// (`ScrollMetrics.alignment`, D75), read untracked. See `resolvedAlignment()`.
    var contentAlignment: UnitPoint { storage.snapshot().metrics.alignment.content }

    /// D75: the content's alignment and the header's lift alignment. Centered once zooming is enabled (SPEC S6), the native
    /// top-leading default otherwise, or the `.alignment` anchor. With a scaling header, `fittingContent:` decides
    /// (SPEC S10 Placement): `.topAligned` (D63) zeroes the vertical alignment (the content starts at the header's bottom
    /// edge: review d16, centred content sat 119 pt below it); `.headerPinned` keeps it (the gap opens below the header);
    /// `.headerFollows` keeps it and lifts the header by the same alignment (`liftY`; vertical axis only: a banner never
    /// moves vertically).
    func resolvedAlignment() -> ContentAlignment {
        let a = alignmentAnchorCold ?? (isZoomEnabled ? .center : .topLeading)
        guard let spec = headerSpec else { return ContentAlignment(content: a, liftY: 0) }
        switch spec.fitting {
        case .topAligned: return ContentAlignment(content: UnitPoint(x: a.x, y: 0), liftY: 0)
        case .headerPinned: return ContentAlignment(content: a, liftY: 0)
        case .headerFollows: return ContentAlignment(content: a, liftY: scrollAxes.contains(.vertical) ? a.y : 0)
        }
    }

    /// D75: what decides the content's alignment besides the zoom default (the container's body reads `alignmentTicket`).
    struct AlignmentKey: Equatable {
        var fitting: ZTronHeaderFittingContent?
        var anchor: UnitPoint?
        /// D100: a `fittingScroll:` change is adopted in its transaction too (`fittingScrollChanged()`).
        var fittingScroll: ZTronHeaderFittingScroll? = nil
    }

    /// D75: a number that changes whenever `key` does (cold, read in the container's body like
    /// `PositionDriver.ticket(for:)`): an animatable `PositionTicket` driven by it makes the container's `.transaction`
    /// hook see the transaction of a `fittingContent:` or anchor change, which `alignmentChanged()` then adopts.
    func alignmentTicket(_ key: AlignmentKey) -> Double {
        if key != alignmentTicketKey {
            alignmentTicketKey = key
            alignmentTicketValue += 1
        }
        return alignmentTicketValue
    }

    /// D75: publishes `resolvedAlignment()` when it changed (the anchor, the zoom default, `fittingContent:`), in the
    /// animation of the transaction the change came in (`withAnimation { fitting = … }` animates the content's shape,
    /// `ContentShapeShift`); unanimated while a resize is in flight (the resize draws the committed alignment). Never
    /// from a body: the container calls it from its hooks.
    func alignmentChanged() {
        let next = resolvedAlignment()
        let old = storage.snapshot().metrics
        guard next != old.alignment else { return }
        #if DEBUG
        dbg("align \(old.alignment.content.x),\(old.alignment.content.y)/\(old.alignment.liftY) -> \(next.content.x),\(next.content.y)/\(next.liftY) txAnim:\(positionDriver.animationInTurn != nil)")
        #endif
        withAnimationIfAny(isResizeOpen ? nil : positionDriver.animationInTurn) {
            batch {
                var m = storage.snapshot().metrics
                let before = m.shape
                m.alignment = next
                // R1-RC1-1: unanimated while a resize draws: the base moves, an animation of the shape in flight keeps its curve.
                if isResizeOpen { m.shapeBase = m.shapeBase + (m.shape - before) }
                storage.metrics = m
                // D100: a `fittingContent:` (or zoom-default) change moves the lift share of a collapse travel: the
                // header keeps its place in it (collapsed stays collapsed, S10), in the change's animation. At rest only.
                let s = storage.snapshot()
                if !isResizeOpen, sizeChangesAnchor == nil, s.phase == .idle, !s.isTracking, m.viewportSize.height > 0,
                   let y = HeaderMath.keepTravel(offsetY: s.presentationOffset.y, old: old, new: m,
                                                 zoom: s.presentationZoom) {
                    let oy = makeZoomGeometry(m).y.bounds(at: s.presentationZoom).clamped(y)
                    if oy != s.presentationOffset.y {
                        writeBoth(offset: CGPoint(x: s.presentationOffset.x, y: oy), zoom: s.presentationZoom)
                    }
                }
            }
        }
    }

    /// Solver geometry for `metrics` (adjusted insets included). D100: with the vertical reach of a scaling header's
    /// collapse travel (`HeaderMath.reach`, the motion range: gestures, commands, clamps); `reach: false` gives the
    /// content's own bounds (reach-edge, the size anchors).
    func makeZoomGeometry(_ m: ScrollMetrics? = nil, reach: Bool = true) -> ZoomGeometry {
        let m = m ?? storage.snapshot().metrics
        return ResizeMath.geometry(viewport: m.viewportSize, content: m.contentSize, insets: m.adjustedContentInset,
                                   alignment: contentAlignment, reach: reach ? motionReach(m) : nil)
    }

    /// The vertical reach of the MOTION range (`HeaderMath.reach` is the drawn one). D108 `fittingScroll: .collapse(rest:
    /// .expanded)`: while no finger holds the content and the content fits (its own range is empty, at the presentation
    /// zoom), the travel is not part of the range: a release springs back to rest like a bounce and a command clamps to rest,
    /// so the header never stays collapsed where a UIKit large title cannot. Content that overflows (by less than the
    /// travel: UIKit snaps the title to its nearer end there, measured G0b) keeps the travel, so `.expanded` is
    /// `.nearestEnd` there; longer content has no travel to add.
    private func motionReach(_ m: ScrollMetrics) -> AxisReach? {
        guard let r = HeaderMath.reach(m) else { return nil }
        guard !fingerHolds, m.header?.fittingScroll.rest == .expanded else { return r }
        let own = ResizeMath.geometry(viewport: m.viewportSize, content: m.contentSize, insets: m.adjustedContentInset,
                                      alignment: contentAlignment, reach: nil).y.bounds(at: storage.snapshot().presentationZoom)
        return own.max - own.min > 0.5 ? r : nil
    }

    /// Re-resolves fit/fill for the current geometry; a scale outside the new range is clamped around the visible
    /// center (unanimated; one didZoom + didScroll). Not while a resize is in flight: the effect clamps and
    /// `closeResize()` commits.
    private func resolveZoomLimits() {
        let m = storage.snapshot().metrics
        let range = zoomLimits.resolve(unscaledContentSize: m.contentSize, viewportSize: m.viewportSize,
                                       insets: ResizeMath.axisInsets(m.adjustedContentInset))
        resolvedZoom = range
        alignmentChanged()   // D75: the zoom default (centred once zooming is enabled)
        let s = storage.snapshot()
        guard !isResizeOpen, !range.contains(s.presentationZoom), m.viewportSize.width > 0, m.viewportSize.height > 0,
              !storage.isZooming else { return }
        let r = ZoomSolver.zoom(to: s.presentationZoom, anchoredAtVisibleCenterOf: s.presentationOffset,
                                currentScale: s.presentationZoom, limits: range, geometry: makeZoomGeometry(m))
        batch { unanimated { writeBoth(offset: r.offset, zoom: r.scale) } }
    }

    // MARK: Refresh (SPEC S9, design M8b)

    /// UIKit `UIRefreshControl.beginRefreshing()`: opens the hold of `edge`, scrolls to reveal it when the content sits at
    /// that edge (otherwise only the mode changes: the indicator spins off screen), and runs NO action. A no-op without
    /// a refresher on `edge` or while one is running. While a finger is down it waits for the lift.
    public func beginRefreshing(edge: Edge = .top) { refresh?.begin(edge, runAction: false) }

    /// UIKit `endRefreshing()`: ends a refresh begun by `beginRefreshing()` or by a pull (a running action is cancelled).
    /// The hold clears once the minimum visible time has passed; a no-op when nothing is refreshing.
    public func endRefreshing(edge: Edge = .top) { refresh?.end(edge) }

    /// Sets the whole refresh hold (the coordinator sums its edges). `followsOffset == false` changes the bounds only: the
    /// offset stays where the finger or the release left it, so a hold opened at the lift lets the release pipeline spring
    /// an over-pull to `-(aci.top + H)` (changing the bounds mid-drag would remap the rubber band and make the content
    /// jump, M5 section 5). `true` is the inset-only rule of M5 section 6: an offset at (or inside) the start edge follows
    /// it, in the caller's transaction, so clearing a hold returns the content to rest inside `resetAnimation`.
    func setRefreshHold(_ hold: EdgeInsets, followsOffset: Bool) {
        guard hold != storage.snapshot().metrics.refreshHold else { return }
        if followsOffset {
            holdOverride = hold
            adjustedInputsChanged()
            holdOverride = nil
            return
        }
        batch {
            var m = storage.snapshot().metrics
            m.refreshHold = hold
            m.adjustedContentInset = Self.adjusted(contentInset: m.contentInset, safe: m.safeAreaInsets,
                                                   behavior: contentInsetAdjustmentBehavior, axes: scrollAxes, hold: hold,
                                                   header: m.header)
            syncCommit(&m, open: isResizeOpen)
            storage.metrics = m
            notifyAdjustedInsetChange()
        }
        resolveZoomLimits()
    }

    /// The refresh hold's bounds change with an offset derived from the new metrics (`keep`: the new metrics → the offset,
    /// `nil` = it stays), the bounds and the offset in ONE unanimated write. Review R1: written in two transactions (the
    /// bounds in the caller's, the offset in `setContentOffset`'s own `unanimated`), SwiftUI flushed the first one in the
    /// second's `willSet` (`ObservationCenter.invalidate` → `GraphHost.flushTransactions`, 27.0 preferred path): the
    /// transform host's body ran with the new insets and the OLD offset, and the offset's own mutation, already past its
    /// `willSet`, never ran it again, so the content stayed drawn `a · hold` (30 pt) off until the next change (as
    /// `setContentSize` and the resize commit write their pairs). `intervene` (at rest): the write is a command, as
    /// `setContentOffset(_:animated: false)` (`beginIntervention`); without it (a running clock motion's own position,
    /// which `retargetMotion` then continues) nothing is cancelled. Returns the offset written.
    @discardableResult
    func setRefreshHold(_ hold: EdgeInsets, keepingOffset keep: (ScrollMetrics) -> CGPoint?, intervene: Bool) -> CGPoint? {
        guard hold != storage.snapshot().metrics.refreshHold else { return nil }
        func next() -> ScrollMetrics {
            var m = storage.snapshot().metrics
            m.refreshHold = hold
            m.adjustedContentInset = Self.adjusted(contentInset: m.contentInset, safe: m.safeAreaInsets,
                                                   behavior: contentInsetAdjustmentBehavior, axes: scrollAxes, hold: hold,
                                                   header: m.header)
            syncCommit(&m, open: isResizeOpen)
            return m
        }
        let p = storage.snapshot().presentationOffset
        let kept = keep(next()).flatMap { $0.x.isFinite && $0.y.isFinite && $0 != p ? $0 : nil }
        if kept != nil, intervene { beginIntervention() }
        batch {
            if kept != nil, intervene { cancelMotion() }
            let m = next()
            let z = storage.snapshot().presentationZoom
            unanimated {
                storage.metrics = m
                if let kept { writeBoth(offset: kept, zoom: z) }
            }
            notifyAdjustedInsetChange()
        }
        resolveZoomLimits()
        return kept
    }

    // MARK: Reach edges (SPEC S9 "Edges", design M8b)

    func addReachEdgeWatcher(_ watcher: ReachEdgeWatcher) {
        guard !reachEdgeWatchers.contains(where: { $0 === watcher }) else { return }
        reachEdgeWatchers.append(watcher)
        evaluateReachEdges()
    }

    func removeReachEdgeWatcher(_ watcher: ReachEdgeWatcher) {
        reachEdgeWatchers.removeAll { $0 === watcher }
    }

    /// Fires the watchers that just arrived at their edge (once per arrival, re-armed 1 pt away). Runs at the end of every
    /// flush, so also after a content size or inset change: a load-more append moves the end edge away and re-arms it.
    /// Silent until the first layout (a zero viewport is at every edge).
    func evaluateReachEdges() {
        guard !reachEdgeWatchers.isEmpty, !isEvaluatingReachEdges else { return }
        let s = storage.snapshot()
        let m = s.metrics
        guard m.viewportSize.width > 0, m.viewportSize.height > 0, m.contentSize.width > 0, m.contentSize.height > 0 else { return }
        isEvaluatingReachEdges = true
        defer { isEvaluatingReachEdges = false }
        let geometry = makeZoomGeometry(m, reach: false)   // D100: the content's own bounds (Q7)
        var fired: [ReachEdgeWatcher] = []
        for watcher in reachEdgeWatchers {
            let d = ReachEdgeWatcher.distance(edge: watcher.edge, offset: s.presentationOffset, zoom: s.presentationZoom,
                                              geometry: geometry)
            if watcher.update(distance: d) { fired.append(watcher) }
        }
        for watcher in fired { watcher.perform() }
    }

    // MARK: Resize (SPEC S7, design M5)

    private func notifyAdjustedInsetChange() { notifyDidChangeAdjustedContentInset() }

    /// `contentInset` / behavior changed: recompute the adjusted inset and apply the inset-only rule.
    private func adjustedInputsChanged() {
        let m = storage.snapshot().metrics
        applyViewport(size: m.viewportSize, safe: m.safeAreaInsets, keyboard: m.keyboardExtension, header: m.headerObscured)
    }

    /// M8b hook: the scaling header's current height shifts the preserved center only.
    func setHeaderObscured(_ h: CGFloat) {
        guard h.isFinite, h >= 0, h != storage.snapshot().metrics.headerObscured else { return }
        batch {
            var m = storage.snapshot().metrics
            m.headerObscured = h
            syncCommit(&m, open: isResizeOpen)
            storage.metrics = m
        }
    }

    /// The scaling header's metrics changed (install / removal, `size`, a new `.fit` measurement): a discrete inset change
    /// through the inset-only rule (M5 section 6, the header keeps its collapse progress); applies a pending `snapHeader`.
    func setHeaderMetrics(_ header: HeaderMetrics?) {
        liftTransition = nil     // item 67 edge: a header change ends a kept transition
        headerOverride = .some(header)
        adjustedInputsChanged()
        headerOverride = nil
        if header == nil { pendingHeaderSnap = nil } else { applyPendingHeaderSnap() }
    }

    /// `.fit`: the header's layout measured its ideal height at `width` in this update's layout pass; the viewport commit
    /// uses it (one measurement), so the content's inset and the header's layout height change together, inside the same
    /// transaction (a rotation's Core Animation block, an animated resize's transaction). The deferred report of the
    /// same value is then a no-op.
    private func adoptLiveNatural(width: CGFloat) {
        guard headerOverride == nil, headerSpec?.size.isFit == true, let live = headerNaturalLive,
              abs(live.width - width) <= 0.5, abs(live.height - (headerNatural ?? -1)) > 0.5 else { return }
        headerNatural = live.height
        headerNaturalLive = nil   // consumed: the commit is now the newer value
        headerMeasurements += 1
        #if DEBUG
        ZTronRenderCounters.increment("header.measure")
        #endif
    }

    /// The header metrics of the next layout: an explicit `setHeaderMetrics`, else the container's spec at the viewport
    /// (width, overflow container), else unchanged.
    private func resolvedHeader(viewport: CGSize, safe: EdgeInsets, keyboard: CGFloat, current: HeaderMetrics?) -> HeaderMetrics? {
        if let override = headerOverride { return override }
        guard let spec = headerSpec else { return current }
        let container = HeaderMath.containerHeight(viewport: viewport, safe: safe,
                                                   adjusted: contentInsetAdjustmentBehavior.edges(for: scrollAxes),
                                                   keyboard: keyboard)
        guard var h = spec.resolve(width: viewport.width, natural: headerNatural, vertical: scrollAxes.contains(.vertical),
                                   containerHeight: container) else { return current }
        // D100 (review R3): the `.collapse → .bounce` latch is the drawn picture's, not the spec's (`releaseLiftLatch`
        // ends it): a re-resolution (a viewport, safe-area or keyboard change during the change's animation) keeps it, or
        // the header's chain stopped consuming the lift mid-animation (its top edge stepped by `L`).
        if let c = current, h.fittingScroll == c.fittingScroll {
            if c.keepsLiftConsumed { h.keepsLiftConsumed = true }
            if c.keepsBounce { h.keepsBounce = true }
        } else if current != nil {
            // Item 83 (a): a changed option adopted by this commit gets the same latches `headerSpecChanged` gives it.
            var next: HeaderMetrics? = h
            adoptLatches(&next, old: current)
            if let n = next { h = n }
        }
        return h
    }

    /// Registry callback (M6). Since D17 the resize preserves the normalized centre of the whole content (ZTronMapKit
    /// geometry); a target's own reflow no longer re-anchors it.
    func targetFrameDidChange(_ id: AnyHashable) {
        #if DEBUG
        ZTronRenderCounters.increment("registry.frameChanged")
        #endif
        if postResizeTurns > 0, resizeAlignedIDs != nil { realignAlignedItems() }
        positionDriver.layoutChanged()
        // Target-visibility observers recompute when the frames moved without any scroll (M7 T9).
        if observers.hasTargetObservers { observers.requestDelivery?() }
    }

    /// The view-aligned behavior in effect, when it has targets to keep aligned across a resize.
    private var alignedBehavior: ZTronViewAlignedScrollTargetBehavior? {
        guard let aligned = effectiveTargetBehavior?.base as? ZTronViewAlignedScrollTargetBehavior,
              targets.layoutEnabled, !targets.frames.isEmpty else { return nil }
        return aligned
    }

    /// The aligned item per scrollable axis at the offset drawn before the resize (`cap` is that geometry).
    private func alignedIDs(offset: CGPoint, scale: CGFloat, in cap: ResizeCommit.Snapshot, alignment: UnitPoint)
        -> (x: AnyHashable?, y: AnyHashable?)? {
        guard let aligned = alignedBehavior else { return nil }
        let g = ResizeMath.geometry(viewport: cap.viewport, content: cap.contentSize, insets: cap.insets, alignment: alignment,
                                    reach: nil)
        let a = aligned.anchor ?? alignmentAnchor ?? .topLeading
        func id(_ axis: Axis, _ ag: AxisGeometry, _ o: CGFloat, _ unit: CGFloat) -> AnyHashable? {
            targets.nearestAligned(axis: axis, anchor: unit, scale: scale, pad: ag.alignmentPadding(at: scale),
                                   container: ag.adjustedViewportLength, to: o + ag.insets.start)
        }
        return (scrollAxes.contains(.horizontal) ? id(.horizontal, g.x, offset.x, a.x) : nil,
                scrollAxes.contains(.vertical) ? id(.vertical, g.y, offset.y, a.y) : nil)
    }

    /// Puts the remembered items back on their alignment in the geometry that is committed now (unanimated, at rest only).
    private func realignAlignedItems() {
        guard let ids = resizeAlignedIDs, !isResizeOpen, motion == nil, transactionToken == nil, !storage.isTracking,
              !storage.isZooming, let aligned = alignedBehavior else { return }
        let s = storage.snapshot()
        let g = makeZoomGeometry(s.metrics), scale = s.presentationZoom, a = aligned.anchor ?? alignmentAnchor ?? .topLeading
        var o = s.presentationOffset
        if let id = ids.x, let f = targets.frame(of: id) {
            o.x = TargetScrollMath.alignedOffset(lower: f.minX, length: f.width, anchor: a.x, scale: scale,
                                                 pad: g.x.alignmentPadding(at: scale), container: g.x.adjustedViewportLength) - g.x.insets.start
        }
        if let id = ids.y, let f = targets.frame(of: id) {
            o.y = TargetScrollMath.alignedOffset(lower: f.minY, length: f.height, anchor: a.y, scale: scale,
                                                 pad: g.y.alignmentPadding(at: scale), container: g.y.adjustedViewportLength) - g.y.insets.start
        }
        o = g.clamped(o, at: scale)
        if o != s.presentationOffset { unanimated { writeBoth(offset: o, zoom: scale) } }
    }

    /// Viewport size / safe-area change (SPEC S7). Motion stops at its presentation value, then the content point at
    /// the old visible center is placed at the new one (see `ResizeMath`). The commit itself never animates: the
    /// transform effect maps the animated container size to the offset/scale in lockstep with the system transition.
    func setViewport(_ viewport: ViewportMetrics) {
        if let k = viewport.keyboard { keyboardProbe = Self.sanitizedKeyboard(k) }
        applyViewport(size: viewport.size, safe: viewport.safeArea, keyboard: keyboardProbe, header: nil)
        positionDriver.layoutChanged()
        applyPendingHeaderSnap()
    }

    /// D64, 16+: the keyboard probe's height (`KeyboardProbeLayout`, from the layout pass), the keyboard-free safe area of
    /// the header's overflow container. The container's viewport report of the same update (a geometry action, after
    /// layout) commits it with the safe area it belongs to (a keyboard shown or hidden changes both: the bottom inset by
    /// the keyboard, this value by the same amount, so `R` stays). Recorded only: committed alone (against the committed
    /// safe area) it would resolve `R` from a half-updated pair. When no viewport report follows in this run-loop turn (a
    /// keyboard change that leaves the container's safe area as it was), it is committed at the turn's end through the
    /// inset-only rule.
    func setKeyboardExtension(_ value: CGFloat) {
        let k = Self.sanitizedKeyboard(value)
        guard k != keyboardProbe else { return }
        #if DEBUG
        dbg("kb probe \(f(keyboardProbe))->\(f(k)) committed:\(f(storage.snapshot().metrics.keyboardExtension))")
        #endif
        keyboardProbe = k
        guard !keyboardCommitScheduled else { return }
        keyboardCommitScheduled = true
        RunLoop.main.perform(inModes: [.common]) { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.keyboardCommitScheduled = false
                let m = self.storage.snapshot().metrics
                guard m.keyboardExtension != self.keyboardProbe else { return }
                #if DEBUG
                self.dbg("kb probe late commit \(self.f(m.keyboardExtension))->\(self.f(self.keyboardProbe))")
                #endif
                self.applyViewport(size: m.viewportSize, safe: m.safeAreaInsets, keyboard: self.keyboardProbe,
                                   header: m.headerObscured)
            }
        }
    }

    private static func sanitizedKeyboard(_ k: CGFloat) -> CGFloat { k.isFinite ? max(0, k) : 0 }

    /// Whether an inset change moves content that fits on an aligned axis: its alignment padding (`slack · a`) differs.
    static func alignedPadMoves(old: ScrollMetrics, new: ScrollMetrics, zoom: CGFloat) -> Bool {
        func pad(_ m: ScrollMetrics) -> CGPoint {
            ResizeMath.geometry(viewport: m.viewportSize, content: m.contentSize, insets: m.adjustedContentInset,
                                alignment: m.alignment.content, reach: nil).alignmentPadding(at: zoom)
        }
        guard old.contentSize.width > 0, old.contentSize.height > 0 else { return false }
        let a = pad(old), b = pad(new)
        return abs(a.x - b.x) > CatchPin.tolerance || abs(a.y - b.y) > CatchPin.tolerance
    }

    private func applyViewport(size: CGSize, safe: EdgeInsets, keyboard: CGFloat, header: CGFloat?) {
        guard size.width.isFinite, size.height.isFinite else { return }
        let before = storage.snapshot()
        let old = before.metrics
        let hadViewport = old.viewportSize.width > 0 && old.viewportSize.height > 0
        if size.width <= 0 || size.height <= 0 {
            // Zero size: ignored once laid out; before the first layout only the insets are recorded.
            guard !hadViewport else { return }
        }
        var m = old
        m.viewportSize = size
        m.safeAreaInsets = safe
        m.keyboardExtension = keyboard
        if let hold = holdOverride { m.refreshHold = hold }
        adoptLiveNatural(width: size.width)
        m.header = resolvedHeader(viewport: size, safe: safe, keyboard: keyboard, current: old.header)
        m.adjustedContentInset = Self.adjusted(contentInset: contentInset, safe: safe,
                                               behavior: contentInsetAdjustmentBehavior, axes: scrollAxes,
                                               hold: m.refreshHold, header: m.header)
        m.contentInset = contentInset
        if let header { m.headerObscured = header }
        guard m != old || m.adjustedContentInset != old.adjustedContentInset else { return }
        let sizeChanged = size != old.viewportSize
        let insetsChanged = m.adjustedContentInset != old.adjustedContentInset
        guard size.width > 0, size.height > 0 else {
            batch {
                storage.metrics = m
                // Item 90 (d100-first-use): a first report with no height (a sheet's 72 x 0 on 17.5, a container laid out
                // late) still records the insets, a header's among them. The content stands at the start edge: the start
                // edge stays the start edge, as the first layout's inset change keeps it (before: the offset stayed 0, the
                // content drawn under the header at the layout, 302 pt above its rest, and not re-based by it either).
                if !hadViewport, m.adjustedContentInset != old.adjustedContentInset {
                    let (gOld, gNew) = (makeZoomGeometry(old), makeZoomGeometry(m))
                    let o = Self.firstLayoutTarget(before.presentationOffset, zoom: before.presentationZoom, old: gOld, new: gNew)
                    if o != before.presentationOffset { unanimated { writeBoth(offset: o, zoom: before.presentationZoom) } }
                    // A command made before this report started from the start edge too (`resumeFirstLayoutMotion`).
                    preLayoutOrigin = preLayoutOrigin.map { Self.firstLayoutTarget($0, zoom: before.presentationZoom, old: gOld, new: gNew) }
                }
            }
            return
        }

        if hadViewport, !sizeChanged, isResizeOpen {
            // An inset-only change while a resize is in flight (the safe area of the new orientation settling after the
            // size change): folded into the open commit, never closing it early. The intent is realised against the
            // unobscured viewport, so the committed target is re-resolved with the new insets; `previous` is kept and
            // metrics + target are written in ONE unanimated block (as in `setContentSize`'s open branch).
            batch {
                let s = storage.snapshot()
                let wasCurrent = m.resize.current
                syncCommit(&m, open: true)
                if (old.header == nil) != (m.header == nil) {
                    // Item 83 (c), M-C3: a header INSTALL or REMOVAL inside the open resize is its own change, not the resize's
                    // progress: `previous` (and an outer track) are shifted by it, so the insets the track interpolates stay
                    // the new model's (before: they lerped 62 -> 302 on the resize's progress, 235 pt in the install's frame,
                    // and the header drawn at its new place for the whole resize: a seam of -176), and a content that
                    // stood at the start edge stays at the start edge (the unfolded inset branch's rule): the centre
                    // intent captured before the header ended at `o' = L`, scrolled by the lift.
                    m.resize.previous = ResizeMath.shifted(m.resize.previous, from: wasCurrent, to: m.resize.current)
                    if let o = m.resize.outer {
                        m.resize.outer = .init(previous: ResizeMath.shifted(o.previous, from: wasCurrent, to: m.resize.current),
                                               current: ResizeMath.shifted(o.current, from: wasCurrent, to: m.resize.current))
                    }
                    let gOld = makeZoomGeometry(old), gNew = makeZoomGeometry(m)
                    if s.targetOffset.y <= gOld.y.bounds(at: s.targetZoom).min + 0.5, m.resize.intent != nil {
                        let start = CGPoint(x: s.targetOffset.x, y: gNew.y.bounds(at: s.targetZoom).min)
                        let al = contentAlignment
                        let fresh = ResizeMath.intent(offset: start, scale: s.targetZoom, in: m.resize.current,
                                                      header: m.headerObscured, focus: m.resize.focus, alignment: al)
                        resizeIntent = fresh
                        m.resize.intent = fresh
                    }
                }
                let r = ResizeMath.resolve(size: m.resize.current.viewport, offset: s.targetOffset, scale: s.targetZoom,
                                           insetsAnimated: m.resize.current.insets, commit: m.resize, limits: zoomLimits,
                                           alignment: contentAlignment, paging: isPagingEnabled ? scrollAxes : [])
                #if DEBUG
                dbg("vp inset folded \(f(size)) insets \(f(old.adjustedContentInset))->\(f(m.adjustedContentInset)) o:\(f(r.offset)) z:\(f(r.scale))")
                #endif
                unanimated {
                    storage.metrics = m
                    storage.targetOffset = r.offset
                    storage.targetZoom = r.scale
                }
                if insetsChanged { notifyAdjustedInsetChange() }
            }
            resolveZoomLimits()
            return
        }
        if !hadViewport || !sizeChanged {
            // First layout and inset-only changes: no center rule. At the start edge stays at the start edge.
            if hadViewport { noteIdleGeometryChange(before: before) }
            // An app-animated safe-area change (`withAnimation { … }` around a `.safeAreaInset`, a bar) that moves an
            // engaged `.capped` / `.refit` limit: SwiftUI animates the header's slot, the region between the safe areas,
            // in the app's transaction, so the header's height follows it from layout; this report arrives after that
            // pass, outside the transaction. The content's inset and offset are written in the same animation (captured
            // by the container's `.transaction` hook in this turn), so the transform's animatable insets and offset draw
            // them with the header's curve (measured before: the content jumped 75 pt in one frame while the header
            // animated, a seam closing over the animation; seam lab, landscape `.capped(0.5)`, 150 pt inset, 27.0 and
            // 17.5). Without a header height change, or without an animation in the turn, the write stays as it was.
            // D75 (M8b-s8 s9): the same for a change that moves content that fits on an aligned axis (`pad = slack · a`,
            // and the `.headerFollows` lift with it): measured before, a 150 pt app-animated bottom `.safeAreaInset`
            // moved centred content 75 pt in one frame. K2: a keyboard change arrives with no transaction in the turn
            // (D64 logs, `txAnim:false`). Shown, its report lands inside UIKit's keyboard animation, so Core Animation
            // interpolates the content's and the header's layers together (seam lab `kbreal`, 27.0 preferred and forced:
            // 79 pt over 25 frames, seam <= 0.67; a SwiftUI animation on top split them, the header 43 pt ahead). Hidden,
            // it lands outside it (79 pt in one frame): one that moves such content is written in UIKit's keyboard curve
            // (`KeyboardInsetFollow`), as SwiftUI's keyboard avoidance moves a native ScrollView's. Top-aligned content
            // never moves here.
            let padMoves = hadViewport && insetsChanged && Self.alignedPadMoves(old: old, new: m, zoom: before.presentationZoom)
            let keyboardFollow = padMoves && positionDriver.animationInTurn == nil
                && m.keyboardExtension < old.keyboardExtension ? KeyboardInsetFollow.animation : nil
            let turn = positionDriver.animationInTurn ?? keyboardFollow
            let follow = hadViewport && insetsChanged && (m.header?.resting != old.header?.resting || padMoves) ? turn : nil
            if hadViewport, insetsChanged {
                insetFollowSerial &+= 1
                insetFollow = turn.map {
                    InsetFollow(serial: insetFollowSerial, animation: $0, insets: m.adjustedContentInset)
                }
            }
            #if DEBUG
            if follow != nil { dbg("vp inset follows the transaction's animation") }
            #endif
            withAnimationIfAny(follow) { batch {
                let s = storage.snapshot()
                #if DEBUG
                dbg((hadViewport ? "vp inset" : "vp first") + " \(f(old.viewportSize))->\(f(size)) insets \(f(old.adjustedContentInset))->\(f(m.adjustedContentInset)) insetsChanged:\(insetsChanged) txAnim:\(positionDriver.animationInTurn != nil) kb:\(f(keyboard)) R:\(f(old.header?.resting ?? -1))->\(f(m.header?.resting ?? -1))")
                #endif
                syncCommit(&m, open: false)
                storage.metrics = m
                if insetsChanged { notifyAdjustedInsetChange() }
                guard insetsChanged else {
                    // A header change that keeps the insets but not the band (D68: a `collapse:` switch, `R − min` ↔ `R`;
                    // a `min` change) keeps its progress too (S10), as one that moves them does below.
                    if hadViewport, sizeChangesAnchor == nil, let a = old.header, let b = m.header, a.band != b.band,
                       let y = HeaderMath.keepProgress(offsetY: s.presentationOffset.y, old: old, new: m,
                                                       zoom: s.presentationZoom) {
                        let oy = makeZoomGeometry(m).y.bounds(at: s.presentationZoom).clamped(y)
                        if oy != s.presentationOffset.y {
                            writeBoth(offset: CGPoint(x: s.presentationOffset.x, y: oy), zoom: s.presentationZoom)
                        }
                    }
                    return
                }
                if hadViewport, m.contentSize.width > 0, m.contentSize.height > 0, isInSettleWindow, let intent = resizeIntent {
                    // The safe area of the new orientation settled a frame after the resize closed: still the resize,
                    // the sticky intent is realised against the new insets (see `setContentSize`).
                    let r = settleOffset(intent, in: m)
                    if r.offset != s.presentationOffset || r.scale != s.presentationZoom {
                        unanimated { writeBoth(offset: r.offset, zoom: r.scale) }
                    }
                    #if DEBUG
                    dbg("vp inset settle \(f(size)) insets \(f(old.adjustedContentInset))->\(f(m.adjustedContentInset)) turns:\(postResizeTurns) \(f(s.presentationOffset))->\(f(r.offset)) z:\(f(r.scale))")
                    #endif
                    return
                }
                let gOld = makeZoomGeometry(old), gNew = makeZoomGeometry(m)
                var o = ResizeMath.insetChange(offset: s.presentationOffset, scale: s.presentationZoom, old: gOld, new: gNew,
                                               anchor: sizeChangesAnchor)
                if hadViewport, sizeChangesAnchor == nil, old.header != m.header,
                   let y = HeaderMath.keepProgress(offsetY: s.presentationOffset.y, old: old, new: m,
                                                   zoom: s.presentationZoom) {
                    o.y = gNew.y.bounds(at: s.presentationZoom).clamped(y)   // a header change keeps its progress (S10)
                } else if hadViewport, sizeChangesAnchor == nil,
                          let y = HeaderMath.keepTravel(offsetY: s.presentationOffset.y, old: old, new: m,
                                                        zoom: s.presentationZoom) {
                    // D100: an inset change (a refresh hold, the keyboard, a bar) that moves the travel (`L` follows the
                    // slack) keeps the header's place in it: collapsed stays collapsed.
                    o.y = gNew.y.bounds(at: s.presentationZoom).clamped(y)
                }
                if !hadViewport, let end = firstLayoutOffset(old: gOld, new: gNew, zoom: s.presentationZoom) {
                    o = end   // item 64: an unanimated appear-time command is drawn at its offset from the first frame
                }
                if o != s.presentationOffset {
                    if hadViewport { writeBoth(offset: o, zoom: s.presentationZoom) } else { unanimated { writeBoth(offset: o, zoom: s.presentationZoom) } }
                }
            } }
            if !hadViewport { resumeFirstLayoutMotion(old: old) }   // item 64: after the layout's own batch
            resolveZoomLimits()
            return
        }

        // A viewport size change: the center rule.
        let step = isResizeOpen && Self.isSafeAreaStep(old: old, new: m, edges: contentInsetAdjustmentBehavior.edges(for: scrollAxes))
        #if DEBUG
        ZTronRenderCounters.increment("resize.viewport")
        dbg("vp size \(f(old.viewportSize))->\(f(size)) insets \(f(old.adjustedContentInset))->\(f(m.adjustedContentInset)) content:\(f(old.contentSize)) wasOpen:\(isResizeOpen) origin:\(turnOrigin != nil) motion:\(motion != nil) tx:\(transactionToken != nil) intentReused:\(resizeIntent != nil) step:\(step) kb:\(f(keyboard)) R:\(f(old.header?.resting ?? -1))->\(f(m.header?.resting ?? -1))")
        #endif
        let interrupted = motion != nil || transactionToken != nil
        if interrupted {
            let drawnBySwiftUI = transactionToken != nil
            if transactionToken != nil, let p = probe.pending {
                storage.presentationOffset = p.offset
                storage.presentationZoom = p.zoom
            }
            interrupt()
            if drawnBySwiftUI { pinDrawnResidual() }
        }
        batch {
            let s = storage.snapshot()
            let commitOld = old.resize
            // What the target / presentation values are expressed in, and which values capture the anchor.
            var offset = s.presentationOffset, scale = s.presentationZoom
            var cap = commitOld.current
            var header = old.headerObscured
            if isResizeOpen {
                if let p = probe.pending {
                    cap = ResizeMath.presented(commitOld, size: p.size)
                    offset = p.offset; scale = p.zoom
                } else {
                    offset = s.targetOffset; scale = s.targetZoom   // not rendered yet: the unclamped target is exact
                }
            } else if let origin = turnOrigin {
                // Same turn as an idle content / inset change (the user's tree: NavigationStack > GeometryReader >
                // scroller): what is on screen is the origin, not the half-mutated metrics (D16). The transition
                // interpolates from it too. A motion interrupted just now stopped at the current presentation (one
                // tick newer than the origin's): that is where the user sees the content, so the anchor comes from it.
                cap = origin.snapshot; header = origin.header
                // R1-RC1-2: a content-size change of this turn that the shape effects animate is theirs: the track starts
                // from the committed content size, so it is not drawn twice (the effects add the drawn shape's remainder on
                // the presented geometry, C-F2). Hosted 17.5 / 27.0: +145 pt (1.2 of the change) in the resize's first frame.
                if origin.shapeAnimated { cap.contentSize = commitOld.current.contentSize }
                if !interrupted { offset = origin.offset; scale = origin.zoom }
            }
            turnOrigin = nil
            let al = contentAlignment
            let focus = sizeChangesAnchor ?? .center
            // D17: the intent is captured once, from the state before the first resize, and reused while sticky.
            let intent = resizeIntent
                ?? ResizeMath.intent(offset: offset, scale: scale, in: cap, header: header, focus: focus, alignment: al)
            resizeIntent = intent

            var c = ResizeCommit()
            syncCommit(&m, open: false)
            c.current = m.resize.current
            if step {
                // A safe-area step keeps the open commit's progress, its track shifted by the step (`isSafeAreaStep`).
                // When the frame that is drawn now still lacks the step (`stepDrawn`), that size keeps the old track.
                let was = ResizeMath.track(commitOld, size: probe.pending?.size ?? .zero)
                c.previous = ResizeMath.shifted(was.previous, from: was.current, to: c.current)
                if let o = was.outer {   // the step moves the whole drawn track, a retarget's old one included
                    c.outer = .init(previous: ResizeMath.shifted(o.previous, from: was.current, to: c.current),
                                    current: ResizeMath.shifted(o.current, from: was.current, to: c.current))
                }
                let d = CGSize(width: c.current.viewport.width - was.current.viewport.width,
                               height: c.current.viewport.height - was.current.viewport.height)
                if let p = probe.pending, !Self.stepDrawn(recent: probe.recentSizes, step: d) {
                    c.stepFallback = .init(size: p.size, previous: was.previous, current: was.current, outer: was.outer)
                }
            } else {
                c.previous = cap
                // A retarget of a transition still drawn in motion: SwiftUI composes the two additively, so the frames
                // drawn outside the new span are the old animation's residual (`ResizeCommit.outer`).
                let tol = ContentTransform.pixelTolerance
                if isResizeOpen, let p = probe.pending,
                   abs(p.size.width - commitOld.current.viewport.width) > tol
                    || abs(p.size.height - commitOld.current.viewport.height) > tol {
                    c.outer = ResizeMath.slope(commitOld, size: p.size)
                }
            }
            c.header = m.headerObscured
            c.focus = focus
            c.isOpen = true
            c.intent = intent
            if isPagingEnabled, alignedBehavior == nil {          // an explicit view-aligned behavior wins over the knob
                func index(_ o: CGFloat, _ len: CGFloat) -> Int? { len > 0 ? Int((o / len).rounded()) : nil }
                if scrollAxes.contains(.horizontal) { c.pagingIndex.x = index(offset.x, cap.viewport.width) }
                if scrollAxes.contains(.vertical) { c.pagingIndex.y = index(offset.y, cap.viewport.height) }
            }
            if resizeAlignedIDs == nil { resizeAlignedIDs = alignedIDs(offset: offset, scale: scale, in: cap, alignment: al) }
            let r = ResizeMath.resolve(size: c.current.viewport, offset: offset, scale: scale, insetsAnimated: c.current.insets,
                                       commit: c, limits: zoomLimits, alignment: al, paging: isPagingEnabled ? scrollAxes : [])
            m.resize = c
            m.resizeGeneration = old.resizeGeneration &+ 1
            probe.pending = nil
            isResizeOpen = true
            resizeSawAnimation = false
            resizeIdleTicks = 0
            resizeStableTicks = 0
            resizeLast = nil
            resizeOpenedThisTurn = true
            scheduleTurnHop()
            if insetsChanged { notifyAdjustedInsetChange() }
            unanimated {
                storage.metrics = m
                storage.targetOffset = r.offset
                storage.targetZoom = r.scale
            }
            storage.isClockRunning = true
        }
        resolveZoomLimits()
    }

    /// A viewport change that only moved the safe-area extension (the frame between the safe areas, `size` minus the
    /// insets on the ignored `edges`, is unchanged): SwiftUI's own re-evaluation of the safe area of the scroll view's
    /// animated frame, never part of the app's transaction, so the extended frame takes it as a STEP, size and origin, in
    /// the frame it is reported. Measured (M8b-s6 close, seam lab, bottom-pinned height change to 0.4 on 27.0): the
    /// animated layout reports the new height with the old top inset (62); the next update, the first animated frame,
    /// drops the 62 pt extension at once (the drawn size 874 -> 812 while the safe-area frame has not moved yet), and the
    /// bottom one comes back (+34) as the animation ends; the reverse change brings the top extension back at its end and
    /// the bottom one in 3–4 pt steps over the last frames. Committed as a new transition from the drawn snapshot (whose
    /// size already holds the step, but not its insets), the content kept the old top inset while the frame had lost
    /// it: 62 pt below the header, closing over the animation (59 pt on 17.5).
    static func isSafeAreaStep(old: ScrollMetrics, new: ScrollMetrics, edges: Edge.Set) -> Bool {
        func inner(_ m: ScrollMetrics) -> CGSize {
            let s = m.safeAreaInsets
            return CGSize(width: m.viewportSize.width - (edges.contains(.leading) ? s.leading : 0) - (edges.contains(.trailing) ? s.trailing : 0),
                          height: m.viewportSize.height - (edges.contains(.top) ? s.top : 0) - (edges.contains(.bottom) ? s.bottom : 0))
        }
        let a = inner(old), b = inner(new)
        return abs(a.width - b.width) <= 0.5 && abs(a.height - b.height) <= 0.5
    }

    /// Whether the last drawn size (`recent.last`) already holds a safe-area step of `step` points. SwiftUI draws a step
    /// either before it reports it (the first animated frame of a bottom-pinned height change: the drawn size 874 -> 812
    /// is evaluated, then the top inset 62 -> 0 is reported, 27.0 and 17.5) or one frame after (the bottom inset
    /// coming back at the end, 17.5: reported while the frame is still drawn at 303.85, drawn at 337.67 the next frame).
    /// Decided on the axis of the step: the last size is compared with the one the recent motion predicts (linear),
    /// with and without the step. A step no larger than twice the recent per-frame motion cannot be told from it and
    /// counts as drawn (the reverse change's 3–4 pt bottom steps over frames moving 8 pt, reported every frame: as
    /// drawn the seam stayed ≤ 0.17 pt on 17.5, as undrawn it reached 1.17 pt).
    static func stepDrawn(recent: [CGSize], step: CGSize) -> Bool {
        guard let last = recent.last, recent.count >= 2 else { return true }
        let horizontal = abs(step.width) > abs(step.height)
        let v = recent.map { horizontal ? $0.width : $0.height }
        let d = horizontal ? step.width : step.height
        let n = v.count
        let motion = n >= 3 ? v[n - 2] - v[n - 3] : 0
        guard abs(d) > 2 * abs(motion) else { return true }
        let predicted = v[n - 2] + motion
        let x = horizontal ? last.width : last.height
        return abs(x - (predicted + d)) < abs(x - predicted)
    }

    /// One clock tick of the resize watch: while the probed container size differs from the committed viewport the
    /// transition runs (`.animating`, presentation follows the probe); once it is stable for two ticks, or was never
    /// animated, the clamped target is committed.
    private func resizeTick() {
        let cur = storage.snapshot().metrics.resize.current
        guard let p = probe.pending else {
            resizeIdleTicks += 1
            #if DEBUG
            if resizeIdleTicks >= 4 { closeReason = "tick-never-rendered"; dbg("tick never-rendered -> close") }
            #endif
            if resizeIdleTicks >= 4 { closeResize() }   // never rendered
            return
        }
        // D21: the effect reports the pixel-rounded container size (288.0 for a 288.125 pt viewport); within a pixel it
        // IS the committed size, else the watch never settles (.animating forever, clamped drawing, clock running).
        let tol = ContentTransform.pixelTolerance
        let animating = abs(p.size.width - cur.viewport.width) > tol || abs(p.size.height - cur.viewport.height) > tol
        if animating {
            #if DEBUG
            if !resizeSawAnimation { dbg("tick animating-start probe:\(f(p.size)) committed:\(f(cur.viewport))") }
            #endif
            resizeSawAnimation = true
            resizeStableTicks = 0
            if storage.phase == .idle { writePhase(.animating) }
        } else if !resizeSawAnimation {
            #if DEBUG
            closeReason = "tick-never-animated"; dbg("tick never-animated probe:\(f(p.size)) -> close")
            #endif
            closeResize()
            return
        }
        storage.presentationOffset = p.offset
        storage.presentationZoom = p.zoom
        if !animating {
            if let l = resizeLast, l.0 == p.offset, l.1 == p.zoom { resizeStableTicks += 1 } else { resizeStableTicks = 0 }
            #if DEBUG
            if resizeStableTicks >= 2 { closeReason = "tick-stable"; dbg("tick stable probe:\(f(p.size)) -> close") }
            #endif
            if resizeStableTicks >= 2 { closeResize() }
        }
        resizeLast = (p.offset, p.zoom)
    }

    /// The transition is over (or superseded by a command or gesture): target := the clamped value the effect draws at
    /// the committed viewport, unanimated; the commit is closed and a paging view ends snapped.
    func closeResize() {
        guard isResizeOpen else { return }
        isResizeOpen = false
        resizeLast = nil
        batch {
            let s = storage.snapshot()
            var m = s.metrics
            let r = ResizeMath.resolve(size: m.resize.current.viewport, offset: s.targetOffset, scale: s.targetZoom,
                                       insetsAnimated: m.resize.current.insets, commit: m.resize, limits: zoomLimits,
                                       alignment: contentAlignment, paging: isPagingEnabled ? scrollAxes : [])
            syncCommit(&m, open: false)
            m.resize.isOpen = false
            m.resize.pagingIndex = .init()
            m.resize.intent = nil
            unanimated {
                storage.metrics = m
                writeBoth(offset: r.offset, zoom: r.scale)
                // Item 83 (b) (d100-seams2): a latched `.collapse → .bounce` switch resumes below on the clock. The idle
                // phase and the stopped clock written here and undone by the resume in the same batch left the frame
                // clock's timeline paused on the forced path (its body evaluated between the two writes, and the second
                // write's notification was already spent for the batch): the resumed motion never ticked and the header
                // stayed collapsed. The phase and the clock simply stay on while a resume follows.
                if storage.phase == .animating, motion == nil, transactionToken == nil, latchedSwitchTarget() == nil { writePhase(.idle) }
            }
            #if DEBUG
            dbg("close reason:\(closeReason) vp:\(f(m.resize.current.viewport)) content:\(f(m.contentSize)) o:\(f(r.offset)) z:\(f(r.scale)) target:\(f(s.targetOffset))")
            closeReason = "?"
            #endif
            if motion == nil, transactionToken == nil, !storage.isTracking, !storage.isZooming, latchedSwitchTarget() == nil {
                storage.isClockRunning = false
            }
        }
        // The settle window: a reflow or safe area that lands within the next few turns is still this resize.
        postResizeTurns = 3
        scheduleTurnHop()
        resolveZoomLimits()
        realignAlignedItems()
        resumeLatchedSwitch()
    }

    /// D100 (review R3): a viewport change during a `.collapse → .bounce` change still drawn (`keepsLiftConsumed`) stops
    /// the change where it is drawn (the resize keeps the change's travel, `HeaderMath.resizeReach`, as it stops an
    /// animated `scroll(to:)` part way) instead of clamping the content into the new range in one frame while the header
    /// went on on its curve (the seam opened by up to 176 pt): the change resumes here, on the clock, the header with it.
    private func resumeLatchedSwitch() {
        guard let y = latchedSwitchTarget() else { return }
        let s = storage.snapshot()
        #if DEBUG
        dbg("resume latched switch y \(f(s.presentationOffset.y))->\(f(y))")
        #endif
        setContentOffset(CGPoint(x: s.presentationOffset.x, y: y), animated: true)
    }

    /// Where the latched `.collapse → .bounce` switch (D108: or an `.expanded` release a resize stopped) resumes (the offset
    /// clamped into the new range), `nil` when it does not.
    private func latchedSwitchTarget() -> CGFloat? {
        let s = storage.snapshot()
        // D108: `.expanded` too: a resize that stopped the release's spring-back (the resize keeps the travel it was drawn
        // with, `HeaderMath.resizeReach`) leaves the offset in the travel; with nothing holding the content the spring-back
        // resumes here, on the clock, into the content's own range.
        let resumes = s.metrics.header?.keepsLiftConsumed == true
            || (s.metrics.header?.fittingScroll.rest == .expanded && !fingerHolds)
        guard resumes, motion == nil, transactionToken == nil, !storage.isTracking,
              !storage.isZooming, s.metrics.viewportSize.height > 0 else { return nil }
        let y = makeZoomGeometry(s.metrics).y.bounds(at: s.presentationZoom).clamped(s.presentationOffset.y)
        return abs(y - s.presentationOffset.y) > 0.5 ? y : nil
    }
    func setPhase(_ phase: ZTronScrollPhase) {
        batch { writePhase(phase) }
    }
    /// THE one place the phase changes (M7 s2): the transition is queued for the phase observers (flushed last in the next
    /// delivery, after the delegate calls) and then written. Callers run inside a `batch` or hold the flush (`holdingPhase`).
    private func writePhase(_ phase: ZTronScrollPhase) {
        let old = storage.phase
        guard old != phase else { return }
        if observers.hasPhaseObservers { observers.enqueuePhase(old: old, new: phase, velocity: currentVelocity()) }
        storage.phase = phase
    }
    /// > 0 while a site runs the delegate call that has to precede the phase transition it just wrote (T8).
    private var phaseHold = 0
    /// Runs `body` (the state writes and their delegate call); the queued phase transitions flush after it, so
    /// `willBeginDragging` precedes `.tracking → .interacting`, `willBeginDecelerating` precedes `→ .decelerating`.
    private func holdingPhase(_ body: () -> Void) {
        phaseHold += 1
        body()
        phaseHold -= 1
        if phaseHold == 0, batchDepth == 0 { observers.flushPhase(self) }
    }
    /// pt/s of the running clock motion, else unknown (`ZTronScrollPhaseChangeContext.velocity`).
    func currentVelocity() -> CGVector? {
        guard let m = motion else { return nil }
        let t = now()
        return CGVector(dx: m.x.sample(at: t).velocity, dy: m.y.sample(at: t).velocity)
    }
    /// Geometry, visibility and target observers, then the queued phase transitions (after the delegate calls).
    func deliverObservers() { observers.deliver(self); if phaseHold == 0 { observers.flushPhase(self) } }

    /// Frame clock tick. No-op while nothing runs.
    func step(to date: Date) {
        guard storage.snapshot().isClockRunning else { return }
        batch(deferScroll: true) {
            unanimated {
                let t = date.timeIntervalSinceReferenceDate
                if let m = motion { stepClockMotion(m, at: t) }
                if transactionToken != nil { probeTick() }
                if isResizeOpen {
                    let moving = motion != nil
                    resizeTick()
                    // D100 (d100-review R3): a motion the resize's close started (the latched `.collapse → .bounce` switch
                    // resumed, `resumeLatchedSwitch`) is drawn from its first sample in this frame. The clock runs through
                    // the close, so no tick of its own comes in this frame, and `setContentOffset(_:animated:)` wrote its
                    // end as the target: that end was drawn for one frame (content 154 → 302 → 154, then the spring).
                    if !moving, let m = motion { stepClockMotion(m, at: t) }
                }
                if motion == nil && transactionToken == nil && !isResizeOpen && !storage.isTracking && !storage.isZooming { storage.isClockRunning = false }
            }
        }
        deliveringTick = true
        deliverPending()
        deliveringTick = false
        if !storage.snapshot().isClockRunning, storage.phase == .idle { positionDriver.settled() }
    }

    /// Item 85 (d100-seams2): the token of a `scroll(to:)` made while another transaction motion was in flight. The call
    /// cannot see whether its transaction animates; the content's `.transaction` hook (`CompletionObserver`) does, in the
    /// update the write caused (`contentTransactionSeen`).
    private var ambientToken: UInt64?

    /// The content host's transaction of the update a `scroll(to:)` caused (`CompletionObserver`). An UNANIMATED call
    /// interrupting an animated one is composed by SwiftUI with the animation in flight (the drawing went to the old
    /// animation's start, 364 pt away for 0.5 s on 27.0 and 17.5, both paths): the native `ScrollView` + `ScrollViewReader`
    /// jumps to the new place at once (17.5, `NativeSeamParityTests`). The effects pin the model (the new target) as after
    /// a catch (`CatchPin`), and the hosts are asked to rebuild them with it in this update.
    func contentTransactionSeen(_ t: Transaction) {
        guard let token = ambientToken else { return }
        ambientToken = nil
        guard token == transactionToken, t.animation == nil || t.disablesAnimations else { return }
        pinDrawnResidual()
        storage.republishTarget()
        #if DEBUG
        dbg("ambient unanimated scroll(to:) pins the drawn residual")
        #endif
    }

    /// Item 73: the callbacks of a clock tick are being delivered (`step(to:)`): a clock motion they start is sampled at once.
    private var deliveringTick = false

    /// Item 67 (d100-seams): a `.uikit` refresh hold changed at rest under `.headerFollows` + `.openGap` moves the lift `L` by
    /// `from` (`a · hold`) in one write of the metrics, and the content's offset takes the padding's change in the same
    /// write (the drawn content does not move) before the clock animates it to `end`. The header's rest has no offset
    /// term, so it stepped by `from`; it now carries the part of the change the offset has not yet made (`from` at `start`,
    /// 0 at `end`: the content's curve). Cleared when the clock motion ends or is cancelled.
    struct LiftTransition: Equatable {
        var from: CGFloat, start: CGFloat, end: CGFloat
    }
    private(set) var liftTransition: LiftTransition?

    /// The residual lift at drawn offset `y` (0 outside a transition).
    func liftResidual(offsetY y: CGFloat) -> CGFloat {
        guard let t = liftTransition, abs(t.start - t.end) > 0.01 else { return 0 }
        return t.from * Swift.min(Swift.max((y - t.end) / (t.start - t.end), 0), 1)
    }

    /// A new hold change ends a transition a cancelled motion kept (item 67 edge).
    func endLiftTransition() { liftTransition = nil }

    /// Starts the transition after the offset command that moves `start` to `end` (after `setContentOffset`, which cancels
    /// the previous one). `old` / `new`: the metrics before and after the hold's change. Only for a header that rests at its
    /// lift (`.preserve` + `.openGap` under `.headerFollows`): `.followContent` rides on the content already.
    func beginLiftTransition(old: ScrollMetrics, start: CGFloat, end: CGFloat) {
        let s = storage.snapshot()
        guard motion != nil, let h = s.metrics.header, h.vertical, h.behavior == .preserve, h.pull == .openGap,
              s.metrics.alignment.liftY != 0 else { return }
        let z = s.presentationZoom
        let from = HeaderMath.lift(zoom: z, metrics: old) - HeaderMath.lift(zoom: z, metrics: s.metrics)
        guard abs(from) > 0.5, abs(start - end) > 0.5 else { return }
        liftTransition = LiftTransition(from: from, start: start, end: end)
        #if DEBUG
        dbg("lift transition \(f(from)) \(f(start)) -> \(f(end))")
        #endif
    }

    private func stepClockMotion(_ m: ClockMotion, at t: TimeInterval) {
        let s = storage.snapshot()
        if let zb = m.bounce {
            let sample = zb.sample(at: t, geometry: makeZoomGeometry(s.metrics))
            writeBoth(offset: sample.offset, zoom: sample.scale)
            if sample.isSettled {
                motion = nil
                storage.isZoomBouncing = false
                storage.isZooming = false
                if transactionToken == nil, !storage.isTracking { writePhase(.idle) }
                if didBeginZooming { pendingEndZoomScale = sample.scale }
                didBeginZooming = false
                willBeginZoomingPending = false
                onZoomBounceSettled?()
            }
            return
        }
        let sx = m.x.sample(at: t), sy = m.y.sample(at: t)
        var offset = CGPoint(x: sx.position, y: sy.position)
        var zoom = s.presentationZoom
        var settled = sx.isSettled && sy.isSettled
        if let za = m.zoomAnimation {
            let sp = za.timing.sample(at: t)
            settled = sp.isSettled
            if settled {
                zoom = za.z1
                offset = za.endOffset
            } else {
                let f = sp.progress
                zoom = za.z0 + (za.z1 - za.z0) * f
                let p = CGPoint(x: za.p0.x + (za.p1.x - za.p0.x) * f, y: za.p0.y + (za.p1.y - za.p0.y) * f)
                offset = ZoomSolver.offset(keeping: za.u, under: p, scale: zoom,
                                           geometry: makeZoomGeometry(s.metrics), clamped: true)
            }
        }
        if settled, m.kind == .deceleration, m.snapScale > 0 {
            offset = PixelSnap.snap(offset, displayScale: m.snapScale)
        }
        writeBoth(offset: offset, zoom: zoom)
        if settled {
            motion = nil
            liftTransition = nil     // item 67
            storage.isScrollAnimating = false
            storage.isZoomAnimating = false
            if m.kind == .deceleration {
                storage.isDecelerating = false
                if transactionToken == nil, !storage.isTracking { writePhase(.idle) }
                pendingEndDecelerating = true
            } else {
                if transactionToken == nil { writePhase(.idle) }
                pendingEndNotification = true
            }
        }
    }

    /// Transaction motion: the transform effect fed `probe`; publish it as presentation (trails the drawn frame).
    private func probeTick() {
        guard let p = probe.pending else { return }
        storage.presentationOffset = p.offset
        storage.presentationZoom = p.zoom
        let s = storage.snapshot()
        settleTicks = (p.offset == s.targetOffset && p.zoom == s.targetZoom) ? settleTicks + 1 : 0
        if settleTicks >= 2, let token = transactionToken { finishTransactionMotion(token: token) }
    }

    /// Ends transaction motion unless `token` is stale (a newer `scroll(to:)` superseded it).
    func finishTransactionMotion(token: UInt64) {
        guard token == transactionToken else { return }
        probe.setDrawnSink(nil)
        batch {
            transactionToken = nil
            settleTicks = 0
            let s = storage.snapshot()
            storage.presentationOffset = s.targetOffset
            storage.presentationZoom = s.targetZoom
            if motion == nil {
                storage.isScrollAnimating = false
                writePhase(.idle)
                storage.isClockRunning = false
            }
            pendingEndNotification = true
        }
    }

    /// A clock motion runs (a deceleration, a clock animation, a zoom bounce).
    var hasClockMotion: Bool { motion != nil }

    /// D100 (d100-review R2, R5): where a running clock motion goes when the vertical range or the header's travel
    /// changes under it (`planRetarget`, applied by `retargetMotion(_:)`).
    struct MotionRetarget {
        /// The drawn position before the change.
        var from: CGFloat
        /// Where it is drawn with the new metrics: the header keeps its place in the travel (`old` given), else `from`.
        var at: CGFloat
        /// The motion's new end, inside the new range.
        var end: CGFloat
    }

    /// D100 (d100-review R2, R5): the vertical motion range or the header's travel changes under a running clock motion
    /// (a `fittingScroll:` change, a refresh hold opening or closing) to `new`. `old` (a hold: the travel moved, the drawn
    /// picture must not): the header keeps its place in the travel, as the at-rest rule keeps it (`HeaderMath.keepTravel`
    /// maps the drawn position and the motion's end). Then the motion ends inside the new range: a deceleration is
    /// re-solved from where it is drawn with the new bounds (past them: the spring back to the edge, as a release there;
    /// else a decay that lands on its clamped end), an animation keeps its spring's velocity toward its clamped end. An
    /// animation whose end was outside the old range (an app's own `setContentOffset`, which is not clamped) keeps its end
    /// (`nil`), and so does a motion that cannot be retargeted (a zoom animation, a bounce, a finger). Before, the motion
    /// ended where it was planned, outside the new range (`.collapse → .bounce` during a release rested collapsed over
    /// content that fits; a hold opened during the clock's collapse rested 30 pt past the maximum with the content drawn
    /// under the collapsed header). Reads the state only: the caller writes `at` with the new metrics in one transaction
    /// (`setRefreshHold(_:keepingOffset:intervene:)`, review R1), then calls `retargetMotion(_:)`.
    func planRetarget(keeping old: ScrollMetrics?, oldBounds: AxisBounds?, new: ScrollMetrics) -> MotionRetarget? {
        guard let m = motion, m.bounce == nil, m.zoomAnimation == nil, !storage.isTracking, !storage.isZooming else { return nil }
        let s = storage.snapshot()
        let z = s.presentationZoom
        func mapped(_ y: CGFloat) -> CGFloat {
            guard let old, let k = HeaderMath.keepTravel(offsetY: y, old: old, new: new, zoom: z) else { return y }
            return k
        }
        let planned = m.y.endPosition
        if m.kind != .deceleration, let ob = oldBounds, ob.clamped(planned) != planned { return nil }
        let from = s.presentationOffset.y
        let r = MotionRetarget(from: from, at: mapped(from),
                               end: makeZoomGeometry(new).y.bounds(at: z).clamped(mapped(planned)))
        guard abs(r.at - r.from) > 1e-9 || abs(r.end - planned) > 1e-9 else { return nil }
        return r
    }

    /// Re-solves the running clock motion from `r.at`, where it is drawn (the caller wrote it), to `r.end`.
    func retargetMotion(_ r: MotionRetarget) {
        guard var m = motion else { return }
        let s = storage.snapshot()
        let bounds = makeZoomGeometry(s.metrics).y.bounds(at: s.presentationZoom)
        let t = now()
        let v = m.y.sample(at: t).velocity
        batch {
            switch m.kind {
            case .deceleration:
                var rate = DecelerationRate.normal, bounces = true
                if case let .decay(d, _, h) = m.y { rate = d.rate; bounces = h?.bounces ?? true }
                m.y = ReleaseSolver.resolve(ReleaseContext(origin: r.at, velocity: v, bounds: bounds, rate: rate,
                                                           bounces: bounces, target: r.end, rubberBandVelocity: v), at: t)
            case .animation, .zoomBounce:
                m.y = .spring(CriticalSpring(origin: r.at, target: r.end, initialVelocity: v), start: t)
            }
            motion = m
            storage.isClockRunning = true
        }
        #if DEBUG
        dbg("retarget \(m.kind) y \(f(r.from))->\(f(r.at)) end \(f(r.end)) v \(f(v))")
        #endif
    }

    /// The range changed under a running clock motion with the metrics already committed and the drawn picture where it
    /// was (a `fittingScroll:` change): the motion ends inside the new range.
    func retargetMotion(oldBounds: AxisBounds?) {
        guard let r = planRetarget(keeping: nil, oldBounds: oldBounds, new: storage.snapshot().metrics) else { return }
        retargetMotion(r)
    }

    // MARK: Public commands (design §9)

    /// UIKit `setContentOffset(_:animated:)`. Not clamped to content bounds in M2. Animated: clock-driven critically
    /// damped spring (omega = 10/s), v0 = 0.
    public func setContentOffset(_ offset: CGPoint, animated: Bool) {
        guard offset.x.isFinite, offset.y.isFinite else { return }
        notePreLayoutOrigin()
        beginIntervention()
        batch {
            cancelMotion()
            let s = storage.snapshot()
            if animated, offset != s.presentationOffset {
                let t = now()
                motion = ClockMotion(
                    x: .spring(CriticalSpring(origin: s.presentationOffset.x, target: offset.x), start: t),
                    y: .spring(CriticalSpring(origin: s.presentationOffset.y, target: offset.y), start: t),
                    )
                awaitsFirstSample = !deliveringTick
                storage.targetOffset = offset
                startAnimating(scroll: true, zoom: false)
                // Item 73 (d100-seams): the motion gets its first sample only at the next tick, so its end, written as the
                // target (the contract: `TargetPresentationTests`, `ScrollToTests`), was drawn for one frame when the call
                // came from a callback the tick delivers (`scrollViewDidScroll`: 17.5 forced drew 700 pt for a frame in a
                // 54 → 70 pt motion): the frame the tick published is rendered after the callback. Its first sample (the
                // origin, at `t`: no movement) is written in the same batch, as the resize's close does (R3). A call
                // outside a tick keeps the target at the end until the first tick (Orchestration item 84).
                if deliveringTick, let m = motion { unanimated { stepClockMotion(m, at: t) } }
            } else {
                unanimated { writeBoth(offset: offset, zoom: s.presentationZoom) }
            }
        }
        // Item 64: before the first layout the offset waits for it (`firstLayoutOffset`, `resumeFirstLayoutMotion`): the
        // layout re-based it to the start edge (unanimated: dropped; animated: the spring's first tick jumped from the
        // start edge to its pre-layout origin, 302 pt under a scaling header).
        let m = storage.snapshot().metrics
        firstLayoutMotion = m.viewportSize.width > 0 && m.viewportSize.height > 0 ? nil
            : FirstLayoutMotion(target: offset, clock: motion != nil)
    }

    /// UIKit's scroll-to-top (status-bar tap, `scrollToTop(animated:)`): asks `scrollViewShouldScrollToTop` (the delegate and
    /// every `onZTronScrollShouldScrollToTop` predicate; any veto wins), then moves to the top edge (x kept, the top inset
    /// revealed) and reports `scrollViewDidScrollToTop` after the end-of-motion callbacks. Returns whether it ran.
    @discardableResult
    public func scrollToTop(animated: Bool = true) -> Bool {
        guard notifyShouldScrollToTop() else { return false }
        setContentOffset(CGPoint(x: storage.snapshot().presentationOffset.x, y: -adjustedContentInset.top), animated: animated)
        pendingDidScrollToTop = true
        if motion == nil, transactionToken == nil { deliverPending() }
        return true
    }

    /// UIKit `setZoomScale(_:animated:)`: clamped to the zoom range, anchored at the visible center (insets and
    /// alignment padding included, SPEC S6). Programmatic zoom fires no `didEndZooming`; an animated one ends with
    /// `didEndScrollingAnimation`.
    public func setZoomScale(_ scale: CGFloat, animated: Bool) {
        guard scale.isFinite, scale > 0 else { return }
        beginIntervention()
        batch {
            cancelMotion()
            let s = storage.snapshot()
            let g = makeZoomGeometry(s.metrics)
            let r = ZoomSolver.zoom(to: scale, anchoredAtVisibleCenterOf: s.presentationOffset,
                                    currentScale: s.presentationZoom, limits: resolvedZoom, geometry: g)
            let u = ZoomSolver.contentPoint(under: g.visibleCenter, offset: s.presentationOffset,
                                            scale: s.presentationZoom, geometry: g)
            applyZoom(r, anchor: u, animated: animated)
        }
    }

    /// UIKit `zoom(to:animated:)`: fits `rect` (unscaled content coordinates) in the visible area and centers it.
    public func zoom(to rect: CGRect, animated: Bool) {
        beginIntervention()
        batch {
            cancelMotion()
            let s = storage.snapshot()
            let g = makeZoomGeometry(s.metrics)
            let r = ZoomSolver.zoom(toFit: rect, limits: resolvedZoom, geometry: g)
            let finite = rect.origin.x.isFinite && rect.origin.y.isFinite && rect.width.isFinite && rect.height.isFinite
            let mid = finite ? CGPoint(x: rect.midX, y: rect.midY)
                             : CGPoint(x: g.unscaledContentSize.width / 2, y: g.unscaledContentSize.height / 2)
            applyZoom(r, anchor: mid, animated: animated)
        }
    }

    private func applyZoom(_ r: (scale: CGFloat, offset: CGPoint), anchor u: CGPoint, animated: Bool) {
        let s = storage.snapshot()
        let g = makeZoomGeometry(s.metrics)
        guard animated, r.scale != s.presentationZoom || r.offset != s.presentationOffset else {
            unanimated { writeBoth(offset: r.offset, zoom: r.scale) }
            return
        }
        let z0 = s.presentationZoom
        let pad0 = g.alignmentPadding(at: z0)
        let p0 = CGPoint(x: pad0.x + z0 * u.x - s.presentationOffset.x, y: pad0.y + z0 * u.y - s.presentationOffset.y)
        // D22: native `setZoomScale(_:animated:)` / `zoom(to:animated:)` is a fixed-duration ease-in-out, not a spring
        // (docs/design/PHYSICS-calibration.md "Programmatic zoom"); the duration follows the zoom ratio.
        let anim = ZoomAnimation(timing: ZoomTiming(start: now(), duration: ZoomTiming.duration(from: z0, to: r.scale)),
                                 u: u, p0: p0, p1: g.visibleCenter, z0: z0, z1: r.scale, endOffset: r.offset)
        motion = ClockMotion(x: .rest(position: s.presentationOffset.x), y: .rest(position: s.presentationOffset.y),
                             zoomAnimation: anim)
        storage.targetZoom = r.scale
        startAnimating(scroll: false, zoom: true)
    }

    /// Transaction-driven: writes only the target; animated iff called inside `withAnimation`. The transform effect
    /// interpolates and the probe feeds presentation (parts b/c wire the clock and effect).
    public func scroll(to offset: CGPoint) {
        guard offset.x.isFinite, offset.y.isFinite, offset != storage.snapshot().targetOffset else { return }
        notePreLayoutOrigin()
        beginIntervention()
        clearPin()          // D79: a transaction scroll is drawn by its own animation
        let interrupts = transactionToken != nil
        batch { beginTransactionMotion(to: offset) }
        ambientToken = interrupts ? transactionToken : nil
        // Item 64: before the first layout the motion waits for it (`resumeFirstLayoutMotion`); its animation is the first
        // one the container's hook sees from now on (a transaction flushed at this call's own writes is an earlier one).
        let m = storage.snapshot().metrics
        firstLayoutMotion = m.viewportSize.width > 0 && m.viewportSize.height > 0 ? nil
            : transactionToken.map { FirstLayoutMotion(target: offset, token: $0) }
    }

    /// `scroll(to:)`'s motion: a new transaction token, the target, and the drawn feed (or the clock). In a batch.
    private func beginTransactionMotion(to offset: CGPoint) {
        cancelMotion(pinning: false)
        generation += 1
        transactionToken = generation
        settleTicks = 0
        probe.pending = nil
        storage.targetOffset = offset
        // cost5-C: a transaction-only motion is fed by its drawn frames (`drawnTick`), not by the frame clock: the
        // clock (a schedule change and two ticks with nothing drawn yet on the first frame) starts only when the
        // drawn value reaches the target, for the settle ticks, unless SwiftUI's completion ends the motion first.
        let feed = !storage.isTracking && !storage.isZooming && !isResizeOpen && !storage.snapshot().isClockRunning
        startAnimating(scroll: true, zoom: false, clock: !feed)
        if feed { armDrawnFeed() }
    }

    /// Item 64: where an offset command made before the first layout goes. Per axis, the start edge before the layout
    /// (`old`'s) is the start edge after it (`new`'s), as `ResizeMath.insetChange` keeps the presentation; any other value
    /// is the app's own, not clamped (`scroll(to:)` and `setContentOffset` never clamp, a `UIScrollView` keeps an offset
    /// set before its first layout, and the content's size may not be known yet).
    static func firstLayoutTarget(_ t: CGPoint, zoom: CGFloat, old: ZoomGeometry, new: ZoomGeometry) -> CGPoint {
        let z = zoom > 0 && zoom.isFinite ? zoom : 1
        let a = old.bounds(at: z), b = new.bounds(at: z)
        return CGPoint(x: t.x <= a.x.min + 0.5 ? b.x.min : t.x, y: t.y <= a.y.min + 0.5 ? b.y.min : t.y)
    }

    /// Item 64: the offset the first layout writes for a command made before it that is drawn at once: an unanimated
    /// `scroll(to:)` (the container's hook saw no animation for it) or `setContentOffset`, at its offset from the first
    /// frame, as a native `ScrollView` draws an appear-time `scrollTo` (written after the layout, it was drawn one frame at
    /// the start edge; before item 64 the layout's re-base dropped it). Nil when there is none or it animates
    /// (`resumeFirstLayoutMotion` starts that one from the start edge).
    private func firstLayoutOffset(old: ZoomGeometry, new: ZoomGeometry, zoom: CGFloat) -> CGPoint? {
        guard let held = firstLayoutMotion, held.animation == nil, !held.clock, held.token == transactionToken else { return nil }
        return Self.firstLayoutTarget(held.target, zoom: zoom, old: old, new: new)
    }

    /// Item 89: the first offset command before the first layout notes where the content stands (`preLayoutOrigin`).
    private func notePreLayoutOrigin() {
        let m = storage.snapshot().metrics
        guard preLayoutOrigin == nil, !(m.viewportSize.width > 0 && m.viewportSize.height > 0) else { return }
        preLayoutOrigin = storage.snapshot().presentationOffset
    }

    /// Item 89: a held command that animates (a clock spring, or a transaction motion with the app's animation).
    private func animatedFirst(_ held: FirstLayoutMotion) -> Bool { held.clock || held.animation != nil }

    /// Item 64: `TransformHost`'s spare scalar before the first layout: the token of a transaction motion waiting for it
    /// (0 when none), so the app's transaction animates that scalar, which nothing draws, and reaches the hooks.
    var preLayoutTicket: CGFloat { firstLayoutMotion?.token.map { CGFloat($0) } ?? 0 }

    /// Item 64: the animation of a transaction the container's `.transaction` hook saw (`PositionDriver.noteTransaction`):
    /// the first one after a `scroll(to:)` made before the first layout is that call's own (its writes reach
    /// `TransformHost`'s spare scalar in it), except the container's own first-use warm-up (`FirstUseWarm.animation`, zero
    /// duration: an inner appear action's, run after an app's `onAppear` on the content; taken for the app's, an unanimated
    /// `scroll(to:)` was drawn one frame at the start edge, then at its target).
    func noteAnimatedTransaction(_ animation: Animation) {
        guard var held = firstLayoutMotion, held.token != nil, held.animation == nil, held.token == transactionToken,
              animation != FirstUseWarm.animation else { return }
        held.animation = animation
        firstLayoutMotion = held
    }

    /// Item 64: the first layout ran (`applyViewport`). An animated command made before it is drawn from where the content
    /// first appears (the presentation as the layout re-based it: the start edge stays the start edge) to its offset
    /// (`firstLayoutTarget`): a `scroll(to:)` in the animation of the transaction it was made in, as one made now would
    /// draw it; a `setContentOffset(_:animated: true)` on its spring, re-planned from there and from now. An unanimated
    /// one is drawn at its offset from the first frame (`firstLayoutOffset`, in the layout's batch). Before, the layout
    /// wrote the re-based start edge into the target, unanimated: a `scroll(to:)` was dropped (27.0 cancels the animation
    /// in flight; 17.5 kept its residual), an unanimated `setContentOffset` too, and an animated one jumped at its first
    /// tick from the start edge to its pre-layout origin.
    private func resumeFirstLayoutMotion(old: ScrollMetrics) {
        let origin = preLayoutOrigin
        preLayoutOrigin = nil
        guard let held = firstLayoutMotion else { return }
        firstLayoutMotion = nil
        guard held.token == transactionToken else { return }
        let s = storage.snapshot()
        let z = s.presentationZoom
        let (gOld, gNew) = (makeZoomGeometry(old), makeZoomGeometry(s.metrics))
        let end = Self.firstLayoutTarget(held.target, zoom: z, old: gOld, new: gNew)
        // Where the content first appears: the offset it stood at when the command was made, the start edge re-based by
        // the layout. Not the presentation: a clock that ticked before a late layout had moved it on, invisibly.
        let start = animatedFirst(held) ? origin.map { Self.firstLayoutTarget($0, zoom: z, old: gOld, new: gNew) } ?? s.presentationOffset : s.presentationOffset
        #if DEBUG
        dbg("first layout motion \(f(held.target)) -> \(f(start))...\(f(end)) animated:\(held.animation != nil) clock:\(held.clock)")
        #endif
        if held.clock {
            // The clock writes each sample (target and presentation) from its next tick: the re-based start is drawn first.
            guard var m = motion, m.kind == .animation, m.zoomAnimation == nil, m.bounce == nil else { return }
            if start != s.presentationOffset { batch { unanimated { writeBoth(offset: start, zoom: z) } } }
            let t = now()
            m.x = .spring(CriticalSpring(origin: start.x, target: end.x), start: t)
            m.y = .spring(CriticalSpring(origin: start.y, target: end.y), start: t)
            motion = m
            return
        }
        guard held.token != nil else { return }   // an unanimated `setContentOffset`: the layout's batch wrote it
        guard let animation = held.animation, end != start else {
            batch { unanimated { writeBoth(offset: end, zoom: z) } }
            return
        }
        batch { unanimated { writeBoth(offset: start, zoom: z) } }
        withAnimation(animation) { batch { beginTransactionMotion(to: end) } }
    }

    /// Arms the probe's drawn feed for the current transaction token, and its stall guard (`drawnStalled`).
    private func armDrawnFeed() {
        let token = generation
        probe.setDrawnSink { [weak self] in
            MainActor.assumeIsolated { self?.drawnTick(token: token) }
        }
        armDrawnStallWatch()
    }

    /// Six frames at 60 Hz with no drawn frame: an app draws every frame, so only a stalled renderer reaches it.
    private static let drawnStallInterval: TimeInterval = 0.1

    private func armDrawnStallWatch() {
        probe.armStallWatch(Self.drawnStallInterval) {
            { [weak self] in MainActor.assumeIsolated { self?.drawnStalled() } }
        }
    }

    /// The drawn feed stopped before the target (no drawn frame for `drawnStallInterval`): SwiftUI's renderer waits for
    /// a main-thread pass that nothing asks for (an app-less host: 17.5 stops after the first frame). The frame clock
    /// takes the motion over, as before the drawn feed: its ticks are main-thread graph updates, so the animation is
    /// drawn again and `probeTick` publishes it and settles it. In an app this never runs.
    func drawnStalled() {
        guard transactionToken != nil, !storage.snapshot().isClockRunning else { return }
        probe.setDrawnSink(nil)
        batch { unanimated { storage.isClockRunning = true } }
    }

    /// One drawn frame of a transaction-only motion while the frame clock is off: publishes the drawn value as
    /// presentation (the frame's `didScroll`), as the clock's `probeTick` does; once the drawn value is the target the
    /// clock starts for the settle ticks (`settleTicks` already counts this one). A newer motion, a running clock or the
    /// motion's end disarms it.
    func drawnTick(token: UInt64) {
        guard token == transactionToken, !storage.snapshot().isClockRunning else { probe.setDrawnSink(nil); return }
        guard let p = probe.pending else { armDrawnStallWatch(); return }
        batch(deferScroll: true) {
            unanimated {
                storage.presentationOffset = p.offset
                storage.presentationZoom = p.zoom
                let s = storage.snapshot()
                if p.offset == s.targetOffset, p.zoom == s.targetZoom {
                    settleTicks = 1
                    probe.setDrawnSink(nil)
                    storage.isClockRunning = true
                } else {
                    armDrawnStallWatch()
                }
            }
        }
        deliverPending()
    }

    /// Scrolls to the registered target `id` (M6, proxy and position driver): the offset that shows its frame, at the
    /// current zoom (`TargetScrollMath`). `ambient` honors the caller's transaction (`withAnimation`, the transaction
    /// path); otherwise `animation` decides: `.uikit` the clock, `.swiftUI` the transaction path under that animation,
    /// `nil` unanimated. Returns `false` when `id` is not registered. A motion without a finger stops first and the
    /// minimal scroll is measured from where it stopped, as `scroll(to:)` does.
    @discardableResult
    func scrollTo(id: AnyHashable, anchor: UnitPoint?, animation: ZTronScrollAnimation?, ambient: Bool) -> Bool {
        guard let frame = targets.frame(of: id) else { return false }
        if motion != nil || transactionToken != nil { interrupt() }
        let s = storage.snapshot()
        guard s.metrics.viewportSize.width > 0, s.metrics.viewportSize.height > 0 else { return true }
        let geometry = makeZoomGeometry(s.metrics)
        var offset = TargetScrollMath.offset(for: frame, anchor: anchor, current: s.presentationOffset,
                                             scale: s.presentationZoom, geometry: geometry)
        if s.metrics.header?.vertical == true {
            // The scaling header counts at the TARGET (M8b-3, M6 §4): the unobscured top is `aci.top + δ(target)`,
            // probed against the real bounds. D100 (review R7): the probed top moves the unobscured area only; the
            // content's alignment padding (`slack · a`, the `.headerFollows` lift with it) is the real insets' one.
            let z = s.presentationZoom
            let bounds = geometry.y.bounds(at: z)
            let pad = geometry.y.alignmentPadding(at: z)
            offset.y = HeaderMath.solveTarget(metrics: s.metrics, zoom: z) { top in
                var m = s.metrics
                m.adjustedContentInset.top = top
                let axis = makeZoomGeometry(m).y
                let shift = (pad - axis.alignmentPadding(at: z)) / (z > 0 && z.isFinite ? z : 1)
                return TargetScrollMath.axisOffset(lower: frame.minY + shift, length: frame.height, anchor: anchor?.y,
                                                   current: s.presentationOffset.y, scale: z, axis: axis, bounds: bounds)
            }
        }
        if ambient {
            scroll(to: offset)
        } else {
            switch animation {
            case .none: setContentOffset(offset, animated: false)
            case .uikit?: setContentOffset(offset, animated: true)
            case let .swiftUI(a)?: withAnimation(a) { scroll(to: offset) }
            }
        }
        return true
    }

    /// UIKit `stopScrollingAndZooming()` / touch during motion: target := presentation, no jump.
    public func stopScrollingAndZooming() {
        let drawing = drawnMotionOpen       // D79: the library's SwiftUI-drawn reset is no scroll motion: drawn on
        interrupt()
        drawnMotionOpen = drawing
    }

    // MARK: Drawn motion (D79, M8b-s8 s3, open item 33)

    /// The library's own SwiftUI-animated write that draws the content away from the model is in flight (a refresh reset:
    /// the hold clears inside `withAnimation`, the model is at rest at once while the content effect interpolates). Opened
    /// by `noteSwiftUIDrawnMotion()`; closed by `beginIntervention()` (a finger down that did not catch, a drag, a pinch,
    /// a command), `cancelMotion()`, `scroll(to:)`, a drawn catch, and by `drawnAway()` once the drawing reached the model
    /// or once the content effect drew its target values since the window opened (`PresentationBox.restSeen`, C-F1).
    /// Only inside it can a touch catch the drawing: a steady drawn / model difference at rest (a slow-path clamp,
    /// `transform.clampedAtRest`) never turns a tap into a catch (a catch locks the content for that touch).
    private var drawnMotionOpen = false
    /// The catch pin's numbers (`CatchPin`): a drawn catch takes the next one as `catchSeq`, a SwiftUI-animated write by the
    /// library (`noteSwiftUIDrawnMotion()`, the transaction path) as `clearSeq`. The pin holds while `catchSeq > clearSeq`.
    private var pinSeq = 0
    private(set) var catchSeq = 0
    private(set) var clearSeq = 0
    /// The pin's per-effect latches (`CatchPin`), shared by every host of this view.
    let catchPin = CatchPin()

    /// What the hosts hand the effects that follow the offset: the pin of the last drawn catch, until a SwiftUI-animated
    /// write by the library; `nil` otherwise (every effect draws its interpolation, bit for bit as without D79).
    var catchPinRef: CatchPin.Ref? { catchSeq > clearSeq ? CatchPin.Ref(seq: catchSeq, pin: catchPin) : nil }

    /// The refresh coordinator is about to clear a hold inside a SwiftUI animation (`resetAnimation: .swiftUI`, D39): the
    /// content will be drawn away from the model until that animation ends. Opens the drawn-motion window and ends any
    /// catch pin first (the new animation must be drawn).
    func noteSwiftUIDrawnMotion() {
        if !drawnMotionOpen { drawnResetToken = DrawnResetToken() }
        drawnMotionOpen = true
        probe.armRest()
        clearPin()
        #if DEBUG
        dbg("drawn window open, model \(f(storage.snapshot().presentationOffset))")
        #endif
    }

    /// D79, 17+ (`ZTronCapability.customAnimation`): the token of the open drawn-motion window's resets
    /// (`CatchableResetAnimation`); a drawn catch cuts it. A new one whenever the window opens.
    private var drawnResetToken: DrawnResetToken?

    /// D79: `animation` for a SwiftUI-drawn reset of the open window (after `noteSwiftUIDrawnMotion()`): on 17+ wrapped so
    /// that a drawn catch ends it at its next frame (`CatchableResetAnimation`); unchanged without a window, on 15–16 and
    /// with the capability's fallback forced.
    func catchable(_ animation: Animation) -> Animation {
        guard drawnMotionOpen, let token = drawnResetToken else { return animation }
        if #available(iOS 17, *), ZTronAvailability.isAvailable(.customAnimation) {
            return Animation(CatchableResetAnimation(base: animation, token: token))
        }
        return animation
    }

    /// D100 (d100-review R3, 17.5): a resize stopped a SwiftUI-drawn motion where it is drawn (an animated `scroll(to:)`, the
    /// clamp of an animated `fittingScroll:` change): the model is the drawn state, but 17.x keeps the rest of that animation
    /// in every effect that interpolates the offset through the unanimated write (27.0 cancels it there), so once the resize
    /// closed, the content and the header drew the model plus the residual (the content 135 pt away for a frame, then back
    /// over 0.3 s; the header at the switch's start). The effects pin their model values until their interpolation reaches
    /// them, as after a drawn catch (`CatchPin`, D79); where SwiftUI cancelled at the write the pin is a no-op.
    private func pinDrawnResidual() {
        pinSeq += 1
        catchSeq = pinSeq
        #if DEBUG
        dbg("pin drawn residual seq \(catchSeq)")
        #endif
    }

    /// The pin ends before a SwiftUI-animated write by the library: what it animates is drawn.
    private func clearPin() {
        guard catchSeq > clearSeq else { return }
        pinSeq += 1
        clearSeq = pinSeq
    }

    /// Where the content is DRAWN while the library's SwiftUI-animated write draws it away from the model (the content
    /// effect's last frame, `probe`, one frame behind the screen at most: the frame on the screen at the touch), or `nil`:
    /// outside the drawn-motion window, while tracking, a clock motion, a transaction scroll, a zoom or a resize runs,
    /// when the probe was drawn at another viewport size (within 1 pt) or zoom (1e-4), or within 0.5 pt of the
    /// presentation (the animation reached the model: the window closes). The pan and pinch environments count it as
    /// motion without a finger, so a touch then catches it (`interrupt(catching:)`).
    func drawnAway() -> (offset: CGPoint, zoom: CGFloat)? {
        guard drawnMotionOpen else { return nil }
        if probe.restSeen {
            // C-F1: the drawing ended at its target values since the window opened (no touch needed to see it): a later
            // drawn / model difference (an app-animated inset, a steady clamp at rest) is no library motion to catch.
            drawnMotionOpen = false
            #if DEBUG
            dbg("drawn window closed: the drawing came to rest")
            #endif
            return nil
        }
        guard motion == nil, transactionToken == nil, !storage.isTracking, !storage.isZooming,
              !isResizeOpen, let d = probe.pending else { return nil }
        let s = storage.snapshot()
        let vp = s.metrics.viewportSize
        guard !s.metrics.resize.isOpen, abs(d.size.width - vp.width) <= 1, abs(d.size.height - vp.height) <= 1,
              abs(d.zoom - s.presentationZoom) < 1e-4 else { return nil }
        guard hypot(d.offset.x - s.presentationOffset.x, d.offset.y - s.presentationOffset.y) > 0.5 else {
            drawnMotionOpen = false
            #if DEBUG
            dbg("drawn window closed: drawn at the model \(f(d.offset))")
            #endif
            return nil
        }
        return (d.offset, d.zoom)
    }

    /// Stops what moves the view without a finger. `catching` (a touch's catch: the pan's and the pinch's `.catchMotion`)
    /// also catches the library's SwiftUI-drawn motion (D79); `stopScrollingAndZooming()` does not (no lift follows it to
    /// return a caught overscroll to rest: the drawn reset goes on).
    func interrupt(catching: Bool = false) {
        if catching, motion == nil, transactionToken == nil, let d = drawnAway() {
            // D79: the touch catches the content where it is drawn. The model becomes the drawn state, so whatever SwiftUI
            // does with the rest of its animation, the drawing ends where it was (the effects pin the model, `CatchPin`).
            // The pin's number is taken after the write: a host evaluated at the write's will-change (the channel path
            // can be, inside the gesture's update) must not pin the pre-catch model; without the pin it draws its
            // interpolation, which is where the content is drawn.
            batch {
                drawnMotionOpen = false
                lastInterruptedVelocity = .zero
                #if DEBUG
                let model = storage.snapshot().presentationOffset
                #endif
                drawnResetToken?.cut()        // 17+: SwiftUI drops the rest of the reset from its next frame on
                unanimated { writeBoth(offset: d.offset, zoom: d.zoom) }
                pinSeq += 1
                catchSeq = pinSeq
                #if DEBUG
                ZTronRenderCounters.increment("catch.drawn")
                dbg("catch drawn \(f(d.offset)) z:\(f(d.zoom)) model \(f(model)) seq \(catchSeq)")
                #endif
            }
            return
        }
        batch {
            let wasMoving = motion != nil || transactionToken != nil
            if let m = motion {
                let t = now()
                lastInterruptedVelocity = CGVector(dx: m.x.sample(at: t).velocity, dy: m.y.sample(at: t).velocity)
                if m.kind == .deceleration { pendingEndDecelerating = true }
                if m.bounce != nil, didBeginZooming { pendingEndZoomScale = storage.snapshot().presentationZoom }
                if m.bounce != nil { didBeginZooming = false; willBeginZoomingPending = false }
            } else {
                lastInterruptedVelocity = .zero
            }
            cancelMotion()
            let s = storage.snapshot()
            unanimated {
                storage.targetOffset = s.presentationOffset
                storage.targetZoom = s.presentationZoom
            }
            if wasMoving || s.phase == .animating { writePhase(.idle) }
            storage.isClockRunning = storage.isTracking || storage.isZooming
        }
    }

    // MARK: Gesture hooks (M3, driven by the pan coordinator)

    /// Finger down (after `interrupt()` on a catch): flags, phase `.tracking`, clock keeps flushing `didScroll`.
    /// A touch caught a moving scroll view: content stays non-hit-testable until that touch ends, so its lift cannot
    /// fire a Button. Read by `TransformHost`, which re-renders on the phase change that always accompanies it.
    var catchLocksContent = false

    /// D108: a finger holds the content (a plain stored flag, never published: no storage write, body or observer at the
    /// touch-down or the lift). `fittingScroll: .collapse(rest: .expanded)` has the travel in the motion range only while
    /// this is set (`HeaderMath.reach(_:held:)`). Set at a sequence's first event, cleared at the lift.
    var fingerHolds = false

    /// D108: the lift of a finger that held the content. For `fittingScroll: .collapse(rest: .expanded)` the travel leaves the
    /// vertical range here (`fingerHolds` false): the returned environment has the lifted bounds (`motionReach`), keeps the
    /// bounce flags of the drag (the content returns through the band, as a `.bounce` release does) and the release springs
    /// an offset left in the travel back from where it is, with the pan's last velocity. Any other option: `env`.
    func liftingFinger(_ env: PanEnvironment) -> PanEnvironment {
        guard fingerHolds else { return env }
        fingerHolds = false
        guard peek.metrics.header?.fittingScroll.rest == .expanded else { return env }
        var e = env
        e.boundsY = makeZoomGeometry().bounds(at: peek.presentationZoom).y
        return e
    }

    func beginTracking() {
        fingerHolds = true
        beginIntervention()
        batch {
            storage.isTracking = true
            writePhase(.tracking)
            storage.isClockRunning = true
        }
    }

    /// Recognized drag: `willBeginDragging`, phase `.interacting`.
    func beginDragging() {
        holdingPhase {
            batch {
                storage.isDragging = true
                writePhase(.interacting)
            }
            notifyWillBeginDragging()
        }
    }

    /// Sequence over without a deceleration (tap, ignored sequence, released at rest). No delegate.
    func endTracking() {
        if !storage.isZooming { fingerHolds = false }   // D108: a pinch keeps the hold until its own end
        catchLocksContent = false
        batch {
            storage.isTracking = false
            storage.isDragging = false
            if motion == nil, transactionToken == nil, !storage.isZooming {
                if storage.phase == .tracking || storage.phase == .interacting { writePhase(.idle) }
                storage.isClockRunning = false
            }
        }
    }

    /// Finger write: target and presentation, unanimated; `didScroll` coalesced to the next `step(to:)` / flush.
    func writeDragOffset(_ p: CGPoint) {
        guard p.x.isFinite, p.y.isFinite else { return }
        beginIntervention()
        batch(deferScroll: true) {
            unanimated {
                storage.targetOffset = p
                storage.presentationOffset = p
            }
        }
    }

    /// Delivers the `didScroll` a drag write left pending (before `willEndDragging`).
    func flushPendingScroll() { deliverPending() }

    /// Finger-free release motion on the clock (kind `.deceleration`): flags cleared, phase `.decelerating`,
    /// `willBeginDecelerating`. Settles with a pixel snap, `didEndDecelerating`, phase `.idle`. The target channel is
    /// left alone (it equals the presentation) so the transform host sees one write per tick, never a jump to the end.
    func beginDeceleration(x: AxisMotion, y: AxisMotion, at time: TimeInterval, displayScale: CGFloat? = nil) {
        catchLocksContent = false
        holdingPhase {
            batch {
                cancelMotion()
                motion = ClockMotion(x: x, y: y, kind: .deceleration,
                                     snapScale: displayScale ?? storage.snapshot().metrics.displayScale)
                storage.isTracking = false
                storage.isDragging = false
                storage.isDecelerating = true
                writePhase(.decelerating)
                storage.isClockRunning = true
            }
            notifyWillBeginDecelerating()
        }
    }

    // MARK: Zoom gesture hooks (M4, driven by the pan coordinator)

    /// Pinch recognized: `isZooming`, phase `.interacting`, the clock flushes didZoom/didScroll. `willBeginZooming`
    /// waits for the first write that changes the scale.
    func beginZooming() {
        beginIntervention()
        batch {
            storage.isZooming = true
            writePhase(.interacting)
            storage.isClockRunning = true
        }
        willBeginZoomingPending = true
        didBeginZooming = false
    }

    /// Finger write: unanimated; `didZoom` + `didScroll` coalesce to the next `step(to:)` (render-time transform only).
    func writePinch(scale: CGFloat, offset: CGPoint) {
        guard scale.isFinite, scale > 0, offset.x.isFinite, offset.y.isFinite else { return }
        beginIntervention()
        if willBeginZoomingPending, scale != storage.snapshot().presentationZoom {
            willBeginZoomingPending = false
            didBeginZooming = true
            notifyWillBeginZooming()
        }
        batch(deferScroll: true) { unanimated { writeBoth(offset: offset, zoom: scale) } }
    }

    /// Pinch over without a bounce: `didEndZooming(atScale:)` (when `willBeginZooming` fired), flags cleared.
    func endZooming(atScale scale: CGFloat) {
        flushPendingScroll()
        batch {
            storage.isZooming = false
            storage.isZoomBouncing = false
            if motion == nil, transactionToken == nil {
                if !storage.isTracking { writePhase(.idle); storage.isClockRunning = false }
                else if storage.phase == .interacting { writePhase(storage.isDragging ? .interacting : .tracking) }
            }
            if didBeginZooming { pendingEndZoomScale = scale }
            didBeginZooming = false
            willBeginZoomingPending = false
        }
    }

    /// Release past a limit (or out of bounds): the zoom spring runs on the clock, phase `.decelerating`;
    /// `isZoomBouncing` while the scale differs from the end scale. Settles with `didEndZooming`.
    func beginZoomBounce(_ m: ZoomMotion, at time: TimeInterval) {
        batch {
            cancelMotion()
            motion = ClockMotion(x: .rest(position: storage.snapshot().presentationOffset.x),
                                 y: .rest(position: storage.snapshot().presentationOffset.y),
                                 bounce: m, kind: .zoomBounce)
            storage.isZooming = true
            storage.isZoomBouncing = abs(m.logScale.target - m.logScale.origin) > 1e-12
            writePhase(.decelerating)
            storage.isClockRunning = true
        }
    }

    /// A pan release that must not start a deceleration (a pinch owns the offset): `didEndDragging(false)`.
    func endDragWithoutDeceleration() {
        flushPendingScroll()
        let wasDragging = storage.isDragging
        if wasDragging { notifyDidEndDragging(willDecelerate: false) }
        endTracking()
    }

    /// `pinning`: item 74 (d100-seams): stopping a SwiftUI-drawn motion (`transactionToken`) where it is drawn pins the
    /// effects, as the catch (D79) and the resize (R3) do: 17.x keeps the rest of the animation through the unanimated write
    /// of the stop (`stopScrollingAndZooming()`, `setContentOffset(_:animated:)`, a drag, `interrupt()`), and the drawing went
    /// back to the animation's start for a frame, then slid to the stop (17.5: 385 pt). 27.0 cancels the animation at the
    /// write, where the pin is a no-op. `scroll(to:)` replaces the motion with its own animation (`false`: drawn).
    private func cancelMotion(pinning: Bool = true) {
        if pinning, transactionToken != nil { pinDrawnResidual() }
        // Item 67 edge (d100-seams2): a cancelled motion keeps its lift transition: the residual is a function of the drawn
        // offset (`liftResidual(offsetY:)`), so the header stays continuous wherever the content is stopped; it ends when the
        // offset reaches the transition's end (`writeBoth`), at the next hold change or header change.
        awaitsFirstSample = false
        if motion?.bounce != nil {
            storage.isZoomBouncing = false; storage.isZooming = false
            didBeginZooming = false; willBeginZoomingPending = false
        }
        motion = nil
        transactionToken = nil
        settleTicks = 0
        probe.pending = nil
        probe.setDrawnSink(nil)
        #if DEBUG
        if drawnMotionOpen { dbg("drawn window closed: cancelMotion") }
        #endif
        drawnMotionOpen = false      // D79
        storage.isScrollAnimating = false
        storage.isZoomAnimating = false
        storage.isDecelerating = false
        let phase = storage.snapshot().phase
        if phase == .animating || phase == .decelerating { writePhase(.idle) }
        storage.isClockRunning = false
    }

    private func startAnimating(scroll: Bool, zoom: Bool, clock: Bool = true) {
        writePhase(.animating)
        storage.isScrollAnimating = scroll
        storage.isZoomAnimating = zoom
        if clock { storage.isClockRunning = true }
    }
}
