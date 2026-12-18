import SwiftUI
import ZTronScrollPhysics
import ScrollArbitration

/// Cold per-event settings merged by the adapter from the environment and the state's UIKit knobs.
struct PanSettings: Equatable {
    var isScrollEnabled = true
    var bounceX = BounceBehavior.automatic
    var bounceY = BounceBehavior.automatic
    var displayScale: CGFloat = 2
}

/// Owns one `PanSession` and the velocity tracker; applies effects to the state (design M3-pan §1). Part (c) adds the
/// arbitration participant; here `askOwner` is a pass-through (we are always the participant).
@MainActor
final class PanCoordinator: ObservableObject {
    let state: ZTronScrollState
    var axes: Axis.Set { didSet { if axes != oldValue { state.onInputsChanged?() } } }
    var settings = PanSettings() { didSet { if settings != oldValue { state.onInputsChanged?() } } }
    /// SwiftUI's own `isScrollEnabled` (16+), mirrored by the adapter.
    var nativeScrollEnabled = true { didSet { if nativeScrollEnabled != oldValue { state.onInputsChanged?() } } }
    /// `View.ztronScrollYieldsToSheet(_:)`, mirrored by the adapter (SPEC S12 "Inside a bottom sheet"). While true the
    /// adapters attach every gesture with `GestureMask.subviews`, so nothing reaches this coordinator; the guards below
    /// are the second line for the one source no mask covers, the iOS 15-16 UIKit window observer (D31), which would
    /// otherwise begin sequences (touch-down catches, taps) that no pan ever follows.
    var yieldsToSheet = false
    /// The drag path the adapter selected from its live inputs (D60 §3, D95). Only `.uikitPan` changes anything here.
    var dragPath = ZTronDragPath.swiftUI
    /// `dragPath` latched at this sequence's touch-down (D60 §3 "Per sequence"): the pinch takes its values from the
    /// D31 observer instead of its own gesture while true (recognition only).
    private(set) var sequenceUsesUIKitPan = false
    /// This sequence's owner asks carry the finger's translation since touch-down (`PanSession`'s pending translation on the
    /// SwiftUI path), not D60's direction (maybe a velocity) or the sheet proxy's heading (past its hysteresis): the nested
    /// arbiter's sample test reads it (item 131, `NestedScrollArbiter.OffAxisRule`). Latched with `sequenceUsesUIKitPan`.
    private(set) var sequenceAsksWithTranslation = true
    private(set) var session = PanSession()
    private var tracker = PointVelocityTracker()
    private var pendingBegin = false
    /// Arbitration participant; nil without an arbiter in the environment (then nothing of S12 "Inside a pager" runs).
    private(set) var participant: ArbitrationParticipant?
    /// How this view yields a shared drag to its container (NESTED §3); read by the participant's `canFollow`.
    private(set) var nestedPolicy = ZTronNestedScrollPolicy.automatic
    /// The arbiter offered to the `ZTronScrollView`s in this view's content (container role, NESTED §3).
    let nestedArbiter = NestedScrollArbiter()
    /// The sequence caught motion and the owner is not decided yet (sticky `isMovingWithoutFinger`, design §12 Q3).
    private(set) var caughtUndecided = false
    /// The refresh engines of this view (M8b); nil without a refresher. Sampled at every flush, told of the lift before
    /// the release reads the bounds, and the reason an axis bounces even when its content fits.
    var refresh: RefreshCoordinator?
    /// Pinch state machine (design M4 §1); the coordinator is the only object touching both sessions.
    var pinch = PinchSession()
    var isPinching: Bool { pinch.isActive }
    /// Last pan translation / start seen, for the one-finger-lift rebase.
    private var lastPanTranslation = CGSize.zero
    /// Pan continued by hand from the remaining finger after the DragGesture died on the second finger (R1).
    private var synthesizedPanStart: CGPoint?
    /// A pinch took over the current pan sequence. Its release then ends without a deceleration (UIScrollView never
    /// flings after a pinch; the pinch's own bounce settles the offset), unless one finger stayed down and the pan
    /// continued from it (`handOffToPan(remaining:)` clears it).
    private var pinchOwnedPan = false
    /// The pan continued from the finger left after a pinch (`handOffToPan(remaining:)`): its release flings only
    /// from that finger's own movement since the hand-off, never from the gesture's pinch-phase velocity.
    private var panContinuedFromPinch = false
    /// `synthesizePan` is feeding a sample (so a `.dragChanged` is not the DragGesture reappearing).
    private var isFeedingSynthesizedSample = false
    /// A release that arrived after a pinch hand-off while the finger may still be down (D29): SwiftUI ends the
    /// one-finger DragGesture when a second finger lands, and that `.dragEnded` can precede the observer's count
    /// change. Held until the observer says the fingers are gone (`touchesEnded`: released then, from the current
    /// time) or that two are down again (`fingerCountChanged(≥ 2)` / `.began`: dropped, the pinch takes over).
    private var heldRelease: (request: ReleaseRequest, env: PanEnvironment)?
    /// `View.ztronScrollPickersAbsorbDrags(_:)` (spike PICKER-s1, open items 37-39), mirrored by the pan adapter.
    var pickersAbsorbDrags = false
    /// This view's marker for the views in its content (item 47's "outermost", PICKER-s2), when it is the outermost.
    private(set) lazy var pickerProbe = PickerProbeHub()
    /// The probe scope this view hands its content, header and refresh overlays when it is the outermost (PICKER-s4 S1b).
    private(set) lazy var pickerProbeScope = PickerProbeScope()
    /// The window probe saw this sequence's first finger land inside a wheel picker. Read once, at the first drag
    /// sample, and only while `pickersAbsorbDrags` (a report left from before the modifier turned false never declines).
    private(set) var sequenceBeganOnPicker = false
    /// The picker owns this sequence's drag: its drag samples never reach the session (cleared at its `.dragEnded` or by
    /// the next sequence).
    private(set) var declinedForPicker = false
    /// The control claim (item 47, D101) gave this sequence to the control under the finger: its drag samples never reach
    /// the session (cleared at its `.dragEnded`, or when the claim ends: a drag that never recognized has no `.dragEnded`).
    private(set) var declinedForControl = false
    /// The views the active claim marked, from this one inward (`controlClaimed(under:)`).
    private var controlChain: [WeakCoordinator] = []
    private struct WeakCoordinator { weak var value: PanCoordinator? }
    /// The sheet proxy's sequence in flight (`proxyBegin` … `proxyWillEnd` / `proxyCancel`), nil outside one.
    private var proxySequence: ProxySequence?
    /// A proxy sequence ended without a release of ours (cancelled, or ignored because the container took it): UIKit may have moved
    /// the proxy while nothing of ours moved, so the proxy's owner syncs it back (D87, S3 step 6). Nil off the proxy path.
    var onProxySequenceEnd: (() -> Void)?
    /// A control claim took this view's sequence (true) or ended (false): the proxy's own pan must not drag the sheet meanwhile.
    var onControlClaim: ((Bool) -> Void)?
    #if DEBUG
    var effectsLog: [PanEffect] = []
    var pinchLog: [PinchEffect] = []
    #endif

