#if canImport(UIKit) && os(iOS)
import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

// SPIKE (item 47, option B; WIP branch, not for main): below 26, a window recognizer for a touch whose hit view is a
// UISlider / UISwitch inside the anchor's bounds (the ZTron viewport). `-ZTronClaim down` recognizes at touch-down;
// `-ZTronClaim move` waits for 4 pt of travel and recognizes only for a horizontal-dominant move in a view that cannot
// scroll horizontally; `-ZTronClaim off` builds nothing. While recognized it prevents the page's pan and SwiftUI's gestures;
// the control keeps its touches (cancelsTouchesInView = false). NSLog lines "ZTRONCLAIM" are measurement only.
enum ControlClaimSpikeMode: String {
    case off, down, move
    static let current: ControlClaimSpikeMode = {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-ZTronClaim"), i + 1 < a.count, let m = ControlClaimSpikeMode(rawValue: a[i + 1]) { return m }
        return .down
    }()
    /// `-ZTronClaimScope uiscroll`: prevent only recognizers on a `UIScrollView` that cannot scroll horizontally (content
    /// wider than its bounds, or bouncing horizontally); default `all` keeps UIKit's default (prevent every recognizer).
    static let onlyVerticalScrollViews: Bool = {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-ZTronClaimScope"), i + 1 < a.count { return a[i + 1] == "uiscroll" }
        return false
    }()
    /// `-ZTronClaimWait`: a vertical-only scroll view's own `panGestureRecognizer` waits for the claim to fail
    /// (`shouldBeRequiredToFail(by:)`), so a fast first sample cannot let the page's pan begin before the decision.
    static let waits = ProcessInfo.processInfo.arguments.contains("-ZTronClaimWait")
    /// `-ZTronClaimHostStop`: for a claimed switch, also prevent recognizers whose view is an ancestor of the anchor and is
    /// neither a `UIScrollView` nor the window (SwiftUI's own recognizer on the hosting view, 17.5 fast flick).
    static let hostStop = ProcessInfo.processInfo.arguments.contains("-ZTronClaimHostStop")
}

