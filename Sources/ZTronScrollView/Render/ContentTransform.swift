import SwiftUI
import ZTronScrollPhysics

/// Pixel snapping (the alignment padding and visible center live in `ResizeMath`).
enum ContentGeometry {
    static func snap(_ v: CGFloat, scale: CGFloat) -> CGFloat {
        scale > 0 ? (v * scale).rounded() / scale : v
    }
}

/// The seven animatable scalars of `ContentTransform`.
struct TransformVector: VectorArithmetic {
    var ox: CGFloat = 0, oy: CGFloat = 0, s: CGFloat = 0
    var top: CGFloat = 0, leading: CGFloat = 0, bottom: CGFloat = 0, trailing: CGFloat = 0

    static var zero: TransformVector { TransformVector() }
    static func + (l: Self, r: Self) -> Self {
        Self(ox: l.ox + r.ox, oy: l.oy + r.oy, s: l.s + r.s, top: l.top + r.top, leading: l.leading + r.leading,
             bottom: l.bottom + r.bottom, trailing: l.trailing + r.trailing)
    }
    static func - (l: Self, r: Self) -> Self {
        Self(ox: l.ox - r.ox, oy: l.oy - r.oy, s: l.s - r.s, top: l.top - r.top, leading: l.leading - r.leading,
             bottom: l.bottom - r.bottom, trailing: l.trailing - r.trailing)
    }
    mutating func scale(by rhs: Double) {
        let k = CGFloat(rhs)
        ox *= k; oy *= k; s *= k; top *= k; leading *= k; bottom *= k; trailing *= k
    }
    var magnitudeSquared: Double {
        Double(ox * ox + oy * oy + s * s + top * top + leading * leading + bottom * bottom + trailing * trailing)
    }
}

/// One effect: x_v = s * x_c + pad - o. A pure function of its animatable data (offset, scale, insets), the viewport
/// `size` it is asked about, and the committed resize data, so it interpolates under any transaction and doubles as the
/// presentation probe (design M2 section 6, M5 section 3). `pad` is derived from the drawn geometry, never animated.
/// Fast path (no resize in flight, `size` is the committed viewport): the plain matrix of the target values.
struct ContentTransform: GeometryEffect {
    var offset: CGPoint
    var scale: CGFloat
    var insets: EdgeInsets
    let commit: ResizeCommit
    let limits: ZoomLimits
    let alignment: UnitPoint
    let paging: Axis.Set
    let probe: PresentationBox?

    var animatableData: TransformVector {
        get { TransformVector(ox: offset.x, oy: offset.y, s: scale, top: insets.top, leading: insets.leading,
                              bottom: insets.bottom, trailing: insets.trailing) }
        set {
            offset = CGPoint(x: newValue.ox, y: newValue.oy)
            scale = newValue.s
            insets = EdgeInsets(top: newValue.top, leading: newValue.leading, bottom: newValue.bottom, trailing: newValue.trailing)
        }
    }

    static func matrix(offset: CGPoint, scale: CGFloat, pad: CGPoint) -> CGAffineTransform {
        CGAffineTransform(a: scale, b: 0, c: 0, d: scale, tx: pad.x - offset.x, ty: pad.y - offset.y)
    }

    /// Same geometry within a pixel. SwiftUI hands the effect a pixel-rounded `size` while the committed viewport is the
    /// unrounded layout size (a 16:9 box of 288.125 pt draws at 288.0), so an exact comparison would send every frame
    /// at rest down the resize path, whose result is clamped: no rubber band or bounce could ever be drawn and the
    /// presentation probe would never settle a transaction (D21). A real resize moves by far more than a point.
    static let pixelTolerance: CGFloat = 1
    private static func near(_ a: CGSize, _ b: CGSize) -> Bool {
        abs(a.width - b.width) <= pixelTolerance && abs(a.height - b.height) <= pixelTolerance
    }
    private static func near(_ a: EdgeInsets, _ b: EdgeInsets) -> Bool {
        abs(a.top - b.top) <= pixelTolerance && abs(a.leading - b.leading) <= pixelTolerance
            && abs(a.bottom - b.bottom) <= pixelTolerance && abs(a.trailing - b.trailing) <= pixelTolerance
    }

