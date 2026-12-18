#if canImport(UIKit) && os(iOS)
import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

// The slider route's UIKit shell (open items 128-130, D118 and D119; SPEC S2 amendments 2026-12-18; design
// docs/design/ITEM128-slider-route.md §5, §8). Every outermost `ZTronScrollView` on the SwiftUI path joins its window through a
// pure SwiftUI leaf (the window by SwiftUI's `undoManager`, D103's W1; the viewport's `.global` frame), and the window's first
// member installs two recognizers that receive only a touch that starts on an enabled `UISlider` in a member's viewport: the hold,
// which holds the slider's touch back as SwiftUI's `ScrollView` does, and the block, which from 26 keeps SwiftUI's recognizers out
// of a drag that the slider's own recognizers took. The rules live in `SliderRouteCore`; this file reads public UIKit values,
// forwards them and sets the recognizers' states. Nothing runs per frame but the leaf's store while the viewport moves in its window.

/// The view the route asks and tells: the claim's owner (the x walk, the drop) and the y walk (open item 130, D119).
@MainActor protocol SliderRouteOwner: ControlClaimOwner {
    /// Whether the view, or a `ZTronScrollView` nested in it, scrolls vertically under a viewport point: then a mostly vertical
    /// drag from a slider without a pan of its own is a scroll view's, as natively below 26. Read once, at a touch-down.
    func scrollsVertically(under local: CGPoint) -> Bool
}

extension PanCoordinator: SliderRouteOwner {}

/// One outermost view: its viewport frame in window space, its window and the owner the route asks and tells.
@MainActor final class SliderRouteMember: ObservableObject {
    let finder = ViewWindowFinder()
    /// The view's coordinator: the axis walks (`scrollsHorizontally(under:)`, `scrollsVertically(under:)`) and the drop
    /// (`controlClaimed` / `controlClaimEnded`).
    private(set) weak var owner: (any SliderRouteOwner)?
    /// The viewport's frame in SwiftUI's `.global` space (window space, D102's S1): the leaf's last report.
    private(set) var frame: CGRect = .zero
    /// `ZTronControlDrags.control` (the default): a drag that a slider's own recognizers took stops SwiftUI's recognizers.
    private(set) var blocks = true
    /// The view is on the SwiftUI path: neither D60's UIKit pan nor D87's sheet proxy carries its drags.
    private(set) var active = false
    /// The window whose recognizers this view feeds.
    private(set) weak var window: UIWindow?
    private var appeared = false
    private var checkPending = false

    init() {
        finder.onRecheck = { [weak self] in self?.scheduleCheck() }
    }

    /// The host's inputs, out of SwiftUI's update (`onAppear`, `onChange`). Leaving the SwiftUI path leaves the window.
    func update(owner: any SliderRouteOwner, active: Bool, blocks: Bool) {
        self.owner = owner
        self.blocks = blocks
        guard active != self.active else { return }
        self.active = active
        if active { scheduleCheck() } else { leave() }
    }

    func appear(identity: UndoManager?) {
        finder.identity = identity
        appeared = true
        scheduleCheck()
    }

    func disappear() {
        appeared = false
        leave()
    }

    /// The leaf's `undoManager` changed: a sheet's root content gets it one update late, a view moved to another window reads that
    /// window's. Placed or not, the view checks again.
    func noteIdentity(_ identity: UndoManager?) {
        finder.identity = identity
        if appeared { scheduleCheck() }
    }

    /// The leaf's report, in each frame in which the viewport moves in its window: one store.
    func note(_ frame: CGRect) { self.frame = frame }

    /// The touch's window point in viewport space, and whether it lies in the viewport.
    func locate(_ windowPoint: CGPoint) -> (local: CGPoint, inViewport: Bool) {
        ControlClaimCore.locate(windowPoint: windowPoint, frame: frame)
    }

    /// Out of SwiftUI's update, as the probe's and the claim's routes.
    private func scheduleCheck() {
        guard !checkPending else { return }
        checkPending = true
        RunLoop.main.perform(inModes: [.common]) { [weak self] in MainActor.assumeIsolated { self?.check() } }
    }

