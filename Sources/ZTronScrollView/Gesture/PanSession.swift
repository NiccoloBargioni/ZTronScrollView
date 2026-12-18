import SwiftUI
import ZTronScrollPhysics
import ScrollArbitration

// Pure pan state machine (design M3-pan §2-3). No SwiftUI views, no state object, no clock: the coordinator (part b)
// feeds gesture values and applies the returned effects.

enum PanEvent: Equatable {
    /// Observer; may be missing on iOS 17 and older for fast swipes (a `dragChanged` then synthesizes it).
    case touchDown(location: CGPoint, time: TimeInterval, touchCount: Int)
    /// Pan `DragGesture` recognized (>= 10 pt): the first one is the recognition sample.
    /// `direction`: the UIKit path's finger displacement since the observer's touch-down (D60 §2), which the owner ask and
    /// the directional lock read instead of the translation (UIKit's bends toward the dominant axis). Nil on the SwiftUI path.
    case dragChanged(translation: CGSize, startLocation: CGPoint, time: TimeInterval, direction: CGSize? = nil)
    /// `fallbackVelocity`: `DragGesture.Value.velocity` (17+), used only when the tracker has < 2 samples.
    case dragEnded(translation: CGSize, time: TimeInterval, fallbackVelocity: CGVector?)
    /// Last finger up (observer); ends a sequence that never became a drag.
    case touchesEnded(time: TimeInterval)
    case frame(time: TimeInterval)
    case cancelled
    /// The UIKit pan's `shouldBegin` answered false (D60, UIKit path only): at most once per sequence, from `UIKitPanCore`.
    /// A caught motion settles; nothing else happens until the touch ends.
    case declined
}

/// Cold snapshot taken by the coordinator before each event.
struct PanEnvironment: Equatable {
    var axes: Axis.Set = [.horizontal, .vertical]
    var isScrollEnabled = true
    var isDirectionalLockEnabled = false
    var presentationOffset: CGPoint = .zero
    var boundsX = AxisBounds(min: 0, max: 0)
    var boundsY = AxisBounds(min: 0, max: 0)
    var bouncesX = true
    var bouncesY = true
    var viewport: CGSize = .zero
    /// Content moves without a finger (deceleration, bounce, animation) and nobody is tracking.
    var isMovingWithoutFinger = false
    var hasArbiter = false
    /// Container role (NESTED §3): a nested `ZTronScrollView` is registered with our arbiter, so the swipe is
    /// arbitrated at the hysteresis exactly as with `hasArbiter`.
    var isContainer = false
    /// Tracking begins at the owner decision (D7) when either side of a nested pair is involved.
    var arbitrates: Bool { hasArbiter || isContainer }
    /// `ZTronScrollState.lastInterruptedVelocity`, read at recognition (after the catch's `interrupt()`).
    var interruptedVelocity: CGVector = .zero
    /// The recognizer's translation already excludes its hysteresis (the UIKit pan, F1): the recognition sample moves the
    /// content by its whole length. Read once per sequence, at touch-down.
    var translationExcludesHysteresis = false
    /// The pan's rubber band `c` (`PanSession.rubberBandCoefficient`): the sheet proxy's header room bands the same way.
    var rubberBandCoefficient: CGFloat = 0.55
    /// Item 132 (D121): beyond this angle, in degrees, off the one axis a view can move on, a drag never moves it (UIKit's pan
    /// fails there; `PanSession.offAxisCutoff(osMajor:)`). 90: none. Read on the SwiftUI path only: the UIKit pan's cones
    /// already decided its drags.
    var offAxisCutoff: Double = 90
}

enum PanEffect: Equatable {
    case catchMotion
    case beginTracking
    case askOwner(start: CGPoint, translation: CGSize, touchCount: Int)
    case beginDragging
    case setOffset(CGPoint)
    case release(ReleaseRequest)
    case endSequence
    /// A caught motion whose touch declined the UIKit pan (D60): it settles from where the catch stopped it with zero
    /// velocity (paging and targets snap, plain content stays) and no drag delegate callbacks.
    case settle
}

struct ReleaseRequest: Equatable {
    var origin: CGPoint
    var dragStart: CGPoint
    var liftTime: TimeInterval
    var fallbackVelocity: CGVector?
    /// Directional lock of the gesture (the other axis releases with zero velocity).
    var lock: Axis?
    /// Gesture began by catching a moving scroll view: time of the catch, and the velocity of the stopped motion.
    var caughtAt: TimeInterval?
    var caughtVelocity: CGVector = .zero
    /// Cancelled gesture: lift with velocity 0 (`liftTime` is NaN: the release uses the state clock).
    var zeroVelocity = false
    /// Finger direction, pt/s: the rubber-band spring-back seed when set, in place of the tracker's last motion velocity
    /// (the sheet proxy's R2 release passes its pan's velocity, design SHEET-parity §5 item 5). Nil: the tracker's.
    var springBackVelocity: CGVector?
}