    /// Fast path: the viewport is not known yet, or no resize is in flight and `size`/`insets` are the committed
    /// geometry (within a pixel). Then the target is drawn as is, overscroll included.
    func isPlainFrame(size: CGSize) -> Bool {
        let cur = commit.current
        return cur.viewport.width <= 0 || cur.viewport.height <= 0
            || (!commit.isOpen && Self.near(size, cur.viewport) && Self.near(insets, cur.insets))
    }

    /// (offset, scale, pad) drawn at `size`.
    func resolved(size: CGSize) -> (offset: CGPoint, scale: CGFloat, pad: CGPoint) {
        let cur = commit.current
        if isPlainFrame(size: size) {
            let v = cur.viewport.width <= 0 || cur.viewport.height <= 0 ? size : cur.viewport
            let g = ResizeMath.geometry(viewport: v, content: cur.contentSize, insets: insets, alignment: alignment)
            return (offset, scale, g.alignmentPadding(at: scale))
        }
        return ResizeMath.resolve(size: size, offset: offset, scale: scale, insetsAnimated: insets, commit: commit,
                                  limits: limits, alignment: alignment, paging: paging)
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let r = resolved(size: size)
        probe?.record(r.offset, r.scale, size: size)
        #if DEBUG
        if Thread.isMainThread {
            let open = commit.isOpen
            // Draw-path probe: which path drew this frame, and whether a closed commit still clamped the target away
            // (an overscroll or bounce the user never sees).
            let cur = commit.current
            let fast = isPlainFrame(size: size)
            let clampedAway = !open && hypot(r.offset.x - offset.x, r.offset.y - offset.y) > 0.5
            MainActor.assumeIsolated {
                ZTronRenderCounters.increment(fast ? "transform.fast" : "transform.slow")
                if !fast, !open {
                    ZTronRenderCounters.increment("transform.slowClosed")
                    ZTronRenderCounters.notes["transform.slow"] =
                        "size=\(size) vp=\(cur.viewport) insets=\(insets) cur=\(cur.insets)"
                }
                if clampedAway {
                    ZTronRenderCounters.increment("transform.clampedAtRest")
                    ZTronRenderCounters.notes["transform.clampedAtRest"] =
                        "target=\(offset) drawn=\(r.offset) size=\(size) vp=\(cur.viewport) insets=\(insets) cur=\(cur.insets)"
                }
            }
            let p = open ? ResizeMath.presented(commit, size: size) : commit.current
            let snap = ResizeCommit.Snapshot(viewport: size, contentSize: p.contentSize, insets: insets)
            let n = ResizeMath.intent(offset: r.offset, scale: r.scale, in: snap, header: commit.header, focus: commit.focus,
                                      alignment: alignment).normalizedCenter
            MainActor.assumeIsolated {
                ZTronRenderCounters.increment("transform.effect")
                ResizeJumpMonitor.record(size: size, normalized: n, content: p.contentSize, scale: r.scale, resizing: open)
            }
        }
        #endif
        return ProjectionTransform(Self.matrix(offset: r.offset, scale: r.scale, pad: r.pad))
    }
}