    /// One window found: the view joins it. Several, which the leaf cannot tell apart: no route (the touch reaches the slider at
    /// once, as without it). None yet: wait for the next appearance, identity report or the finder's recheck.
    func check() {
        checkPending = false
        guard appeared, active else { return }
        switch ControlClaimCore.probePlacement(finder.placement()) {
        case .wait: break
        case .anchor: leave()
        case let .windows(windows): place(windows[0])
        }
    }

    private func place(_ window: UIWindow) {
        guard window !== self.window else { return }
        self.window = window
        SliderRouteRegistry.join(self, window)
    }

    private func leave() {
        window = nil
        SliderRouteRegistry.leave(self)
    }
}

/// One touch on a slider, shared by the window's two recognizers: its mode, read once at touch-down, and its decision at 4 pt.
@MainActor final class SliderRouteSequence {
    private(set) weak var touch: UITouch?
    let mode: SliderRouteCore.Mode
    private(set) weak var member: SliderRouteMember?
    private(set) weak var slider: UISlider?
    /// Where the touch went down, in window and viewport coordinates.
    let start: CGPoint
    let local: CGPoint
    private(set) var decision = SliderRouteCore.Decision.undecided
    /// From 26, read at the decision: the slider's own recognizers took the touch (a touch on the thumb, item 130).
    private(set) var sliderTakes = false
    /// Another finger went down while this touch was routed (a pinch, a two-finger drag): the gesture is the views', so nothing
    /// is the slider's from then on (no drop, no block).
    private(set) var otherFinger = false
    /// The views under the touch drop this sequence (`controlClaimed`); its end tells them (`controlClaimEnded`).
    private(set) var dropped = false

    init(touch: UITouch, mode: SliderRouteCore.Mode, member: SliderRouteMember?, slider: UISlider?, start: CGPoint,
         local: CGPoint) {
        self.touch = touch
        self.mode = mode
        self.member = member
        self.slider = slider
        self.start = start
        self.local = local
    }

    /// The decision at `windowPoint`, taken once at 4 pt of travel. From 26 it reads whether the slider's own recognizers took
    /// the touch (one has begun), and if they did the views drop the sequence, whatever its direction. Below 26 the views drop
    /// a drag along an axis they do not scroll.
    func decide(at windowPoint: CGPoint) -> SliderRouteCore.Decision {
        guard decision == .undecided else { return decision }
        decision = SliderRouteCore.decide(dx: windowPoint.x - start.x, dy: windowPoint.y - start.y)
        guard decision != .undecided else { return decision }
        if case .hold = mode {
            let began = slider?.gestureRecognizers?.map { $0.state == .began || $0.state == .changed } ?? []
            sliderTakes = SliderRouteCore.sliderTakes(ownBegan: began)
        }
        if SliderRouteCore.viewsDrop(decision, mode: mode, sliderTakes: sliderTakes, otherFinger: otherFinger) { yieldToSlider() }
        return decision
    }

    /// The hold's interval ran out undecided: the touch reaches the slider and stays its.
    func intervalElapsed() {
        if SliderRouteCore.viewsDropAtTheInterval(mode, otherFinger: otherFinger) { yieldToSlider() }
    }

    /// A recognizer that holds this sequence was asked about `other`, a touch that went down after it.
    func noteFinger(_ other: UITouch) {
        if other !== touch { otherFinger = true }
    }

    /// The drag is the slider's: the views under the touch drop the sequence, once.
    private func yieldToSlider() {
        guard !dropped else { return }
        dropped = true
        member?.owner?.controlClaimed(under: local)
        sliderRouteCount("slider.drop")
    }

    /// The touch is over (the block's reset, at the touch's end): a drop is undone once.
    func end() {
        guard dropped else { return }
        dropped = false
        member?.owner?.controlClaimEnded()
    }