struct PanSession: Equatable {
    struct Pending: Equatable {
        var down: TimeInterval
        var caught: Bool
        var startLocation: CGPoint
        var translation: CGSize
        var direction: CGSize? = nil

        /// What the ask and the lock read: the UIKit path's direction, else the translation.
        var heading: CGSize { direction ?? translation }
    }
    struct Drag: Equatable {
        /// Meaningful once `engaged`.
        var baseline: CGPoint
        var lock: Axis?
        var dragStart: CGPoint
        var caughtAt: TimeInterval?
        var caughtVelocity: CGVector
        var current: CGPoint
        /// Item 132 (D121): whether the content follows the finger yet (`PanSession.start`). While `.waiting` the travel along
        /// every axis the content can move on is within the hysteresis (UIKit's pan has not begun); `.failed`, the drag went
        /// further off a one-axis view's axis than UIKit's pan allows. Either way the content stays put and a lift flings
        /// nothing.
        var engagement = Engagement.engaged
        /// The UIKit path: the finger's displacement minus UIKit's translation, from the latest sample that carried both.
        var gap: CGSize?

        var engaged: Bool { engagement == .engaged }
    }
    enum Engagement: Equatable { case waiting, engaged, failed }
    /// What a sample does to a drag that waits (`start(_:hysteresis:lock:cutoff:env:)`).
    enum Start: Equatable {
        case wait
        case fail
        /// The content follows from here, past `absorbed`.
        case engage(absorbed: CGSize)
    }
    enum Phase: Equatable {
        case idle
        case touching(down: TimeInterval, caught: Bool)
        case awaitingDecision(Pending)
        case ignored
        case dragging(Drag)
        case released
    }

    var phase: Phase = .idle
    var rubberBandCoefficient: CGFloat = 0.55
    /// UIKit's pan hysteresis, per axis (D121, item 132). The adapter's `DragGesture(minimumDistance: 10)` recognizes after
    /// 10 pt along the drag; the content starts to follow once the travel along an axis it can move on reaches this, and
    /// then each such axis leaves behind its travel up to this (`start(_:hysteresis:lock:cutoff:env:)`), as a `UIScrollView`
    /// does (native: a 128 pt first sample moves the content 118 pt, docs/design/PHYSICS-calibration.md; a slow drag 60 pt
    /// right and 40 up scrolls a vertical view 30). 0 (tests, `rebase`): the recognition sample is absorbed whole.
    var hysteresis: CGFloat = 10
    /// `PanEnvironment.translationExcludesHysteresis` of the current sequence, read at its touch-down.
    private(set) var creditsWholeFirstSample = false
    /// The observer missed this sequence's touch-down (synthesized from the first sample). On the UIKit path the displacement
    /// then starts at UIKit's first sample, ≈ 10 pt along the drag, so the rule cannot read it: the path keeps F1 (D121).
    private(set) var touchDownWasSynthesized = false
    /// `.ignored` after an owner decision: the recognition sample, kept current, so the swipe can still become ours if
    /// the inner view it was decided for declines it (`revive(env:)`, asked only by this view's own nested arbiter).
    private(set) var yielded: Pending?

    // MARK: Events