#if DEBUG
/// DEBUG `resize.jumpFrames` (design M5 section 10): a DRAWN frame during a viewport resize (size changed since the
/// previous drawn frame, or the resize commit is open) whose visible-centre content point, normalized to the content
/// size drawn in that frame (D16: reflowing content keeps its normalized centre), moved by more than 1 viewport point.
/// Only the last effect evaluation of a run-loop turn reaches the screen (Core Animation commits once per turn), so an
/// evaluation superseded in the same turn — the new viewport size evaluated before the same turn's reflowed content
/// size lands (iOS 17.5) — is not a frame and is not counted. Content clamped at an edge legitimately counts.
@MainActor
enum ResizeJumpMonitor {
    private struct Eval { var size: CGSize; var n: CGPoint; var content: CGSize; var scale: CGFloat; var resizing: Bool; var desc: String }
    /// The last evaluation of the previous turn (what is on screen) and the latest one of this turn.
    private static var drawn: Eval?
    private static var current: Eval?
    private static var hopPending = false

    static func record(size: CGSize, normalized n: CGPoint, content: CGSize, scale: CGFloat, resizing: Bool) {
        let desc = String(format: "size=%.0fx%.0f k=%.0fx%.0f n=%.4f,%.4f s=%.3f open=%d",
                          size.width, size.height, content.width, content.height, n.x, n.y, scale, resizing ? 1 : 0)
        current = Eval(size: size, n: n, content: content, scale: scale, resizing: resizing, desc: desc)
        guard !hopPending else { return }
        hopPending = true
        DispatchQueue.main.async { MainActor.assumeIsolated { endOfTurn() } }
    }

    /// The turn ended: `current` is the drawn frame; compare it with the previous one.
    private static func endOfTurn() {
        hopPending = false
        guard let c = current else { return }
        defer { drawn = c; current = nil }
        guard let d = drawn else { return }
        let sizeChanged = abs(d.size.width - c.size.width) > 0.01 || abs(d.size.height - c.size.height) > 0.01
        guard sizeChanged || c.resizing else { return }
        if hypot((c.n.x - d.n.x) * c.content.width, (c.n.y - d.n.y) * c.content.height) * c.scale > 1 {
            ZTronRenderCounters.increment("resize.jumpFrames")
            ZTronRenderCounters.notes["resize.jump"] = "[\(d.desc)] -> [\(c.desc)]"
        }
    }
}
#endif

/// Reads the TARGET values (its own body only); `content` is the placeholder, so the wrapped content is not
/// re-evaluated when this body re-runs (S4.3). Sits above the layout host so the effect's `size` is the (animated)
/// viewport (M5 C1).
struct TransformHost: ViewModifier {
    let state: ZTronScrollState
    let axes: Axis.Set
    @Environment(\.displayScale) private var displayScale
    @StateObject private var relay = ChannelRelay()

    func body(content: Content) -> some View {
        if let storage = state.storage as? ChannelStorage {
            relay.subscribe(to: [.target, .metrics, .phase], of: storage)
        }
        #if DEBUG
        ZTronRenderCounters.increment("transformHost.body")
        #endif
        let storage = state.storage
        let scale = storage.targetZoom
        var offset = storage.targetOffset
        let metrics = storage.metrics
        // No pixel snap while a resize is in flight: the effect maps the unclamped target exactly.
        if storage.phase == .idle, !metrics.resize.isOpen {
            offset = CGPoint(x: ContentGeometry.snap(offset.x, scale: displayScale),
                             y: ContentGeometry.snap(offset.y, scale: displayScale))
        }
        // The content takes no new touch while it moves without a finger (a catching touch must not fire a Button) or while a
        // drag is recognized (a Button under the finger is cancelled instead of firing on lift). `ContentGatePolicy` says how:
        // while a text input is edited without `.disabled` and `allowsHitTesting(false)`, which make UIKit resign it. Leaf
        // modifier changes on the placeholder and an overlay: content bodies are not re-evaluated.
        let isDragging = storage.isDragging
        let isEditingText = TextEditingMonitor.shared.isEditing
        #if DEBUG
        let disablePulseOver = gatePulseOver(isDragging: isDragging)
        #else
        let disablePulseOver = false
        #endif
        let lock = ContentGatePolicy.lock(phase: storage.phase, isTracking: storage.isTracking, isDragging: isDragging,
                                          isEditingText: isEditingText, disablePulseOver: disablePulseOver)
        #if DEBUG
        // Evaluations per means (the field tests of `PanUITests` check which path the gate took).
        if lock.shields { ZTronRenderCounters.increment("gate.shield") }
        if lock.disables { ZTronRenderCounters.increment("gate.disabled") }
        if lock.masksGestures { ZTronRenderCounters.increment("gate.mask") }
        // G spike: a drag frame in which the pulse dropped `.disabled` (hits stay blocked).
        if disablePulseOver, isDragging, !isEditingText { ZTronRenderCounters.increment("gate.pulseOver") }
        #endif
        return content
            .modifier(ContentGate(lock: lock))
            .modifier(ContentTransform(offset: offset, scale: scale, insets: metrics.adjustedContentInset,
                                       commit: metrics.resize, limits: state.zoomLimits, alignment: state.contentAlignment,
                                       paging: state.isPagingEnabled ? axes : [], probe: state.probe))
            .modifier(CompletionObserver(state: state))
            .overlay(ContentShield(active: lock.shields))
    }

