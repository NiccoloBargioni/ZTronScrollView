import SwiftUI
import ScrollArbitration

/// How the pan and the observer attach to the viewport. The default is chosen empirically per OS (design §8).
enum PanGestureMode: String {
    case gesture, simultaneous, high

    /// DEBUG launch argument `-ZTronPanGestureMode <gesture|simultaneous|high>`.
    static var current: PanGestureMode {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-ZTronPanGestureMode"), i + 1 < args.count,
           let m = PanGestureMode(rawValue: args[i + 1]) { return m }
        #endif
        return .simultaneous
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
    /// `View.ztronScrollPickersAbsorbDrags(_:)` (spike PICKER-s1): on 17+ the view joins its window's probe-only recognizer.
    /// Three states since PICKER-s4 S1, resolved per body (`PickerProbeMode`).
    @Environment(\.ztronPickersAbsorbDrags) private var pickerSetting
    /// The outermost enclosing `ZTronScrollView`'s hub; nil when this view is the outermost (PICKER-s2; item 47 reads it).
    @Environment(\.ztronPickerProbeHub) private var outerProbeHub
    /// The probe scope of the enclosing ZTron views' tree (content, header, refresh overlays); nil when none encloses this view.
    @Environment(\.ztronPickerProbeScope) private var enclosingProbeScope
    @Environment(\.displayScale) private var displayScale
    /// `View.ztronScrollUIKitPan(_:)`, latched at the first body (D60 §3).
    @Environment(\.ztronUIKitPan) private var uikitPanScenarios
    /// `ztronScrollUIKitPan(_:controlDrags:)`'s option for the control claim (item 47), latched with the set.
    @Environment(\.ztronControlDrags) private var controlDrags
    /// The latch and the N detector's answer; publishes only when the detector flips (D95: S2's selector decides first).
    @StateObject private var dragPath: ZTronDragPathState
    /// `View.ztronScrollHeaderSwallowsSheetDrag(_:)`, latched at the first body (D94; read by the sheet drag source only).
    @Environment(\.ztronHeaderSwallowsSheetDrag) private var headerSwallows
    @State private var observer = CatchObserverState()
    /// Fallback observer gating (iOS < 28, D34, D37): the zero-distance drag steals touches from UIKit-backed controls, so
    /// it is attached only while the content moves without a finger, or while a touch it saw is still down.
    @State private var armed = CatchArming()
    @GestureState private var panActive: Bool

    init(coordinator: PanCoordinator, axes: Axis.Set, doubleTap: DoubleTapZoom? = nil,
         nestedPolicy: ZTronNestedScrollPolicy? = nil, pathState: ZTronDragPathState? = nil) {
        // `pathState` is the tests' seam to the published attribution box; the app never passes one.
        _dragPath = StateObject(wrappedValue: pathState ?? ZTronDragPathState())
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
        let probeMode = PickerProbeMode.resolve(pickerSetting, unsetMeansOn: PickerProbeDefault.current)
        coordinator.pickersAbsorbDrags = probeMode.absorbs
        let scenarios = dragPath.latch(uikitPanScenarios)
        var pathInput = ZTronDragPathInput()
        pathInput.sheet.yieldsToSheet = yields
        pathInput.sheet.scenarios = scenarios
        pathInput.sheet.osMajor = ZTronDragPathSelector.osMajor
        pathInput.sheet.gateOpen = SheetProxyGate.isLive
        pathInput.sheet.attribution = dragPath.sheetAttribution
        fillSheetRoute(&pathInput)
        dragPath.latchHeaderSwallows(headerSwallows)
        pathInput.nativePageSupported = ZTronDragPathSelector.nativePageSupported
        pathInput.inNativeVerticalScrollView = dragPath.inNativeVerticalScrollView
        let path = ZTronDragPathSelector.select(pathInput)
        coordinator.dragPath = path
        // D87 (S3 step 6): the proxy's route, for a view that may take the sheet path (the gate, `.inSheet`, the hit route). One per
        // view; its leaf is built once, so the structure never flips (S4). Nil everywhere else: nothing is created.
        let proxyRoute = sheetRoute(wanted: SheetProxyGate.isLive && scenarios.contains(.inSheet)
                                        && SheetPathSelector.route(pathInput.sheet) == .hit)
        let onProxy = path.usesSheetProxy
        // D60 N: the UIKit pan and the D31 observer replace SwiftUI's pan and observer (both stay attached, disabled).
        let onUIKitPan = path.usesUIKitPan
        // Constant per view: the opt-in is latched and the OS / SDK gate is static, so this branch never flips.
        let latchesNativePage = scenarios.contains(.inNativeScrollView) && pathInput.nativePageSupported
        // Item 47 (B2): below N, the outermost opted-in view keeps control drags for the control. Constant per view.
        let latchedControlDrags = dragPath.latchControlDrags(controlDrags)
        let claimsControls = ZTronDragPathSelector.claimsControls(
            scenarios: scenarios, controlDrags: latchedControlDrags,
            nativePageSupported: pathInput.nativePageSupported, outermost: outerProbeHub == nil)
        // D118 (items 128 / 129): the outermost view of a tree joins its window's slider route while its drags are on the SwiftUI
        // path. Built per view identity (the tree position is fixed), so the structure never flips (S4); the path only moves the
        // membership.
        let sliderRoute = SliderRouteAttach(enabled: outerProbeHub == nil && enclosingProbeScope == nil,
                                            active: !onUIKitPan && !onProxy, blocks: latchedControlDrags == .control,
                                            owner: coordinator)
        let arming = armed
        let send: @MainActor (PanEvent) -> Void = { [coordinator] event in
            coordinator.handle(event)
            if case .touchesEnded = event { arming.touchEnded() }
        }
        // iOS 15-16 (D31): the window recognizer replaces the SwiftUI observer gesture, so nothing is armed or gated.
        let uikit = coordinator.state.usesUIKitTouchObserver
        let gated = !coordinator.state.usesSpatialEvents && !uikit
        // D88's probe (PICKER-s4 S1b): a view with an observer of its own (15-16's D31, D60's UIKit pan) reports through it;
        // every other view, nested or not, finds its own window and joins that window's one recognizer (PickerProbeRegistry).
        let ownObserver = uikit || onUIKitPan
        let reportsPickers = probeMode.absorbs && ownObserver
        let probe: PickerProbeMode = ownObserver ? .off : probeMode
        let obs = observer
        let tap = doubleTap.map { PinchGestureAdapter.doubleTap(coordinator: coordinator, observer: obs, config: $0) }
        return content
            .modifier(NativeEnabledBridge(coordinator: coordinator))
            .modifier(ArbitrationRegistration(coordinator: coordinator, policy: nestedPolicy))
            .modifier(GatedGestureAttach(mode: mode, pan: pan(send: send),
                                         observer: uikit ? nil : observerGestureBox(send: send), arming: arming, gated: gated,
                                         yields: yields, uikitPan: onUIKitPan, proxy: onProxy))
            .modifier(PinchGestureAttach(pinch: PinchGestureAdapter.gesture(coordinator: coordinator, observer: observer),
                                         doubleTap: tap, yields: yields))
            .modifier(CatchArmingProbe(state: gated ? coordinator.state : nil, arming: arming, observer: observer))
            .modifier(uikitPanAttach(latches: latchesNativePage, active: onUIKitPan, cones: path, input: pathInput))
            .modifier(UIKitObserverAttach(observes: ownObserver, reportsPickers: reportsPickers, probe: probe,
                                          enclosingScope: enclosingProbeScope, coordinator: coordinator, catchState: observer,
                                          panShell: panShell(latches: latchesNativePage, active: onUIKitPan)))
            .modifier(ControlClaimAttach(enabled: claimsControls, owner: coordinator, shared: proxyRoute))
            .modifier(sliderRoute)
            .modifier(SheetProxyAttach(route: proxyRoute, owner: coordinator, claimOwnsLeaf: claimOwnsLeaf(claimsControls)))
            .modifier(SheetTouchMarkAttach(binding: sheetMarkBinding(wanted: proxyRoute != nil), enabled: onProxy))
            .onChangeCompat(of: yields) { yielding in
                syncSheetProxy()
                // The masked gestures are cancelled by SwiftUI without `onEnded`: forget what they left behind, then end
                // a sequence in flight like a cancelled touch.
                guard yielding else { return }
                observer.reset()
                arming.touchEnded()
                coordinator.cancelForSheetYield()
            }
    }

    #if canImport(UIKit) && os(iOS)
    /// The proxy's route inputs of the path selector (S3 step 6): the scene source (an app extension without a window has none) and
    /// the DEBUG fallback-route preference. Read per body, cheap: neither reads a scene in an app.
    private func fillSheetRoute(_ input: inout ZTronDragPathInput) {
        input.sheet.sceneSource = SheetSceneWalk.sceneSource()
        input.sheet.prefersRepresentableRoute = SheetProxyGate.prefersRepresentable
    }

    private func sheetRoute(wanted: Bool) -> ControlClaimRoute? {
        wanted ? dragPath.sheetBinding(for: coordinator).route : nil
    }

    /// The view's binding, for the mark recognizer (S3 step 7): the same wish as the route's, made once per view.
    private func sheetMarkBinding(wanted: Bool) -> SheetProxyBinding? {
        wanted ? dragPath.sheetBinding(for: coordinator) : nil
    }

    /// On 17.x the control claim's host builds route A's leaf (D102), and the proxy shares its route.
    private func claimOwnsLeaf(_ claims: Bool) -> Bool { claims && ControlClaimRoutePolicy.route == .sheetCheck }

    private func syncSheetProxy() { dragPath.syncSheetProxy() }

    /// The view's shell while the D31 observer must feed it (N holds), else nil.
    private func panShell(latches: Bool, active: Bool) -> UIKitPanShell? {
        latches && active ? dragPath.shell(for: coordinator) : nil
    }

    private func uikitPanAttach(latches: Bool, active: Bool, cones path: ZTronDragPath,
                                input: ZTronDragPathInput) -> UIKitPanAttach {
        let shell = latches ? dragPath.shell(for: coordinator) : nil
        shell?.cones = ZTronDragPathSelector.cones(nativePageHolds: ZTronDragPathSelector.nativePageHolds(input),
                                                   osMajor: input.sheet.osMajor)
        return UIKitPanAttach(shell: shell, state: dragPath, isActive: active)
    }
    #else
    private func fillSheetRoute(_ input: inout ZTronDragPathInput) {}
    private func sheetRoute(wanted: Bool) -> Never? { nil }
    private func sheetMarkBinding(wanted: Bool) -> Never? { nil }
    private func claimOwnsLeaf(_ claims: Bool) -> Bool { false }
    private func syncSheetProxy() {}
    private func panShell(latches: Bool, active: Bool) -> Never? { nil }
    private func uikitPanAttach(latches: Bool, active: Bool, cones path: ZTronDragPath,
                                input: ZTronDragPathInput) -> EmptyModifier { EmptyModifier() }
    #endif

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
    /// D60 N: the UIKit pan and the D31 observer carry the drag; SwiftUI's pan and observer stay attached, disabled
    /// (iOS 26+ only, so only the 18+ arm reads it).
    var uikitPan = false
    /// D87 (S3 step 6): the sheet's proxy carries the drag, so SwiftUI's pan and observer stay attached, disabled, as for `uikitPan`.
    /// The observer's catch is the proxy's (`SheetProxySync.catches`), and below 28 its centroid is the pinch's own estimate.
    var proxy = false

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            // Named so a pager's UIKit pan can run alongside (SPEC S12, S16). `isEnabled: false` is `.subviews`.
            let n = scrollArbitrationGestureName
            let on = !yields && !uikitPan && !proxy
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
            case (_, nil):
                content.simultaneousGesture(pan, name: n, isEnabled: on)
            }
        } else {
            let mask: GestureMask = yields || proxy ? .subviews : .all
            switch (mode, observer) {
            case (.simultaneous, let observer?):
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
    var uikitPan = false
    var proxy = false

    func body(content: Content) -> some View {
        content.modifier(GestureAttach(mode: mode, pan: pan, observer: observer,
                                       observerEnabled: !gated || arming.isArmed, yields: yields, uikitPan: uikitPan, proxy: proxy))
    }
}

/// The control claim (item 47, option B2; `Gesture/UIKit/ControlClaim.swift`): `ControlClaimBackground` installs the window
/// recognizer, through the anchor or, on 17.x in a sheet, route A (D102). `enabled` is constant per view, so the structure never
/// flips (S4). Anywhere else the content passes through.
struct ControlClaimAttach: ViewModifier {
    let enabled: Bool
    /// The outermost opted-in view's coordinator: the claim's axis walk and its drop rule (`controlClaimed(under:)`).
    let owner: PanCoordinator
    /// The proxy's route when the view has one (S3 step 6): on 17.x the claim decides on it, so one scene walk serves both.
    #if canImport(UIKit) && os(iOS)
    var shared: ControlClaimRoute? = nil
    #else
    var shared: Never? = nil
    #endif

    @ViewBuilder
    func body(content: Content) -> some View {
        #if canImport(UIKit) && os(iOS)
        if enabled {
            content.background(ControlClaimBackground(owner: owner, shared: shared))
        } else {
            content
        }
        #else
        content
        #endif
    }
}

/// D118 (items 128 / 129; `Gesture/UIKit/SliderRoute.swift`): the slider route's leaf in the outermost view's background. A
/// `ZTronScrollView` holds no touch back from a `UISlider` in its content as SwiftUI's `ScrollView` does: the route's window
/// recognizers do, and from 26 keep SwiftUI's recognizers out of a mostly horizontal drag that starts on a slider. `enabled` is
/// constant per view (the outermost of its tree), so the structure never flips; `active` (the SwiftUI path) and `blocks`
/// (`ZTronControlDrags.control`) only move the membership.
struct SliderRouteAttach: ViewModifier {
    let enabled: Bool
    let active: Bool
    let blocks: Bool
    let owner: PanCoordinator

    @ViewBuilder
    func body(content: Content) -> some View {
        #if canImport(UIKit) && os(iOS)
        if enabled {
            content.background(SliderRouteBackground(owner: owner, active: active, blocks: blocks).allowsHitTesting(false))
        } else {
            content
        }
        #else
        content
        #endif
    }
}

/// D87's proxy leaf (S3 step 6, D89: the hit route on every OS). A pure SwiftUI leaf in the viewport's background reports the frame and
/// the window identity to the view's route; the placement then runs one run-loop hop out of the update. On 17.x with the claim built,
/// the claim's host owns the leaf (`claimOwnsLeaf`) and the route is shared, so there is one leaf and one walk. Elsewhere this is
/// the only leaf. `route` is nil outside the proxy's scope (gate off, no `.inSheet`, the fallback route): the content passes through.
struct SheetProxyAttach: ViewModifier {
    #if canImport(UIKit) && os(iOS)
    let route: ControlClaimRoute?
    #else
    let route: Never?
    #endif
    let owner: PanCoordinator
    let claimOwnsLeaf: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        #if canImport(UIKit) && os(iOS)
        if let route, !claimOwnsLeaf {
            content.background(SheetProxyBackground(route: route, owner: owner).allowsHitTesting(false))
        } else {
            content
        }
        #else
        content
        #endif
    }
}