    mutating func handle(_ event: PanEvent, env: PanEnvironment) -> [PanEffect] {
        if case .released = phase {
            switch event {
            case .touchesEnded, .frame, .cancelled, .dragEnded: phase = .idle; return []
            default: phase = .idle
            }
        }
        switch phase {
        case .idle, .released:
            return handleIdle(event, env: env)

        case let .touching(down, caught):
            switch event {
            case .declined:
                guard caught else { return [] }
                phase = .touching(down: down, caught: false)
                return [.settle]
            case let .dragChanged(translation, startLocation, _, direction):
                let pending = Pending(down: down, caught: caught, startLocation: startLocation, translation: translation,
                                      direction: direction)
                if env.arbitrates {
                    phase = .awaitingDecision(pending)
                    return [.askOwner(start: startLocation, translation: pending.heading, touchCount: 1)]
                }
                return beginDrag(pending, env: env, deferredTracking: false)
            case .dragEnded, .touchesEnded, .cancelled:
                phase = .idle
                return [.endSequence]
            default:
                return []
            }

        case var .awaitingDecision(pending):
            switch event {
            case let .dragChanged(translation, _, _, direction):
                pending.translation = translation
                pending.direction = direction
                phase = .awaitingDecision(pending)
                return []
            case .dragEnded, .touchesEnded, .cancelled:
                phase = .idle
                return []
            default:
                return []
            }

        case .ignored:
            switch event {
            case let .dragChanged(translation, _, _, direction): yielded?.translation = translation; yielded?.direction = direction
            case .dragEnded, .touchesEnded, .cancelled: phase = .idle; yielded = nil
            default: break
            }
            return []

        case var .dragging(drag):
            switch event {
            case let .dragChanged(translation, _, _, direction):
                let p = follow(&drag, translation, direction: direction, env: env)
                phase = .dragging(drag)
                return [.setOffset(p)]
            case let .dragEnded(translation, time, fallback):
                // UIKit's pan never begins on the lift: a drag still waiting (or failed) stays where it is and flings nothing
                // (D121), even when the lift's own translation reaches the hysteresis.
                let engaged = drag.engaged
                let p = engaged ? follow(&drag, translation, direction: nil, env: env) : env.presentationOffset
                phase = .released
                return [.setOffset(p), .release(request(drag, origin: p, time: time, fallback: fallback, zero: !engaged))]
            case .cancelled:
                phase = .released
                return [.release(request(drag, origin: drag.current, time: .nan, fallback: nil, zero: true))]
            default:
                return []
            }
        }
    }

    /// One-finger lift after a pinch (design M4 §4): the baseline is rebuilt so that
    /// `offset(baseline, translation) == presentation`. Only while dragging; no effects.
    mutating func rebase(presentation: CGPoint, translation: CGSize, env: PanEnvironment) {
        guard case var .dragging(drag) = phase else { return }
        drag.baseline = Self.baseline(presentation: presentation, absorbing: translation, env: env, coefficient: rubberBandCoefficient)
        drag.engagement = .engaged
        drag.current = presentation
        phase = .dragging(drag)
    }

    /// The offset for `translation`, engaging a waiting drag first (D121): until then the content stays where it is.
    /// The SwiftUI path's translation is the finger's travel. The UIKit path's (F1) already left behind, per axis, the travel
    /// up to 10 pt at UIKit's own begin, which counts both axes (U1 Q5): the rule reads the finger's displacement there
    /// (`direction`, or the translation plus the latest gap) and the baseline absorbs only what UIKit did not, so a one-axis
    /// view loses its 10 pt as a `UIScrollView` does when UIKit's pan began on the other axis. Without a displacement (or
    /// when the observer missed the touch-down) the UIKit path moves by its whole translation, as before (F1).
    private func follow(_ drag: inout Drag, _ translation: CGSize, direction: CGSize?, env: PanEnvironment) -> CGPoint {
        let uikit = creditsWholeFirstSample
        if uikit, !touchDownWasSynthesized, let d = direction {
            drag.gap = CGSize(width: d.width - translation.width, height: d.height - translation.height)
        }
        if drag.engagement == .waiting {
            if uikit, drag.gap == nil || hysteresis <= 0 {
                engage(&drag, absorbing: .zero, env: env)
            } else {
                let gap = uikit ? drag.gap ?? .zero : .zero
                let travel = CGSize(width: translation.width + gap.width, height: translation.height + gap.height)
                switch Self.start(travel, hysteresis: hysteresis, lock: drag.lock, cutoff: uikit ? 90 : env.offAxisCutoff, env: env) {
                case .wait: break
                case .fail: drag.engagement = .failed
                case let .engage(a): engage(&drag, absorbing: CGSize(width: a.width - gap.width, height: a.height - gap.height), env: env)
                }
            }
        }
        let p = drag.engaged
            ? Self.offset(baseline: drag.baseline, translation: translation, lock: drag.lock, env: env, coefficient: rubberBandCoefficient)
            : env.presentationOffset
        drag.current = p
        return p
    }

    private func engage(_ drag: inout Drag, absorbing absorbed: CGSize, env: PanEnvironment) {
        drag.baseline = Self.baseline(presentation: env.presentationOffset, absorbing: absorbed, env: env, coefficient: rubberBandCoefficient)
        drag.engagement = .engaged
    }

    /// Owner decision for an `.askOwner` effect, from this view's side: `.participant` = this view drags,
    /// `.container` = this view ignores the sequence (the coordinator maps the container role onto the same two
    /// answers: an inner that follows the swipe is `.container` here).
    mutating func decided(_ owner: ScrollOwner, env: PanEnvironment) -> [PanEffect] {
        guard case let .awaitingDecision(pending) = phase else { return [] }
        switch owner {
        case .participant: return beginDrag(pending, env: env, deferredTracking: true)
        case .container: phase = .ignored; yielded = pending; return []
        }
    }

