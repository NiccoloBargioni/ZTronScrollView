import SwiftUI
import ZTronScrollPhysics
import ZTronScrollView
#if canImport(UIKit)
import UIKit

// SHEET-s4 (docs/design/SHEET-parity.md). Demo only, never the library: the probes behind the options of D74's evaluation.
// (b) `SheetDetect`: what public UIKit sees from a view inside the content: the nearest view controller, its root's
//     presentation, the sheet presentation controller's detents and selection, `prefersScrollingExpandsWhenScrolledToEdge`
//     (`presentationContentInteraction`), `isModalInPresentation` (`interactiveDismissDisabled`).
// (c) `SheetPanProbe`: one `UIPanGestureRecognizer` that drives a ZTronScrollView whose own gestures are masked
//     (`ztronScrollYieldsToSheet(true)`); its `shouldBegin` replays the native sheet's decision from (b)'s reading.
// (d) `SheetProxyProbe`: a real `UIScrollView` (clear, no subviews) with the ZTron view's frame, content size and offset; its
//     pan is moved to an ancestor so it receives touches over the SwiftUI content, and its offset drives the ZTron view.
// Launch args: `-ZTronSheetOption maskTop|maskTopLarge|uikitPan|proxy` (SheetArgs), `-ZTronSheetUKRoute hosting|window|representable`,
// `-ZTronSheetUKRel none|requireFail|simultaneous`, `-ZTronSheetUKUp top|anywhere`, `-ZTronSheetProxyHost hosting|window|self`,
// `-ZTronSheetProxyRefresh`.

enum SheetProbeArgs {
    private static var args: [String] { ProcessInfo.processInfo.arguments }
    private static func value(_ flag: String) -> String? {
        guard let i = args.firstIndex(of: flag), i + 1 < args.count else { return nil }
        return args[i + 1]
    }
    /// (c) where the pan lives: the nearest view controller's view (default), the window, or SwiftUI's 18+ representable.
    static var ukRoute: String { value("-ZTronSheetUKRoute") ?? "hosting" }
    /// (c) relation to foreign pans on ancestors (the sheet's): `requireFail` makes them wait for this pan to fail.
    static var ukRel: String { value("-ZTronSheetUKRel") ?? "none" }
    /// (c) an upward drag expands a non-largest sheet only at the top (`top`) or wherever the content is (`anywhere`).
    static var ukUp: String { value("-ZTronSheetUKUp") ?? "top" }
    /// (d) where the proxy's pan lives.
    static var proxyHost: String { value("-ZTronSheetProxyHost") ?? "hosting" }
    /// (d) `-ZTronSheetProxyRefresh`: a refreshable list's proxy carries a (clear) `UIRefreshControl`, because the native sheet
    /// leaves a top-edge pull to a scroll view that has one (R1 / R2 on 27.0).
    static var proxyRefresh: Bool { ProcessInfo.processInfo.arguments.contains("-ZTronSheetProxyRefresh") }
    /// `-ZTronSheetPageInert plain|walk|lazy|transient|detents`: an inert representable in each native page (`SheetPageInert`).
    static var pageInert: String? { value("-ZTronSheetPageInert") }
}

/// The dynamic type's name up to its generic arguments (`_UIHostingView<…>` → `_UIHostingView`); readouts only.
func shortName(_ any: Any?) -> String {
    guard let any else { return "nil" }
    let full = String(describing: type(of: any)).replacingOccurrences(of: " ", with: "")
    return full.split(separator: "<").first.map(String.init) ?? full
}

func lastComponent(_ id: String?) -> String {
    guard let id else { return "nil" }
    return id.split(separator: ".").last.map(String.init) ?? id
}

// MARK: - (b) detection

@MainActor
enum SheetDetect {
    struct Reading {
        var inSheet = false
        var atLargest = true
        var expands = true
        var modal = false
        var summary = "det.vc=none"
    }

    /// The nearest view controller of `view` (responder chain).
    static func controller(of view: UIView) -> UIViewController? {
        var r: UIResponder? = view
        while let cur = r {
            if let vc = cur as? UIViewController { return vc }
            r = cur.next
        }
        return nil
    }

    /// The topmost parent of the nearest view controller (the presented root when the view is inside a presentation).
    static func root(of view: UIView) -> UIViewController? {
        guard var vc = controller(of: view) else { return nil }
        while let p = vc.parent { vc = p }
        return vc
    }