/// D87's occlusion mark (S3 step 7, design §5 item 9): from iOS 18 a recognizer on the viewport marks each touch-down for the proxy's
/// pan. `binding` is nil outside the proxy's scope (gate off, no `.inSheet`, the fallback route): nothing is created. Constant per
/// view, so the content's structure never flips (S4); `enabled` follows the path. ≤ 17, or a forced fallback of
/// `ZTronCapability.sheetTouchMark`: no mark, and the proxy's pan asks for none (`SheetMarkSource.current`). The availability
/// fallback lives here, outside `Gesture/UIKit/`, whose coverage gate cannot run iOS 15-17 in one lane.
struct SheetTouchMarkAttach: ViewModifier {
    #if canImport(UIKit) && os(iOS)
    let binding: SheetProxyBinding?
    #else
    let binding: Never?
    #endif
    let enabled: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        #if canImport(UIKit) && os(iOS)
        if let binding, binding.markSource == .representable, #available(iOS 18.0, *) {
            content.gesture(SheetTouchMarkGesture(binding: binding, isEnabled: enabled))
        } else {
            content
        }
        #else
        content
        #endif
    }
}

#if canImport(UIKit) && os(iOS)
/// The leaf's reporter: `onGeometryChange` (back-deployed to 16) where `ZTronCapability.geometryChange` holds, else a preference
/// reader (iOS 15, `-ZTronForceAllFallbacks`). The availability fallback lives here, outside `Gesture/UIKit/`, whose coverage gate
/// cannot run iOS 15.
struct SheetProxyBackground: View {
    let route: ControlClaimRoute
    let owner: PanCoordinator

