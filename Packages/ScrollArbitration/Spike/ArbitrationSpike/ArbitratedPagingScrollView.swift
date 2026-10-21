import UIKit
import ScrollArbitration

/// Paging scroll view whose pan asks the page arbiters who owns a drag (SPEC "Spike", MC-contract section 5).
final class ArbitratedPagingScrollView: UIScrollView, UIGestureRecognizerDelegate {
    var pageViews: [UIView] = []
    var arbiters: [ReferenceScrollArbiter] = []
    let recorder: SequenceRecorder
    var pageIndex: () -> Int = { 0 }

    private var activeTouches = 0
    private var activePage: Int?
    private var touchDownPoint: CGPoint = .zero  // in the page's hosting view
    private var seenOthers: [(recognizer: WeakRecognizer, className: String)] = []
    private var pollTimer: Timer?

    init(recorder: SequenceRecorder) {
        self.recorder = recorder
        super.init(frame: .zero)
        panGestureRecognizer.addTarget(self, action: #selector(panChanged(_:)))
        installObserver()
    }

    required init?(coder: NSCoder) { fatalError() }

    private final class WeakRecognizer { weak var value: UIGestureRecognizer?; init(_ v: UIGestureRecognizer) { value = v } }

    private func page(containing point: CGPoint) -> Int? {
        pageViews.firstIndex { $0.frame.contains(point) }
    }

    // MARK: touches

    /// SwiftUI hosting views swallow `touchesBegan` before it reaches the scroll view (measured: the subclass
    /// override is never called), so the touch hooks run from a never-recognizing observer recognizer.
    private final class TouchObserver: UIGestureRecognizer, UIGestureRecognizerDelegate {
        var began: ((Set<UITouch>) -> Void)?
        var finished: ((Int) -> Void)?
        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) { began?(touches) }
        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) { finished?(touches.count) }
        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { finished?(touches.count) }
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith o: UIGestureRecognizer) -> Bool { true }
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldBeRequiredToFailBy o: UIGestureRecognizer) -> Bool { false }
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRequireFailureOf o: UIGestureRecognizer) -> Bool { false }
    }
    private let observer = TouchObserver()

    private func installObserver() {
        observer.cancelsTouchesInView = false
        observer.delaysTouchesBegan = false
        observer.delaysTouchesEnded = false
        observer.delegate = observer
        observer.began = { [weak self] t in self?.touchDown(t) }
        observer.finished = { [weak self] n in self?.touchesFinished(n) }
        addGestureRecognizer(observer)
    }

    private func touchDown(_ touches: Set<UITouch>) {
        let moving = isDecelerating
        if activeTouches == 0, let first = touches.first, let p = page(containing: first.location(in: self)) {
            activePage = p
            let arbiter = arbiters[p]
            arbiter.isContainerMoving = moving
            touchDownPoint = first.location(in: pageViews[p])
            recorder.begin(page: p, uikitPoint: touchDownPoint, pageIndex: pageIndex())
            arbiter.beginSequence()
            startPolling()
        }
        activeTouches += touches.count
    }

    private func touchesFinished(_ count: Int) {
        activeTouches = max(0, activeTouches - count)
        guard activeTouches == 0, let p = activePage else { return }
        pollForeign()
        recorder.mutate { r in
            if !r.panStates.contains("began"), r.panStates.last != "failed" { r.panStates.append("failed") }
            r.open = false
        }
        arbiters[p].endSequence()
        activePage = nil
        // Keep polling briefly for deceleration, then stop.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self, self.activePage == nil else { return }
            self.pollTimer?.invalidate(); self.pollTimer = nil
        }
    }

    // MARK: arbitration

    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard gestureRecognizer === panGestureRecognizer else { return super.gestureRecognizerShouldBegin(gestureRecognizer) }
        let pan = panGestureRecognizer
        guard let p = page(containing: pan.location(in: self)) else { return super.gestureRecognizerShouldBegin(gestureRecognizer) }
        let t = pan.translation(in: pageViews[p])
        let owner = arbiters[p].containerOwner(ofDragFrom: touchDownPoint, translation: CGSize(width: t.x, height: t.y),
                                               touchCount: pan.numberOfTouches)
        let result = owner == .container && super.gestureRecognizerShouldBegin(gestureRecognizer)
        recorder.mutate { $0.shouldBegin.append(owner == .container ? (result ? "container-yes" : "container-superNo") : "participant-no") }
        return result
    }

    /// iOS ≤ 17 container-side rule for spike Q3 (MC-contract section 6 note E). The page's SwiftUI gestures run
    /// on recognizers inside its hosting view and carry no name below 18; once one recognizes, a pan that refuses
    /// simultaneity fails by exclusion before `gestureRecognizerShouldBegin` can ask the arbiter. `-q3Rule`:
    /// `off` = refuse (the original spike), `descendant` = recognize simultaneously with any recognizer inside the
    /// page the touch started in, `cancel` (default) = `descendant` plus cancelling those recognizers (public
    /// `isEnabled` toggle) when the pan begins, so the page's gestures stop once the container owns. `descendant`
    /// alone lets a container-owned drag from a Button fire it on lift (17.5 run, note E).
    enum Q3Rule: String { case off, descendant, cancel }
    static let q3Rule: Q3Rule = {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-q3Rule"), i + 1 < args.count else { return .cancel }
        return Q3Rule(rawValue: args[i + 1]) ?? .cancel
    }()

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        if !seenOthers.contains(where: { $0.recognizer.value === other }) {
            seenOthers.append((WeakRecognizer(other), String(describing: type(of: other))))
        }
        if #available(iOS 18, *) { return other.name == scrollArbitrationGestureName }
        // The observer may see touchesBegan after a page recognizer began, so fall back to the pan's location.
        guard Self.q3Rule != .off, let view = other.view,
              let p = activePage ?? page(containing: gestureRecognizer.location(in: self)) else { return false }
        let inPage = view.isDescendant(of: pageViews[p])
        if inPage { recorder.mutate { $0.simultaneousInPage += 1 } }
        return inPage
    }

    /// `cancel` rule: once the paging pan began, cancel every enabled recognizer inside the touched page
    /// (toggling `isEnabled` resets it; public API, no class checks).
    private func cancelPageRecognizers() {
        guard Self.q3Rule == .cancel, let p = activePage else { return }
        if #available(iOS 18, *) { return }
        var cancelled = 0
        func scan(_ view: UIView) {
            for g in view.gestureRecognizers ?? [] where g.isEnabled {
                g.isEnabled = false; g.isEnabled = true; cancelled += 1
            }
            view.subviews.forEach(scan)
        }
        scan(pageViews[p])
        recorder.mutate { $0.cancelledInPage = cancelled }
    }

    // MARK: recording

    @objc private func panChanged(_ pan: UIPanGestureRecognizer) {
        recorder.panState(Self.name(pan.state))
        if pan.state == .began { cancelPageRecognizers() }
        pollForeign()
    }

    static func name(_ s: UIGestureRecognizer.State) -> String {
        switch s {
        case .possible: "possible"
        case .began: "began"
        case .changed: "changed"
        case .ended: "ended"
        case .cancelled: "cancelled"
        case .failed: "failed"
        @unknown default: "unknown"
        }
    }

    private func startPolling() {
        pollTimer?.invalidate()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 0.02, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.pollForeign() }
        }
    }

    /// Any recognizer in the touched page (or seen by the simultaneity query) not named for arbitration that
    /// reached began/changed counts as foreign.
    private func pollForeign() {
        guard let p = activePage ?? page(containing: CGPoint(x: bounds.midX + contentOffset.x - bounds.minX, y: bounds.midY)) else { return }
        var names: Set<String> = []
        func scan(_ view: UIView) {
            for g in view.gestureRecognizers ?? [] where g !== panGestureRecognizer { consider(g, &names) }
            view.subviews.forEach(scan)
        }
        scan(pageViews[p])
        // The pager's own pan reaches seenOthers through the scroll view's other recognizers (it is their delegate).
        for o in seenOthers { if let g = o.recognizer.value, g !== panGestureRecognizer { consider(g, &names) } }
        if !names.isEmpty { recorder.mutate { $0.foreignNames.formUnion(names) } }
    }

    private func consider(_ g: UIGestureRecognizer, _ names: inout Set<String>) {
        guard g.state == .began || g.state == .changed, g.name != scrollArbitrationGestureName else { return }
        names.insert(String(describing: type(of: g)))
    }
}
