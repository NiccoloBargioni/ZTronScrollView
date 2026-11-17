import SwiftUI

/// Where a scroll view is in its interaction lifecycle (mirrors `ScrollPhase`, SPEC S11).
/// `tracking` (finger down), `interacting` (dragging), `decelerating` (finger-free release motion), `animating` (programmatic).
public enum ZTronScrollPhase: Int, Sendable, Equatable, CaseIterable {
    case idle, tracking, interacting, decelerating, animating
}

/// `UIScrollView.DecelerationRate` twin (`.normal` 0.998, `.fast` 0.99 per ms).
public enum ZTronDecelerationRate: Sendable, Equatable {
    case normal, fast
}

/// A zoom limit: an absolute scale, or relative to the content's fit / fill scale (recomputed on resize).
public enum ZTronZoomScale: Equatable, Sendable {
    case absolute(CGFloat), fit, fill
}

/// UIScrollViewDelegate twin (SPEC S11), complete list; every method is optional. Call order matches UIKit:
/// willBeginDragging -> didScroll... -> willEndDragging -> didEndDragging(willDecelerate:) ->
/// [willBeginDecelerating -> didScroll... -> didEndDecelerating]. `didScroll` fires at most once per frame / batch.
@MainActor
public protocol ZTronScrollViewDelegate: AnyObject {
    func scrollViewDidScroll(_ state: ZTronScrollState)
    func scrollViewWillBeginDragging(_ state: ZTronScrollState)
    /// `velocity` in pt/ms (UIKit). `targetContentOffset` may be changed; the release motion lands on it.
    func scrollViewWillEndDragging(_ state: ZTronScrollState, withVelocity velocity: CGPoint,
                                   targetContentOffset: inout CGPoint)
    func scrollViewDidEndDragging(_ state: ZTronScrollState, willDecelerate decelerate: Bool)
    func scrollViewWillBeginDecelerating(_ state: ZTronScrollState)
    func scrollViewDidEndDecelerating(_ state: ZTronScrollState)
    /// A programmatic animation (clock-driven or transaction-driven) finished.
    func scrollViewDidEndScrollingAnimation(_ state: ZTronScrollState)
    func scrollViewWillBeginZooming(_ state: ZTronScrollState)
    func scrollViewDidZoom(_ state: ZTronScrollState)
    func scrollViewDidEndZooming(_ state: ZTronScrollState, atScale scale: CGFloat)
    func scrollViewShouldScrollToTop(_ state: ZTronScrollState) -> Bool
    func scrollViewDidScrollToTop(_ state: ZTronScrollState)
    func scrollViewDidChangeAdjustedContentInset(_ state: ZTronScrollState)
}

public extension ZTronScrollViewDelegate {
    func scrollViewDidScroll(_ state: ZTronScrollState) {}
    func scrollViewWillBeginDragging(_ state: ZTronScrollState) {}
    func scrollViewWillEndDragging(_ state: ZTronScrollState, withVelocity velocity: CGPoint,
                                   targetContentOffset: inout CGPoint) {}
    func scrollViewDidEndDragging(_ state: ZTronScrollState, willDecelerate decelerate: Bool) {}
    func scrollViewWillBeginDecelerating(_ state: ZTronScrollState) {}
    func scrollViewDidEndDecelerating(_ state: ZTronScrollState) {}
    func scrollViewDidEndScrollingAnimation(_ state: ZTronScrollState) {}
    func scrollViewWillBeginZooming(_ state: ZTronScrollState) {}
    func scrollViewDidZoom(_ state: ZTronScrollState) {}
    func scrollViewDidEndZooming(_ state: ZTronScrollState, atScale scale: CGFloat) {}
    func scrollViewShouldScrollToTop(_ state: ZTronScrollState) -> Bool { true }
    func scrollViewDidScrollToTop(_ state: ZTronScrollState) {}
    func scrollViewDidChangeAdjustedContentInset(_ state: ZTronScrollState) {}
}

