#if canImport(UIKit) && os(iOS)
import SwiftUI
import UIKit
import ScrollArbitration

// D60's opt-in UIKit pan, scenario N (SPEC S2 amendment D60; design docs/design/UIKIT-pan.md §2-§3; D95 for the shell's
// ownership). One `UIPanGestureRecognizer` per opted-in view, installed through `UIGestureRecognizerRepresentable` on
// iOS 26+ (N needs the 26 SDK's behaviour, D47), with the D31 observer feeding the pure `UIKitPanCore`. Every line here is
// a straight forward or a one-branch guard: the logic is in the core (100 % coverage gate, scripts/coverage-uikit.sh).

/// The shell between UIKit and `UIKitPanCore`: the recognizer's delegate (V ctl, U1 C1), its action, and the D31
/// observer's outputs, in the order of U2's shell contract (docs/progress/UIKITPAN-s2.md).
@MainActor
final class UIKitPanShell: NSObject, UIGestureRecognizerDelegate {
    private(set) var core = UIKitPanCore()
    private weak var coordinator: PanCoordinator?
    /// The D31 anchor at the viewport's top-leading corner: points and vectors in its space are viewport space.
    weak var anchor: UIView?
    private(set) weak var recognizer: UIPanGestureRecognizer?
    /// `ZTronDragPathSelector.cones`, written by the adapter.
    var cones = UIKitPanCones.standard
    /// `@Environment(\.isEnabled)`: a `.disabled` ancestor disables no recognizer by itself (U1 C6).
    var isEnvironmentEnabled = true
    private let now: () -> TimeInterval

    init(coordinator: PanCoordinator, now: @escaping () -> TimeInterval = { Date().timeIntervalSinceReferenceDate }) {
        self.coordinator = coordinator
        self.now = now
    }

    /// One touch, no delays, cancels nothing (D11's `.disabled` still guards content controls), named so the D31 observer,
    /// nested views and ZTronPages' UIKit pagers share its touches (S16).
    func configure(_ g: UIPanGestureRecognizer) {
        g.maximumNumberOfTouches = 1
        g.cancelsTouchesInView = false
        g.delaysTouchesBegan = false
        g.delaysTouchesEnded = false
        g.allowedTouchTypes = [UITouch.TouchType.direct, .pencil].map { NSNumber(value: $0.rawValue) }
        g.name = scrollArbitrationGestureName
        g.delegate = self
        recognizer = g
        #if DEBUG
        ZTronRenderCounters.increment("uikitpan.made")
        #endif
    }

    // MARK: Observer side (called by the D31 recognizer before it forwards each output)

    func observe(_ output: ObserverOutput) {
        switch output {
        case let .pinch(.fingerCountChanged(count, _, time)):
            let r = core.touchCountChanged(to: count, time: time)
            send(r.events)
            if r.resetsRecognizer { resetRecognizer() }
        case let .pan(.touchDown(location, _, touchCount)):
            send(core.touchDown(at: location, touchCount: touchCount))
        case .pan(.touchesEnded), .pan(.cancelled):
            core.sequenceEnded()
        default:
            break
        }
    }

    /// Second finger (§2): off and on again; UIKit's one `.cancelled` for an active pan is swallowed (U1 C4).
    func resetRecognizer() {
        guard let g = recognizer else { return }
        core.willReset(stateRaw: g.state.rawValue)
        let enabled = g.isEnabled
        g.isEnabled = false
        g.isEnabled = enabled
    }

    // MARK: Recognizer side

    func action(_ g: UIPanGestureRecognizer) {
        let t = g.translation(in: anchor), v = g.velocity(in: anchor)
        let event = core.handle(stateRaw: g.state.rawValue, translation: CGSize(width: t.x, height: t.y),
                                velocity: CGVector(dx: v.x, dy: v.y), location: g.location(in: anchor), time: now())
        if let event { coordinator?.handle(event) }
    }