    /// How `other` relates to the slider under the touch.
    func classify(_ other: UIGestureRecognizer) -> SliderRouteCore.Other {
        guard let view = other.view, let slider else { return .unrelated }
        if view === slider || view.isDescendant(of: slider) { return .slider }
        if view is UIWindow { return .window }
        if view is UIScrollView { return .scrollView }
        return slider.isDescendant(of: view) ? .swiftUI : .unrelated
    }
}

@MainActor
enum SliderRouteRegistry {
    private final class Member {
        weak var value: SliderRouteMember?
        let order: Int
        init(_ value: SliderRouteMember, order: Int) {
            self.value = value
            self.order = order
        }
    }

    /// One window: its members and its two recognizers.
    @MainActor final class Entry {
        weak var window: UIWindow?
        private var members: [Member] = []
        private var joins = 0
        private(set) lazy var hold = SliderHoldRecognizer(entry: self)
        private(set) lazy var block = SliderBlockRecognizer(entry: self)
        /// The last touch's sequence: the second recognizer that asks about the same touch reads the same one.
        private var current: SliderRouteSequence?

        init(_ window: UIWindow) { self.window = window }

        var live: [SliderRouteMember] { members.compactMap(\.value) }
        var isEmpty: Bool { live.isEmpty }

        func add(_ member: SliderRouteMember) {
            joins += 1
            members.append(Member(member, order: joins))
        }

        func remove(_ member: SliderRouteMember) {
            members.removeAll { $0.value == nil || $0.value === member }
        }

        /// The member whose viewport holds `windowPoint`: the smallest, the latest joined on a tie (a view shown above another).
        func member(at windowPoint: CGPoint) -> SliderRouteMember? {
            var best: (member: SliderRouteMember, key: (CGFloat, Int))?
            for entry in members {
                guard let m = entry.value, m.frame.contains(windowPoint) else { continue }
                let key = (m.frame.width * m.frame.height, -entry.order)
                if let best, best.key < key { continue }
                best = (m, key)
            }
            return best?.member
        }

        /// The touch's sequence, made at the first recognizer's ask.
        func sequence(for touch: UITouch) -> SliderRouteSequence {
            if let current, current.touch === touch { return current }
            let point = touch.location(in: nil)
            let slider = Self.slider(at: touch.view)
            let kind = slider.map { $0.gestureRecognizers?.isEmpty == false ? SliderRouteCore.Slider.ownPan : .tracksTouches }
            let member = kind == nil ? nil : self.member(at: point)
            let located = member?.locate(point)
            let local = located?.local ?? .zero
            // The axis walks only where they decide (`.tracksTouches`), once per touch.
            let walks = kind == .tracksTouches ? member?.owner : nil
            let scrollsX = walks?.scrollsHorizontally(under: local) == true
            let scrollsY = walks?.scrollsVertically(under: local) == true
            let mode = SliderRouteCore.mode(inViewport: located?.inViewport == true, slider: kind, scrollsX: scrollsX,
                                            scrollsY: scrollsY, blocks: member?.blocks ?? true)
            let sequence = SliderRouteSequence(touch: touch, mode: mode, member: member, slider: slider, start: point, local: local)
            current = sequence
            #if DEBUG
            switch mode {
            case .off: break
            case .discard: ZTronRenderCounters.increment("slider.discard")
            case .hold: ZTronRenderCounters.increment("slider.hold")
            }
            #endif
            return sequence
        }

        /// An enabled `UISlider` on the walk from the hit view up (the hit view and its first four superviews; `is` checks and
        /// the public `isEnabled`, as the control claim's walk).
        static func slider(at hit: UIView?) -> UISlider? {
            var view = hit
            for _ in 0..<SliderRouteCore.walkLength {
                guard let v = view else { return nil }
                if let slider = v as? UISlider { return slider.isEnabled ? slider : nil }
                view = v.superview
            }
            return nil
        }

        func install(on window: UIWindow?) {
            hold.install(on: window)
            block.install(on: window)
        }
    }

    private static var entries: [Entry] = []