/// Rarely-changing layout facts. One cold value: viewport size, unscaled content size, insets, display scale.
struct ScrollMetrics: Equatable, Sendable {
    var viewportSize: CGSize = .zero
    var contentSize: CGSize = .zero
    /// Developer inset (`state.contentInset`).
    var contentInset: EdgeInsets = EdgeInsets()
    /// Observed safe area of the container (bars, keyboard), unmasked.
    var safeAreaInsets: EdgeInsets = EdgeInsets()
    /// D64: how far the keyboard's region of the bottom safe area reaches above the keyboard-free safe area (the cold
    /// keyboard probe of `ViewportObserver`; 0 without a keyboard). Only the header's overflow container gives it back
    /// (`HeaderMath.containerHeight`); `adjustedContentInset` keeps the whole safe area, keyboard included.
    var keyboardExtension: CGFloat = 0
    /// The inset a refreshing edge keeps open for its indicator (M8b): the coordinator sets it at the lift and clears it
    /// when the refresh ends. Included in `adjustedContentInset`.
    var refreshHold: EdgeInsets = EdgeInsets()
    /// `ZTronScrollState.scrollIndicatorInsets` (M8-1): the extra inset of the scroll indicators' track. Cold; not part of
    /// the content geometry, so nothing but the indicators reads it.
    var indicatorInsets: EdgeInsets = EdgeInsets()
    /// `contentInset` + the safe area on the adjusted edges + `refreshHold` + the header's resting height on top (SPEC S6,
    /// S10); derived by the state.
    var adjustedContentInset: EdgeInsets = EdgeInsets()
    /// Scaling-header height (M8b hook): shifts the unobscured center only, never the bounds.
    var headerObscured: CGFloat = 0
    /// The installed scaling header (M8b-3), cold: its resting height is part of `adjustedContentInset.top`; collapse and
    /// stretch are derived from the offset and never written here.
    var header: HeaderMetrics?
    var displayScale: CGFloat = 1
    /// Bumps per resize commit; the pan coordinator rebases its baseline when it changes.
    var resizeGeneration: UInt64 = 0
    /// The resize commit the transform effect maps through (design M5 section 2).
    var resize = ResizeCommit()
    /// D75: where content that fits sits, published by the state (`ZTronScrollState.alignmentChanged()`, in the
    /// transaction of the change) so the content's animatable shape (`ContentShapeShift`) can follow it.
    var alignment = ContentAlignment()
    /// R1-RC1-1 (M8b-s8 fixer r2): the part of the committed shape changed WITHOUT an animation while a resize draws (the
    /// reflow of a resize commit, `ZTronScrollState.setContentSize` / `alignmentChanged()`), kept out of the shape
    /// effects' animatable data (`shapeModel`): on 27.0 an unanimated write of an animatable attribute cancels the
    /// animation in flight on it (a rows animation that a width change opened mid-flight dropped its remaining 0.72 in
    /// one frame; 17.5 composes the write additively), so the reflow is a plain input of `ContentShapeShift` (`base`) and the shape's own animation
    /// keeps its curve. `.zero` until the first such reflow (then the effects are bit-identical to before).
    var shapeBase = ContentShape()

    /// D75: the committed shape (the inputs of the alignment padding besides the viewport, the insets and the zoom).
    var shape: ContentShape { ContentShape(size: resize.current.contentSize, alignment: alignment) }
    /// The shape effects' animatable data: `shape − shapeBase` (`shape` exactly while `shapeBase` is `.zero`).
    var shapeModel: ContentShape { shapeBase == .zero ? shape : shape - shapeBase }
}

/// D75: the content's alignment (content that fits, `ResizeMath.geometry`'s `alignment`) and the scaling header's lift
/// alignment (`.headerFollows`: the header rides on the content's top edge, lifted by `slack · liftY`; 0 otherwise).
struct ContentAlignment: Equatable, Sendable {
    var content: UnitPoint = .topLeading
    var liftY: CGFloat = 0
}

/// Which edges of the safe area become `adjustedContentInset` (UIKit `contentInsetAdjustmentBehavior`).
/// `.automatic` (= `.scrollableAxes`) adjusts on the edges of the scrollable axes, as a native ScrollView does.
public enum ZTronContentInsetAdjustmentBehavior: Sendable, Equatable {
    case automatic, scrollableAxes, never, always