    /// The inner view the swipe was decided for declined it after this view's ask (D60 §2 "Decline", the reverse of the
    /// order `NestedScrollArbiter.participantDeclined` assumes): the swipe is this view's after all, from its current
    /// sample. Nothing when this view is not waiting on such a decision.
    mutating func revive(env: PanEnvironment) -> [PanEffect] {
        guard case .ignored = phase, let pending = yielded else { return [] }
        yielded = nil
        return beginDrag(pending, env: env, deferredTracking: true)
    }

    private mutating func handleIdle(_ event: PanEvent, env: PanEnvironment) -> [PanEffect] {
        switch event {
        case let .touchDown(_, time, touchCount):
            creditsWholeFirstSample = env.translationExcludesHysteresis
            touchDownWasSynthesized = false
            yielded = nil
            guard env.isScrollEnabled, !env.axes.isEmpty, touchCount < 2 else { phase = .ignored; return [] }
            let caught = env.isMovingWithoutFinger
            phase = .touching(down: time, caught: caught)
            var effects: [PanEffect] = caught ? [.catchMotion] : []
            if !env.arbitrates { effects.append(.beginTracking) }
            return effects
        case let .dragChanged(_, startLocation, time, _):
            // The observer missed the touch-down (iOS 17 and older): synthesize it, then recognize.
            var effects = handleIdle(.touchDown(location: startLocation, time: time, touchCount: 1), env: env)
            touchDownWasSynthesized = true
            effects += handle(event, env: env)
            return effects
        default:
            return []
        }
    }

    private mutating func beginDrag(_ p: Pending, env: PanEnvironment, deferredTracking: Bool) -> [PanEffect] {
        var lock: Axis?
        if env.isDirectionalLockEnabled, env.axes.contains(.horizontal), env.axes.contains(.vertical) {
            let dx = abs(p.heading.width), dy = abs(p.heading.height)
            lock = dx >= 2 * dy ? .horizontal : (dy >= 2 * dx ? .vertical : nil)
        }
        var drag = Drag(baseline: env.presentationOffset, lock: lock, dragStart: env.presentationOffset,
                        caughtAt: p.caught ? p.down : nil, caughtVelocity: p.caught ? env.interruptedVelocity : .zero,
                        current: env.presentationOffset, engagement: .waiting)
        let offset = follow(&drag, p.translation, direction: p.direction, env: env)
        phase = .dragging(drag)
        return (deferredTracking ? [.beginTracking] : []) + [.beginDragging, .setOffset(offset)]
    }

    private func request(_ d: Drag, origin: CGPoint, time: TimeInterval, fallback: CGVector?, zero: Bool) -> ReleaseRequest {
        ReleaseRequest(origin: origin, dragStart: d.dragStart, liftTime: time, fallbackVelocity: fallback,
                       lock: d.lock, caughtAt: d.caughtAt, caughtVelocity: d.caughtVelocity, zeroVelocity: zero)
    }

    // MARK: Pure formulas (design §3)

    private static func axisOffset(baseline: CGFloat, translation: CGFloat, bounds b: AxisBounds, bounces: Bool,
                                   viewport: CGFloat, coefficient: CGFloat) -> CGFloat {
        let raw = baseline - translation
        guard bounces else { return b.clamped(raw) }
        let rb = RubberBand(dimension: viewport, coefficient: coefficient)
        return b.clamped(raw) + rb.displacement(forOverscroll: b.overscroll(of: raw))
    }

    private static func isEnabled(_ axis: Axis, lock: Axis?, env: PanEnvironment) -> Bool {
        env.isScrollEnabled && env.axes.contains(axis == .horizontal ? .horizontal : .vertical)
            && (lock == nil || lock == axis)
    }

    /// offset = baseline - translation per axis (never accumulated), rubber-banded past the bounds.
    static func offset(baseline: CGPoint, translation: CGSize, lock: Axis?, env: PanEnvironment,
                       coefficient: CGFloat = 0.55) -> CGPoint {
        let p = env.presentationOffset
        let x = isEnabled(.horizontal, lock: lock, env: env)
            ? axisOffset(baseline: baseline.x, translation: translation.width, bounds: env.boundsX,
                         bounces: env.bouncesX, viewport: env.viewport.width, coefficient: coefficient)
            : p.x
        let y = isEnabled(.vertical, lock: lock, env: env)
            ? axisOffset(baseline: baseline.y, translation: translation.height, bounds: env.boundsY,
                         bounces: env.bouncesY, viewport: env.viewport.height, coefficient: coefficient)
            : p.y
        return CGPoint(x: x, y: y)
    }