    /// `member` feeds `window`'s recognizers, which the window's first member installs. A member of another window moves.
    static func join(_ member: SliderRouteMember, _ window: UIWindow) {
        guard !members(on: window).contains(where: { $0 === member }) else { return }
        leave(member)
        let entry = entries.first { $0.window === window } ?? install(on: window)
        entry.add(member)
        sliderRouteCount("slider.route.join")
    }

    /// `member` feeds no window. A window whose last live member left loses its recognizers.
    static func leave(_ member: SliderRouteMember) {
        for entry in entries { entry.remove(member) }
        for entry in entries where entry.isEmpty { entry.install(on: nil) }
        entries.removeAll { $0.isEmpty }
    }

    /// The live members of `window`'s recognizers (none: no recognizers).
    static func members(on window: UIWindow) -> [SliderRouteMember] {
        entries.first { $0.window === window }?.live ?? []
    }

    /// `window`'s entry, if it has one (the tests read its recognizers).
    static func entry(on window: UIWindow) -> Entry? { entries.first { $0.window === window } }

    /// The unit tests' clean slate: every recognizer uninstalled.
    static func reset() {
        for entry in entries { entry.install(on: nil) }
        entries = []
    }

    /// The hold's interval: `SliderRouteCore.holdInterval`; the unit tests shorten it.
    static var holdInterval = SliderRouteCore.holdInterval

    private static func install(on window: UIWindow) -> Entry {
        let entry = Entry(window)
        entry.install(on: window)
        entries.append(entry)
        return entry
    }
}

/// Holds the touch of a slider in a member's viewport back (`delaysTouchesBegan`), as SwiftUI's `ScrollView` does. Below 26
/// (`.discard`) it recognizes at 4 pt along an axis the views scroll, so the held touch is discarded and the views' pan takes the
/// drag unopposed; 4 pt along the other axis, 150 ms or the touch's end fail it and the slider gets the touch. From 26 (`.hold`)
/// it never recognizes: the slider's own pan, SwiftUI's or a scroll view's recognizer ends it when it recognizes (the held touch
/// then reaches the slider as its pan begins, or is dropped), else 150 ms or the touch's end. After 150 ms the touch stays the
/// slider's, so the views drop the drag (UIScrollView never takes a touch back from a control). It prevents nothing.
final class SliderHoldRecognizer: UIGestureRecognizer, UIGestureRecognizerDelegate {
    private(set) weak var entry: SliderRouteRegistry.Entry?
    /// This recognizer's sequence; nil between sequences.
    private(set) var sequence: SliderRouteSequence?
    private var timer: Timer?
    /// The hold set its own final state (`finish`); UIKit 26+ ignores a state a unit test scripts, so the interval reads this
    /// beside `state`, which also catches a hold that another recognizer prevented.
    private(set) var finished = false

    init(entry: SliderRouteRegistry.Entry) {
        self.entry = entry
        super.init(target: nil, action: nil)
        cancelsTouchesInView = true
        delaysTouchesBegan = true
        delaysTouchesEnded = false
        delegate = self
    }

    /// A move or a removal mid-touch (the view left) ends the routed touch whether or not UIKit resets the recognizer then: the
    /// views it marked take drags again (the claim's rule).
    func install(on window: UIWindow?) {
        guard view !== window else { return }
        timer?.invalidate()
        timer = nil
        finished = false
        sequence?.end()
        sequence = nil
        view?.removeGestureRecognizer(self)
        window?.addGestureRecognizer(self)
    }