    init(state: ZTronScrollState, axes: Axis.Set) {
        self.state = state
        self.axes = axes
        if state.usesSpatialEvents || state.usesUIKitTouchObserver {   // the UIKit observer (D31) provides the centroid too
            pinch.centroidSource = .spatial
        } else if state.usesMagnifyGesture {
            pinch.centroidSource = .startLocationPlusDrag
        } else {
            pinch.centroidSource = .dragOnly
        }
        state.onZoomBounceSettled = { [weak self] in self?.rebaseAfterBounce() }
        state.onFlush = { [weak self] in self?.refreshFlush() }
        nestedArbiter.container = self
    }

    /// Solver geometry shared by the pan bounds and the pinch.
    func makeZoomGeometry() -> ZoomGeometry { state.makeZoomGeometry() }

    /// Called by the registration modifier on every body evaluation; cheap unless the arbiter instance changed.
    /// `.independent` opts out of the *nested* container only (no participant toward an outer `ZTronScrollView`);
    /// an external ScrollArbitration arbiter (a ZTronPages pager) is always joined.
    func setArbiter(_ arbiter: (any ScrollArbiter)?, policy: ZTronNestedScrollPolicy = .automatic) {
        nestedPolicy = policy
        if let arbiter, policy.joins(arbiter) {
            if let p = participant, p.arbiter === arbiter { return }
            participant?.unregister()
            participant = ArbitrationParticipant(arbiter: arbiter, coordinator: self)
        } else if participant != nil {
            participant?.unregister()
            participant = nil
        }
    }

    var isSequenceActive: Bool {
        if proxySequence != nil { return true }
        if case .idle = session.phase { return false }
        return true
    }

    /// `isContainerMoving` for the nested arbiter: live motion, or motion this sequence caught and nobody decided yet.
    var isMovingForNestedArbiter: Bool { caughtUndecided || peekEnvironment().isMovingWithoutFinger }
    /// Could this view take a swipe now (enabled, with an axis)? The nested arbiter answers `.participant` to its
    /// inners without deciding while this is false (see `PanEnvironment.isContainer`).
    var canTakeSwipe: Bool {
        let e = peekEnvironment()
        return e.isScrollEnabled && !e.axes.isEmpty
    }
    /// The axes a swipe can move this view on now (D15: `axes` plus any axis the zoomed content exceeds the viewport
    /// on). The nested arbiter's paging axis comes from here, not from the declared `axes`: a vertical outer zoomed
    /// past its width takes a horizontal swipe its inner cannot follow.
    var effectiveAxes: Axis.Set { peekEnvironment().axes }

    /// The control claim (item 47, D101): a mostly horizontal drag at `local` (viewport space) can move this view (effective
    /// axes, D15) or a `ZTronScrollView` nested in it under that point, as a native carousel takes the drag from a slider in
    /// it. Cold: read once at a claimed touch-down.
    func scrollsHorizontally(under local: CGPoint) -> Bool { scrolls(.horizontal, under: local) }

    /// The slider route below 26 (open item 130, D119): a mostly vertical drag at `local` can move this view or a
    /// `ZTronScrollView` nested in it under that point, as a native scroll view takes the drag from a slider in it. Cold: read
    /// once at a touch-down on a slider.
    func scrollsVertically(under local: CGPoint) -> Bool { scrolls(.vertical, under: local) }

    private func scrolls(_ axis: Axis, under local: CGPoint) -> Bool {
        if canTakeSwipe, effectiveAxes.contains(axis == .horizontal ? .horizontal : .vertical) { return true }
        let p = nestedStart(local)
        guard let inner = nestedArbiter.inner(at: p) else { return false }
        return inner.coordinator.scrolls(axis, under: CGPoint(x: p.x - inner.frame.minX, y: p.y - inner.frame.minY))
    }

    /// The control claim took the sequence that went down at `local` (viewport space) at 4 pt, before the pans recognize
    /// (10 pt): the drag is the control's, as natively. This view and the `ZTronScrollView`s nested in it under that point
    /// drop the sequence's drag samples (the D88 picker rule: a caught motion settles and a nested container passes over the
    /// inner view, `.declined`); a pan that recognized in the same move ends like a cancelled touch.
    func controlClaimed(under local: CGPoint) {
        controlChain = []
        yieldToControl(under: local, chain: &controlChain)
    }

    /// The claimed sequence is over: the views it marked take drags again.
    func controlClaimEnded() {
        for link in controlChain { link.value?.endControlClaim() }
        controlChain = []
    }

    private func endControlClaim() {
        declinedForControl = false
        onControlClaim?(false)
    }

    private func yieldToControl(under local: CGPoint, chain: inout [WeakCoordinator]) {
        let p = nestedStart(local)
        let inner = nestedArbiter.inner(at: p)
        chain.append(WeakCoordinator(value: self))
        declinedForControl = true
        // The sequence ends first: `onControlClaim` toggles the proxy pan, whose cancel can reach the delegate synchronously
        // (18 and earlier) and must find no sequence to release.
        if proxySequence != nil {
            // The sheet proxy's drag (no session phase): it ends like a cancelled touch, a caught motion settles. The proxy's
            // later entries find no sequence. `declinedForControl` is cleared where the normal path's claim ends, by
            // `controlClaimEnded()` (a proxy sequence has no `.dragEnded` sample to clear it).
            proxyCancel()
        } else {
            switch session.phase {
            case .awaitingDecision, .ignored, .dragging: handle(.cancelled)
            case .idle, .touching, .released: handle(.declined)
            }
        }
        onControlClaim?(true)
        guard let inner else { return }
        inner.coordinator.yieldToControl(under: CGPoint(x: p.x - inner.frame.minX, y: p.y - inner.frame.minY), chain: &chain)
    }

    /// True = `incoming` is a drag sample of a sequence the control claim gave to its control: dropped.
    private func controlOwns(_ incoming: PanEvent) -> Bool {
        guard declinedForControl else { return false }
        switch incoming {
        case .dragChanged: return true
        case .dragEnded: declinedForControl = false; return true
        default: return false
        }
    }