    static func read(_ view: UIView?) -> Reading {
        guard let view, let root = root(of: view) else { return Reading(summary: "det.vc=none") }
        var out = Reading()
        let presented = root.presentingViewController != nil
        let sheet: UISheetPresentationController? = presented
            ? (root.sheetPresentationController ?? root.popoverPresentationController?.adaptiveSheetPresentationController) : nil
        var s = "det.vc=\(shortName(controller(of: view))) det.root=\(shortName(root)) det.pres=\(presented ? 1 : 0)"
        s += " det.style=\(root.modalPresentationStyle.rawValue) det.pc=\(presented ? shortName(root.presentationController) : "-")"
        guard let sheet else {
            out.summary = s + " det.sheet=0"
            return out
        }
        out.inSheet = true
        out.expands = sheet.prefersScrollingExpandsWhenScrolledToEdge
        out.modal = root.isModalInPresentation
        // iOS 15: SwiftUI has no detents (`presentationDetents` is 16+), the sheet is always large. Ranked by identifier only:
        // `resolvedValue(in:)` with an app-made context aborts inside UIKit's medium resolver on 27.0 (doesNotRecognizeSelector,
        // it needs UIKit's private context), so a custom detent's height cannot be read from outside (`det.custom=1`).
        var ids: [String] = []
        var largest: String?
        var smallest: String?
        var custom = false
        if #available(iOS 16, *) {
            ids = sheet.detents.map { $0.identifier.rawValue }
            let rank: (UISheetPresentationController.Detent) -> Int = { d in
                switch d.identifier { case .large: return 2; case .medium: return 1; default: return 0 }
            }
            custom = sheet.detents.contains { rank($0) == 0 }
            largest = sheet.detents.max { rank($0) < rank($1) }?.identifier.rawValue
            smallest = sheet.detents.min { rank($0) < rank($1) }?.identifier.rawValue
        }
        let current = sheet.selectedDetentIdentifier?.rawValue ?? smallest
        out.atLargest = ids.count < 2 || current == largest
        s += " det.custom=\(custom ? 1 : 0)"
        let top = sheet.presentedView.map { Int($0.convert($0.bounds, to: nil).minY.rounded()) } ?? -1
        s += " det.sheet=1 det.sel=\(lastComponent(sheet.selectedDetentIdentifier?.rawValue)) det.dets=\(ids.map { lastComponent($0) }.joined(separator: ","))"
        s += " det.lg=\(lastComponent(largest)) det.atL=\(out.atLargest ? 1 : 0) det.exp=\(out.expands ? 1 : 0) det.modal=\(out.modal ? 1 : 0) det.top=\(top)"
        out.summary = s
        return out
    }
}

/// Zero-size background view: reads (b) on demand for the readout (`SheetProbe.detect`).
struct SheetDetectAnchor: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let v = DetectView()
        v.isUserInteractionEnabled = false
        return v
    }
    func updateUIView(_ view: UIView, context: Context) {}

    final class DetectView: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil else { return }
            SheetProbe.shared.detect = { [weak self] in SheetDetect.read(self).summary }
        }
        /// A dismissed sheet's rows keep the reading taken while it was still up (`det.gone=1`).
        override func willMove(toWindow newWindow: UIWindow?) {
            super.willMove(toWindow: newWindow)
            guard newWindow == nil, window != nil else { return }
            let last = SheetDetect.read(self).summary + " det.gone=1"
            SheetProbe.shared.detect = { last }
        }
    }
}

// MARK: - (c) a recognizing UIKit pan, the native sheet's decision replayed

@MainActor
final class SheetPanProbe: NSObject, UIGestureRecognizerDelegate {
    static let shared = SheetPanProbe()
    weak var state: ZTronScrollState?
    /// The ZTron view's frame (a zero-inset background view): the viewport filter and the coordinate space.
    weak var anchor: UIView?
    private var start: CGFloat = 0
    private(set) var began = 0, accepted = 0, declined = 0, ended = 0, cancelled = 0
    private var lastDecision = "-"
    private var asked: [String] = []
    private var filtered = 0

    func reset() { began = 0; accepted = 0; declined = 0; ended = 0; cancelled = 0; lastDecision = "-"; asked = []; filtered = 0 }

