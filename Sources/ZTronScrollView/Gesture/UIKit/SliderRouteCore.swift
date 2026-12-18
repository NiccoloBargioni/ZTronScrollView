import Foundation

// Pure core of the slider route (open items 128-130, D118 and D119; design docs/design/ITEM128-slider-route.md §5, §8). No
// UIKit and no `#if`: `SliderRouteCoreTests` covers it on every OS. The shell (`SliderRoute.swift`) forwards public UIKit values
// to these rules and sets its recognizers' states.
//
// SwiftUI's `ScrollView` holds a touch back from the controls in its content for 150 ms (UIScrollView's delayed content touches);
// a `ZTronScrollView` holds nothing back, so a `UISlider` in it gets its touch at once. Measured (ITEM128-s1):
// - below 26 the slider, tracking, stops SwiftUI's one recognizer of the hosting view, so a pager never takes a horizontal drag that
//   starts on it (native: the pager takes it, the slider is never touched; item 128);
// - from 26 the slider's own pan begins after SwiftUI's pan: the pager takes the drag and the content gate cancels the slider
//   (native: the slider follows, the pager stays; item 128), and in any ZTron view the slider's pan cancels its touch tracking, so a
//   drag reports `onEditingChanged` at every value change (27.0) or an end before its begin (26.5) (native: one begin, one end;
//   item 129).
// - a drag that starts on the slider and moves along an axis the views scroll: below 26 the native scroll view takes it (its pan
//   begins while the touch is held), from 26 the slider's own pan does when the touch is on the thumb, in any direction, and the
//   scroll view does when it is on the bare track, where the slider's own recognizers do not begin (item 130).
// The route holds the slider's touch back as the native scroll view does; below 26 it discards it for a drag along an axis the
// views scroll, and from 26 it keeps the views and SwiftUI's recognizers out of a drag that the slider's own recognizers took.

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
        /// A slider without a pan of its own, where the ZTron views under the touch scroll along an axis: the slider's touch is
        /// held back, and a drag along an axis they scroll discards it, so the views' pan takes the drag unopposed (native, items
        /// 128 and 130 below 26); along the other axis the slider gets the touch.
        case discard(scrollsX: Bool, scrollsY: Bool)
        /// A slider with a pan of its own: its touch is held back until its pan takes it (then it tracks as natively, item 129),
        /// and a drag its own recognizers took (a touch on the thumb), in any direction, is the slider's: the views drop it, and
        /// with `blocks` SwiftUI's recognizers of the slider's ancestors are stopped (items 128 and 130 from 26). A drag they did
        /// not take (a touch on the bare track) stays the views'. `blocks` false is `ZTronControlDrags.ancestorGestures`.
        case hold(blocks: Bool)
    }

    /// The hit view and its first four superviews, as the control claim's walk (`ControlClaimCore.walkLength`).
    static let walkLength = ControlClaimCore.walkLength

    /// Touch-down: a touch in a member's viewport, on an enabled slider (the shell fails a sequence that starts with two
    /// fingers, `tracks(eventTouches:)`).
    static func mode(inViewport: Bool, slider: Slider?, scrollsX: Bool, scrollsY: Bool, blocks: Bool) -> Mode {
        guard inViewport, let slider else { return .off }
        if slider == .ownPan { return .hold(blocks: blocks) }
        return scrollsX || scrollsY ? .discard(scrollsX: scrollsX, scrollsY: scrollsY) : .off
    }

    /// A sequence the route holds starts with one finger: two at once are the views' (a pinch), and an event that lists no
    /// touches is not held either.
    static func tracks(eventTouches: Int?) -> Bool { eventTouches == 1 }

    /// UIScrollView's delay of content touches: a touch still undecided then reaches the slider.
    static let holdInterval: TimeInterval = 0.15

    /// A touch that reaches the slider at the interval stays the slider's, whatever the drag does next: UIScrollView never takes
    /// back a touch a control got (`touchesShouldCancel(in:)` is false for a `UIControl`). Measured on 17.5 / 18.5 / 26.5 / 27.0
    /// (ITEM130-s1): a 0.4 s press on the slider, thumb or bare track, then a drag: nothing scrolls, no pager pages. The views
    /// drop it, unless another finger went down meanwhile (`otherFinger`): a pinch or a two-finger drag is the views'.
    static func viewsDropAtTheInterval(_ mode: Mode, otherFinger: Bool) -> Bool { mode != .off && !otherFinger }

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

    /// The hold at a decision. `.discard`: a drag along an axis the views scroll is theirs (recognize: the held touch is
    /// discarded), along the other axis the slider's (fail: it gets the touch). `.hold`: it waits for a recognizer to take the
    /// touch, whatever the direction.
    static func holdStep(_ decision: Decision, mode: Mode) -> Step {
        guard case let .discard(scrollsX, scrollsY) = mode, decision != .undecided else { return .keep }
        return (decision == .horizontal ? scrollsX : scrollsY) ? .recognize : .fail
    }

    /// From 26, at the decision: whether the slider's own recognizers took the touch, from whether one of them has begun (its
    /// public `state` is `.began` or `.changed`). Measured on 26.5 and 27.0 (ITEM130-s1): a touch on the thumb begins the
    /// slider's own long-press recognizer at touch-down; on the bare track it fails at once, and the slider's pan, which receives
    /// every touch, has not begun at 4 pt either way.
    static func sliderTakes(ownBegan: [Bool]) -> Bool { ownBegan.contains(true) }

    /// The block begins at a decision with `.hold(blocks: true)` (`ZTronControlDrags.control`) when the slider's own recognizers
    /// took the touch, whatever the direction: the drag is the slider's, and SwiftUI's recognizers are stopped. Otherwise it stays
    /// possible until the touch's end: it holds every routed touch until then, because UIKit resets a recognizer that ends or
    /// fails at once, mid-touch, and the block's reset is what ends the views' drop.
    static func blockBegins(_ decision: Decision, mode: Mode, sliderTakes: Bool, otherFinger: Bool) -> Bool {
        guard decision != .undecided, mode == .hold(blocks: true), !otherFinger else { return false }
        return sliderTakes
    }

    /// A drag that is the slider's: the ZTron views under the touch drop it (item 47's `controlClaimed`). From 26, one its own
    /// recognizers took. Below 26, one along an axis the views do not scroll (the hold fails and the slider gets the touch):
    /// natively the scroll view's pan never begins, but on 17.5 SwiftUI's recognizer still delivers one sample before the
    /// tracking slider cancels it. Never once another finger went down (`otherFinger`): a multi-finger gesture is the views'.
    static func viewsDrop(_ decision: Decision, mode: Mode, sliderTakes: Bool, otherFinger: Bool) -> Bool {
        guard decision != .undecided, !otherFinger else { return false }
        switch mode {
        case .off: return false
        case .discard: return holdStep(decision, mode: mode) == .fail
        case .hold: return sliderTakes
        }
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

    /// The block stops SwiftUI's recognizers of the slider's ancestors only, and only where it blocks (`.hold(blocks: true)`).
    static func blockStops(_ other: Other, mode: Mode) -> Bool { mode == .hold(blocks: true) && other == .swiftUI }
}
