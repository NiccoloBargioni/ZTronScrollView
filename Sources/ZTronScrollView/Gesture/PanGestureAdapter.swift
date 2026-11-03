import SwiftUI
import ScrollArbitration

/// How the pan and the observer attach to the viewport. The default is chosen empirically per OS (design §8).
enum PanGestureMode: String {
    case gesture, simultaneous, high
    /// The iOS 26+ default (DBG-s5, D40). While the view shares its drags with no other scroller the pan is a `.gesture`, so
    /// a view under the finger that recognizes the drag itself (a wheel picker's UIKit scroll view) wins it, as it does
    /// against a native `ScrollView`; the armed observer then sits INSIDE the same `.gesture` (a simultaneous observer beside
    /// a `.gesture` pan starves the pan of any touch the observer saw go down: after a catch the drag is never delivered).
    /// While the view answers an arbiter or holds scroll views itself (`GestureAttach.sharesDrag`) both stay
    /// `.simultaneousGesture` as before, which the arbitration needs (SPEC S12).
    case adaptive

    /// DEBUG launch argument `-ZTronPanGestureMode <gesture|simultaneous|high|adaptive>`.
    static var current: PanGestureMode {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-ZTronPanGestureMode"), i + 1 < args.count,
           let m = PanGestureMode(rawValue: args[i + 1]) { return m }
        #endif
        // From 26 only (D40). On 18.x `.gesture` also stops a ZTron view from sharing a drag with a native `ScrollView` around it
        // (a horizontal carousel in a vertical page no longer lets the page scroll under the finger: 50 -> 0 pt on 18.5, while
        // 26.5 and 27.0 already behave like that with either attach). Below 18 the wheel's recognizer takes the touch before the
        // pan has used up its 10 pt hysteresis (at most 1 pt either way on 17.5) and 15-16 cannot be measured on a current Mac.
        // The 18.x wheel is a required fix all the same (open item 37, D84), and so is a wheel where the pan stays shared (item 38).
        if #available(iOS 26, *) { return .adaptive }
        return .simultaneous
    }

    /// The mode the attach really uses. `.adaptive` is built around the SwiftUI observer gesture armed by `CatchArming`
    /// (D34, D37); two other observers keep the status quo until they are measured inside a `.gesture`: the always-on
    /// `SpatialEventGesture` (iOS 28+: `UIKitControlsUITests` and the catch tests have to run on iOS 28 first, D37) and the
    /// passive UIKit touch observer of the iOS 15-16 path (D31; only reachable on 26+ through `-ZTronForceUIKitObserver`,
    /// where `UIKitObserverUITests` must keep measuring the D31 path as it is).
    func attached(usesSpatialEvents: Bool, usesUIKitObserver: Bool) -> PanGestureMode {
        self == .adaptive && (usesSpatialEvents || usesUIKitObserver) ? .simultaneous : self
    }
}

/// Thin SwiftUI layer: builds the gestures, forwards `PanEvent`s to the coordinator. No logic.
struct PanGestureAdapter: ViewModifier {
    @ObservedObject var coordinator: PanCoordinator
    let axes: Axis.Set
    var doubleTap: DoubleTapZoom?
    /// `ZTronScrollView.nestedScrollPolicy(_:)` (member); nil = the environment twin.
    var nestedPolicy: ZTronNestedScrollPolicy?
    let mode = PanGestureMode.current
    @Environment(\.ztronScrollIsEnabled) private var ownEnabled
    @Environment(\.ztronHorizontalBounce) private var bounceX
    @Environment(\.ztronVerticalBounce) private var bounceY
    /// `View.ztronScrollYieldsToSheet(_:)`: while true every gesture below attaches with `GestureMask.subviews`.
    @Environment(\.ztronYieldsToSheet) private var yields
    @Environment(\.displayScale) private var displayScale
    @Environment(\.scrollArbiter) private var arbiter
    @State private var observer = CatchObserverState()
    /// Fallback observer gating (iOS < 28, D34, D37): the zero-distance drag steals touches from UIKit-backed controls, so
    /// it is attached only while the content moves without a finger, or while a touch it saw is still down.
    @State private var armed = CatchArming()
    /// Whether a `ZTronScrollView` has appeared in this view's content (container role): then the pan stays simultaneous.
    @State private var inners = InnerScrollViews()
    @GestureState private var panActive: Bool

