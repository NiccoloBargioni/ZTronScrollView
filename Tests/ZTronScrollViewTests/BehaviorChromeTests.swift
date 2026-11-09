import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

/// M8-3 (design M8 §4–5): dismiss keyboard, scroll input, keyboard scrolling and accessibility — resolution, the content-gate
/// lever, the math, and the native mode a hosted `ScrollView` takes from the twin.
@MainActor
@Suite(.serialized)
struct BehaviorChromeTests {
    // MARK: dismiss keyboard

    @Test func onlyImmediatelyAndInteractivelyResignOnADrag() {
        #expect(ZTronScrollDismissesKeyboardMode.immediately.resignsOnDrag)
        #expect(ZTronScrollDismissesKeyboardMode.interactively.resignsOnDrag)
        #expect(!ZTronScrollDismissesKeyboardMode.automatic.resignsOnDrag)
        #expect(!ZTronScrollDismissesKeyboardMode.never.resignsOnDrag)
    }

    @Test func aResigningDragTakesTheDisablingPairWhileEditing() {
        let keep = ContentGatePolicy.lock(phase: .interacting, isTracking: true, isDragging: true, isEditingText: true)
        #expect(keep.shields && keep.masksGestures && !keep.disables && !keep.blocksHits)
        let resign = ContentGatePolicy.lock(phase: .interacting, isTracking: true, isDragging: true, isEditingText: true,
                                            resignsTextOnDrag: true)
        #expect(resign.disables && resign.blocksHits && !resign.shields && !resign.masksGestures)
        let fling = ContentGatePolicy.lock(phase: .decelerating, isTracking: false, isDragging: false, isEditingText: true,
                                           resignsTextOnDrag: true)
        #expect(fling.shields && !fling.disables, "only a drag resigns: a fling or an animation keeps the focus")
    }

    @Test func dismissResolutionIsMemberThenTwinThenNative() {
        #expect(DismissKeyboardReader.resolve(member: .never, twin: .immediately, native: .interactively) == .never)
        #expect(DismissKeyboardReader.resolve(member: nil, twin: .immediately, native: .interactively) == .immediately)
        #expect(DismissKeyboardReader.resolve(member: nil, twin: nil, native: .interactively) == .interactively)
        #expect(DismissKeyboardReader.resolve(member: nil, twin: nil, native: nil) == .automatic)
        let v: ZTronScrollView<Color> = ZTronScrollView { Color.red }.scrollDismissesKeyboard(.never).scrollDismissesKeyboard(.immediately)
        #expect(v.chrome.dismissesKeyboard == .never, "the inner (first) call wins")
    }

    @Test(arguments: OSPath.allCases) func theStateTakesTheResolvedMode(path: OSPath) {
        withOSPath(path) {
            let state = makeState(path)
            let w = host(ZTronScrollView(state: state) { Color.red.frame(height: 1000) }.ztronScrollDismissesKeyboard(.immediately))
            pump(0.2)
            #expect(state.keyboardDismissMode == .immediately)
            unhost(w)
            let member = makeState(path)
            let w2 = host(ZTronScrollView(state: member) { Color.red.frame(height: 1000) }.scrollDismissesKeyboard(.never)
                .ztronScrollDismissesKeyboard(.immediately))
            pump(0.2)
            #expect(member.keyboardDismissMode == .never)
            unhost(w2)
        }
    }