    var body: some View {
        if #available(iOS 16.0, *), ZTronAvailability.isAvailable(.geometryChange) {
            ControlClaimRouteLeaf(owner: owner, route: route)
        } else {
            SheetProxyFrameLeaf(owner: owner, route: route)
        }
    }
}

/// The slider route's leaf: `onGeometryChange` (back-deployed to 16) where `ZTronCapability.geometryChange` holds, else a preference
/// reader (iOS 15, `-ZTronForceAllFallbacks`). The availability fallback lives here, outside `Gesture/UIKit/`, whose coverage gate
/// cannot run iOS 15.
struct SliderRouteBackground: View {
    let owner: PanCoordinator
    let active: Bool
    let blocks: Bool

    var body: some View {
        if #available(iOS 16.0, *), ZTronAvailability.isAvailable(.geometryChange) {
            SliderRouteHost(owner: owner, active: active, blocks: blocks) { SliderRouteLeaf(member: $0) }
        } else {
            SliderRouteHost(owner: owner, active: active, blocks: blocks) { SliderRouteFrameLeaf(member: $0) }
        }
    }
}

/// The claim's background: from iOS 16 the host, which runs route A's sheet check on 17.x (D102); the anchor on iOS 15. The
/// availability fallback lives here, outside `Gesture/UIKit/`, whose coverage gate cannot run iOS 15.
struct ControlClaimBackground: View {
    let owner: PanCoordinator
    var shared: ControlClaimRoute?