    init(coordinator: PanCoordinator, axes: Axis.Set, doubleTap: DoubleTapZoom? = nil,
         nestedPolicy: ZTronNestedScrollPolicy? = nil) {
        self.coordinator = coordinator
        self.axes = axes
        self.doubleTap = doubleTap
        self.nestedPolicy = nestedPolicy
        // The reset runs when SwiftUI ends or cancels the pan; a cancelled one never calls onEnded.
        _panActive = GestureState(wrappedValue: false, reset: { [weak coordinator] _, _ in
            DispatchQueue.main.async { MainActor.assumeIsolated { coordinator?.cancelIfActive() } }
        })
    }

    func body(content: Content) -> some View {
        coordinator.axes = axes
        coordinator.settings.isScrollEnabled = ownEnabled
        coordinator.settings.bounceX = bounceX.physics
        coordinator.settings.bounceY = bounceY.physics
        coordinator.settings.displayScale = displayScale
        coordinator.yieldsToSheet = yields
        let arming = armed
        let containers = inners
        let send: @MainActor (PanEvent) -> Void = { [coordinator] event in
            coordinator.handle(event)
            if case .touchesEnded = event { arming.touchEnded() }
            containers.settle(touchActive: coordinator.isTouchActive)
        }
        coordinator.nestedArbiter.onInnerAppeared = { [weak coordinator] in
            containers.appeared(touchActive: coordinator?.isTouchActive ?? false)
        }
        // iOS 15-16 (D31): the window recognizer replaces the SwiftUI observer gesture, so nothing is armed or gated.
        let uikit = coordinator.state.usesUIKitTouchObserver
        let gated = !coordinator.state.usesSpatialEvents && !uikit
        let attach = mode.attached(usesSpatialEvents: coordinator.state.usesSpatialEvents, usesUIKitObserver: uikit)
        let obs = observer
        let tap = doubleTap.map { PinchGestureAdapter.doubleTap(coordinator: coordinator, observer: obs, config: $0) }
        return content
            .modifier(NativeEnabledBridge(coordinator: coordinator))
            .modifier(ArbitrationRegistration(coordinator: coordinator, policy: nestedPolicy))
            .modifier(GatedGestureAttach(mode: attach, pan: pan(send: send),
                                         observer: uikit ? nil : observerGestureBox(send: send), arming: arming, gated: gated,
                                         yields: yields, sharesDrag: arbiter != nil, containers: containers))
            .modifier(PinchGestureAttach(pinch: PinchGestureAdapter.gesture(coordinator: coordinator, observer: observer),
                                         doubleTap: tap, yields: yields))
            .modifier(CatchArmingProbe(state: gated ? coordinator.state : nil, arming: arming, observer: observer))
            .modifier(UIKitObserverAttach(enabled: uikit, coordinator: coordinator, catchState: observer))
            .onChangeCompat(of: yields) { yielding in
                // The masked gestures are cancelled by SwiftUI without `onEnded`: forget what they left behind, then end
                // a sequence in flight like a cancelled touch.
                guard yielding else { return }
                observer.reset()
                arming.touchEnded()
                coordinator.cancelForSheetYield()
            }
    }

    private func pan(send: @escaping @MainActor (PanEvent) -> Void) -> some Gesture {
        DragGesture(minimumDistance: 10, coordinateSpace: .local)
            .updating($panActive) { _, active, _ in active = true }
            .onChanged { v in
                MainActor.assumeIsolated {
                    observer.panStart = v.startLocation
                    send(.dragChanged(translation: v.translation, startLocation: v.startLocation,
                                      time: v.time.timeIntervalSinceReferenceDate))
                    // 15-17 centroid estimate follows the drag (spatial events carry the true centroid on 18+).
                    if !coordinator.state.usesSpatialEvents, !coordinator.state.usesUIKitTouchObserver, PinchGestureAdapter.dragFollow,
                       coordinator.isPinching {
                        coordinator.handlePinch(.panTranslation(v.translation, time: v.time.timeIntervalSinceReferenceDate))
                    }
                }
            }
            .onEnded { v in
                MainActor.assumeIsolated {
                    observer.panStart = nil
                    send(.dragEnded(translation: v.translation, time: v.time.timeIntervalSinceReferenceDate,
                                    fallbackVelocity: Self.velocity(v)))
                }
            }
    }

    private static func velocity(_ v: DragGesture.Value) -> CGVector? {
        if #available(iOS 17, *) { return CGVector(dx: v.velocity.width, dy: v.velocity.height) }
        return nil
    }