    #if DEBUG
    /// PICKER-s4 G spike (`ContentGatePulse`, DEBUG `-ZTronGatePulse [frames]`): the recognized drag has lasted its pulse, so the
    /// gate drops `.disabled` and keeps only the hits blocked until the drag ends. The pulse runs `frames` sixtieths of a second
    /// from the recognition, and never ends before an earlier evaluation of this drag applied `.disabled` and a frame (1/60 s)
    /// passed since: a late first evaluation (a busy main thread) still applies it for a frame, so the press under the finger ends.
    /// This body re-runs on every drag frame (the target offset changes) but not while the finger is still, so the evaluation that
    /// applies `.disabled` schedules one re-evaluation for the pulse's end through the relay this host already owns (a
    /// `@StateObject` on every OS and storage: its `objectWillChange` re-runs this body only, no content body, S4). So a finger
    /// held still right after the recognition does not keep `.disabled` until it moves or lifts. `frames` 0: never disabled.
    private func gatePulseOver(isDragging: Bool) -> Bool {
        guard isDragging, let frames = ContentGatePulse.frames, var clock = state.gatePulse else { return false }
        if frames == 0 { return true }
        let now = state.now()
        let applied = clock.appliedAt ?? now
        let end = max(clock.recognizedAt + TimeInterval(frames) / 60, applied + 1.0 / 60)
        if now >= end { return true }
        clock.appliedAt = applied
        if !clock.wakeScheduled {
            clock.wakeScheduled = true
            let wake: @MainActor () -> Void = { [weak relay = relay] in relay?.objectWillChange.send() }
            // 2 ms past the end, so the re-evaluation reads the pulse as over on the state's (wall-clock) `now()`. A run-loop
            // timer in the common modes (UIKit's tracking mode included), not a main-queue block: the hosted unit tests' `pump()`
            // runs the run loop from inside a main-actor job, where main-queue blocks wait for the test to end.
            let timer = Timer(timeInterval: (end - now) + 0.002, repeats: false) { _ in MainActor.assumeIsolated { wake() } }
            RunLoop.main.add(timer, forMode: .common)
        }
        state.gatePulse = clock
        return false
    }
    #endif
}

/// Transaction completion -> `finishTransactionMotion` (17+). 15-16 rely on the 2-frame settle detector.
struct CompletionObserver: ViewModifier {
    let state: ZTronScrollState

    @ViewBuilder
    func body(content: Content) -> some View {
        if state.usesAnimationCompletion, #available(iOS 17, *) {
            content.transaction { t in
                guard t.animation != nil, !t.disablesAnimations, let token = MainActor.assumeIsolated({ state.activeTransactionToken })
                else { return }
                t.addAnimationCompletion(criteria: .removed) {
                    MainActor.assumeIsolated { state.finishTransactionMotion(token: token) }
                }
            }
        } else {
            content
        }
    }
}