    var summary: String {
        "uk.b=\(began) uk.acc=\(accepted) uk.dec=\(declined) uk.last=\(lastDecision) uk.end=\(ended) uk.cx=\(cancelled) uk.filt=\(filtered) uk.rel=\(asked.prefix(8).joined(separator: ","))"
    }

    func configure(_ g: UIPanGestureRecognizer) {
        g.maximumNumberOfTouches = 1
        g.cancelsTouchesInView = true
        g.delegate = self
    }

    private var maxY: CGFloat {
        guard let state else { return 0 }
        let g = state.geometry
        return max(0, g.contentSize.height - g.containerSize.height)
    }

    /// UIKit-like rubber band beyond the edges (spike quality: the measurement is who moves, not the band's shape).
    private func band(_ raw: CGFloat) -> CGFloat {
        let d = max(1, state?.geometry.containerSize.height ?? 1)
        func f(_ x: CGFloat) -> CGFloat { (1 - 1 / (x * 0.55 / d + 1)) * d }
        if raw < 0 { return -f(-raw) }
        if raw > maxY { return maxY + f(raw - maxY) }
        return raw
    }

    func action(_ g: UIPanGestureRecognizer) {
        guard let state else { return }
        switch g.state {
        case .began:
            began += 1
            start = state.contentOffset.y
            fallthrough
        case .changed:
            let y = band(start - g.translation(in: g.view).y)
            state.setContentOffset(CGPoint(x: 0, y: y), animated: false)
        case .ended, .cancelled:
            if g.state == .ended { ended += 1 } else { cancelled += 1 }
            let y = state.contentOffset.y
            if y < 0 { state.setContentOffset(.zero, animated: true) } else if y > maxY { state.setContentOffset(CGPoint(x: 0, y: maxY), animated: true) }
        default: break
        }
    }

    private func decline(_ why: String) -> Bool {
        declined += 1
        lastDecision = why
        return false
    }

    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard let pan = g as? UIPanGestureRecognizer, let anchor, let state else { return false }
        let t = pan.translation(in: anchor), v = pan.velocity(in: anchor)
        let p = pan.location(in: anchor)
        guard anchor.bounds.contains(CGPoint(x: p.x - t.x, y: p.y - t.y)) else {
            filtered += 1
            return false
        }
        let d = hypot(t.x, t.y) >= 2 ? t : CGPoint(x: v.x, y: v.y)
        guard abs(d.y) > abs(d.x) else { return decline("h") }
        let det = SheetDetect.read(anchor)
        let atTop = state.contentOffset.y <= -state.adjustedContentInset.top + 0.5
        if d.y > 0, atTop, det.inSheet { return decline("topDown") }
        if d.y < 0, det.inSheet, det.expands, !det.atLargest, atTop || SheetProbeArgs.ukUp == "anywhere" { return decline("expand") }
        accepted += 1
        lastDecision = d.y > 0 ? "down" : "up"
        return true
    }

    private func note(_ o: UIGestureRecognizer, _ tag: String) {
        let k = "\(tag):\(shortName(o))@\(shortName(o.view))"
        if !asked.contains(k) { asked.append(k) }
    }

    /// A pan that is not ours and lives outside the hosting view (the window, the presentation's container): the sheet's.
    private func isForeignPan(_ o: UIGestureRecognizer) -> Bool {
        guard o is UIPanGestureRecognizer, !(o.view is UIScrollView), let ov = o.view, let anchor else { return false }
        guard let host = SheetDetect.controller(of: anchor)?.view else { return false }
        return !ov.isDescendant(of: host)
    }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith o: UIGestureRecognizer) -> Bool {
        note(o, "sim")
        return SheetProbeArgs.ukRel == "simultaneous" && isForeignPan(o)
    }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRequireFailureOf o: UIGestureRecognizer) -> Bool {
        note(o, "req")
        return false
    }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldBeRequiredToFailBy o: UIGestureRecognizer) -> Bool {
        note(o, "by")
        return SheetProbeArgs.ukRel == "requireFail" && isForeignPan(o)
    }
}

/// (c) installer: a zero-inset background view of the ZTron view; on the hosting / window routes it adds the pan to the
/// nearest view controller's view or to the window (a touch counts only when it starts inside this view).
struct SheetPanAnchor: UIViewRepresentable {
    let state: ZTronScrollState