    @Test(arguments: OSPath.allCases) func aNativeModifierAboveTheViewIsReadFrom18_2(path: OSPath) {
        guard #available(iOS 16, *) else { return }
        withOSPath(path) {
            let state = makeState(path)
            let w = host(ZTronScrollView(state: state) { Color.red.frame(height: 1000) }.scrollDismissesKeyboard(ScrollDismissesKeyboardMode.immediately))
            pump(0.2)
            if #available(iOS 18.2, *) {
                #expect(state.keyboardDismissMode == .immediately)
            } else {
                #expect(state.keyboardDismissMode == .automatic, "not comparable before 18.2")
            }
            unhost(w)
        }
    }

    /// Measured: `.immediately` → `.onDragWithAccessory`, `.interactively` → `.interactiveWithAccessory`, others `.none`.
    @Test func theTwinGivesANativeScrollViewTheNativeMode() {
        guard #available(iOS 16, *) else { return }
        let expected: [(ZTronScrollDismissesKeyboardMode, UIScrollView.KeyboardDismissMode)] = [
            (.automatic, .none), (.immediately, .onDragWithAccessory), (.interactively, .interactiveWithAccessory), (.never, .none),
        ]
        for (mode, native) in expected {
            let w = host(ScrollView { Color.red.frame(height: 1000) }.ztronScrollDismissesKeyboard(mode))
            pump(0.2)
            let sv = w.rootViewController.flatMap { firstScrollView(in: $0.view) }
            #expect(sv?.keyboardDismissMode == native, "\(mode)")
            unhost(w)
        }
    }

    // MARK: scroll input

    @Test func inputBehaviorsResolvePerKindMemberFirst() {
        let v: ZTronScrollView<Color> = ZTronScrollView { Color.red }
            .scrollInputBehavior(.disabled, for: .drag).scrollInputBehavior(.enabled, for: .drag)
        #expect(v.chrome.inputBehaviors.byKind[.drag] == .disabled)
        let twin = ScrollInputBehaviors(byKind: [.drag: .enabled, .keyboard: .disabled])
        let resolved = v.chrome.inputBehaviors.over(twin)
        #expect(!resolved.allows(.drag) && !resolved.allows(.keyboard) && resolved.allows(.accessibility))
    }

    @Test(arguments: OSPath.allCases) func aDisabledDragInputReachesTheStateAndProgrammaticScrollStillMoves(path: OSPath) {
        withOSPath(path) {
            let state = makeState(path)
            let w = host(ZTronScrollView(state: state) { Color.red.frame(height: 1000) }.ztronScrollInputBehavior(.disabled, for: .drag))
            pump(0.2)
            #expect(!state.inputBehaviors.allows(.drag))
            state.setContentOffset(CGPoint(x: 0, y: 120), animated: false)
            pump(0.2)
            #expect(state.contentOffset.y == 120)
            unhost(w)
        }
    }

    // MARK: keyboard math

    func metrics(viewport: CGSize = CGSize(width: 200, height: 200), content: CGSize = CGSize(width: 200, height: 1000),
                 inset: EdgeInsets = EdgeInsets(top: 20, leading: 0, bottom: 10, trailing: 0)) -> ScrollMetrics {
        var m = ScrollMetrics()
        m.viewportSize = viewport
        m.contentSize = content
        m.adjustedContentInset = inset
        return m
    }

    @Test func keysMoveByStepsAndPagesAndClampToTheBounds() {
        let m = metrics()   // bounds y ∈ [-20, 810], visible 170 → page 138
        let o = CGPoint(x: 0, y: 100)
        func t(_ k: KeyboardScrollMath.Key, _ from: CGPoint = CGPoint(x: 0, y: 100)) -> CGPoint {
            KeyboardScrollMath.target(from: from, key: k, metrics: m, zoom: 1, axes: .vertical)
        }
        #expect(t(.down) == CGPoint(x: 0, y: 140) && t(.up) == CGPoint(x: 0, y: 60))
        #expect(t(.space) == CGPoint(x: 0, y: 238) && t(.pageDown) == t(.space))
        #expect(t(.shiftSpace) == CGPoint(x: 0, y: -20) && t(.pageUp) == t(.shiftSpace), "clamped at the top edge")
        #expect(t(.home) == CGPoint(x: 0, y: -20) && t(.end) == CGPoint(x: 0, y: 810))
        #expect(t(.left) == o && t(.right) == o, "a vertical view ignores left / right")
        #expect(t(.down, CGPoint(x: 0, y: 800)) == CGPoint(x: 0, y: 810))
    }

    @Test func aHorizontalViewMapsThePrimaryKeysToItsAxis() {
        let m = metrics(content: CGSize(width: 1000, height: 200), inset: EdgeInsets())
        let o = CGPoint(x: 100, y: 0)
        #expect(KeyboardScrollMath.target(from: o, key: .down, metrics: m, zoom: 1, axes: .horizontal) == CGPoint(x: 140, y: 0))
        #expect(KeyboardScrollMath.target(from: o, key: .end, metrics: m, zoom: 1, axes: .horizontal) == CGPoint(x: 800, y: 0))
        #expect(KeyboardScrollMath.target(from: o, key: .right, metrics: m, zoom: 1, axes: .horizontal) == CGPoint(x: 140, y: 0))
        #expect(KeyboardScrollMath.target(from: o, key: .space, metrics: m, zoom: 2, axes: .horizontal) == CGPoint(x: 268, y: 0))
    }

    // MARK: accessibility math

    @Test func accessibilityPagesByTheVisibleLengthAndCountsPages() {
        let m = metrics()   // visible 170, extent 1000 → 6 pages
        #expect(AccessibilityScrollMath.target(from: CGPoint(x: 0, y: -20), edge: .bottom, metrics: m, zoom: 1, axes: .vertical)
            == CGPoint(x: 0, y: 150))
        #expect(AccessibilityScrollMath.target(from: CGPoint(x: 0, y: 800), edge: .bottom, metrics: m, zoom: 1, axes: .vertical)
            == CGPoint(x: 0, y: 810))
        #expect(AccessibilityScrollMath.target(from: CGPoint(x: 0, y: 810), edge: .bottom, metrics: m, zoom: 1, axes: .vertical) == nil)
        #expect(AccessibilityScrollMath.target(from: CGPoint(x: 0, y: 0), edge: .trailing, metrics: m, zoom: 1, axes: .vertical) == nil)
        #expect(AccessibilityScrollMath.page(CGPoint(x: 0, y: -20), metrics: m, zoom: 1, axes: .vertical) == (1, 6))
        #expect(AccessibilityScrollMath.page(CGPoint(x: 0, y: 150), metrics: m, zoom: 1, axes: .vertical) == (2, 6))
        #expect(AccessibilityScrollMath.page(CGPoint(x: 0, y: 810), metrics: m, zoom: 1, axes: .vertical) == (5, 6))
    }
}
