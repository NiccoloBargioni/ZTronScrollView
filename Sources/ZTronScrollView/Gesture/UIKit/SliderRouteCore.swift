import Foundation

// Pure core of the slider route (open items 128 and 129, D118; design docs/design/ITEM128-slider-route.md §5). No UIKit and no
// `#if`: `SliderRouteCoreTests` covers it on every OS. The shell (`SliderRoute.swift`) forwards public UIKit values to these
// rules and sets its recognizers' states.
//
// SwiftUI's `ScrollView` holds a touch back from the controls in its content for 150 ms (UIScrollView's delayed content touches);
// a `ZTronScrollView` holds nothing back, so a `UISlider` in it gets its touch at once. Measured (ITEM128-s1):
// - below 26 the slider, tracking, stops SwiftUI's one recognizer of the hosting view, so a pager never takes a horizontal drag that
//   starts on it (native: the pager takes it, the slider is never touched; item 128);
// - from 26 the slider's own pan begins after SwiftUI's pan: the pager takes the drag and the content gate cancels the slider
//   (native: the slider follows, the pager stays; item 128), and in any ZTron view the slider's pan cancels its touch tracking, so a
//   drag reports `onEditingChanged` at every value change (27.0) or an end before its begin (26.5) (native: one begin, one end;
//   item 129).
// The route holds the slider's touch back as the native scroll view does and, from 26, keeps SwiftUI's recognizers out of a mostly
// horizontal drag that starts on the slider.

enum SliderRouteCore {
    /// The `UISlider` under a touch, as the shell reads it (its public `gestureRecognizers`).
    enum Slider: Equatable, Sendable {
        /// No recognizer of its own (17.5, 18.5): it tracks its touches.
        case tracksTouches
        /// A recognizer of its own (26.5, 27.0: its pan drives it).
        case ownPan
    }

    /// What the route does with one sequence.
    enum Mode: Equatable, Sendable {
        /// Nothing: the touch reaches the slider at once, as without the route.
        case off
        /// A slider without a pan of its own, where the ZTron views under the touch scroll x: the slider's touch is held back,
        /// and a mostly horizontal drag discards it, so the views' pan takes the drag unopposed (native, item 128 below 26).
        case discard
        /// A slider with a pan of its own: its touch is held back until its pan takes it (then it tracks as natively, item 129),
        /// and a mostly horizontal drag is the slider's: the views drop it, and with `blocks` SwiftUI's recognizers of the
        /// slider's ancestors are stopped (item 128 from 26). `blocks` false is `ZTronControlDrags.ancestorGestures`.
        case hold(blocks: Bool)
    }

    /// The hit view and its first four superviews, as the control claim's walk (`ControlClaimCore.walkLength`).
    static let walkLength = ControlClaimCore.walkLength

    /// Touch-down: a touch in a member's viewport, on an enabled slider (the shell fails a sequence that starts with two
    /// fingers, `tracks(eventTouches:)`).
    static func mode(inViewport: Bool, slider: Slider?, scrollsX: Bool, blocks: Bool) -> Mode {
        guard inViewport, let slider else { return .off }
        if slider == .ownPan { return .hold(blocks: blocks) }
        return scrollsX ? .discard : .off
    }

    /// A sequence the route holds starts with one finger: two at once are the views' (a pinch), and an event that lists no
    /// touches is not held either.
    static func tracks(eventTouches: Int?) -> Bool { eventTouches == 1 }

    /// UIScrollView's delay of content touches: a touch still undecided then reaches the slider.
    static let holdInterval: TimeInterval = 0.15

    /// Travel from the touch-down point (window coordinates) at which the route decides, as the claim.
    static let decisionDistance = ControlClaimCore.decisionDistance

    enum Decision: Equatable, Sendable {
        case undecided
        case horizontal
        case vertical
    }

    static func decide(dx: CGFloat, dy: CGFloat) -> Decision {
        guard dx * dx + dy * dy >= decisionDistance * decisionDistance else { return .undecided }
        return abs(dx) > abs(dy) ? .horizontal : .vertical
    }

    /// What a recognizer does at a decision.
    enum Step: Equatable, Sendable {
        /// Stays possible.
        case keep
        /// Recognizes (a discrete recognizer: `.ended`).
        case recognize
        /// Fails.
        case fail
    }

    /// The hold at a decision. `.discard`: a horizontal drag is the views' (recognize: the held touch is discarded), a vertical
    /// one the slider's (fail: it gets the touch). `.hold`: it waits for a recognizer to take the touch, whatever the direction.
    static func holdStep(_ decision: Decision, mode: Mode) -> Step {
        guard mode == .discard, decision != .undecided else { return .keep }
        return decision == .horizontal ? .recognize : .fail
    }

    /// The block at a decision: a horizontal drag is the slider's (recognize, stopping SwiftUI's recognizers), a vertical one
    /// is not (fail).
    static func blockStep(_ decision: Decision) -> Step {
        switch decision {
        case .undecided: return .keep
        case .horizontal: return .recognize
        case .vertical: return .fail
        }
    }

    /// From 26 a horizontal drag is the slider's: the ZTron views under the touch drop it (item 47's `controlClaimed`).
    static func viewsDrop(_ decision: Decision, mode: Mode) -> Bool {
        guard case .hold = mode else { return false }
        return decision == .horizontal
    }

    /// Another recognizer, as the shell classifies it from its `view`.
    enum Other: Equatable, Sendable {
        /// On the slider or a view inside it: the slider's own.
        case slider
        /// On a view that holds the slider and is neither a scroll view nor the window: SwiftUI's recognizer of the hosting view
        /// (with every gesture an app attached above, which `ZTronControlDrags.ancestorGestures` keeps running).
        case swiftUI
        case scrollView
        /// On the window: UIKit's gates and the library's window recognizers, these two included.
        case window
        case unrelated
    }

    /// `.hold` ends when the slider's own pan recognizes (the held touch then reaches the slider as it begins, as natively), or
    /// when SwiftUI's or a scroll view's recognizer takes the touch (the held touch is dropped). Nothing else ends a hold, and
    /// nothing ends `.discard` but its own decision, the interval or the touch's end.
    static func holdEnds(by other: Other, mode: Mode) -> Bool {
        guard case .hold = mode else { return false }
        return other == .slider || other == .swiftUI || other == .scrollView
    }

    /// The block stops SwiftUI's recognizers of the slider's ancestors only.
    static func blockStops(_ other: Other) -> Bool { other == .swiftUI }
}