    func makeUIView(context: Context) -> PanAnchorView {
        let v = PanAnchorView()
        v.isUserInteractionEnabled = false
        SheetPanProbe.shared.state = state
        SheetPanProbe.shared.anchor = v
        return v
    }

    func updateUIView(_ view: PanAnchorView, context: Context) {}

    static func dismantleUIView(_ view: PanAnchorView, coordinator: ()) {
        if let g = view.pan { g.view?.removeGestureRecognizer(g) }
    }

    final class PanAnchorView: UIView {
        var pan: UIPanGestureRecognizer?
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard let window, SheetProbeArgs.ukRoute != "representable" else { return }
            let target: UIView? = SheetProbeArgs.ukRoute == "window" ? window : SheetDetect.controller(of: self)?.view
            let g = pan ?? UIPanGestureRecognizer(target: self, action: #selector(fire(_:)))
            if pan == nil { SheetPanProbe.shared.configure(g); pan = g }
            if let target, g.view !== target { target.addGestureRecognizer(g) }
        }
        @objc func fire(_ g: UIPanGestureRecognizer) { SheetPanProbe.shared.action(g) }
    }
}

@available(iOS 18, *)
struct SheetPanRepresentable: UIGestureRecognizerRepresentable {
    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let g = UIPanGestureRecognizer()
        SheetPanProbe.shared.configure(g)
        return g
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        SheetPanProbe.shared.action(recognizer)
    }
}

// MARK: - (d) a real UIScrollView as the gesture source

/// Clear, no subviews, no indicators: only its pan and its offset matter. A touch counts only when it starts inside it.
final class SheetProxyScrollView: UIScrollView {
    private(set) var shouldBeginYes = 0, shouldBeginNo = 0, filtered = 0
    /// SHEET-s5: on the anchorless route the proxy sits on the sheet's root view; it never takes a touch by hit-testing.
    var passThrough = false

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        passThrough ? nil : super.hitTest(point, with: event)
    }

    func resetCounts() { shouldBeginYes = 0; shouldBeginNo = 0; filtered = 0; cancelAsked = 0 }

    /// SHEET-s5: `-ZTronSheetProxyCancel`: the pan may cancel touches in UIKit controls, so a vertical drag that starts on a Slider,
    /// Stepper, color well or text field scrolls, as in SwiftUI's ScrollView (K2-K9). `px.tsc` counts UIKit's questions.
    private(set) var cancelAsked = 0
    override func touchesShouldCancel(in view: UIView) -> Bool {
        cancelAsked += 1
        return S1Args.proxyCancel ? true : super.touchesShouldCancel(in: view)
    }

    override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard g === panGestureRecognizer else { return super.gestureRecognizerShouldBegin(g) }
        let p = g.location(in: self), t = panGestureRecognizer.translation(in: self)
        guard bounds.contains(CGPoint(x: p.x - t.x, y: p.y - t.y)) else {
            filtered += 1
            return false
        }
        // SHEET-s5 (design §5 item 9): with `-ZTronSheetOcclusion`, only a touch our viewport saw go down.
        let ok = super.gestureRecognizerShouldBegin(g) && SheetOcclusion.shared.allows()
        if ok { shouldBeginYes += 1 } else { shouldBeginNo += 1 }
        // HDRSHEET-s1 (D94): the direction is known here, before the pan's `.began` reaches UIKit's sheet.
        if ok { (delegate as? SheetProxyProbe)?.gatePush(self, translation: t) }
        return ok
    }
}

@MainActor
final class SheetProxyProbe: NSObject, UIScrollViewDelegate {
    static let shared = SheetProxyProbe()
    /// SHEET-s5: the inner view of a nested pair (`-ZTronSheetContent nest`).
    static let inner = SheetProxyProbe()
    weak var state: ZTronScrollState?
    weak var proxy: SheetProxyScrollView?
    /// SHEET-s5: the representable's view (the nested pair's link finds SwiftUI's outer scroll view from it).
    weak var anchorView: UIView?
    /// SHEET-s5: the axes the view scrolls; a zoomable view moves both.
    var axes: Axis.Set = .vertical
    private var syncing = false
    private(set) var dragBegan = 0, dragEnded = 0, decelEnded = 0
    /// The proxy pan's own states (began / changed / ended / cancelled), from an extra target on it.
    private var panStates = [0, 0, 0, 0]