    /// The viewport-local touch point in the content space the nested arbiter's frames are expressed in
    /// (`ZoomSolver.contentPoint`: offset, zoom and alignment padding of this view). Internal for the tests.
    func nestedStart(_ local: CGPoint) -> CGPoint {
        let s = state.peek
        return ZoomSolver.contentPoint(under: local, offset: s.presentationOffset, scale: s.presentationZoom,
                                       geometry: makeZoomGeometry())
    }

    /// The cold snapshot an event is handled against. In DEBUG it also counts `pan.movingAtEvent`; the side-effect
    /// free reads the nested arbiter and the gates use are `peekEnvironment()`.
    func environment() -> PanEnvironment {
        let env = peekEnvironment()
        #if DEBUG
        if env.isMovingWithoutFinger { ZTronRenderCounters.increment("pan.movingAtEvent") }
        #endif
        return env
    }

    /// `environment()` without the DEBUG counter.
    func peekEnvironment() -> PanEnvironment {
        let s = state.peek
        let m = s.metrics
        let z = s.presentationZoom
        let bounds = makeZoomGeometry().bounds(at: z)
        let bx = bounds.x, by = bounds.y
        var env = PanEnvironment()
        let effAxes = PanEnvironment.effectiveAxes(axes, zoomEnabled: state.isZoomEnabled, boundsX: bx, boundsY: by)
        env.axes = effAxes
        env.isScrollEnabled = state.isScrollEnabled && settings.isScrollEnabled && nativeScrollEnabled
        env.isDirectionalLockEnabled = state.isDirectionalLockEnabled
        env.presentationOffset = s.presentationOffset
        env.boundsX = bx
        env.boundsY = by
        env.bouncesX = BounceConfiguration(behavior: settings.bounceX, bounces: state.bounces,
                                           alwaysBounce: state.alwaysBounceHorizontal)
            .resolve(isAxisEnabled: effAxes.contains(.horizontal), isScrollable: bx.isScrollable)
        env.bouncesY = BounceConfiguration(behavior: settings.bounceY, bounces: state.bounces,
                                           alwaysBounce: state.alwaysBounceVertical)
            .resolve(isAxisEnabled: effAxes.contains(.vertical), isScrollable: by.isScrollable)
        // A refresher on an edge makes its axis bounce even when the content fits (UIKit sets `alwaysBounceVertical` for a
        // refresh control): axis-wide, regardless of the bounce behavior.
        if let refresh {
            if refresh.bouncesVertical { env.bouncesY = true }
            if refresh.bouncesHorizontal { env.bouncesX = true }
        }
        env.viewport = m.viewportSize
        env.isMovingWithoutFinger = (state.phase == .decelerating || state.phase == .animating) && !state.isTracking
        env.interruptedVelocity = state.lastInterruptedVelocity
        // Toward a nested container that cannot take the swipe (NESTED §3, R7's `.ztronScrollDisabled` on the
        // outer): no arbiter for this touch, we behave as if alone. An external (pager) arbiter is always asked.
        env.hasArbiter = participant != nil && ((participant?.arbiter as? NestedScrollArbiter)?.isArbitrating ?? true)
        // Container role (NESTED §3) only while this view could take the swipe itself, the session's own touch-down
        // gate: a scroll-disabled outer (`.ztronScrollDisabled(true)`, R7's idiom) or one without an axis arbitrates
        // nothing and its inners behave as if alone.
        env.isContainer = nestedArbiter.hasParticipants && env.isScrollEnabled && !env.axes.isEmpty
        // F1: UIKit's translation excludes its hysteresis; the session latches this at the touch-down.
        env.translationExcludesHysteresis = dragPath.usesUIKitPan
        env.rubberBandCoefficient = session.rubberBandCoefficient
        return env
    }

    /// What the UIKit pan's `shouldBegin` decides with (D60 §2 "Axis rule"; U2's shell contract). Never `bouncesX/Y`.
    func uikitPanInput(cones: UIKitPanCones, isEnvironmentEnabled: Bool) -> UIKitPanCore.Input {
        let e = peekEnvironment()
        var i = UIKitPanCore.Input()
        i.isScrollEnabled = e.isScrollEnabled
        i.yieldsToSheet = yieldsToSheet
        i.isEnvironmentEnabled = isEnvironmentEnabled
        i.horizontal = axisInput(.horizontal, e)
        i.vertical = axisInput(.vertical, e)
        i.container = e.hasArbiter ? uikitPanContainer() : nil
        i.cones = cones
        return i
    }

    /// Whether a drag along `axis` could begin this view's pan as UIKit begins a scroll view's: scrolling is enabled and the
    /// axis can move. The nested arbiter's rule 1 reads it for an inner (item 131, `NestedScrollArbiter.OffAxisRule`). Cold:
    /// once per decision.
    /// - D60 §2's `AxisInput.canMove`: scrollable, `.always` bounces, `alwaysBounce…` or a refresher there;
    /// - also the `.automatic` bounce of a declared axis on a view that cannot zoom: SwiftUI's own `ScrollView` always
    ///   bounces along its axes, so its pan begins there even when the content fits (a short list in a pager);
    /// - never that bounce on a zoomable view: at its minimum scale it is a `UIScrollView` zoomer, whose pan does not begin
    ///   along an axis its content fits (D28's `canFollow`, D60's `AxisInput`): a 1× zoomer in a pager leaves a steep
    ///   swipe to the pager.
    func canMoveForArbitration(along axis: Axis) -> Bool {
        let e = peekEnvironment()
        guard e.isScrollEnabled else { return false }
        let input = axisInput(axis, e)
        if input.canMove { return true }
        let behavior = axis == .horizontal ? settings.bounceX : settings.bounceY
        return input.isInAxes && behavior == .automatic && state.bounces && !state.isZoomEnabled
    }

    private func axisInput(_ axis: Axis, _ e: PanEnvironment) -> UIKitPanCore.AxisInput {
        switch axis {
        case .horizontal:
            return .init(isInAxes: e.axes.contains(.horizontal), isScrollable: e.boundsX.isScrollable,
                         bouncesAlways: settings.bounceX == .always && state.bounces,
                         alwaysBounces: state.alwaysBounceHorizontal, refresherBounces: refresh?.bouncesHorizontal ?? false)
        case .vertical:
            return .init(isInAxes: e.axes.contains(.vertical), isScrollable: e.boundsY.isScrollable,
                         bouncesAlways: settings.bounceY == .always && state.bounces,
                         alwaysBounces: state.alwaysBounceVertical, refresherBounces: refresh?.bouncesVertical ?? false)
        }
    }