    /// The core's decision; a false answer is the only source of `.declined`. A drag that starts on a wheel picker under
    /// `ztronScrollPickersAbsorbDrags(true)` is the picker's (D88), so the pan never begins there.
    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard let coordinator else { return false }
        let location = g.location(in: anchor)
        let velocity = Self.velocity(of: g, in: anchor)
        let direction = UIKitPanCore.direction(
            displacement: core.startLocation.map { CGSize(width: location.x - $0.x, height: location.y - $0.y) },
            velocity: velocity)
        if coordinator.pickerAbsorbsUIKitPan(direction: direction) { return false }
        let r = core.shouldBegin(coordinator.uikitPanInput(cones: cones, isEnvironmentEnabled: isEnvironmentEnabled),
                                 location: location, velocity: velocity)
        send(r.events)
        return r.begins
    }

    /// V ctl: simultaneous only with recognizers of the arbitration name (the D31 observer, nested views, UIKit pagers).
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        other.name == scrollArbitrationGestureName
    }

    /// V ctl: a control's own recognizer (a `UISlider`'s pan on 26+) goes first.
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRequireFailureOf other: UIGestureRecognizer) -> Bool {
        other.view is UIControl
    }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool { false }

    /// V ctl: a slider or a switch tracks its touches without a recognizer on some OSes, so the pan never takes them.
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        !(touch.view is UISlider || touch.view is UISwitch)
    }

    static func velocity(of g: UIGestureRecognizer, in view: UIView?) -> CGVector {
        guard let pan = g as? UIPanGestureRecognizer else { return .zero }
        let v = pan.velocity(in: view)
        return CGVector(dx: v.x, dy: v.y)
    }

    private func send(_ events: [PanEvent]) {
        for event in events { coordinator?.handle(event) }
    }
}

extension ZTronDragPathState {
    /// The view's shell, made at its first use (only views that latched N ever make one).
    @MainActor
    func shell(for coordinator: PanCoordinator) -> UIKitPanShell {
        if let shell = uikitShell as? UIKitPanShell { return shell }
        let shell = UIKitPanShell(coordinator: coordinator)
        uikitShell = shell
        return shell
    }
}

/// 26+: SwiftUI hit-tests the recognizer (the DBG-s8 shape), so occlusion and covering bars behave as for SwiftUI. UIKit
/// binds a touch to the recognizers enabled when it begins, so `isEnabled` follows the path's static inputs (review M-3).
@available(iOS 18.0, *)
struct UIKitPanGesture: UIGestureRecognizerRepresentable {
    let shell: UIKitPanShell
    let isEnabled: Bool

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let g = UIPanGestureRecognizer()
        shell.configure(g)
        g.isEnabled = isEnabled
        return g
    }

    func updateUIGestureRecognizer(_ g: UIPanGestureRecognizer, context: Context) {
        g.isEnabled = isEnabled
    }

    func handleUIGestureRecognizerAction(_ g: UIPanGestureRecognizer, context: Context) {
        shell.action(g)
    }
}

/// Reports whether the viewport sits in SwiftUI's own vertical `ScrollView` (U1 Q4: `List`, `Form`, `TabView(.page)`, a sheet
/// and a ZTron outer read nothing). The action runs only when the Bool flips: nothing per frame.
@available(iOS 26.0, *)
struct NativePageDetector: View {
    let state: ZTronDragPathState

    var body: some View {
        Color.clear
            .onGeometryChange(for: Bool.self) { $0.bounds(of: .scrollView(axis: .vertical)) != nil } action: { inPage in
                state.setInNativeVerticalScrollView(inPage)
            }
            .allowsHitTesting(false)
    }
}

/// The pan and the detector, only in a view that latched `.inNativeScrollView` where N can run (`shell` non-nil, constant
/// per view, so the branch never flips and the content keeps its identity, S4). Everywhere else the content passes through.
struct UIKitPanAttach: ViewModifier {
    let shell: UIKitPanShell?
    let state: ZTronDragPathState
    let isActive: Bool
    @Environment(\.isEnabled) private var environmentEnabled

    @ViewBuilder
    func body(content: Content) -> some View {
        if let shell {
            if #available(iOS 26.0, *) {
                let _ = shell.isEnvironmentEnabled = environmentEnabled
                content
                    .gesture(UIKitPanGesture(shell: shell, isEnabled: isActive && environmentEnabled))
                    .background(NativePageDetector(state: state))
            } else {
                content
            }
        } else {
            content
        }
    }
}
#endif