    private static func axisBaseline(presentation p: CGFloat, translation: CGFloat, bounds b: AxisBounds,
                                     bounces: Bool, viewport: CGFloat, coefficient: CGFloat) -> CGFloat {
        var raw0 = p
        if bounces, b.overscroll(of: p) != 0 {
            let edge = b.nearestEdge(to: p)
            raw0 = edge + RubberBand(dimension: viewport, coefficient: coefficient).overscroll(forDisplacement: p - edge)
        }
        return raw0 + translation
    }

    /// Baseline (inverse rubber band when catching a bounce) such that `offset(baseline, absorbed) == presentation`: from
    /// here the content follows the finger's travel beyond `absorbed`. `rebase` absorbs the live translation whole; a drag
    /// absorbs what `start(_:hysteresis:lock:cutoff:env:)` returns at its engagement.
    static func baseline(presentation: CGPoint, absorbing absorbed: CGSize, env: PanEnvironment,
                         coefficient: CGFloat = 0.55) -> CGPoint {
        CGPoint(
            x: axisBaseline(presentation: presentation.x, translation: absorbed.width, bounds: env.boundsX,
                            bounces: env.bouncesX, viewport: env.viewport.width, coefficient: coefficient),
            y: axisBaseline(presentation: presentation.y, translation: absorbed.height, bounds: env.boundsY,
                            bounces: env.bouncesY, viewport: env.viewport.height, coefficient: coefficient))
    }

    /// Item 132 (D121): what a sample of a waiting drag does, from the finger's travel `t` since the touch-down. UIKit's pan
    /// in a `UIScrollView` (measured on 17.5 / 18.5 / 26.5 / 27.0, ITEM132-s1) begins at the first touch sample whose travel
    /// along an axis the view can move on reaches its hysteresis `h`; from that sample on each axis has left behind its
    /// travel up to `h` (`clamp(t, -h, h)`) and the content follows the rest. A one-axis view so loses exactly `h` along its
    /// axis whatever the drag's angle (60 right / 40 up scrolls a vertical view 30); a two-axis view also loses the cross
    /// axis's travel at that sample (60 / 40 moves it 50 and 32). On a one-axis view a drag more than `cutoff` degrees off
    /// the axis at that sample fails instead (UIKit's pan fails: nothing scrolls). An axis the content cannot move on (not
    /// in the axes, scrolling disabled, the other side of the directional lock, or neither scrollable nor bouncing) never
    /// begins it. `h` 0 (tests, `rebase`): engaged at once, absorbing the whole `t`.
    static func start(_ t: CGSize, hysteresis h: CGFloat, lock: Axis?, cutoff: Double, env: PanEnvironment) -> Start {
        guard h > 0 else { return .engage(absorbed: t) }
        let x = canMove(.horizontal, lock: lock, env: env) && abs(t.width) >= h
        let y = canMove(.vertical, lock: lock, env: env) && abs(t.height) >= h
        guard x || y else { return .wait }
        let freeX = canMove(.horizontal, lock: nil, env: env), freeY = canMove(.vertical, lock: nil, env: env)
        if freeX != freeY {
            let (on, off) = freeY ? (abs(t.height), abs(t.width)) : (abs(t.width), abs(t.height))
            if Double(atan2(off, on)) * 180 / .pi > cutoff { return .fail }
        }
        return .engage(absorbed: CGSize(width: max(-h, min(h, t.width)), height: max(-h, min(h, t.height))))
    }

    /// Item 132 (D121): the off-axis cutoff of a one-axis view per OS (`PanEnvironment.offAxisCutoff`), measured on lone views
    /// (ITEM132-s1, slow drags): 27.0 scrolls at 56° and fails from 62° (60° itself split: a vertical view scrolled, a horizontal
    /// one failed), so 60°; later OSes take 27.0's until a newer runtime is swept. 17.5 / 18.5 / 26.5 scroll at every angle
    /// measured (to 80°): none. 15 / 16 are unmeasured and take 17.5's.
    static func offAxisCutoff(osMajor: Int) -> Double { osMajor >= 27 ? 60 : 90 }

    /// The drag can move the content along `axis`: the axis is enabled (`isEnabled`) and the content scrolls or bounces
    /// along it.
    private static func canMove(_ axis: Axis, lock: Axis?, env: PanEnvironment) -> Bool {
        guard isEnabled(axis, lock: lock, env: env) else { return false }
        return axis == .horizontal ? env.bouncesX || env.boundsX.isScrollable : env.bouncesY || env.boundsY.isScrollable
    }
}