    /// Only a touch that starts on a slider in a member's viewport, in a mode: every other touch never meets this recognizer. A
    /// finger that goes down while a touch is held is never received; the sequence notes it.
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if let sequence {
            sequence.noteFinger(touch)
            return false
        }
        guard let next = entry?.sequence(for: touch), next.mode != .off else { return false }
        sequence = next
        return true
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesBegan(touches, with: event)
        guard state == .possible, timer == nil else { return }
        // Two fingers at once: the views' (a pinch), never held.
        guard SliderRouteCore.tracks(eventTouches: event.allTouches?.count) else { return finish(.failed) }
        let timer = Timer(timeInterval: SliderRouteRegistry.holdInterval, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.intervalElapsed() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    /// UIScrollView's delay is over: the touch reaches the slider, and the views drop the drag.
    func intervalElapsed() {
        guard !finished, state == .possible else { return }
        sequence?.intervalElapsed()
        finish(.failed)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesMoved(touches, with: event)
        guard state == .possible, let sequence, let touch = touches.first else { return }
        switch SliderRouteCore.holdStep(sequence.decide(at: touch.location(in: nil)), mode: sequence.mode) {
        case .keep: break
        case .recognize: finish(.ended)
        case .fail: finish(.failed)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesEnded(touches, with: event)
        if state == .possible { finish(.failed) }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesCancelled(touches, with: event)
        if state == .possible { finish(.failed) }
    }

    private func finish(_ next: UIGestureRecognizer.State) {
        timer?.invalidate()
        timer = nil
        finished = true
        state = next
    }

    override func reset() {
        super.reset()
        timer?.invalidate()
        timer = nil
        finished = false
        sequence = nil
    }

    override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let sequence else { return false }
        return SliderRouteCore.holdEnds(by: sequence.classify(preventingGestureRecognizer), mode: sequence.mode)
    }

    override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool { false }

    /// Simultaneous with every recognizer that does not end the hold, so only those can.
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        !canBePrevented(by: otherGestureRecognizer)
    }
}

/// Receives every touch the hold receives and holds it until the touch's end: UIKit resets a recognizer that ends or fails at
/// once, mid-touch, so the block's reset is what ends the views' drop (`SliderRouteSequence.end()`). From 26, with
/// `ZTronControlDrags.control`, a drag that starts on a slider with a pan of its own, and that its own recognizers took (a touch on
/// the thumb), is the slider's in any direction: the block begins at 4 pt (a continuous recognizer, cancelling and delaying
/// nothing) and stops SwiftUI's recognizers of the slider's ancestors (the hosting view's), so the ZTron views never see the drag
/// and the slider's pan runs alone, as in SwiftUI's `ScrollView`. It ends with the touch. Any other drag leaves it possible until
/// the touch's end, where it fails, preventing nothing. It cannot be prevented.
final class SliderBlockRecognizer: UIGestureRecognizer, UIGestureRecognizerDelegate {
    /// The block's own phase. `state` follows it; the rules read it, because UIKit 26+ ignores a state a unit test scripts.
    enum Phase: Equatable { case possible, blocking, over }

    private(set) weak var entry: SliderRouteRegistry.Entry?
    private(set) var sequence: SliderRouteSequence?
    private(set) var phase = Phase.possible

    init(entry: SliderRouteRegistry.Entry) {
        self.entry = entry
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
        delegate = self
    }

    /// A move or a removal mid-touch ends the routed touch, as the hold's.
    func install(on window: UIWindow?) {
        guard view !== window else { return }
        phase = .possible
        sequence?.end()
        sequence = nil
        view?.removeGestureRecognizer(self)
        window?.addGestureRecognizer(self)
    }

