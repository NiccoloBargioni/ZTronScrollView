#if canImport(UIKit) && os(iOS)
import SwiftUI
import Testing
import UIKit
import ScrollArbitration
@testable import ZTronScrollView

// D60 U3: the UIKit shell of the opt-in pan on a real `UIWindow` (design §6 C2, D33 precedent). Delegate answers UIKit
// never asks in XCUI (V ctl), the observer → core → coordinator order of U2's contract, the second-finger reset with its
// swallowed `.cancelled`, the action's forwarding, and the hosted attach (representable on 26+, pass-through below).

/// A pan whose state, translation, velocity and location the test sets (the delegate reads the `g` argument, §2).
final class ScriptedPan: UIPanGestureRecognizer {
    var scriptedState: UIGestureRecognizer.State = .possible
    var t = CGPoint.zero, v = CGPoint.zero, at = CGPoint.zero
    override var state: UIGestureRecognizer.State {
        get { scriptedState }
        set { scriptedState = newValue }
    }
    override func translation(in view: UIView?) -> CGPoint { t }
    override func velocity(in view: UIView?) -> CGPoint { v }
    override func location(in view: UIView?) -> CGPoint { at }
}

/// A touch whose hit view and phase the test sets.
final class ScriptedTouch: UITouch {
    var hit: UIView?
    var scriptedPhase: UITouch.Phase = .began
    override var view: UIView? { hit }
    override var phase: UITouch.Phase { scriptedPhase }
}

/// An event whose touches the test sets.
final class ScriptedEvent: UIEvent {
    var touchSet: Set<UITouch>?
    override var allTouches: Set<UITouch>? { touchSet }
}

@MainActor
@Suite(.serialized)
struct UIKitPanShellTests {
    @MainActor struct Rig {
        let state: ZTronScrollState
        let coordinator: PanCoordinator
        let shell: UIKitPanShell
        let pan = ScriptedPan()
        var clock: TimeInterval = 7

        init(axes: Axis.Set = .horizontal, content: CGSize = CGSize(width: 300, height: 200)) {
            state = makeState(.preferred)
            state.setMetrics(ScrollMetrics(viewportSize: CGSize(width: 100, height: 200), contentSize: content, displayScale: 2))
            coordinator = PanCoordinator(state: state, axes: axes)
            coordinator.dragPath = .uikitPan
            shell = UIKitPanShell(coordinator: coordinator, now: { 7 })
            shell.configure(pan)
        }

        func down(_ p: CGPoint = CGPoint(x: 50, y: 100), count: Int = 1) {
            let e = PanEvent.touchDown(location: p, time: 1, touchCount: count)
            shell.observe(.pan(e))
            coordinator.handle(e)
        }
    }

    @Test func theRecognizerIsConfiguredForTheArbitration() {
        ZTronRenderCounters.reset()
        let rig = Rig()
        let g = rig.pan
        #expect(g.maximumNumberOfTouches == 1 && !g.cancelsTouchesInView && !g.delaysTouchesBegan && !g.delaysTouchesEnded)
        #expect(g.allowedTouchTypes.map(\.intValue) == [UITouch.TouchType.direct.rawValue, UITouch.TouchType.pencil.rawValue])
        #expect(g.name == scrollArbitrationGestureName && g.delegate === rig.shell && rig.shell.recognizer === g)
        #expect(ZTronRenderCounters.value("uikitpan.made") == 1)
    }

    /// V ctl (U1 C1).
    @Test func theDelegateSharesOnlyByNameAndYieldsToControls() {
        let rig = Rig(), s = rig.shell, g = rig.pan
        let named = UIPanGestureRecognizer(); named.name = scrollArbitrationGestureName
        let page = UIPanGestureRecognizer()
        #expect(s.gestureRecognizer(g, shouldRecognizeSimultaneouslyWith: named))
        #expect(!s.gestureRecognizer(g, shouldRecognizeSimultaneouslyWith: page))
        let slider = UISlider(), plain = UIView()
        let onControl = UIPanGestureRecognizer(); slider.addGestureRecognizer(onControl)
        let onView = UIPanGestureRecognizer(); plain.addGestureRecognizer(onView)
        #expect(s.gestureRecognizer(g, shouldRequireFailureOf: onControl))
        #expect(!s.gestureRecognizer(g, shouldRequireFailureOf: onView))
        #expect(!s.gestureRecognizer(g, shouldBeRequiredToFailBy: page))
        let touch = ScriptedTouch()
        touch.hit = slider
        #expect(!s.gestureRecognizer(g, shouldReceive: touch))
        touch.hit = UISwitch()
        #expect(!s.gestureRecognizer(g, shouldReceive: touch))
        touch.hit = UIButton()                                           // any other control pans, as in UIScrollView
        #expect(s.gestureRecognizer(g, shouldReceive: touch))
        touch.hit = nil
        #expect(s.gestureRecognizer(g, shouldReceive: touch))
    }