    /// The one-axis container this view is a participant of: a nested outer's effective axis with the arbiter's static
    /// boundary (45°, item 131: this path's heading may be a velocity, so the race's sample test does not apply), or an
    /// external reference arbiter's own axis and tolerance. Nil for a two-axis outer or any other arbiter.
    private func uikitPanContainer() -> UIKitPanCore.Container? {
        if let nested = participant?.arbiter as? NestedScrollArbiter {
            let tolerance = NestedScrollArbiter.OffAxisRule.boundary
            switch nested.container?.effectiveAxes {
            case .horizontal?: return .init(pagingAxis: .horizontal, tolerance: tolerance)
            case .vertical?: return .init(pagingAxis: .vertical, tolerance: tolerance)
            default: return nil
            }
        }
        guard let reference = participant?.arbiter as? ReferenceScrollArbiter else { return nil }
        return .init(pagingAxis: reference.pagingAxis == .horizontal ? .horizontal : .vertical,
                     tolerance: reference.directionTolerance)
    }

    func handle(_ incoming: PanEvent) {
        if yieldsToSheet {
            guard case .cancelled = incoming else { return }
        }
        if dragPath.usesSheetProxy {
            // D87 (S3 step 6): the proxy's entries carry the drag. An observer's pan sample (D31 on 15-16) must not run the
            // session beside them; only the picker's decline reaches the nested arbiter, and a cancel ends the proxy's sequence.
            switch incoming {
            case .declined: break
            case .cancelled: proxyCancel(); return
            default: return
            }
        }
        if pickerAbsorbs(incoming) || controlOwns(incoming) { return }
        var event = incoming
        #if DEBUG
        if case .touchDown = incoming, state.headerSpec?.behavior == .stretch, !peekEnvironment().bouncesY {
            HeaderDiagnostics.note("withScalingHeader: .stretch shows only when the vertical axis can bounce (scrollable content with .automatic, scrollBounceBehavior(.always) or a refresher); this view's cannot")
        }
        #endif
        // The touch-down time becomes `caughtAt` and is compared with `state.now()` at release (fling acceleration):
        // stamp it on the state clock (D14: observer/event clocks differ from the state clock on iOS 27 and on the
        // DragGesture fallback), so `touchDuration` is never negative or decades long.
        if case let .touchDown(location, _, touchCount) = incoming {
            sequenceUsesUIKitPan = dragPath.usesUIKitPan
            sequenceAsksWithTranslation = !dragPath.usesUIKitPan
            event = .touchDown(location: location, time: state.now(), touchCount: touchCount)
            // Container role: the sequence begins at the first finger down (before the catch below stops our motion,
            // so the snapshot sees it). Without inners, or while we cannot scroll, nothing is asked and nothing begins.
            if peekEnvironment().isContainer { nestedArbiter.beginSequence() }
        }
        // A pan synthesized from the remaining finger (the DragGesture died on the second finger) has no DragGesture
        // to end it: the last finger up is its release, from the last synthesized translation.
        var endsSynthesizedPan = false
        if case let .touchesEnded(time) = incoming, synthesizedPanStart != nil, case .dragging = session.phase {
            event = .dragEnded(translation: lastPanTranslation, time: time, fallbackVelocity: nil)
            endsSynthesizedPan = true
        }
        // After a hand-off the gesture's own velocity describes one finger of the pinch, not a pan: only the tracker's
        // post-hand-off samples may fling (UIScrollView never flings out of a pinch).
        if case let .dragEnded(translation, time, _) = incoming, panContinuedFromPinch {
            event = .dragEnded(translation: translation, time: time, fallbackVelocity: nil)
        }
        if synthesizedPanStart != nil, !isFeedingSynthesizedSample, case .dragging = session.phase {
            switch incoming {
            case let .dragChanged(translation, _, _, _):
                // The DragGesture (re)appears under the synthesized pan (it followed the remaining finger and only now
                // passed its hysteresis): it takes over from where the content is, no jump; its samples restart.
                session.rebase(presentation: state.peek.presentationOffset, translation: translation, env: environment())
                tracker.reset()
            case .dragEnded:
                // It followed the finger that already lifted: stale. The remaining finger's lift ends this pan.
                return
            default: break
            }
        }
        #if DEBUG
        let name: String
        switch incoming {
        case .touchDown: name = "down"
        case .dragChanged: name = "drag"
        case .dragEnded: name = "dragEnd"
        case .touchesEnded: name = "up"
        case .frame: name = "frame"
        case .cancelled: name = "cancel"
        case .declined: name = "declined"
        }
        ZTronRenderCounters.increment("pan.ev.\(name)")
        #endif
        // New sequence: forget the previous finger samples.
        switch (session.phase, event) {
        case (.idle, .touchDown), (.idle, .dragChanged), (.released, .touchDown):
            tracker.reset(); pinchOwnedPan = false; panContinuedFromPinch = false; heldRelease = nil
        default: break
        }
        if case .cancelled = incoming { heldRelease = nil }
        switch event {
        case let .dragChanged(translation, _, _, _):
            lastPanTranslation = translation
            synthesizedPanStart = nil
        case .touchesEnded, .cancelled, .dragEnded: synthesizedPanStart = nil
        default: break
        }
        var env = environment()
        var effects = session.handle(event, env: env)
        if case let .dragChanged(translation, start, time, _) = event {
            tracker.add(CGPoint(x: start.x + translation.width, y: start.y + translation.height), at: time)
        }
        // The catch's interrupt() changes what the recognition sample must read.
        if effects.contains(.catchMotion) { apply(effects, env: env); effects = []; env = environment() }
        apply(effects, env: env)
        // D60 §2 "Decline", in every session state: a nested container passes over this view for the rest of the
        // sequence (an external arbiter is not told).
        if case .declined = incoming, let token = participant?.token {
            (participant?.arbiter as? NestedScrollArbiter)?.participantDeclined(token)
        }
        // The converted lift was both the drag's end and the last finger up: the session is over, as after a real
        // `.dragEnded` + `.touchesEnded` pair.
        if endsSynthesizedPan, case let .touchesEnded(time) = incoming {
            _ = session.handle(.touchesEnded(time: time), env: env)
        }
        // All fingers are gone: a release held since the hand-off runs now, timed from now (a finger that stayed down
        // and paused releases from its last moves: the pause itself never matters to the tracker, BTN-s2).
        if case .touchesEnded = incoming, let held = heldRelease {
            heldRelease = nil
            var r = held.request
            r.liftTime = state.now()
            isHandlingHeldRelease = true
            apply([.release(r)], env: held.env)
            isHandlingHeldRelease = false
        }
        switch session.phase {
        case .idle, .released: sequenceFinished()
        default: break
        }
    }