    func edges(for axes: Axis.Set) -> Edge.Set {
        switch self {
        case .never: return []
        case .always: return .all
        case .automatic, .scrollableAxes:
            var e: Edge.Set = []
            if axes.contains(.vertical) { e.formUnion(.vertical) }
            if axes.contains(.horizontal) { e.formUnion(.horizontal) }
            return e
        }
    }
}

/// Registry of scroll targets (`ztronScrollID`, M6) the resize reflow rule asks for the item nearest to the visible
/// center. M5 ships the protocol; with no registry the anchor is the plain content point.
@MainActor
protocol ScrollTargetRegistry: AnyObject {
    func nearestTarget(to point: CGPoint) -> (id: AnyHashable, frame: CGRect)?
    func frame(of id: AnyHashable) -> CGRect?
}

/// The observation granularity on the fallback path: one `ObservableObject` per channel.
enum StateChannel: Int, CaseIterable, Sendable, Hashable {
    case offset, zoom, metrics, phase
    /// Target offset/zoom only (presentation writes never publish it): the transform host's wake-up channel.
    case target
}

/// Plain (never observed) mailbox the transform effect writes each interpolated frame (design §6). Lock-protected:
/// `GeometryEffect.effectValue` is not main-actor isolated, so `record` must be callable from any thread.
final class PresentationBox: @unchecked Sendable {
    private let lock = NSLock()
    private var _pending: (offset: CGPoint, zoom: CGFloat, size: CGSize)?
    private var _frames = 0
    private var _sizes: [CGSize] = []
    private var _restSeen = false
    /// The drawn feed of a transaction-only motion (`ZTronScrollState.drawnTick`): a main hop per drawn frame, coalesced.
    private var _drawnSink: (() -> Void)?
    private var _drawnHop = false
    /// The drawn feed's stall guard (`armStallWatch`): one main run-loop timer, made at the first arm, reused until it fires.
    private var _watch: CFRunLoopTimer?
    private var _watchArmed = false

    deinit { if let t = _watch { CFRunLoopTimerInvalidate(t) } }

    var pending: (offset: CGPoint, zoom: CGFloat, size: CGSize)? {
        get { lock.lock(); defer { lock.unlock() }; return _pending }
        set { lock.lock(); defer { lock.unlock() }; _pending = newValue }
    }
    var frames: Int { lock.lock(); defer { lock.unlock() }; return _frames }
    /// The last three distinct sizes the effect was evaluated at, oldest first (the last one is `pending`'s): the
    /// drawn size's recent motion (a safe-area step tells whether it is drawn yet, `ZTronScrollState.stepDrawn`).
    var recentSizes: [CGSize] { lock.lock(); defer { lock.unlock() }; return _sizes }

    /// D79: whether the effect drew its target values (its animatable data at rest, `atRest`) since `armRest()`: the
    /// SwiftUI-drawn motion that armed it has ended (`ZTronScrollState.drawnAway()` closes the drawn-motion window).
    var restSeen: Bool { lock.lock(); defer { lock.unlock() }; return _restSeen }
    func armRest() { lock.lock(); defer { lock.unlock() }; _restSeen = false }

    /// Arms (or, with `nil`, disarms) the drawn feed: every `record` while it is armed schedules one main run-loop call
    /// of `sink` unless one is already pending (several evaluations of one frame are one call). Disarming also disarms
    /// the stall guard.
    func setDrawnSink(_ sink: (() -> Void)?) {
        lock.lock(); defer { lock.unlock() }
        _drawnSink = sink
        if sink == nil, _watchArmed, let t = _watch {
            _watchArmed = false
            CFRunLoopTimerSetNextFireDate(t, .greatestFiniteMagnitude)
        }
    }