    /// The touches the hold receives; another finger while one is routed is noted, never received.
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if let sequence {
            sequence.noteFinger(touch)
            return false
        }
        guard let next = entry?.sequence(for: touch), next.mode != .off else { return false }
        sequence = next
        return true
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesBegan(touches, with: event)
        if phase == .possible, !SliderRouteCore.tracks(eventTouches: event.allTouches?.count) {
            phase = .over
            state = .failed
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesMoved(touches, with: event)
        guard let sequence, let touch = touches.first else { return }
        switch phase {
        case .possible:
            let decision = sequence.decide(at: touch.location(in: nil))
            guard SliderRouteCore.blockBegins(decision, mode: sequence.mode, sliderTakes: sequence.sliderTakes,
                                              otherFinger: sequence.otherFinger) else { return }
            #if DEBUG
            ZTronRenderCounters.increment("slider.block")
            #endif
            phase = .blocking
            state = .began
        case .blocking:
            state = .changed
        case .over:
            break
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesEnded(touches, with: event)
        finish(cancelled: false)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesCancelled(touches, with: event)
        finish(cancelled: true)
    }

    /// The touch's end: a block ends (or is cancelled with the touch), a block that never began fails.
    private func finish(cancelled: Bool) {
        switch phase {
        case .possible: state = .failed
        case .blocking: state = cancelled ? .cancelled : .ended
        case .over: return
        }
        phase = .over
    }

    override func reset() {
        super.reset()
        phase = .possible
        sequence?.end()
        sequence = nil
    }

    override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let sequence else { return false }
        return SliderRouteCore.blockStops(sequence.classify(preventedGestureRecognizer), mode: sequence.mode)
    }

    override func canBePrevented(by preventingGestureRecognizer: UIGestureRecognizer) -> Bool { false }

    /// Not simultaneous with the recognizers it stops, so it can.
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        !canPrevent(otherGestureRecognizer)
    }
}

/// The route's leaf from iOS 16: pure SwiftUI, it reads the viewport's frame and SwiftUI's `undoManager` only.
@available(iOS 16.0, *)
struct SliderRouteLeaf: View {
    /// Owned by `SliderRouteHost`; the leaf never observes it.
    let member: SliderRouteMember
    @Environment(\.undoManager) private var undoManager

    var body: some View {
        Color.clear
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { member.note($0) }
            .onAppear { member.appear(identity: undoManager) }
            .onDisappear { member.disappear() }
            .onChangeCompat(of: ViewWindowIdentity(undoManager)) { member.noteIdentity($0.manager) }
    }
}

/// The route's leaf with a preference reader: iOS 15 and `-ZTronForceAllFallbacks` (`ZTronCapability.geometryChange` off).
struct SliderRouteFrameLeaf: View {
    let member: SliderRouteMember
    @Environment(\.undoManager) private var undoManager

    var body: some View {
        Color.clear
            .background(GeometryReader { proxy in
                Color.clear.preference(key: SliderRouteFrameKey.self, value: proxy.frame(in: .global))
            })
            .onPreferenceChange(SliderRouteFrameKey.self) { frame in
                MainActor.assumeIsolated { member.note(frame) }
            }
            .onAppear { member.appear(identity: undoManager) }
            .onDisappear { member.disappear() }
            .onChangeCompat(of: ViewWindowIdentity(undoManager)) { member.noteIdentity($0.manager) }
    }
}

struct SliderRouteFrameKey: PreferenceKey {
    static var defaultValue: CGRect { .zero }
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) { value = nextValue() }
}

/// The host of one outermost view's member: the leaf the caller picks (`SliderRouteBackground`, outside this directory), and the
/// member's inputs. The inputs change only the member, never the structure.
struct SliderRouteHost<Leaf: View>: View {
    @StateObject private var member: SliderRouteMember
    let owner: PanCoordinator
    let active: Bool
    let blocks: Bool
    let leaf: (SliderRouteMember) -> Leaf

    init(owner: PanCoordinator, active: Bool, blocks: Bool, leaf: @escaping (SliderRouteMember) -> Leaf) {
        _member = StateObject(wrappedValue: SliderRouteMember())
        self.owner = owner
        self.active = active
        self.blocks = blocks
        self.leaf = leaf
    }

    var body: some View {
        leaf(member)
            .onAppear { member.update(owner: owner, active: active, blocks: blocks) }
            .onChangeCompat(of: SliderRouteInputs(active: active, blocks: blocks)) {
                member.update(owner: owner, active: $0.active, blocks: $0.blocks)
            }
    }
}

struct SliderRouteInputs: Equatable {
    let active: Bool
    let blocks: Bool
}

@MainActor private func sliderRouteCount(_ key: String) {
    #if DEBUG
    ZTronRenderCounters.increment(key)
    #endif
}
#endif