    /// The sequence is over (last finger up, or the drag ended / cancelled).
    private func sequenceFinished() {
        caughtUndecided = false; panContinuedFromPinch = false
        // Container role: the sequence is over.
        nestedArbiter.endSequence()
        // Participant role toward a nested container: close a sequence it began at our ask (see the arbiter).
        (participant?.arbiter as? NestedScrollArbiter)?.participantSequenceEnded()
    }

    /// The window probe (`UIKitTouchObserverRecognizer`) at a sequence's first finger down: `onPicker` = its hit view sits
    /// inside a `UIPickerView` / `UIDatePicker` (spike PICKER-s1).
    func touchSequenceBegan(onPicker: Bool) {
        sequenceBeganOnPicker = onPicker
        declinedForPicker = false
    }

    /// D60's UIKit pan asks before it begins (its `shouldBegin`): true = the sequence began on a wheel picker under
    /// `ztronScrollPickersAbsorbDrags(true)` and `direction` turns the wheel (y dominant), so the pan never begins and the
    /// picker keeps the drag. Same rule and bookkeeping as `pickerAbsorbs`, one sequence at a time.
    func pickerAbsorbsUIKitPan(direction: CGSize) -> Bool {
        guard sequenceBeganOnPicker, pickersAbsorbDrags else { return false }
        sequenceBeganOnPicker = false
        guard abs(direction.height) >= abs(direction.width) else { return false }
        #if DEBUG
        ZTronRenderCounters.increment("picker.declined")
        #endif
        handle(.declined)
        return true
    }

    /// True = `incoming` is a drag sample of a sequence the picker under the finger owns: dropped. A wheel turns along y,
    /// so the first sample decides with UIKit's cross-axis cone (45°, U1 C2): within it of vertical the picker's own pan
    /// takes the drag and this view declines the sequence (a caught motion settles, a nested container passes over this
    /// view, D60); a flatter drag fails the picker's pan and stays this view's.
    private func pickerAbsorbs(_ incoming: PanEvent) -> Bool {
        if declinedForPicker {
            switch incoming {
            case .dragChanged: return true
            case .dragEnded: declinedForPicker = false; return true
            default: return false
            }
        }
        guard sequenceBeganOnPicker, pickersAbsorbDrags, case let .dragChanged(translation, _, _, _) = incoming else {
            return false
        }
        sequenceBeganOnPicker = false
        guard abs(translation.height) >= abs(translation.width) else { return false }
        #if DEBUG
        ZTronRenderCounters.increment("picker.declined")
        #endif
        declinedForPicker = true
        handle(.declined)
        return true
    }

    /// The system cancelled the gesture (or the view went away) while a sequence is active.
    func cancelIfActive() {
        guard isSequenceActive else { return }
        if proxySequence != nil { proxyCancel(); return }
        handle(.cancelled)
    }

    /// `ztronScrollYieldsToSheet` turned true: a drag or pinch in flight ends like a cancelled touch (a cancelled drag
    /// releases without velocity: `didEndDragging(false)`, an overscroll springs back; a cancelled pinch bounces back
    /// into range) and the catch lock is gone. A deceleration or animation in flight is left alone: it settles on its own
    /// clock (`.ztronScrollDisabled` does the same) and nothing can catch it while the view is inert. No event is sent
    /// after this (see `yieldsToSheet`).
    func cancelForSheetYield() {
        if pinch.isActive { handlePinch(.cancelled) }
        cancelIfActive()
        // A release held for a finger that never lifted (D29) is dropped by the cancel, but the drag it would have ended is
        // still open on the state: close it, without motion.
        if state.isTracking || state.catchLocksContent {
            pendingBegin = false; pinchOwnedPan = false; caughtUndecided = false
            state.endDragWithoutDeceleration()
        }
    }

    /// The held release is being applied: `.release` must not be held again.
    private var isHandlingHeldRelease = false
    /// A release is held for a finger that may still be down (D29). Internal for the tests.
    var hasHeldRelease: Bool { heldRelease != nil }

    /// Container role: the inner view this view yielded the swipe to declined it after this view's ask (D60, called
    /// by `nestedArbiter`). The swipe becomes this view's drag from its current sample.
    func reviveAfterParticipantDeclined() {
        let env = environment()
        apply(session.revive(env: env), env: env)
    }

    private func releaseSettings() -> ReleaseSettings {
        var release = ReleaseSettings()
        release.rate = state.decelerationRate == .fast ? .fast : .normal
        release.isPagingEnabled = state.isPagingEnabled
        release.displayScale = settings.displayScale
        return release
    }

    private func apply(_ effects: [PanEffect], env: PanEnvironment) {
        var queue = effects
        while !queue.isEmpty {
            let fx = queue.removeFirst()
            #if DEBUG
            effectsLog.append(fx)
            #endif
            switch fx {
            case .catchMotion:
                #if DEBUG
                ZTronRenderCounters.increment("pan.catch")
                #endif
                state.interrupt(); state.catchLocksContent = true; caughtUndecided = true
            case .beginTracking: state.beginTracking()
            case .beginDragging:
                // willBeginDragging (and the hit-test gate) wait for the first real movement: a drag that moves
                // nothing (a Slider on a vertical-only view) must leave the content interactive.
                pendingBegin = true
            case let .setOffset(p):
                // A pinch (or its bounce) owns the offset; the pan keeps tracking its translation. After both fingers
                // lifted, the drag's last sample must not land on top of the pinch's offset either.
                if isPinching || state.isZoomBouncing || pinchOwnedPan { break }
                if pendingBegin, hypot(p.x - state.peek.presentationOffset.x, p.y - state.peek.presentationOffset.y) > 0.01 {
                    pendingBegin = false
                    state.beginDragging()
                }
                state.writeDragOffset(p)
            case .release where isPinching || state.isZoomBouncing || pinchOwnedPan:
                endPanOwnedByPinch(env: env)
            case let .release(r) where panContinuedFromPinch && !r.zeroVelocity && heldRelease == nil
                && !isHandlingHeldRelease:
                // After a hand-off the DragGesture's end may be the second finger landing, not a lift (D29): hold it.
                heldRelease = (r, env)
            case let .release(r):
                performRelease(r, tracker: tracker, env: env)
            case .endSequence:
                pendingBegin = false; pinchOwnedPan = false; state.endTracking()
                refresh?.sequenceEnded(isScrollEnabled: env.isScrollEnabled)
            case .settle:
                // D60: the catch stopped the motion and the UIKit pan declined the touch, so no drag follows. The motion
                // settles from where it stopped, as a zero-velocity release without drag callbacks (willBeginDragging
                // never fired); the touch's own end still closes the sequence.
                caughtUndecided = false
                let p = env.presentationOffset
                state.endDrag(ReleaseRequest(origin: p, dragStart: p, liftTime: .nan, zeroVelocity: true), tracker: tracker,
                              env: env, settings: releaseSettings(), notifiesDrag: false)
            case let .askOwner(start, translation, touchCount):
                // Once per sequence, at the hysteresis. `owner` is from our side: `.participant` = we drag.
                // Participant role first (our container's arbiter), then container role: an inner under the touch
                // that follows the swipe makes us ignore the sequence (three levels: each view talks to its nearest
                // container; OR-ing an inner's answer into our own `canFollow` is phase 2).
                let owner = decideOwner(start: start, translation: translation, touchCount: touchCount, env: env)
                caughtUndecided = false
                if owner == .container { state.catchLocksContent = false }
                queue.insert(contentsOf: session.decided(owner, env: env), at: 0)
            }
        }
    }