    /// The drawn feed's stall guard: `stalled` runs on the main run loop `interval` seconds from now unless the guard is
    /// re-armed (each delivered drawn frame pushes it on) or the feed is disarmed first. `stalled` is made once, at the
    /// first call (one owner per box). An app draws every frame, so the guard fires only when drawing stopped before the
    /// target (a renderer that waits for a main-thread pass nobody asks for: the app-less host on 17.x).
    func armStallWatch(_ interval: TimeInterval, _ stalled: () -> (() -> Void)) {
        lock.lock(); defer { lock.unlock() }
        let fire = CFAbsoluteTimeGetCurrent() + interval
        _watchArmed = true
        // A one-shot timer is invalid once it fired (a stall, rare): a new one replaces it.
        if let t = _watch, CFRunLoopTimerIsValid(t) { CFRunLoopTimerSetNextFireDate(t, fire); return }
        nonisolated(unsafe) let f = stalled()
        let t = CFRunLoopTimerCreateWithHandler(nil, fire, 0, 0, 0) { [weak self] _ in
            guard let self else { return }
            self.lock.lock()
            let armed = self._watchArmed
            self._watchArmed = false
            self.lock.unlock()
            if armed { f() }
        }
        _watch = t
        CFRunLoopAddTimer(CFRunLoopGetMain(), t, .commonModes)
    }

    func record(_ offset: CGPoint, _ zoom: CGFloat, size: CGSize = .zero, atRest: Bool = false) {
        lock.lock(); defer { lock.unlock() }
        _pending = (offset, zoom, size)
        if let sink = _drawnSink, !_drawnHop {
            _drawnHop = true
            nonisolated(unsafe) let f = sink
            // A main run-loop block (not a main-queue hop): it also runs in a run loop nested inside a main-queue job.
            let main = CFRunLoopGetMain()
            CFRunLoopPerformBlock(main, CFRunLoopMode.commonModes.rawValue) { [self] in
                lock.lock(); _drawnHop = false; lock.unlock()
                f()
            }
            CFRunLoopWakeUp(main)
        }
        if atRest { _restSeen = true }
        _frames += 1
        if _sizes.last != size {
            _sizes.append(size)
            if _sizes.count > 3 { _sizes.removeFirst() }
        }
    }
}

#if DEBUG
/// DEBUG-only render counters (design §10). Plain dictionary, never observed; compiled out in release.
@MainActor
public enum ZTronRenderCounters {
    private static var counts: [String: Int] = [:]
    public static func increment(_ key: String) { counts[key, default: 0] += 1 }
    public static func value(_ key: String) -> Int { counts[key] ?? 0 }
    public static func reset() { counts.removeAll(); notes.removeAll(); events.removeAll(); eventSeq = 0 }
    public static var snapshot: [String: Int] { counts }
    /// Free-form DEBUG notes (e.g. the frame that incremented `resize.jumpFrames`); cleared by `reset()`.
    public static var notes: [String: String] = [:]

    // MARK: DEBUG event log (resize ordering probe; temporary instrumentation)
    /// Ring buffer of the last `eventCapacity` state events, each "<seq>@t<turn> <text>". `turn` is a run-loop-turn id:
    /// events recorded before the next main-queue hop share it, so same-turn events are distinguishable from later ones.
    public static var events: [String] = []
    public static var eventCapacity = 40
    private static var eventSeq = 0
    private static var eventTurn = 0
    private static var eventTurnPending = false
    public static func event(_ s: String) {
        eventSeq += 1
        if !eventTurnPending {
            eventTurnPending = true
            DispatchQueue.main.async { MainActor.assumeIsolated { eventTurn += 1; eventTurnPending = false } }
        }
        events.append("\(eventSeq)@t\(eventTurn) \(s)")
        if events.count > eventCapacity { events.removeFirst(events.count - eventCapacity) }
    }
    /// The joined log, for an accessibility value / info string.
    public static var eventsJoined: String { events.joined(separator: " | ") }
}
#endif

extension View {
    /// `onChange(of:)` on iOS 15 (single value) and 17 (old/new form) with one signature.
    @ViewBuilder
    func onChangeCompat<V: Equatable>(of value: V, perform: @escaping (V) -> Void) -> some View {
        if #available(iOS 17, *) {
            onChange(of: value) { _, new in perform(new) }
        } else {
            onChange(of: value, perform: perform)
        }
    }
}