    /// The axis rule through the shell: the direction is the displacement since the observer's touch-down.
    @Test func shouldBeginDecidesWithTheDisplacementAndDeclinesOnce() {
        ZTronRenderCounters.reset()
        let rig = Rig()                                                  // horizontal carousel
        rig.down()
        rig.pan.at = CGPoint(x: 50, y: 130)                              // vertical: the page's
        rig.pan.t = CGPoint(x: 0, y: 20)
        #expect(!rig.shell.gestureRecognizerShouldBegin(rig.pan))
        #expect(!rig.shell.gestureRecognizerShouldBegin(rig.pan))
        #expect(ZTronRenderCounters.value("pan.ev.declined") == 1)
        rig.shell.observe(.pan(.touchesEnded(time: 2)))
        rig.down()
        rig.pan.at = CGPoint(x: 80, y: 100)                              // horizontal: ours
        #expect(rig.shell.gestureRecognizerShouldBegin(rig.pan))
    }

    @Test func shouldBeginFallsBackToTheVelocityAndToZeroForAnotherRecognizer() {
        let rig = Rig()
        rig.pan.v = CGPoint(x: 0, y: 900)                                 // no touch-down: the velocity decides
        #expect(!rig.shell.gestureRecognizerShouldBegin(rig.pan))
        #expect(UIKitPanShell.velocity(of: rig.pan, in: nil) == CGVector(dx: 0, dy: 900))
        #expect(UIKitPanShell.velocity(of: UITapGestureRecognizer(), in: nil) == .zero)
        // A zero direction lies in every cone (U2): a tap recognizer reaching the delegate begins for a movable view.
        #expect(rig.shell.gestureRecognizerShouldBegin(UITapGestureRecognizer()))
    }

    @Test func aWheelKeepsItsVerticalDrag() {
        let rig = Rig(axes: .vertical, content: CGSize(width: 100, height: 600))
        rig.coordinator.pickersAbsorbDrags = true
        rig.down()
        rig.coordinator.touchSequenceBegan(onPicker: true)
        rig.pan.at = CGPoint(x: 50, y: 130)
        #expect(!rig.shell.gestureRecognizerShouldBegin(rig.pan))       // the picker's, though the list could take it
    }

    @Test func withoutACoordinatorNothingBegins() {
        var shell: UIKitPanShell?
        do {
            let rig = Rig()
            shell = rig.shell
        }
        let g = ScriptedPan()
        #expect(shell?.gestureRecognizerShouldBegin(g) == false)
        g.scriptedState = .began
        shell?.action(g)                                                 // no coordinator: dropped
        shell?.observe(.pan(.touchDown(location: .zero, time: 0, touchCount: 1)))
        #expect(shell?.core.isSequenceLive == true)
    }

    @Test func theActionForwardsTheCoreEvents() {
        ZTronRenderCounters.reset()
        let rig = Rig()
        rig.down()
        rig.pan.scriptedState = .began
        rig.pan.t = CGPoint(x: -2, y: 0); rig.pan.at = CGPoint(x: 38, y: 100)      // UIKit's: 12 pt of travel minus 10
        rig.shell.action(rig.pan)
        rig.pan.scriptedState = .changed
        rig.pan.t = CGPoint(x: -20, y: 0); rig.pan.at = CGPoint(x: 20, y: 100)
        rig.shell.action(rig.pan)
        #expect(rig.state.peek.presentationOffset.x == 20)               // F1: the whole translation, no 10 pt held back
        rig.pan.scriptedState = .possible
        rig.shell.action(rig.pan)                                        // nothing
        rig.pan.scriptedState = .ended
        rig.shell.action(rig.pan)
        #expect(ZTronRenderCounters.value("pan.ev.drag") == 2 && ZTronRenderCounters.value("pan.ev.dragEnd") == 1)
    }

    /// Second finger (§2, U1 C4): the active pan ends once, the recognizer resets, and its `.cancelled` is swallowed in
    /// both timings (inside the `isEnabled = false` call on ≤ 18, after it on 26+).
    @Test func theSecondFingerEndsThePanAndResetsTheRecognizer() {
        ZTronRenderCounters.reset()
        let rig = Rig()
        rig.down()
        rig.pan.scriptedState = .began; rig.pan.t = CGPoint(x: -15, y: 0)
        rig.shell.action(rig.pan)
        rig.pan.scriptedState = .changed
        #expect(rig.pan.isEnabled)
        rig.shell.observe(.pinch(.fingerCountChanged(count: 2, remaining: nil, time: 2)))
        #expect(ZTronRenderCounters.value("pan.ev.dragEnd") == 1)
        #expect(rig.pan.isEnabled && rig.shell.core.isSwallowArmed && !rig.coordinator.hasHeldRelease)
        rig.pan.scriptedState = .cancelled
        rig.shell.action(rig.pan)                                         // swallowed
        #expect(ZTronRenderCounters.value("pan.ev.cancel") == 0 && !rig.shell.core.isSwallowArmed)
        // A reset that finds the pan possible arms nothing; a disabled recognizer stays disabled.
        rig.shell.observe(.pan(.touchesEnded(time: 3)))
        rig.down()
        rig.pan.scriptedState = .possible
        rig.pan.isEnabled = false
        rig.shell.observe(.pinch(.fingerCountChanged(count: 2, remaining: nil, time: 4)))
        #expect(!rig.pan.isEnabled && !rig.shell.core.isSwallowArmed)
        // Other observer outputs pass through untouched.
        rig.shell.observe(.pinch(.ended(time: 5)))
        rig.shell.observe(.synthesize(.zero, 5))
        rig.shell.observe(.pan(.cancelled))
        #expect(!rig.shell.core.isSequenceLive)
    }