    /// HDRSHEET-s1 (D94), the library's `SheetHeaderRoom` as S3 will apply it: with `-ZTronSheetContent header` and the
    /// header swallowing (the default), the proxy's top inset grows by `roomLength`, so the sheet never finds the proxy at
    /// its top edge. Past our top edge our offset is our pan's rubber band of the proxy's (the finger's) travel, and the
    /// band's inverse goes back. It needs R2: under R1 UIKit would decelerate inside the room instead of springing back.
    static let roomLength: CGFloat = 10_000
    var room: (edge: CGFloat, band: RubberBand)? {
        guard self === SheetProxyProbe.shared, SheetArgs.content == "header", SheetArgs.headerSwallows, axes == .vertical,
              let state, proxy?.refreshControl == nil else { return nil }
        return (-state.adjustedContentInset.top, RubberBand(dimension: state.geometry.containerSize.height, coefficient: 0.55))
    }
    func ours(fromProxy y: CGFloat) -> CGFloat {
        guard let r = room, y < r.edge else { return y }
        return r.edge + r.band.displacement(forOverscroll: y - r.edge)
    }
    func proxyY(fromOurs y: CGFloat) -> CGFloat {
        guard let r = room, y < r.edge else { return y }
        return r.edge + r.band.overscroll(forDisplacement: y - r.edge)
    }

    /// D94 as the user amended it: a push up that starts with the header collapsed expands a sheet that can still expand.
    /// The gate moves the proxy's top edge to where the proxy stands, so UIKit's sheet finds a ScrollView at its top; a pull,
    /// or a push with the header open, keeps the room. `tick` brings the room back once the proxy rests.
    private(set) var pushTop: CGFloat?
    private(set) var pushGates = 0
    func gatePush(_ p: SheetProxyScrollView, translation t: CGPoint) {
        pushTop = nil
        guard let r = room, let h = state?.headerGeometry, t.y < 0, -t.y >= abs(t.x),
              ours(fromProxy: p.contentOffset.y) >= r.edge + max(0, h.restingHeight - h.minHeight) - 0.5,
              !SheetDetect.read(anchorView).atLargest else { return }
        pushTop = p.contentOffset.y
        pushGates += 1
        p.contentInset.top = -p.contentOffset.y
    }

    func reset() {
        pushGates = 0
        dragBegan = 0; dragEnded = 0; decelEnded = 0; panStates = [0, 0, 0, 0]
        proxy?.resetCounts()
    }

    @objc func panFired(_ g: UIPanGestureRecognizer) {
        switch g.state {
        case .began: panStates[0] += 1
        case .changed: panStates[1] += 1
        case .ended: panStates[2] += 1
        case .cancelled: panStates[3] += 1
        default: break
        }
    }

    var summary: String {
        guard let p = proxy else { return "px=none" }
        // SHEET-s5: the anchor's nearest view controller and its parents (17.5's pager pages: a child hosting controller?).
        var chain: [String] = []
        var vc = anchorView.flatMap { SheetDetect.controller(of: $0) }
        while let c = vc, chain.count < 6 { chain.append(shortName(c)); vc = c.parent }
        let vcs = chain.isEmpty ? "-" : chain.joined(separator: ">")
        return "px.vc=\(vcs) px=\(Int(p.contentOffset.y.rounded())) px.room=\(room == nil ? 0 : 1) px.pg=\(pushGates) px.b=\(dragBegan) px.pan=\(panStates.map(String.init).joined(separator: "/")) px.e=\(dragEnded) px.de=\(decelEnded) px.sb=\(p.shouldBeginYes)/\(p.shouldBeginNo) px.filt=\(p.filtered) px.tsc=\(p.cancelAsked) px.host=\(shortName(p.panGestureRecognizer.view)) px.h=\(Int(p.bounds.height)) px.cs=\(Int(p.contentSize.height)) px.w=\(Int(p.bounds.width)) px.cw=\(Int(p.contentSize.width)) px.x=\(Int(p.contentOffset.x))"
    }