final class ControlClaimRecognizer: UIGestureRecognizer, UIGestureRecognizerDelegate {
    weak var anchor: UIView?
    var canScrollX = false
    private var start: CGPoint?
    private weak var control: UIControl?
    private var moves = 0
    /// Diag: the states of every recognizer that receives this touch, plus the control's tracking.
    private func dump(_ tag: String, _ t: UITouch?) {
        let rs = (t?.gestureRecognizers ?? []).map { r -> String in
            "\(type(of: r))@\(r.view.map { String(describing: type(of: $0)) } ?? "nil")=\(r.state.rawValue)" }
        NSLog("ZTRONCLAIM states %@ t=%.3f self=%d ctl=%@ tracking=%d on=%d: %@", tag, t?.timestamp ?? 0, state.rawValue,
              control.map { String(describing: type(of: $0)) } ?? "nil", control?.isTracking == true ? 1 : 0,
              (control as? UISwitch)?.isOn == true ? 1 : 0, rs.joined(separator: " "))
    }
    init(anchor: UIView) {
        self.anchor = anchor
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
        delegate = self
    }
    func install(on window: UIWindow?) {
        guard view !== window else { return }
        view?.removeGestureRecognizer(self)
        window?.addGestureRecognizer(self)
    }
    override func reset() { super.reset(); start = nil; moves = 0 }
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesBegan(touches, with: event)
        guard state == .possible, start == nil else { return }
        let t = touches.first
        let hit = t?.view
        let inViewport = t.map { tt in anchor.map { $0.bounds.contains(tt.location(in: $0)) } ?? false } ?? false
        // Spike: a UISwitch's hit view is a plain UIView inside it (measured 17.5 / 18.5), so look up to 4 superviews.
        var depth = -1
        var probe: UIView? = hit
        for d in 0..<5 {
            if probe is UISlider || probe is UISwitch { depth = d; break }
            probe = probe?.superview
        }
        let isControl = depth >= 0
        control = probe as? UIControl
        if inViewport, depth > 0 {
            NSLog("ZTRONCLAIM walk depth=%d cls=%@", depth, probe.map { String(describing: type(of: $0)) } ?? "nil")
        }
        if inViewport {
            NSLog("ZTRONCLAIM begin mode=%@ hit=%@ sup=%@ control=%d touches=%d", ControlClaimSpikeMode.current.rawValue,
                  hit.map { String(describing: type(of: $0)) } ?? "nil",
                  hit?.superview.map { String(describing: type(of: $0)) } ?? "nil", isControl ? 1 : 0, event.allTouches?.count ?? 0)
        }
        guard touches.count == 1, (event.allTouches?.count ?? 0) == 1, let t, isControl, inViewport else { state = .failed; return }
        if ControlClaimSpikeMode.current == .move { start = t.location(in: nil); return }
        NSLog("ZTRONCLAIM began (down)")
        state = .began
    }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesMoved(touches, with: event)
        if state == .possible, let start, let t = touches.first {
            let p = t.location(in: nil)
            let dx = p.x - start.x, dy = p.y - start.y
            guard dx * dx + dy * dy >= 16 else { return }
            let claim = abs(dx) > abs(dy) && !canScrollX
            NSLog("ZTRONCLAIM move dx=%.1f dy=%.1f claim=%d", dx, dy, claim ? 1 : 0)
            state = claim ? .began : .failed
            dump(claim ? "claim" : "fail", t)
            return
        }
        if state == .began || state == .changed { state = .changed; moves += 1; if moves <= 4 { dump("move\(moves)", touches.first) } }
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        dump("ended", touches.first)
        super.touchesEnded(touches, with: event); state = (state == .began || state == .changed) ? .ended : .failed
    }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        dump("cancelled", touches.first)
        super.touchesCancelled(touches, with: event); state = (state == .began || state == .changed) ? .cancelled : .failed
    }
    override func canBePrevented(by other: UIGestureRecognizer) -> Bool { false }
    override func shouldBeRequiredToFail(by other: UIGestureRecognizer) -> Bool {
        guard ControlClaimSpikeMode.waits, let sv = other.view as? UIScrollView, other === sv.panGestureRecognizer else { return false }
        let waits = !(sv.contentSize.width > sv.bounds.width + 0.5 || sv.alwaysBounceHorizontal)
        NSLog("ZTRONCLAIM waitFor %@ -> %d", String(describing: type(of: other)), waits ? 1 : 0)
        return waits
    }
    override func canPrevent(_ other: UIGestureRecognizer) -> Bool {
        var prevents = true
        if ControlClaimSpikeMode.onlyVerticalScrollViews {
            if let sv = other.view as? UIScrollView {
                prevents = !(sv.contentSize.width > sv.bounds.width + 0.5 || sv.alwaysBounceHorizontal)
            } else {
                prevents = false
            }
        }
        if ControlClaimSpikeMode.hostStop, control is UISwitch, let v = other.view, !(v is UIScrollView), !(v is UIWindow),
           let a = anchor, a.isDescendant(of: v) { prevents = true }
        NSLog("ZTRONCLAIM canPrevent %@ on %@ -> %d", String(describing: type(of: other)),
              other.view.map { String(describing: type(of: $0)) } ?? "nil", prevents ? 1 : 0)
        return prevents
    }
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { false }
}

final class ControlClaimAnchorView: UIView {
    lazy var recognizer = ControlClaimRecognizer(anchor: self)
    override func didMoveToWindow() { super.didMoveToWindow(); recognizer.install(on: window) }
}

struct ControlClaimAnchor: UIViewRepresentable {
    let canScrollX: Bool
    func makeUIView(context: Context) -> ControlClaimAnchorView {
        let v = ControlClaimAnchorView(); v.isUserInteractionEnabled = false; return v
    }
    func updateUIView(_ view: ControlClaimAnchorView, context: Context) { view.recognizer.canScrollX = canScrollX }
    static func dismantleUIView(_ view: ControlClaimAnchorView, coordinator: ()) { view.recognizer.install(on: nil) }
}

struct ControlClaimAttach: ViewModifier {
    let on: Bool
    let canScrollX: Bool
    @ViewBuilder func body(content: Content) -> some View {
        if on, ControlClaimSpikeMode.current != .off {
            content.background(ControlClaimAnchor(canScrollX: canScrollX).allowsHitTesting(false))
        } else {
            content
        }
    }
}
#endif