    @Test func aResetWithoutARecognizerDoesNothing() {
        let c = PanCoordinator(state: makeState(.preferred), axes: .horizontal)
        let shell = UIKitPanShell(coordinator: c)
        shell.resetRecognizer()
        #expect(shell.recognizer == nil && !shell.core.isSwallowArmed)
    }

    /// The dangling-pan cancel (§2 "Lift"): an active pan with no `.ended` before the next touch-down ends there.
    @Test func aDanglingPanIsCancelledAtTheNextTouchDown() {
        ZTronRenderCounters.reset()
        let rig = Rig()
        rig.down()
        rig.pan.scriptedState = .began; rig.pan.t = CGPoint(x: -15, y: 0)
        rig.shell.action(rig.pan)
        rig.shell.observe(.pan(.touchesEnded(time: 2)))
        rig.down()
        #expect(ZTronRenderCounters.value("pan.ev.cancel") == 1)
    }

    /// The D31 observer hands every output to the shell first, and the anchor gives the shell its viewport space.
    @Test func theObserverFeedsTheShellThroughItsAnchor() {
        let rig = Rig()
        let anchor = UIKitTouchAnchorView()
        let observer = UIKitTouchObserverRecognizer(anchor: anchor, coordinator: rig.coordinator, catchState: CatchObserverState())
        observer.panShell = rig.shell
        anchor.recognizer = observer
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 200))
        window.addSubview(anchor)                                        // install: the core reset reaches the shell
        #expect(!rig.shell.core.isSequenceLive)
        observer.install(on: nil)
        _ = window
    }

    /// The picker probe's "first finger of a sequence" (D88), with a second touch in every phase (C2: XCUI lands one finger).
    @Test func aSequenceBeginsOnlyWithoutAnotherLiveTouch() {
        let first = ScriptedTouch(), other = ScriptedTouch()
        let e = ScriptedEvent()
        #expect(UIKitTouchObserverRecognizer.beginsSequence([first], e))                   // no touches
        e.touchSet = [first]
        #expect(UIKitTouchObserverRecognizer.beginsSequence([first], e))
        e.touchSet = [first, other]
        other.scriptedPhase = .moved
        #expect(!UIKitTouchObserverRecognizer.beginsSequence([first], e))                  // a finger is still down
        other.scriptedPhase = .ended
        #expect(UIKitTouchObserverRecognizer.beginsSequence([first], e))
        other.scriptedPhase = .cancelled
        #expect(UIKitTouchObserverRecognizer.beginsSequence([first], e))
    }

    // MARK: Hosted attach

    @Test func theAttachIsInertWithoutAShell() {
        ZTronRenderCounters.reset()
        let state = ZTronDragPathState()
        let w = host(Color.red.modifier(UIKitPanAttach(shell: nil, state: state, isActive: true)))
        #expect(ZTronRenderCounters.value("uikitpan.made") == 0)
        _ = w
    }

    /// With a shell: the detector (and the representable, made at the first touch) on 26+, the content alone below (a shell
    /// exists there only in tests).
    @Test func theAttachInstallsTheRepresentableFrom26() {
        ZTronRenderCounters.reset()
        let rig = Rig()
        let state = ZTronDragPathState()
        let w = host(ScrollView { Color.red.frame(height: 400).modifier(UIKitPanAttach(shell: rig.shell, state: state, isActive: true)) })
        pump(0.3)
        let made = ZTronRenderCounters.value("uikitpan.made")
        if #available(iOS 26, *) {
            // SwiftUI makes the representable's recognizer only when a touch hit-tests it (measured on 27.0): the UI lanes
            // cover make / update / action; here only the rig's recognizer exists.
            #expect(made == 1)
            #expect(state.inNativeVerticalScrollView)
            #expect(rig.shell.isEnvironmentEnabled)
        } else {
            #expect(made == 1 && !state.inNativeVerticalScrollView && rig.shell.recognizer === rig.pan)
        }
        _ = w
    }

    @Test func outsideANativePageTheDetectorStaysFalse() {
        let rig = Rig()
        let state = ZTronDragPathState()
        let w = host(Color.red.modifier(UIKitPanAttach(shell: rig.shell, state: state, isActive: false)).disabled(true))
        pump(0.3)
        #expect(!state.inNativeVerticalScrollView)
        if #available(iOS 26, *) { #expect(!rig.shell.isEnvironmentEnabled) }
        _ = w
    }
}
#endif