    func scrollViewDidScroll(_ s: UIScrollView) {
        guard !syncing, let state, !SheetReleaseR2.shared.owns(self) else { return }
        let both = state.isZoomEnabled
        let x = axes.contains(.horizontal) || both ? s.contentOffset.x : state.contentOffset.x
        let y = axes.contains(.vertical) || both ? ours(fromProxy: s.contentOffset.y) : state.contentOffset.y
        if abs(state.contentOffset.y - y) > 0.01 || abs(state.contentOffset.x - x) > 0.01 {
            state.setContentOffset(CGPoint(x: x, y: y), animated: false)
        }
    }
    func scrollViewWillBeginDragging(_ s: UIScrollView) {
        dragBegan += 1
        SheetReleaseR2.shared.noteBegin(self)
    }
    /// SHEET-s5: R2 takes the release here (`-ZTronSheetRelease r2`); R1 leaves it to UIKit.
    func scrollViewWillEndDragging(_ s: UIScrollView, withVelocity v: CGPoint, targetContentOffset t: UnsafeMutablePointer<CGPoint>) {
        SheetReleaseR2.shared.release(self, s, velocity: v, target: t)
    }

    /// SHEET-s5: ours -> proxy now, whatever the proxy is doing (R2 holds the proxy on our offset).
    func forceSync() {
        guard let p = proxy, let state else { return }
        let y = proxyY(fromOurs: state.contentOffset.y)
        if abs(p.contentOffset.y - y) > 0.5 || abs(p.contentOffset.x - state.contentOffset.x) > 0.5 {
            syncing = true
            p.contentOffset = CGPoint(x: state.contentOffset.x, y: y)
            syncing = false
        }
    }
    func scrollViewDidEndDragging(_ s: UIScrollView, willDecelerate decelerate: Bool) { dragEnded += 1 }
    func scrollViewDidEndDecelerating(_ s: UIScrollView) { decelEnded += 1 }

    /// Once per display frame (the sampler): the content size, and ZTron -> proxy while the proxy is idle (the readout's
    /// programmatic scrolls, S7 resizes).
    func tick() {
        guard let p = proxy, let state else { return }
        // SHEET-s5: the zoomed size on the scrolling axes (both while zoom is enabled), the viewport on the others.
        let z = max(state.zoomScale, 0.01), cs = state.geometry.contentSize, both = state.isZoomEnabled
        let w = axes.contains(.horizontal) || both ? cs.width * z : p.bounds.width
        let h = axes.contains(.vertical) || both ? cs.height * z : p.bounds.height
        if abs(p.contentSize.height - h) > 0.5 || abs(p.contentSize.width - w) > 0.5 { p.contentSize = CGSize(width: w, height: h) }
        // The sheet's "at the top" is `-adjustedContentInset.top` (a navigation bar's inset in a stack): mirror ours.
        let ins = state.adjustedContentInset
        // SHEET-s5 `-ZTronSheetRefresherKeep`: while UIKit's control refreshes, it holds the proxy's inset itself.
        let top = self === SheetProxyProbe.shared ? SheetRefreshBridge.shared.keptTop ?? ins.top : ins.top
        let busy = p.isTracking || p.isDragging || p.isDecelerating || (p.refreshControl?.isRefreshing ?? false)
        if pushTop != nil, !busy, !SheetReleaseR2.shared.owns(self) { pushTop = nil }
        // HDRSHEET-s1: the header's room above our top edge, or the open push gate's edge.
        let roomTop = pushTop.map { -$0 } ?? top + (room == nil ? 0 : Self.roomLength)
        let ui = UIEdgeInsets(top: roomTop, left: ins.leading, bottom: ins.bottom, right: ins.trailing)
        if p.contentInset != ui, !(S1Args.idleInset && busy) { p.contentInset = ui }
        // Our pinch owns two-finger pans while zoom is enabled (design §5 item 2).
        let touches = both ? 1 : Int.max
        if p.panGestureRecognizer.maximumNumberOfTouches != touches { p.panGestureRecognizer.maximumNumberOfTouches = touches }
        let horizontal = axes == .horizontal
        if p.alwaysBounceVertical == horizontal { p.alwaysBounceVertical = !horizontal; p.alwaysBounceHorizontal = horizontal }
        SheetReleaseR2.shared.noteFrame(self)
        let y = proxyY(fromOurs: state.contentOffset.y)
        if !SheetReleaseR2.shared.owns(self), !p.isTracking, !p.isDragging, !p.isDecelerating,
           abs(p.contentOffset.y - y) > 0.5 || abs(p.contentOffset.x - state.contentOffset.x) > 0.5 {
            syncing = true
            p.contentOffset = CGPoint(x: state.contentOffset.x, y: y)
            syncing = false
        }
    }
}