    private func observerGestureBox(send: @escaping @MainActor (PanEvent) -> Void) -> AnyGesture<Void> {
        let obs = observer
        if #available(iOS 18, *), coordinator.state.usesSpatialEvents {
            let now: @Sendable () -> TimeInterval = { Date().timeIntervalSinceReferenceDate }
            let c = coordinator
            return AnyGesture(SpatialCatchGesture.gesture(
                observer: obs, send: send,
                pinch: { c.handlePinch($0) },
                synthesize: { c.synthesizePan(location: $0, time: $1) }, now: now).map { _ in () })
        }
        return AnyGesture(DragCatchGesture.gesture(observer: obs, send: send).map { _ in () })
    }
}

/// Attaches pan and observer according to `mode`. `observer` is nil on the iOS 15-16 UIKit observer path (D31).
/// `yields` (`ztronScrollYieldsToSheet`) keeps the modifier chain and flips only the mask / `isEnabled`, so the content's
/// identity and body are untouched: `.subviews` disables the gesture and leaves the content's own controls working.
struct GestureAttach<P: Gesture>: ViewModifier {
    let mode: PanGestureMode
    let pan: P
    let observer: AnyGesture<Void>?
    var observerEnabled = true
    var yields = false
    /// The drag can go to another scroller: the view answers an arbiter (a pager's, or an outer `ZTronScrollView`'s) or holds
    /// `ZTronScrollView`s itself. `.adaptive` then keeps the pan simultaneous: with the arbiter deciding the owner of a swipe,
    /// both recognizers have to see it, and a `.gesture` outer is starved by any gesture of a view inside it (measured:
    /// `NestedPagerUITests` 7 of 13 red). A view that shares its drags with no one takes the `.gesture` priority.
    var sharesDrag = false

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            // Named so a pager's UIKit pan can run alongside (SPEC S12, S16). `isEnabled: false` is `.subviews`.
            let n = scrollArbitrationGestureName
            let on = !yields
            switch (mode, observer) {
            case (.simultaneous, let observer?):
                // Armed gating (`observerEnabled`) holds on 18.x too: the observer that is not `SpatialEventGesture`
                // (D34, D37, or any forced fallback) must not sit on the content while it is at rest.
                content.simultaneousGesture(observer, name: n, isEnabled: on && observerEnabled)
                    .simultaneousGesture(pan, name: n, isEnabled: on)
            case (.gesture, let observer?):
                content.gesture(observer.simultaneously(with: pan), name: n, isEnabled: on)
            case (.high, let observer?):
                content.highPriorityGesture(observer.simultaneously(with: pan), name: n, isEnabled: on)
            case (.adaptive, let observer?):
                // All three attachments are always there and one set is enabled, so the content's identity never changes.
                // Not shared: one `.gesture` that holds the pan and, while armed, the observer (the combined gesture is swapped
                // only when `observerEnabled` flips, with no finger down). Shared: the two simultaneous gestures of `.simultaneous`.
                content.gesture(observerEnabled ? AnyGesture(observer.simultaneously(with: pan).map { _ in () })
                                                : AnyGesture(pan.map { _ in () }), name: n, isEnabled: on && !sharesDrag)
                    .simultaneousGesture(observer, name: n, isEnabled: on && observerEnabled && sharesDrag)
                    .simultaneousGesture(pan, name: n, isEnabled: on && sharesDrag)
            case (_, nil):
                content.simultaneousGesture(pan, name: n, isEnabled: on)
            }
        } else {
            // `.adaptive` is not selected below 26 (`PanGestureMode.current`); a DEBUG override gets `.simultaneous`.
            let mask: GestureMask = yields ? .subviews : .all
            switch (mode, observer) {
            case (.simultaneous, let observer?), (.adaptive, let observer?):
                content.simultaneousGesture(observer, including: observerEnabled ? mask : .subviews)
                    .simultaneousGesture(pan, including: mask)
            case (.gesture, let observer?):
                content.gesture(observer.simultaneously(with: pan), including: mask)
            case (.high, let observer?):
                content.highPriorityGesture(observer.simultaneously(with: pan), including: mask)
            case (_, nil):
                content.simultaneousGesture(pan, including: mask)
            }
        }
    }
}

/// Mirrors SwiftUI's `isScrollEnabled` (16+) into the coordinator; a no-op below.
struct NativeEnabledBridge: ViewModifier {
    let coordinator: PanCoordinator

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 16, *) {
            content.background(NativeScrollEnabledReader { enabled in
                coordinator.nativeScrollEnabled = enabled
            })
        } else {
            content
        }
    }
}