    /// The owner of a drag from `start` (viewport space), from our side: `.participant` = we drag. Participant role first
    /// (our container's arbiter), then container role: an inner under the touch that follows the swipe makes us ignore it.
    private func decideOwner(start: CGPoint, translation: CGSize, touchCount: Int, env: PanEnvironment) -> ScrollOwner {
        var owner = participant?.owner(startLocation: start, translation: translation, touchCount: touchCount) ?? .participant
        if owner == .participant, env.isContainer,
           nestedArbiter.containerOwner(ofDragFrom: nestedStart(start), translation: translation,
                                        touchCount: touchCount) == .participant {
            owner = .container
        }
        return owner
    }

    /// Combined release: the pinch decides where the content goes; the pan just ends.
    private func endPanOwnedByPinch(env: PanEnvironment) {
        pinchOwnedPan = false
        if pendingBegin { pendingBegin = false; state.beginDragging() }
        state.endDragWithoutDeceleration()
        refresh?.sequenceEnded(isScrollEnabled: env.isScrollEnabled)
    }

    /// The release of a drag: the refresh hold, then `endDrag` from `tracker` (the sheet proxy's entries pass an empty one,
    /// so the request's `fallbackVelocity` is the velocity).
    private func performRelease(_ r: ReleaseRequest, tracker: PointVelocityTracker, env: PanEnvironment) {
        if pendingBegin { pendingBegin = false; state.beginDragging() }
        let release = releaseSettings()
        // The refresh hold opens (or its reset closes) BEFORE the release reads the bounds: an over-pulled release
        // springs to the hold position, a late reset springs back to rest.
        let boundsChanged = refresh?.lift(isScrollEnabled: env.isScrollEnabled, cancelled: r.zeroVelocity) ?? false
        state.endDrag(r, tracker: tracker, env: boundsChanged ? peekEnvironment() : env, settings: release)
        if boundsChanged { refresh?.finishRelease() }
    }

    /// A `didScroll` flush (the end of `deliverPending`): the refresh engines sample the offset, at most once per frame.
    private func refreshFlush() {
        guard let refresh, refresh.isActive else { return }
        refresh.sample(isScrollEnabled: state.isScrollEnabled && settings.isScrollEnabled && nativeScrollEnabled)
    }

    // MARK: Sheet proxy entries (SHEET-parity §14.2 step 4)

    /// One drag of the sheet's proxy `UIScrollView` (D87): UIKit owns the offset while the finger is down and the entries
    /// carry it into the state, so the session's translation maths is not used. Value types only.
    private struct ProxySequence {
        /// Our offset when the drag began (after a catch's `interrupt()`).
        var dragStart: CGPoint
        var caughtAt: TimeInterval?
        var caughtVelocity: CGVector
        /// The last offset written (ours, through the header's room).
        var current: CGPoint
        /// The sequence belongs to somebody else (the container took the swipe): nothing is written and nothing releases.
        var ignored: Bool
        /// The owner ask a begin without a heading (a catch at touch-down: the translation is zero) deferred to the first real
        /// movement, as the normal path asks at its first recognition sample.
        var ownerAsk: (start: CGPoint, touchCount: Int)?
    }

    /// The proxy's pan began (`willBeginDragging`, or the tracking start of a touch that caught our motion). Returns false when
    /// this view takes no part in the sequence: yielding to the sheet, a control or picker owns the drag, a touch we cannot scroll
    /// with, or the container took the swipe; later entries of the sequence then do nothing. `previous` and `current` are the
    /// proxy's phase before and now: a catch is `SheetProxySync.catches` over them, the only owner of a catch on this path.
    /// `location` is the touch in viewport space and `direction` the pan's translation.
    @discardableResult
    func proxyBegin(previous: SheetProxyPhase, current: SheetProxyPhase, location: CGPoint, direction: CGSize,
                    touchCount: Int) -> Bool {
        guard !yieldsToSheet, !declinedForControl else { return false }
        proxyCancel()   // a sequence whose end never came
        guard !pickerAbsorbsUIKitPan(direction: direction) else { return false }
        // The touch-down stamps and the new-sequence resets of `handle(.touchDown)`.
        sequenceUsesUIKitPan = dragPath.usesUIKitPan
        sequenceAsksWithTranslation = false   // the proxy's direction, then its offset's motion
        pinchOwnedPan = false; panContinuedFromPinch = false; heldRelease = nil
        let env = peekEnvironment()
        guard env.isScrollEnabled, !env.axes.isEmpty, touchCount < 2 else { return false }
        if env.isContainer { nestedArbiter.beginSequence() }
        var caughtAt: TimeInterval?
        var caughtVelocity = CGVector.zero
        if SheetProxySync.catches(from: previous, to: current, isOurMotionRunning: env.isMovingWithoutFinger) {
            #if DEBUG
            ZTronRenderCounters.increment("pan.catch")
            #endif
            state.interrupt()
            state.catchLocksContent = true
            caughtUndecided = true   // `isMovingWithoutFinger` stays true for the participant until the owner decision
            caughtAt = state.now()
            caughtVelocity = state.lastInterruptedVelocity
        }
        var ignored = false
        var ownerAsk: (start: CGPoint, touchCount: Int)?
        if env.arbitrates {
            if hypot(direction.width, direction.height) > 0.01 {
                ignored = decideProxyOwner(start: location, translation: direction, touchCount: touchCount)
            } else {
                ownerAsk = (location, touchCount)   // no heading yet: the first real movement asks
            }
        }
        if !ignored { state.beginTracking() }
        let start = state.peek.presentationOffset
        proxySequence = ProxySequence(dragStart: start, caughtAt: caughtAt, caughtVelocity: caughtVelocity, current: start,
                                      ignored: ignored, ownerAsk: ownerAsk)
        pendingBegin = !ignored
        return !ignored
    }