    var body: some View {
        if #available(iOS 16.0, *) {
            ControlClaimHost(owner: owner, shared: shared).allowsHitTesting(false)
        } else {
            ControlClaimAnchor(owner: owner).allowsHitTesting(false)
        }
    }
}
#endif

/// iOS 15-16 observer path (D31): a zero-size anchor at the viewport's top-leading corner installs the window recognizer
/// (`Gesture/UIKit/UIKitTouchObserver.swift`); `reportsPickers` = `ztronScrollPickersAbsorbDrags`'s value. On 17+ the probe of
/// that modifier takes its route instead (`Gesture/UIKit/PickerProbeRoute.swift`, D103, PICKER-s4 S1b): no UIKit view in the
/// content where the window is found, and one recognizer per window (`PickerProbeRegistry`).
/// The background is always there and only its contents follow the flags (PICKER-s4 S1, gap 6 of PICKER-default-on.md §3), so
/// switching the modifier at run time never moves the content between two structures: it keeps its state, no content body runs.
struct UIKitObserverAttach: ViewModifier {
    /// 15-16 (D31) or D60's UIKit pan: the view's own observer, which feeds the core and reports pickers while `reportsPickers`.
    let observes: Bool
    let reportsPickers: Bool
    /// 17+ on the SwiftUI path (PICKER-s4 S1b): D88's probe; `.off` for none. The view joins its window's recognizer.
    let probe: PickerProbeMode
    /// The tree's probe scope when another ZTron view encloses this one.
    let enclosingScope: PickerProbeScope?
    let coordinator: PanCoordinator
    let catchState: CatchObserverState
    /// D60: the UIKit pan this observer feeds (a view that latched N, while the pan is active), else nil.
    #if canImport(UIKit) && os(iOS)
    var panShell: UIKitPanShell? = nil
    #else
    var panShell: Never? = nil
    #endif

    /// Constant structure (S4, S12; review C-8 for D60): the background is always there, only its contents follow the
    /// observer and the probe, so neither flip changes the content's identity or runs a content body.
    func body(content: Content) -> some View {
        #if canImport(UIKit) && os(iOS)
        content.background(alignment: .topLeading) {
            if observes {
                // While it reports pickers, the anchor tells the tree its window: a nested SwiftUI-path view whose own window
                // cannot be told joins that one (PICKER-s4 fix round).
                UIKitTouchObserverAnchor(coordinator: coordinator, catchState: catchState, reportsPickers: reportsPickers,
                                         panShell: panShell,
                                         probeScope: reportsPickers ? enclosingScope ?? coordinator.pickerProbeScope : nil)
                    .frame(width: 0, height: 0).allowsHitTesting(false)
            }
            if probe != .off {
                // A new route when the mode changes (`.on` falls back to an anchor, `.onNoAnchor` never).
                PickerProbeHost(coordinator: coordinator, mode: probe, enclosing: enclosingScope)
                    .id(probe).allowsHitTesting(false)
            }
        }
        #else
        content
        #endif
    }
}