/// Arming state of the fallback catch observer (iOS < 18); publishes only when `isArmed` flips.
final class CatchArming: ObservableObject, @unchecked Sendable {
    private(set) var isArmed = false
    private var moving = false

    /// The content starts or stops moving without a finger. Disarming is deferred while a touch is down.
    func setMoving(_ value: Bool, observerDown: Bool) {
        moving = value
        update(observerDown: observerDown)
    }

    func touchEnded() { update(observerDown: false) }

    private func update(observerDown: Bool) {
        let next = moving || observerDown
        guard next != isArmed else { return }
        objectWillChange.send()
        isArmed = next
    }
}

/// Latches that a `ZTronScrollView` appeared in this view's content, so its pan can stay simultaneous for the arbiter.
/// Publishes once, and never while a finger is down (changing the attach under a drag would cancel it): a first inner that
/// appears mid-drag (lazy content) waits for the lift. Observed by `GatedGestureAttach` only, never by the content.
final class InnerScrollViews: ObservableObject, @unchecked Sendable {
    private(set) var hasSeenInner = false
    private var pending = false

    func appeared(touchActive: Bool) {
        guard !hasSeenInner else { return }
        if touchActive { pending = true } else { apply() }
    }

    /// After every pan event: the deferred latch takes effect once no finger is down.
    func settle(touchActive: Bool) {
        if pending, !touchActive { apply() }
    }

    private func apply() {
        pending = false
        objectWillChange.send()
        hasSeenInner = true
    }
}

/// Feeds `CatchArming` from the phase channel without waking the content.
struct CatchArmingProbe: ViewModifier {
    let state: ZTronScrollState?
    @ObservedObject var arming: CatchArming
    let observer: CatchObserverState

    @ViewBuilder
    func body(content: Content) -> some View {
        if let state {
            content.background(ReaderProbe(state: state, transform: { g in
                g.phase == .decelerating || g.phase == .animating
            }, update: { moving in
                arming.setMoving(moving, observerDown: observer.down)
            }))
        } else {
            content
        }
    }
}

/// Observes `CatchArming` so only this modifier (never the content) re-evaluates when the observer is armed/disarmed.
struct GatedGestureAttach<P: Gesture>: ViewModifier {
    let mode: PanGestureMode
    let pan: P
    let observer: AnyGesture<Void>?
    @ObservedObject var arming: CatchArming
    let gated: Bool
    var yields = false
    var sharesDrag = false
    @ObservedObject var containers: InnerScrollViews

    func body(content: Content) -> some View {
        content.modifier(GestureAttach(mode: mode, pan: pan, observer: observer,
                                       observerEnabled: !gated || arming.isArmed, yields: yields,
                                       sharesDrag: Self.sharesDrag(answersArbiter: sharesDrag, hasSeenInner: containers.hasSeenInner,
                                                                   armed: arming.isArmed,
                                                                   editing: TextEditingMonitor.shared.isEditing)))
    }

    /// Whether `.adaptive` takes its shared (simultaneous) set. Besides a view that shares its drags: armed while a text input is
    /// edited (D85), where the content shield can be up (`ContentGatePolicy`). The shield's tap gesture is a gesture of a view
    /// inside this one, which starves a `.gesture` pan and the observer in it, so the catching tap would never be seen. The arming
    /// flips with no finger down and stays on while the catching touch is down, so the set never changes under a finger; the
    /// content takes no touch while armed, so a wheel picker loses nothing to it (D40).
    static func sharesDrag(answersArbiter: Bool, hasSeenInner: Bool, armed: Bool, editing: Bool) -> Bool {
        answersArbiter || hasSeenInner || (armed && editing)
    }
}

/// iOS 15-16 observer path (D31): a zero-size anchor at the viewport's top-leading corner installs the window recognizer
/// (`Gesture/UIKit/UIKitTouchObserver.swift`). Anywhere else the content passes through.
struct UIKitObserverAttach: ViewModifier {
    let enabled: Bool
    let coordinator: PanCoordinator
    let catchState: CatchObserverState

    @ViewBuilder
    func body(content: Content) -> some View {
        #if canImport(UIKit) && os(iOS)
        if enabled {
            content.background(alignment: .topLeading) {
                UIKitTouchObserverAnchor(coordinator: coordinator, catchState: catchState)
                    .frame(width: 0, height: 0).allowsHitTesting(false)
            }
        } else {
            content
        }
        #else
        content
        #endif
    }
}