    /// The owner ask of the proxy's sequence, with the `.askOwner` bookkeeping of the normal path. True = the container took it.
    private func decideProxyOwner(start: CGPoint, translation: CGSize, touchCount: Int) -> Bool {
        let owner = decideOwner(start: start, translation: translation, touchCount: touchCount, env: peekEnvironment())
        caughtUndecided = false
        guard owner == .container else { return false }
        state.catchLocksContent = false
        return true
    }

    /// The deferred ask, once the proxy's offset `p` moved off the drag's start: the heading is the finger's, opposite to the
    /// content's. A container's answer ends our tracking (the sequence is then ignored).
    private func resolveProxyOwner(_ sequence: inout ProxySequence, at p: CGPoint) {
        guard let ask = sequence.ownerAsk, hypot(p.x - sequence.dragStart.x, p.y - sequence.dragStart.y) > 0.01 else { return }
        sequence.ownerAsk = nil
        let heading = CGSize(width: sequence.dragStart.x - p.x, height: sequence.dragStart.y - p.y)
        guard decideProxyOwner(start: ask.start, translation: heading, touchCount: ask.touchCount) else { return }
        sequence.ignored = true
        pendingBegin = false
        state.endTracking()
    }

    /// An ignored sequence is over: nothing released, so the refresh engines hear of the end here.
    private func proxyIgnoredEnded() {
        refresh?.sequenceEnded(isScrollEnabled: peekEnvironment().isScrollEnabled)
        sequenceFinished()
        onProxySequenceEnd?()
    }

    /// An accepted `didScroll` of the proxy (UIKit owns the offset): `offset` is the proxy's, taken to ours through the header's
    /// room. `willBeginDragging` waits for the first real movement, as on the SwiftUI path. A pinch (or its bounce) owns the offset.
    func proxyDidScroll(offset: CGPoint, room: SheetHeaderRoom?) {
        guard var sequence = proxySequence, !sequence.ignored else { return }
        let p = SheetProxySync.ourOffset(fromProxy: offset, room: room)
        sequence.current = p
        proxySequence = sequence
        if isPinching || state.isZoomBouncing || pinchOwnedPan { return }
        resolveProxyOwner(&sequence, at: p)
        proxySequence = sequence
        if sequence.ignored { return }
        if pendingBegin, hypot(p.x - state.peek.presentationOffset.x, p.y - state.peek.presentationOffset.y) > 0.01 {
            pendingBegin = false
            state.beginDragging()
        }
        state.writeDragOffset(p)
    }

    /// `willEndDragging`: the release is ours (R2). `uikitVelocity` is its velocity (pt/ms, content direction), `panVelocity` the
    /// pan's own (pt/s, finger direction: the spring-back seed), `offset` the proxy's offset, `sheetMoved` the sheet's move
    /// during the drag (the content was held: no fling). With a room the origin is the banded one, `ourOffset(fromProxy:)`.
    /// The state's own release then speaks the delegate's `willEndDragging`, `didEndDragging` and `willBeginDecelerating`.
    func proxyWillEnd(uikitVelocity: CGPoint, panVelocity: CGVector, offset: CGPoint, sheetMoved: Bool, room: SheetHeaderRoom?) {
        guard var sequence = proxySequence else { return }
        proxySequence = nil
        let origin = SheetProxySync.ourOffset(fromProxy: offset, room: room)
        resolveProxyOwner(&sequence, at: origin)
        guard !sequence.ignored else { proxyIgnoredEnded(); return }
        let env = environment()
        if isPinching || state.isZoomBouncing || pinchOwnedPan {
            endPanOwnedByPinch(env: env)
        } else {
            state.writeDragOffset(origin)
            let request = SheetRelease.request(origin: origin, dragStart: sequence.dragStart, liftTime: state.now(),
                                               uikitVelocity: uikitVelocity, panVelocity: panVelocity, sheetMoved: sheetMoved,
                                               caughtAt: sequence.caughtAt, caughtVelocity: sequence.caughtVelocity)
            performRelease(request, tracker: PointVelocityTracker(), env: env)
        }
        sequenceFinished()
    }

    /// The sequence was cancelled (the proxy's pan failed or was cancelled, the view went away, `cancelForSheetYield`): a
    /// release without velocity from where the drag stands, as a cancelled touch on the SwiftUI path. A caught motion that never
    /// became a drag settles from where the catch stopped it (D60's `.settle`).
    func proxyCancel() {
        guard let sequence = proxySequence else { return }
        proxySequence = nil
        guard !sequence.ignored else { proxyIgnoredEnded(); return }
        let env = environment()
        if isPinching || state.isZoomBouncing || pinchOwnedPan {
            endPanOwnedByPinch(env: env)
        } else if pendingBegin, sequence.caughtAt != nil {
            pendingBegin = false
            let p = env.presentationOffset
            state.endDrag(ReleaseRequest(origin: p, dragStart: p, liftTime: .nan, zeroVelocity: true), tracker: PointVelocityTracker(),
                          env: env, settings: releaseSettings(), notifiesDrag: false)
            refresh?.sequenceEnded(isScrollEnabled: env.isScrollEnabled)   // no release ran: `lift` never told the engines
        } else {
            let request = ReleaseRequest(origin: sequence.current, dragStart: sequence.dragStart, liftTime: .nan,
                                         caughtAt: sequence.caughtAt, caughtVelocity: sequence.caughtVelocity, zeroVelocity: true)
            performRelease(request, tracker: PointVelocityTracker(), env: env)
        }
        sequenceFinished()
        onProxySequenceEnd?()
    }

    // MARK: Pinch

    func makePinchEnvironment() -> PinchEnvironment {
        let s = state.peek
        var e = PinchEnvironment()
        e.limits = state.resolvedZoom
        e.isZoomEnabled = state.isZoomEnabled
        e.bouncesZoom = state.bouncesZoom
        e.presentationScale = s.presentationZoom
        e.presentationOffset = s.presentationOffset
        e.geometry = makeZoomGeometry()
        e.isMovingWithoutFinger = (state.phase == .decelerating || state.phase == .animating) && !state.isTracking
        if case .dragging = session.phase { e.panDragActive = true }
        let pan = environment()
        e.bouncesX = pan.bouncesX
        e.bouncesY = pan.bouncesY
        e.rubberBandCoefficient = session.rubberBandCoefficient
        return e
    }