struct SheetProxyAnchor: UIViewRepresentable {
    let state: ZTronScrollState
    /// SHEET-s5: the probe instance (the inner of a nested pair has its own) and the view's axes.
    var probe: SheetProxyProbe = .shared
    var axes: Axis.Set = .vertical

    /// The proxy as both routes make it (SHEET-s5: shared with the anchorless route).
    static func makeProxy(_ probe: SheetProxyProbe = .shared) -> SheetProxyScrollView {
        let p = SheetProxyScrollView()
        p.backgroundColor = .clear
        p.showsVerticalScrollIndicator = false
        p.showsHorizontalScrollIndicator = false
        p.contentInsetAdjustmentBehavior = .never
        p.alwaysBounceVertical = true
        p.scrollsToTop = false
        p.delegate = probe
        if SheetProbeArgs.proxyRefresh, SheetArgs.refreshable, probe === SheetProxyProbe.shared {
            let rc = UIRefreshControl()
            rc.tintColor = .clear
            if S1Args.ourRefresher { rc.addTarget(SheetRefreshBridge.shared, action: #selector(SheetRefreshBridge.fire(_:)), for: .valueChanged) }
            p.refreshControl = rc
        }
        p.panGestureRecognizer.addTarget(probe, action: #selector(SheetProxyProbe.panFired(_:)))
        return p
    }

    func makeUIView(context: Context) -> ProxyHostView {
        SheetDetentKeeper.shared.capture("make")
        let v = ProxyHostView()
        let p = Self.makeProxy(probe)
        p.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        v.addSubview(p)
        v.proxy = p
        probe.proxy = p
        probe.state = state
        probe.axes = axes
        probe.anchorView = v
        if probe === SheetProxyProbe.shared { SheetRefreshBridge.shared.state = state }
        return v
    }

    func updateUIView(_ view: ProxyHostView, context: Context) {}

    static func dismantleUIView(_ view: ProxyHostView, coordinator: ()) {
        if let p = view.proxy, p.panGestureRecognizer.view !== p { p.addGestureRecognizer(p.panGestureRecognizer) }
    }

    final class ProxyHostView: UIView {
        var proxy: SheetProxyScrollView?
        override func layoutSubviews() {
            super.layoutSubviews()
            // SHEET-s5 `-ZTronSheetNestTree`: an inner proxy moved into the outer proxy is laid out by `SheetNestLink`.
            if let p = proxy, p.superview === self { p.frame = bounds }
        }
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard let window, let p = proxy else { return }
            SheetDetentKeeper.shared.capture("win")
            let target: UIView?
            switch SheetProbeArgs.proxyHost {
            case "window": target = window
            case "self": target = nil
            default: target = SheetDetect.controller(of: self)?.view
            }
            if let target, p.panGestureRecognizer.view !== target { target.addGestureRecognizer(p.panGestureRecognizer) }
        }
    }
}
/// SHEET-s4 check of 17.5's large-only pager sheet (P1 / P2 under the (c) and (d) probes): an inert representable inside a native
/// pager page. `plain` does nothing; `walk` also walks the responder chain at `didMoveToWindow`, as the probes' anchors do.
/// SHEET-s5: `restore` keeps and restores the sheet's detents (`SheetDetentKeeper`); `overlay` is the same view in an overlay.
struct SheetPageInert: UIViewRepresentable {
    func makeUIView(context: Context) -> InertView {
        SheetDetentKeeper.shared.capture("make")
        return InertView()
    }
    func updateUIView(_ view: InertView, context: Context) {}

    final class InertView: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window != nil, SheetProbeArgs.pageInert == "walk" { _ = SheetDetect.controller(of: self) }
            if window != nil { SheetDetentKeeper.shared.capture("win") }
        }
    }
}

/// SHEET-s5 `-ZTronSheetPageInert vc`: an inert `UIViewControllerRepresentable` in each page.
struct SheetPageInertVC: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UIViewController {
        SheetDetentKeeper.shared.capture("makeVC")
        let vc = UIViewController()
        vc.view.isUserInteractionEnabled = false
        return vc
    }
    func updateUIViewController(_ vc: UIViewController, context: Context) {}
}
#endif