    func handlePinch(_ event: PinchEvent) {
        if yieldsToSheet {
            guard case .cancelled = event else { return }
        }
        // Two fingers are down again (D29): a release held since the hand-off was the DragGesture ending on the second
        // finger, not a lift. The pan ends without motion and the pinch takes over.
        if heldRelease != nil {
            var twoFingers = false
            switch event {
            case .began: twoFingers = true
            case let .fingerCountChanged(count, _, _): twoFingers = count >= 2
            default: break
            }
            if twoFingers {
                heldRelease = nil
                state.endDragWithoutDeceleration()
            }
        }
        let env = makePinchEnvironment()
        applyPinch(pinch.handle(event, env: env), env: env, event: event)
    }

    /// 18+ after the DragGesture died on the second finger: feed the remaining finger's location as pan samples.
    /// While a zoom bounce runs it owns the offset (design M4 §4): the samples are dropped and the pan restarts from
    /// the finger's location once the bounce has settled (its travel during the bounce is not replayed).
    func synthesizePan(location: CGPoint, time: TimeInterval) {
        guard !yieldsToSheet, synthesizedPanStart != nil, !state.isZoomBouncing else { return }
        switch session.phase {
        case .idle, .released: restartPan(at: location, time: time); return
        default: break
        }
        guard let start = synthesizedPanStart else { return }
        let t = CGSize(width: location.x - start.x, height: location.y - start.y)
        isFeedingSynthesizedSample = true
        handle(.dragChanged(translation: t, startLocation: start, time: time))
        isFeedingSynthesizedSample = false
        synthesizedPanStart = start
    }

    /// The zoom bounce moved the offset while pan writes were dropped: a still-dragging pan continues from here.
    private func rebaseAfterBounce() {
        guard case .dragging = session.phase else { return }
        session.rebase(presentation: state.peek.presentationOffset, translation: lastPanTranslation,
                       env: environment())
        tracker.reset()
    }

    private func applyPinch(_ effects: [PinchEffect], env: PinchEnvironment, event: PinchEvent) {
        for fx in effects {
            #if DEBUG
            pinchLog.append(fx)
            #endif
            switch fx {
            case .catchMotion:
                state.interrupt(); state.catchLocksContent = true
            case .beginZooming:
                if isSequenceActive { pinchOwnedPan = true }
                // Two fingers are zoom intent: an undecided pan is ours (the pinch never calls the arbiter).
                if case .awaitingDecision = session.phase {
                    caughtUndecided = false
                    apply(session.decided(.participant, env: environment()), env: environment())
                }
                state.beginZooming()
            case let .setZoom(scale, offset):
                state.writePinch(scale: scale, offset: offset)
            case let .bounce(req):
                let time = state.now()   // D14: event times are on another clock
                let m = ZoomSolver.bounceBack(from: req.scale, limits: env.limits, lastCentroid: req.lastCentroid,
                                              offset: req.offset, geometry: env.geometry, at: time)
                state.beginZoomBounce(m, at: time)
            case let .endZooming(scale):
                state.endZooming(atScale: scale)
            case let .handOffToPan(remaining):
                handOffToPan(remaining: remaining, time: eventTime(event))
            }
        }
    }

    private func eventTime(_ event: PinchEvent) -> TimeInterval {
        switch event {
        case let .began(_, t), let .changed(_, _, t), let .fingerCountChanged(_, _, t), let .panTranslation(_, t),
             let .ended(t), let .frame(t): return t
        case .cancelled: return state.now()
        }
    }

    /// One finger lifted: the pan continues from the remaining finger without a jump (design M4 §4). The finger's
    /// samples from the pinch are not a pan: the tracker restarts, so a lift right after never flings.
    private func handOffToPan(remaining: CGPoint?, time: TimeInterval) {
        if remaining != nil { pinchOwnedPan = false }
        if case .dragging = session.phase {
            session.rebase(presentation: state.peek.presentationOffset, translation: lastPanTranslation,
                           env: environment())
            tracker.reset()
        } else if let remaining {
            // The DragGesture died when the second finger landed (or both fingers landed together and the pan ignored
            // the sequence): restart the pan right at the remaining finger. Not while the release bounce runs: that
            // touch-down would catch (cancel) it; `synthesizePan` restarts the pan where the finger is once it settled.
            if case .ignored = session.phase { _ = session.handle(.touchesEnded(time: time), env: environment()) }
            if state.isZoomBouncing {
                synthesizedPanStart = remaining
            } else {
                restartPan(at: remaining, time: time)
            }
        }
        if remaining != nil {
            panContinuedFromPinch = true
            // Nobody took the finger (arbitrated to the container, scrolling disabled): an overscroll the pinch left
            // has no pan to spring it back, so the pan's own rubber-band return runs now (a deceleration, as after a
            // pan release; the scale is already in range).
            if case .dragging = session.phase {} else { springBackOverscrollWithoutPan() }
        }
    }

    private func springBackOverscrollWithoutPan() {
        let s = state.peek
        guard !state.isZoomBouncing else { return }
        let o = s.presentationOffset, c = makeZoomGeometry().clamped(o, at: s.presentationZoom)
        guard c != o else { return }
        let time = state.now()
        func axis(_ from: CGFloat, _ to: CGFloat) -> AxisMotion {
            from == to ? .rest(position: from) : .spring(CriticalSpring(origin: from, target: to), start: time)
        }
        state.beginDeceleration(x: axis(o.x, c.x), y: axis(o.y, c.y), at: time, displayScale: settings.displayScale)
    }

    private func restartPan(at location: CGPoint, time: TimeInterval) {
        handle(.touchDown(location: location, time: time, touchCount: 1))
        handle(.dragChanged(translation: .zero, startLocation: location, time: time))
        synthesizedPanStart = location
        panContinuedFromPinch = true
    }
}

extension PanEnvironment {
    /// D15: with zoom enabled an axis outside `axes` still pans while the zoomed content exceeds the viewport on it.
    /// Such an axis is scrollable by construction, so its bounce equals `.basedOnSize`.
    static func effectiveAxes(_ axes: Axis.Set, zoomEnabled: Bool, boundsX: AxisBounds, boundsY: AxisBounds) -> Axis.Set {
        guard zoomEnabled else { return axes }
        var a = axes
        if boundsX.isScrollable { a.insert(.horizontal) }
        if boundsY.isScrollable { a.insert(.vertical) }
        return a
    }
}
