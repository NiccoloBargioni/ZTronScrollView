import SwiftUI
import ZTronScrollView
#if canImport(UIKit)
import UIKit
#endif

/// SHEET-s1 (docs/design/SHEET-spike.md): a vertical scroll view inside a SwiftUI bottom sheet, ours or SwiftUI's own
/// (`-ZTronSheetNative`) for the A/B. Launch args: `-ZTronSheetDetents medium,large|large` (default `medium,large`),
/// `-ZTronSheetStart medium|large` (the initial detent), `-ZTronSheetInteraction scrolls|resizes|default` (iOS 16.4),
/// `-ZTronSheetNoDismiss` (`interactiveDismissDisabled`). Every reading comes from the app: the sheet's top and height are
/// sampled on the display (window coordinates), the content offset from the scroll view, so a test sees a sheet that
/// moved during a drag and came back, which an XCUIElement frame read after the gesture would not.
enum SheetArgs {
    private static var args: [String] { ProcessInfo.processInfo.arguments }
    private static func value(_ flag: String) -> String? {
        guard let i = args.firstIndex(of: flag), i + 1 < args.count else { return nil }
        return args[i + 1]
    }
    static var native: Bool { args.contains("-ZTronSheetNative") }
    static var detents: [String] { (value("-ZTronSheetDetents") ?? "medium,large").split(separator: ",").map(String.init) }
    static var start: String { value("-ZTronSheetStart") ?? detents.first ?? "medium" }
    static var interaction: String { value("-ZTronSheetInteraction") ?? "default" }
    static var noDismiss: Bool { args.contains("-ZTronSheetNoDismiss") }
    /// `-ZTronSheetYield none|scrollDisabled|ztronScrollDisabled|scrollDisabledAlways|ztronScrollDisabledAlways|hitTest|pullRelease|api`
    /// (comma-separated to combine, e.g. `api,pullRelease`): what the demo does so the sheet can have the drag. `scrollDisabled` /
    /// `hitTest` switch our view off while the sheet sits at a detent that is not its largest; `pullRelease` turns an
    /// overscroll release at the top (> 60 pt) into a detent change (large -> medium) or a dismissal, from the delegate;
    /// `api` is the library's `ztronScrollYieldsToSheet(detent != .large)` (SHEET-s2).
    static var yieldModes: [String] { (value("-ZTronSheetYield") ?? "none").split(separator: ",").map(String.init) }
    /// The experiment among `yieldModes` (everything but `api`).
    static var yield: String { yieldModes.first { $0 != "api" } ?? "none" }
    static var yieldsApi: Bool { yieldModes.contains("api") }
    /// `-ZTronSheetPlain simultaneous|simultaneous0|gesture|highPriority|maskedSubviews|maskedAtMedium|spatial|magnify|doubleTap|allMaskedAtMedium|magnifyLib|spatialTap2|none` (or `uikitpan`, the UIKITPAN-s1 probe pager): no scroll view at all, a plain pane with a SwiftUI
    /// DragGesture of that kind (or none) in its place, to tell the library's behaviour from SwiftUI's own.
    static var plain: String? { value("-ZTronSheetPlain") }
    /// `-ZTronSheetIntrospect`: passive target/action hooks on every gesture recognizer from the sheet content up to the window.
    static var introspect: Bool { args.contains("-ZTronSheetIntrospect") }
    /// SHEET-s4: `-ZTronSheetContent rows|nav|pager`: the list alone, inside a navigation stack, or as page 0 of a `TabView`
    /// page pager (three pages); `pager` adds `tab=` to the readout.
    static var content: String { value("-ZTronSheetContent") ?? "rows" }
    /// SHEET-s4: `-ZTronSheetInline`: the same content on the presenting screen, no sheet (the pager baseline, target 2).
    static var inline: Bool { args.contains("-ZTronSheetInline") }
    /// UIKITPAN-s5 (item 47, D101): `-ZTronSheetUIKitPanN` opts the sheet's views into `[.inSheet, .inNativeScrollView]`, so
    /// below 26 each outermost one builds the control claim's anchor (the 17.5 pager-sheet detents check, P2-style).
    static var uikitPanN: Bool { args.contains("-ZTronSheetUIKitPanN") }
    /// UIKITPAN-s5 (design UIKIT-control-claim.md §10.4): `-ZTronPickersAbsorb` adds `ztronScrollPickersAbsorbDrags()` to the
    /// sheet's views (D88's probe in each page's outermost view); without it nothing is applied (`PickersAbsorbIfAsked`).
    static var pickersAbsorb: Bool { args.contains("-ZTronPickersAbsorb") }
    /// `-ZTronSheetPageControl slider|toggle`: one SwiftUI control above the rows (P2: SwiftUI's own UIKit-backed controls).
    static var pageControl: String? { value("-ZTronSheetPageControl") }
    /// SHEET-s4: `-ZTronSheetOption maskTop|uikitPan|proxy` (SheetParityProbes.swift): (a) yield while the content rests at the
    /// top; (c) a UIKit pan replaying the sheet's decision; (d) a real UIScrollView as the gesture source.
    static var option: String { value("-ZTronSheetOption") ?? "none" }
    /// SHEET-s4: `-ZTronSheetAnchorTop`: `defaultScrollAnchor(.top, for: .sizeChanges)` on our view, which removes the 18.x
    /// presentation transient (D46 (b): a medium sheet opens at offset 169) from the measurement.
    static var anchorTop: Bool { args.contains("-ZTronSheetAnchorTop") }
    /// SHEET-s4: `-ZTronSheetRefreshable`: SwiftUI's `.refreshable` on the list (ours reads it as a `.system` refresher).
    static var refreshable: Bool { args.contains("-ZTronSheetRefreshable") }
    /// SHEET-s4: `-ZTronSheetPresent sheet|cover|popover`: how the content is presented (detection rows of option (b)).
    static var presentation: String { value("-ZTronSheetPresent") ?? "sheet" }
    /// HDRSHEET-s1 (D94): `-ZTronSheetHeaderSwallow 0` hands the header's drag to the sheet
    /// (`ztronScrollHeaderSwallowsSheetDrag(false)`); without it the header swallows the drag, the library's default.
    static var headerSwallows: Bool { value("-ZTronSheetHeaderSwallow") != "0" }
}

/// SHEET-s4: `-ZTronSheetRefreshable` on either list (a one-second refresh).
struct SheetRefreshable: ViewModifier {
    @ViewBuilder func body(content: Content) -> some View {
        if SheetArgs.refreshable {
            content.refreshable {
                SheetProbe.shared.refreshRuns += 1
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
        } else {
            content
        }
    }
}

/// Everything the sheet readout reports; a plain class (no view observes it), written by the display-link sampler, the
/// scroll view's delegate and the native offset preference.
@MainActor
final class SheetProbe: ZTronScrollViewDelegate {
    static let shared = SheetProbe()

    var detent = SheetArgs.start
    var dismissCount = 0
    var sheetTop: CGFloat = 0
    var sheetHeight: CGFloat = 0
    var sheetTopMin: CGFloat = .greatestFiniteMagnitude
    var sheetTopMax: CGFloat = -.greatestFiniteMagnitude
    var offset: CGFloat = 0
    var offMin: CGFloat = .greatestFiniteMagnitude
    var offMax: CGFloat = -.greatestFiniteMagnitude
    /// UIKITPAN-s1 x channel (`-ZTronSheetPlain uikitpan`): the probe pager's x, the zoomer page's x, and display frames in
    /// which the sheet top and one of them both moved (> 0.5 pt).
    var offX: CGFloat = 0
    var offXMin: CGFloat = .greatestFiniteMagnitude
    var offXMax: CGFloat = -.greatestFiniteMagnitude
    var zxMin: CGFloat = .greatestFiniteMagnitude
    var zxMax: CGFloat = -.greatestFiniteMagnitude
    var bothX = 0
    private var lastX: CGFloat?
    private var lastZX: CGFloat?
    /// Display-link samples in which only the sheet moved, only the content offset moved, and both moved (> 0.5 pt).
    var sheetOnly = 0, offsetOnly = 0, both = 0
    var tracking = 0
    var dragBegan = 0, dragEnded = 0
    var nativeScrollTo: ((Int) -> Void)?
    var nativeOffset: CGFloat = 0
    var nativeCalls = 0
    var plainChanges = 0
    /// `-ZTronSheetYield pullRelease`: set by the presenting screen.
    var onPullRelease: (() -> Void)?
    var pullReleases = 0
    /// SHEET-s4: the pager's selection, the detection probe's reading, and (a)'s yield switch (rest at the top).
    var tab = 0
    var detect: (() -> String)?
    var onRestAtTop: ((Bool) -> Void)?
    /// SHEET-s5 (`-ZTronSheetRedeclare`): the detents our view repeated (`nil` = none read).
    var redeclared = "-"
    /// SHEET-s5: `-ZTronSheetContent push`: the navigation path's length; `header`: our scaling header's height.
    var navDepth = 0
    /// SHEET-s5: refresh actions run (SwiftUI's `.refreshable` action, ours, or the proxy bridge's).
    var refreshRuns = 0
    var headerNow: CGFloat = 0, headerMin: CGFloat = 0, headerMax: CGFloat = 0

    func noteHeader(_ h: CGFloat?) {
        guard let h else { return }
        headerNow = h; headerMin = min(headerMin, h); headerMax = max(headerMax, h)
    }
    private var lastTop: CGFloat?
    private var lastOffset: CGFloat?

    func scrollViewDidScroll(_ state: ZTronScrollState) { noteRest(state) }
    func scrollViewDidEndDecelerating(_ state: ZTronScrollState) { noteRest(state) }
    func scrollViewDidEndScrollingAnimation(_ state: ZTronScrollState) { noteRest(state) }

    private func noteRest(_ state: ZTronScrollState) {
        guard let onRestAtTop else { return }
        let moving = state.isTracking || state.isDragging || state.isDecelerating || state.isScrollAnimating
        if !moving { onRestAtTop(state.contentOffset.y <= -state.adjustedContentInset.top + 0.5) }
    }
    func scrollViewWillBeginDragging(_ state: ZTronScrollState) { dragBegan += 1 }
    func scrollViewDidEndDragging(_ state: ZTronScrollState, willDecelerate decelerate: Bool) {
        dragEnded += 1
        if SheetArgs.yield == "pullRelease", state.contentOffset.y < -60 {
            pullReleases += 1
            onPullRelease?()
        }
    }
    func noteNative(_ y: CGFloat) { nativeOffset = y; nativeCalls += 1 }

    #if DEBUG
    func keepCreationCounts() {
        let c = ZTronRenderCounters.snapshot
        shellsMade = max(shellsMade, c["uikit.sheet.made"] ?? 0)
        marksMade = max(marksMade, c["uikit.sheet.mark.made"] ?? 0)
        refreshControlsMade = max(refreshControlsMade, c["uikit.sheet.refresh.made"] ?? 0)
    }
    #endif

    /// DIAG (`-ZTronSheetEvents`): the DEBUG event log at the first reset (the first layout's events).
    var firstEvents: String?

    /// The proxy shell / mark recognizer creation counts, kept across `reset()` (the readout's counters restart there): both are made
    /// once, before the first reset, so a reading after a drag would otherwise always say 0.
    var shellsMade = 0
    var marksMade = 0
    var refreshControlsMade = 0

    func reset() {
        #if DEBUG
        keepCreationCounts()
        if S1Args.events, firstEvents == nil { firstEvents = ZTronRenderCounters.eventsJoined }
        #endif
        sheetTopMin = sheetTop; sheetTopMax = sheetTop
        offMin = offset; offMax = offset
        offXMin = offX; offXMax = offX; zxMin = lastZX ?? 0; zxMax = lastZX ?? 0; bothX = 0
        ProbeHub.shared.resetReadings()
        sheetOnly = 0; offsetOnly = 0; both = 0; tracking = 0; dragBegan = 0; dragEnded = 0; pullReleases = 0; plainChanges = 0
        #if DEBUG
        ZTronRenderCounters.reset()
        #endif
        #if canImport(UIKit)
        RecognizerLog.shared.reset()
        SheetPanProbe.shared.reset()
        SheetProxyProbe.shared.reset()
        SheetProxyProbe.inner.reset()
        UIKitOffsetChannel.shared.reset()
        SheetKeyboard.shared.reset()
        SheetNestProbe.shared.reset()
        SheetZoomProbe.shared.reset()
        SheetRefreshBridge.shared.reset()
        refreshRuns = 0
        headerMin = headerNow; headerMax = headerNow
        #endif
    }

    /// One display frame: the sheet's top / height in window coordinates and the content offset.
    func sample(top: CGFloat, height: CGFloat, offset newOffset: CGFloat, isTracking: Bool) {
        sheetTop = top; sheetHeight = height; offset = newOffset
        sheetTopMin = min(sheetTopMin, top); sheetTopMax = max(sheetTopMax, top)
        offMin = min(offMin, newOffset); offMax = max(offMax, newOffset)
        if isTracking { tracking += 1 }
        let x = ProbeHub.shared.models["pager"]?.off.x, zx = ProbeHub.shared.models["zoomer"]?.off.x
        if let x { offX = x; offXMin = min(offXMin, x); offXMax = max(offXMax, x) }
        if let zx { zxMin = min(zxMin, zx); zxMax = max(zxMax, zx) }
        if let lt = lastTop, let lo = lastOffset {
            let sheetMoved = abs(top - lt) > 0.5, offsetMoved = abs(newOffset - lo) > 0.5
            if sheetMoved && offsetMoved { both += 1 } else if sheetMoved { sheetOnly += 1 } else if offsetMoved { offsetOnly += 1 }
            let xMoved = (x.flatMap { a in lastX.map { abs(a - $0) > 0.5 } } ?? false) || (zx.flatMap { a in lastZX.map { abs(a - $0) > 0.5 } } ?? false)
            if sheetMoved && xMoved { bothX += 1 }
        }
        lastTop = top; lastOffset = newOffset; lastX = x; lastZX = zx
    }

    var summary: String {
        func f(_ v: CGFloat) -> String { v.isFinite && abs(v) < 1e6 ? String(Int(v.rounded())) : "-" }
        var s = "det=\(detent) top=\(f(sheetTop)) topMin=\(f(sheetTopMin)) topMax=\(f(sheetTopMax)) h=\(f(sheetHeight)) "
        s += "off=\(f(offset)) offMin=\(f(offMin)) offMax=\(f(offMax)) shOnly=\(sheetOnly) offOnly=\(offsetOnly) both=\(both) "
        if ProbeHub.shared.models["pager"] != nil {
            s += "offX=\(f(offX)) offXMin=\(f(offXMin)) offXMax=\(f(offXMax)) zxMin=\(f(zxMin)) zxMax=\(f(zxMax)) bothX=\(bothX) "
            s += "page=\(ProbeHub.shared.models["pager"]?.page ?? -1) "
        }
        s += "trk=\(tracking) dragBegan=\(dragBegan) dragEnded=\(dragEnded) dismissed=\(dismissCount) pull=\(pullReleases) nc=\(nativeCalls) pc=\(plainChanges)"
        #if DEBUG
        keepCreationCounts()
        s += " sp.made=\(shellsMade) mk.made=\(marksMade) rc.made=\(refreshControlsMade)"
        let c = ZTronRenderCounters.snapshot
        for k in ["uikit.sheet.mark", "pan.ev.down", "pan.ev.drag", "pan.ev.cancel", "pan.ev.up", "pan.ev.dragEnd", "uikit.began", "uikit.cancelled",
                  "content.body", "button.fired", "uikit.sheet.refresh.value", "uikit.sheet.refresh.begin", "uikit.sheet.refresh.end", "refresh.actions", "uikit.sheet.sync", "uikit.sheet.sync.geometry", "clock.tick"] {
            s += " c.\(k)=\(c[k] ?? 0)"
        }
        for k in c.keys.sorted() where k.hasPrefix("uikitpan.") || k.hasPrefix("probe.") { s += " c.\(k)=\(c[k] ?? 0)" }
        #endif
        s += " tab=\(tab) opt=\(SheetArgs.option)"
        #if canImport(UIKit)
        switch SheetArgs.option {
        case "uikitPan": s += " " + SheetPanProbe.shared.summary
        case "proxy": s += " " + SheetProxyProbe.shared.summary
        default: break
        }
        s += " " + UIKitOffsetChannel.shared.summary
        if S1Args.anchorless { s += " " + SheetAnchorless.shared.summary }
        switch SheetArgs.content {
        case "controls": s += " " + SheetControlsModel.shared.summary
        case "nest": s += " " + SheetNestProbe.shared.summary + " nl=\(SheetNestLink.links.joined(separator: ","))"
            if SheetArgs.option == "proxy" { s += " inner[" + SheetProxyProbe.inner.summary + "]" }
        case "zoom": s += " " + SheetZoomProbe.shared.summary
        case "push": s += " nav=\(navDepth)"
        default: break
        }
        if headerMax > 0 { s += " hdr=\(Int(headerNow)) hdrMin=\(Int(headerMin)) hdrMax=\(Int(headerMax))" }
        if S1Args.release == "r2" { s += " " + SheetReleaseR2.shared.summary }
        if S1Args.occlusion != "none" { s += " " + SheetOcclusion.shared.summary }
        if SheetArgs.refreshable { s += " rf.runs=\(refreshRuns)" + (S1Args.ourRefresher ? " " + SheetRefreshBridge.shared.summary : "") }
        if S1Args.redeclare { s += " rdcl=\(redeclared)" }
        #if DEBUG
        if S1Args.events { s += " ev0=[" + (firstEvents ?? "-") + "] ev=[" + ZTronRenderCounters.eventsJoined + "]" }
        #endif
        if S1Args.restoreDetents || SheetProbeArgs.pageInert != nil || SheetArgs.content == "pager" { s += " " + SheetDetentKeeper.shared.summary }
        #endif
        if let detect { s += " " + detect() }
        return s
    }
}

#if canImport(UIKit)
/// `-ZTronSheetIntrospect`: which recognizers fire while a drag runs. Only observes: each recognizer on a view between the
/// sheet content and the window gets one extra target/action (called on began / changed / ended / cancelled, never on failed).
@MainActor
final class RecognizerLog: NSObject {
    static let shared = RecognizerLog()
    private struct Counts { var began = 0, changed = 0, ended = 0, cancelled = 0 }
    private var counts: [String: Counts] = [:]
    private var firstBegan: [String] = []
    private var hooked = Set<ObjectIdentifier>()
    private var t0 = Date()

    func reset() { counts = [:]; firstBegan = []; t0 = Date() }

    /// Hooks every recognizer in the window's whole view tree (the sheet's own pan sits on a container, a scroll view's pan
    /// on a descendant of the hosting view); `hooked` makes it idempotent.
    func scan(from view: UIView) {
        var budget = 4000
        func walk(_ v: UIView) {
            guard budget > 0 else { return }
            budget -= 1
            for r in v.gestureRecognizers ?? [] where hooked.insert(ObjectIdentifier(r)).inserted {
                r.addTarget(self, action: #selector(fired(_:)))
            }
            v.subviews.forEach(walk)
        }
        walk(view.window ?? view)
    }

    private func key(_ r: UIGestureRecognizer) -> String {
        let owner = r.view.map { String(describing: type(of: $0)) } ?? "nil"
        let del = r.delegate.map { "(\(String(describing: type(of: $0))))" } ?? ""
        return "\(String(describing: type(of: r)))@\(owner)\(del)".replacingOccurrences(of: " ", with: "")
    }

    @objc private func fired(_ r: UIGestureRecognizer) {
        let k = key(r)
        var c = counts[k] ?? Counts()
        switch r.state {
        case .began:
            c.began += 1
            firstBegan.append("\(k)@\(Int(Date().timeIntervalSince(t0) * 1000))ms")
        case .changed: c.changed += 1
        case .ended: c.ended += 1
        case .cancelled: c.cancelled += 1
        default: break
        }
        counts[k] = c
    }

    var summary: String {
        let rows = counts.sorted { $0.key < $1.key }.map { "\($0.key):b\($0.value.began)/c\($0.value.changed)/e\($0.value.ended)/x\($0.value.cancelled)" }
        return "rec[\(rows.joined(separator: " "))] firstBegan[\(firstBegan.prefix(8).joined(separator: " "))]"
    }
}

/// Zero-size background view that samples, once per display frame, where the sheet's content is on screen.
private struct SheetSampler: UIViewRepresentable {
    let state: ZTronScrollState?
    func makeUIView(context: Context) -> SamplerView { SamplerView() }
    func updateUIView(_ view: SamplerView, context: Context) { view.state = state }

    final class SamplerView: UIView {
        var state: ZTronScrollState?
        private var link: CADisplayLink?
        private var frames = 0
        override func didMoveToWindow() {
            super.didMoveToWindow()
            link?.invalidate(); link = nil
            guard window != nil else { return }
            let l = CADisplayLink(target: self, selector: #selector(tick))
            l.add(to: .main, forMode: .common)
            link = l
        }
        @objc private func tick() {
            guard window != nil else { return }
            frames += 1
            if SheetArgs.introspect, frames % 20 == 1 { RecognizerLog.shared.scan(from: self) }
            if SheetArgs.option == "proxy" { SheetProxyProbe.shared.tick(); SheetProxyProbe.inner.tick() }
            UIKitOffsetChannel.shared.sample(from: self)
            SheetNestProbe.shared.sample()
            SheetNestLink.tick(from: self)
            SheetZoomProbe.shared.sample(state)
            SheetRefreshBridge.shared.sample()
            SheetProbe.shared.noteHeader(state?.geometry.header?.height)
            SheetDetentKeeper.shared.check("tick")
            let r = convert(bounds, to: nil)
            let probe = SheetProbe.shared
            let off = state.map { $0.contentOffset.y } ?? probe.nativeOffset
            probe.sample(top: r.minY, height: r.height, offset: off, isTracking: state?.isTracking ?? false)
        }
    }
}
#endif

/// The 80 rows (44 pt) both variants show; no inputs, so nothing re-evaluates it (`content.body` stays 0). Row 3 carries a
/// Button (`button.fired`): controls in the content must keep working while the view yields to the sheet.
private struct SheetRows: View {
    var body: some View {
        #if DEBUG
        ZTronRenderCounters.increment("content.body")
        #endif
        return VStack(spacing: 0) {
            ForEach(0..<80, id: \.self) { i in
                Group {
                    if i == 3 {
                        Button("Tap row 3") {
                            #if DEBUG
                            ZTronRenderCounters.increment("button.fired")
                            #endif
                        }.accessibilityIdentifier("sheet.contentButton")
                    } else {
                        Text("Row \(i)")
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 44, maxHeight: 44)
                .background(i % 2 == 0 ? Color.blue.opacity(0.15) : Color.green.opacity(0.15))
                .id("row.\(i)")
            }
        }
    }
}

private struct SheetReadout: View {
    let state: ZTronScrollState
    @State private var info = ""
    @State private var rec = ""

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 14) {
                Button("Snapshot") {
                    info = SheetProbe.shared.summary
                    #if canImport(UIKit)
                    if SheetArgs.introspect { rec = RecognizerLog.shared.summary }
                    #endif
                }.accessibilityIdentifier("sheet.snapshot")
                Button("Reset") { SheetProbe.shared.reset() }.accessibilityIdentifier("sheet.reset")
                Button("Near") { scrollTo(row: 5) }.accessibilityIdentifier("sheet.near")
                Button("Mid") { scrollTo(row: 15) }.accessibilityIdentifier("sheet.mid")
                Button("Top") { scrollTo(row: 0) }.accessibilityIdentifier("sheet.top")
                if SheetArgs.plain == "uikitpan" {
                    ForEach(["P0", "ZMid", "ZEdge"], id: \.self) { k in
                        Button(k) { ProbeSheetPager.position(k) }.accessibilityIdentifier("probe.\(k)")
                    }
                }
            }
            .font(.footnote)
            Text(info).font(.system(size: 9)).lineLimit(3).frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("sheet.info").accessibilityValue(info)
            if SheetArgs.introspect {
                Text(rec).font(.system(size: 7)).lineLimit(2).accessibilityIdentifier("sheet.rec").accessibilityValue(rec)
            }
        }
        .padding(.horizontal, 8)
    }

    private func scrollTo(row: Int) {
        if SheetArgs.native {
            SheetProbe.shared.nativeScrollTo?(row)
        } else {
            state.setContentOffset(CGPoint(x: 0, y: CGFloat(row) * 44), animated: false)
        }
    }
}

/// `-ZTronSheetPlain`: a pane that fills the scroller's slot; a SwiftUI DragGesture of the given kind, or nothing.
private struct SheetPlainPane: View {
    let mode: String
    let atMedium: Bool
    var body: some View {
        let pane = VStack(spacing: 0) {
            ForEach(0..<6, id: \.self) { i in Text("Plain \(i)").frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.orange.opacity(0.15)) }
        }
        .contentShape(Rectangle())
        switch mode {
        case "simultaneous": pane.simultaneousGesture(DragGesture(minimumDistance: 10).onChanged { _ in SheetProbe.shared.plainChanges += 1 })
        case "simultaneous0": pane.simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in SheetProbe.shared.plainChanges += 1 })
        case "gesture": pane.gesture(DragGesture(minimumDistance: 10).onChanged { _ in SheetProbe.shared.plainChanges += 1 })
        case "highPriority": pane.highPriorityGesture(DragGesture(minimumDistance: 10).onChanged { _ in SheetProbe.shared.plainChanges += 1 })
        // The gesture is attached but masked off (`.subviews`): the shape a library could switch per state.
        case "maskedSubviews":
            pane.simultaneousGesture(DragGesture(minimumDistance: 10).onChanged { _ in SheetProbe.shared.plainChanges += 1 }, including: .subviews)
        case "spatial":
            if #available(iOS 18, *) {
                pane.simultaneousGesture(SpatialEventGesture().onChanged { _ in SheetProbe.shared.plainChanges += 1 })
            } else {
                pane
            }
        case "magnify":
            pane.simultaneousGesture(MagnificationGesture().onChanged { _ in SheetProbe.shared.plainChanges += 1 })
        // UIKITPAN-s1 Q6: the library's own pinch and double-tap types, alone (MagnifyGesture 17+, SpatialTapGesture 16+).
        case "magnifyLib":
            if #available(iOS 17, *) {
                pane.simultaneousGesture(MagnifyGesture().onChanged { _ in SheetProbe.shared.plainChanges += 1 })
            } else {
                pane.simultaneousGesture(MagnificationGesture().onChanged { _ in SheetProbe.shared.plainChanges += 1 })
            }
        case "spatialTap2":
            if #available(iOS 16, *) {
                pane.simultaneousGesture(SpatialTapGesture(count: 2).onEnded { _ in SheetProbe.shared.plainChanges += 1 })
            } else {
                pane.simultaneousGesture(TapGesture(count: 2).onEnded { SheetProbe.shared.plainChanges += 1 })
            }
        case "doubleTap":
            pane.simultaneousGesture(TapGesture(count: 2).onEnded { SheetProbe.shared.plainChanges += 1 })
        // Everything the library attaches (pan, 0-distance observer / spatial events, pinch, double tap), masked together.
        case "allMaskedAtMedium":
            allGestures(pane, mask: atMedium ? .subviews : .all)
        case "maskedAtMedium":
            pane.simultaneousGesture(DragGesture(minimumDistance: 10).onChanged { _ in SheetProbe.shared.plainChanges += 1 },
                                     including: atMedium ? .subviews : .all)
        default: pane
        }
    }
}

/// `SpatialEventGesture` (iOS 18+) under the same mask; a no-op below.
private struct SpatialMasked: ViewModifier {
    let mask: GestureMask
    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.simultaneousGesture(SpatialEventGesture().onChanged { _ in SheetProbe.shared.plainChanges += 1 }, including: mask)
        } else {
            content
        }
    }
}

@MainActor
private func allGestures<V: View>(_ pane: V, mask: GestureMask) -> some View {
    let tick: @MainActor () -> Void = { SheetProbe.shared.plainChanges += 1 }
    return pane
        .simultaneousGesture(DragGesture(minimumDistance: 10).onChanged { _ in tick() }, including: mask)
        .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in tick() }, including: mask)
        .simultaneousGesture(MagnificationGesture().onChanged { _ in tick() }, including: mask)
        .simultaneousGesture(TapGesture(count: 2).onEnded { tick() }, including: mask)
        .modifier(SpatialMasked(mask: mask))
}

private struct SheetNativeList: View {
    /// Only the probed list (page 0 of the pager) writes the readout.
    var reports = true
    /// `-ZTronSheetPageInert lazy`: the inert representable appears 1 s after the page; `transient`: it leaves 1 s after.
    @State private var inertShown = false
    @State private var inertGone = false
    private var showsInert: Bool {
        switch SheetProbeArgs.pageInert {
        case nil: false
        case "lazy": inertShown
        case "transient": !inertGone
        default: true
        }
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                SheetBody(nativeHeader: true)
                    .background(GeometryReader { g in
                        let _ = reports ? SheetProbe.shared.noteNative(-g.frame(in: .named("sheet.native")).minY) : ()
                        Color.clear
                    })
            }
            .coordinateSpace(name: "sheet.native")
            .modifier(SheetRefreshable())
            #if canImport(UIKit)
            .background { if showsInert, !["vc", "overlay", "textfield"].contains(SheetProbeArgs.pageInert ?? "") { SheetPageInert() } }
            .background { if SheetProbeArgs.pageInert == "vc" { SheetPageInertVC() } }
            .overlay { if SheetProbeArgs.pageInert == "overlay" { SheetPageInert() } }
            .overlay(alignment: .top) {
                if SheetProbeArgs.pageInert == "textfield" { TextField("Find", text: .constant("")).textFieldStyle(.roundedBorder).frame(width: 160) }
            }
            .onAppear {
                if SheetProbeArgs.pageInert == "lazy" { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { inertShown = true } }
                if SheetProbeArgs.pageInert == "transient" { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { inertGone = true } }
            }
            .modifier(SheetPageDetents())
            #endif
            .onAppear { if reports { SheetProbe.shared.nativeScrollTo = { row in proxy.scrollTo("row.\(row)", anchor: .top) } } }
        }
    }
}

#if canImport(UIKit)
/// `-ZTronSheetPageInert detents`: the page repeats the sheet's detents (17.5's large-only pager sheet check).
private struct SheetPageDetents: ViewModifier {
    @ViewBuilder func body(content: Content) -> some View {
        if SheetProbeArgs.pageInert == "detents" {
            if #available(iOS 16.0, *) {
                content.presentationDetents(Set(SheetArgs.detents.map { $0 == "large" ? PresentationDetent.large : .medium }))
            } else {
                content
            }
        } else {
            content
        }
    }
}
#endif

/// SHEET-s4: our list with the option under test. `probed` = the list the probes drive (page 0 of the pager).
private struct SheetOurList: View {
    let state: ZTronScrollState
    var probed = true
    /// (a) `maskTop`: the library's own yield while the content rests at the top.
    var yieldAtTop = false

    var body: some View {
        let axes: Axis.Set = SheetArgs.content == "zoom" ? [.horizontal, .vertical] : .vertical
        let base = ZTronScrollView(axes, state: state) { SheetBody() }
        let configured = SheetArgs.content == "zoom" ? base.zoomRange(min: .absolute(1), max: .absolute(4)).doubleTapToZoom(true)
            : SheetArgs.content == "header" ? base.withScalingHeader(size: .fixed(min: 64, max: 240), scalingBehavior: .stretch) { _ in SheetHeaderBlock() }
            : base
        let plainList = SheetArgs.anchorTop ? configured.defaultScrollAnchor(.top, for: .sizeChanges) : configured
        let list = plainList.modifier(SheetRefreshable()).modifier(SheetOcclusionIf(probed: probed))
            .ztronScrollHeaderSwallowsSheetDrag(SheetArgs.headerSwallows)
        #if canImport(UIKit)
        switch (probed ? SheetArgs.option : "none") {
        case "maskTop":
            list.ztronScrollYieldsToSheet(yieldAtTop)
        case "uikitPan":
            if SheetProbeArgs.ukRoute == "representable", #available(iOS 18, *) {
                list.ztronScrollYieldsToSheet(true).gesture(SheetPanRepresentable())
                    .background(SheetPanAnchor(state: state))
            } else {
                list.ztronScrollYieldsToSheet(true).background(SheetPanAnchor(state: state))
            }
        case "proxy":
            if S1Args.anchorless {
                list.ztronScrollYieldsToSheet(true).background(SheetAnchorlessReporter(state: state)).modifier(SheetRedeclareIf())
            } else if SheetArgs.content == "zoom" {
                list.ztronScrollYieldsToSheet(true).modifier(SheetZoomGestures(state: state)).background(SheetProxyAnchor(state: state, axes: axes))
            } else {
                list.ztronScrollYieldsToSheet(true).background(SheetProxyAnchor(state: state, axes: axes)).modifier(SheetRedeclareIf())
            }
        default:
            list
        }
        #else
        list
        #endif
    }
}

/// SHEET-s5: what the scroller holds per `-ZTronSheetContent`: rows, the controls, or (native, `header`) a header block
/// above the rows, where ours uses `withScalingHeader`.
private struct SheetBody: View {
    var nativeHeader = false
    var body: some View {
        switch SheetArgs.content {
        case "controls":
            #if canImport(UIKit)
            SheetControls()
            #else
            SheetRows()
            #endif
        case "nest":
            #if canImport(UIKit)
            SheetNestRows()
            #else
            SheetRows()
            #endif
        case "header" where nativeHeader:
            VStack(spacing: 0) {
                SheetHeaderBlock().frame(height: 240)
                SheetRows()
            }
        default:
            if let control = SheetArgs.pageControl {
                VStack(spacing: 0) {
                    if control == "toggle" { Toggle("Flag", isOn: .constant(false)).frame(height: 44).padding(.horizontal, 16) }
                    else { Slider(value: .constant(0.3)).frame(height: 44).padding(.horizontal, 16) }
                    SheetRows()
                }
            } else {
                SheetRows()
            }
        }
    }
}

/// SHEET-s5: the 240 pt header (ours scales it between 64 and 240 and stretches it on a pull).
private struct SheetHeaderBlock: View {
    var body: some View {
        Color.orange.overlay(Text("Header").font(.title2))
    }
}

#if canImport(UIKit)
/// SHEET-s5: the occlusion mark (design §5 item 9) on the probed list only.
private struct SheetOcclusionIf: ViewModifier {
    let probed: Bool
    @ViewBuilder func body(content: Content) -> some View {
        if probed { content.modifier(SheetOcclusionMark()) } else { content }
    }
}

/// SHEET-s5: `-ZTronSheetRedeclare` on the probed list.
private struct SheetRedeclareIf: ViewModifier {
    @ViewBuilder func body(content: Content) -> some View {
        if S1Args.redeclare { content.modifier(SheetRedeclare()) } else { content }
    }
}
#endif

/// SHEET-s4: `-ZTronSheetContent pager`: SwiftUI's own horizontal pager, a vertical list per page (ours or native).
private struct SheetPager: View {
    let state: ZTronScrollState
    let yieldAtTop: Bool
    @State private var tab = 0
    @State private var others = [ZTronScrollState(), ZTronScrollState()]

    var body: some View {
        TabView(selection: $tab) {
            page(0).tag(0)
            page(1).tag(1)
            page(2).tag(2)
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .onChange(of: tab) { SheetProbe.shared.tab = $0 }
    }

    @ViewBuilder private func page(_ i: Int) -> some View {
        Group {
            if SheetArgs.native {
                SheetNativeList(reports: i == 0)
            } else {
                SheetOurList(state: i == 0 ? state : others[i - 1], probed: i == 0, yieldAtTop: yieldAtTop)
            }
        }
        #if canImport(UIKit)
        .background { if WindowIdentityProbeArgs.w1 { UndoManagerProbe(tag: "page\(i)") } }
        #endif
    }
}

/// `-ZTronSheetYield scrollDisabled|hitTest|api`: our view switched off while the sheet is not at its largest detent.
private struct SheetYield: ViewModifier {
    let off: Bool
    @ViewBuilder func body(content: Content) -> some View {
        if SheetArgs.yieldsApi {
            experiment(content).ztronScrollYieldsToSheet(off)
        } else {
            experiment(content)
        }
    }

    @ViewBuilder private func experiment(_ content: Content) -> some View {
        switch SheetArgs.yield {
        case "scrollDisabled":
            if #available(iOS 16, *) { content.scrollDisabled(off) } else { content }
        case "ztronScrollDisabled":
            content.ztronScrollDisabled(off)
        case "scrollDisabledAlways":
            if #available(iOS 16, *) { content.scrollDisabled(true) } else { content }
        case "ztronScrollDisabledAlways":
            content.ztronScrollDisabled(true)
        case "hitTest":
            content.allowsHitTesting(!off)
        default:
            content
        }
    }
}

private struct SheetContent: View {
    let detent: String
    @State private var state = ZTronScrollState()
    /// (a) `maskTop`: true while our view rests at the top (the delegate reports it; `SheetRows` has no inputs, so its body
    /// does not run when this flips).
    @State private var restAtTop = true

    /// The outer scroller is SwiftUI's own (its offset comes from the native preference).
    private var outerIsNative: Bool {
        #if canImport(UIKit)
        if SheetArgs.content == "nest" { return S1Args.nest.hasPrefix("n") }
        #endif
        return SheetArgs.native
    }

    var body: some View {
        VStack(spacing: 4) {
            SheetReadout(state: state)
                #if canImport(UIKit)
                .background { if WindowIdentityProbeArgs.w1 { UndoManagerProbe(tag: "sheet") } }
                #endif
            Group {
                if SheetArgs.plain == "uikitpan" {
                    ProbeSheetPager()
                } else if let plain = SheetArgs.plain {
                    SheetPlainPane(mode: plain, atMedium: detent == "medium" && SheetArgs.detents.contains("large"))
                } else if SheetArgs.content == "pager" {
                    SheetPager(state: state, yieldAtTop: restAtTop)
                } else if SheetArgs.content == "nest" {
                    #if canImport(UIKit)
                    if S1Args.nest.hasPrefix("n") { SheetNativeList() } else { SheetOurList(state: state, yieldAtTop: restAtTop) }
                    #endif
                } else if SheetArgs.native {
                    SheetNativeList()
                } else {
                    SheetOurList(state: state, yieldAtTop: restAtTop)
                }
            }
            .modifier(SheetYield(off: detent == "medium" && SheetArgs.detents.contains("large")))
            .ztronScrollUIKitPan(SheetArgs.uikitPanN ? [.inSheet, .inNativeScrollView] : .standard)
            .modifier(PickersAbsorbIfAsked(on: SheetArgs.pickersAbsorb))
            .border(Color.gray)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("sheet.scroller")
            .overlay { if SheetArgs.content == "overlay" { SheetOverlayCard() } }
            .modifier(SheetNav())
            .modifier(SheetPush())
        }
        .padding(.top, 8)
        .onAppear {
            state.delegate = SheetProbe.shared
            if SheetArgs.option == "maskTop" {
                SheetProbe.shared.onRestAtTop = { atTop in if restAtTop != atTop { restAtTop = atTop } }
            }
        }
        #if canImport(UIKit)
        .background(SheetSampler(state: outerIsNative ? nil : state))
        .background(SheetDetectAnchor())
        #endif
    }
}

/// SHEET-s5: `-ZTronSheetContent overlay`: a card drawn above the middle of the scroller, outside it (design §5 item 9).
private struct SheetOverlayCard: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 12).fill(Color.orange.opacity(0.8)).frame(width: 220, height: 140)
            .overlay(Text("Overlay")).accessibilityIdentifier("sheet.overlay")
    }
}

/// SHEET-s5: `-ZTronSheetContent push`: a navigation stack whose root pushes the scroller (`sheet.push`); `nav=` is the depth.
private struct SheetPush: ViewModifier {
    @State private var depth = 0
    @ViewBuilder func body(content: Content) -> some View {
        if SheetArgs.content == "push" {
            if #available(iOS 16, *) {
                NavigationStack(path: Binding(get: { Array(repeating: 1, count: depth) },
                                              set: { depth = $0.count; SheetProbe.shared.navDepth = $0.count })) {
                    root
                        .navigationDestination(for: Int.self) { _ in content.navigationTitle("Pushed").navigationBarTitleDisplayMode(.inline) }
                        .navigationTitle("Root").navigationBarTitleDisplayMode(.inline)
                }
            } else {
                NavigationView {
                    VStack {
                        NavigationLink(isActive: Binding(get: { depth > 0 }, set: { depth = $0 ? 1 : 0; SheetProbe.shared.navDepth = depth })) {
                            content.navigationBarTitle("Pushed", displayMode: .inline)
                        } label: { Text("Push") }.accessibilityIdentifier("sheet.push")
                        Spacer()
                    }
                }
                .navigationViewStyle(.stack)
            }
        } else {
            content
        }
    }

    private var root: some View {
        VStack {
            Button("Push") { depth = 1; SheetProbe.shared.navDepth = 1 }.accessibilityIdentifier("sheet.push")
            Spacer()
        }
    }
}

/// SHEET-s4: `-ZTronSheetContent nav`: the list as the root of a navigation stack inside the sheet (an inline title bar).
private struct SheetNav: ViewModifier {
    @ViewBuilder func body(content: Content) -> some View {
        if SheetArgs.content == "nav" {
            if #available(iOS 16, *) {
                NavigationStack { content.navigationTitle("Sheet").navigationBarTitleDisplayMode(.inline) }
            } else {
                NavigationView { content.navigationBarTitle("Sheet", displayMode: .inline) }.navigationViewStyle(.stack)
            }
        } else {
            content
        }
    }
}

/// Detents, selection, content interaction and dismissal for the sheet (each newer API behind its `#available`).
private struct SheetChrome: ViewModifier {
    @Binding var detent: String

    func body(content: Content) -> some View {
        if #available(iOS 16.4, *) {
            content.modifier(SheetDetents(detent: $detent)).modifier(SheetInteraction()).interactiveDismissDisabled(SheetArgs.noDismiss)
        } else if #available(iOS 16.0, *) {
            content.modifier(SheetDetents(detent: $detent)).interactiveDismissDisabled(SheetArgs.noDismiss)
        } else {
            content.interactiveDismissDisabled(SheetArgs.noDismiss)
        }
    }
}

@available(iOS 16.0, *)
private struct SheetDetents: ViewModifier {
    @Binding var detent: String
    func body(content: Content) -> some View {
        content.presentationDetents(Set(SheetArgs.detents.map { $0 == "large" ? PresentationDetent.large : .medium }),
                                    selection: Binding(get: { detent == "large" ? .large : .medium },
                                                       set: { detent = $0 == .large ? "large" : "medium"; SheetProbe.shared.detent = detent }))
    }
}

@available(iOS 16.4, *)
private struct SheetInteraction: ViewModifier {
    @ViewBuilder func body(content: Content) -> some View {
        switch SheetArgs.interaction {
        case "scrolls": content.presentationContentInteraction(.scrolls)
        case "resizes": content.presentationContentInteraction(.resizes)
        default: content
        }
    }
}

struct SheetScreen: View {
    @State private var presented = false
    @State private var detent = SheetArgs.start
    @State private var dismissCount = 0
    @State private var baseInfo = ""

    var body: some View {
        if SheetArgs.inline {
            SheetContent(detent: "large")
        } else {
            presenting
        }
    }

    private var presenting: some View {
        VStack(spacing: 12) {
            Button("Present") { present() }
            .accessibilityIdentifier("sheet.present")
            Text("dismissed \(dismissCount)").accessibilityIdentifier("sheet.dismissCount").accessibilityValue("\(dismissCount)")
            Text(SheetArgs.native ? "native ScrollView" : "ZTronScrollView").font(.caption)
            Button("Base snapshot") { baseInfo = SheetProbe.shared.summary }.accessibilityIdentifier("sheet.baseSnapshot")
            Text(baseInfo).font(.system(size: 9)).accessibilityIdentifier("sheet.baseInfo").accessibilityValue(baseInfo)
        }
        #if canImport(UIKit)
        .background { if WindowIdentityProbeArgs.w1 { UndoManagerProbe(tag: "root") } }
        .onAppear {
            OverlayWindowProbe.installIfAsked()
            if WindowIdentityProbeArgs.autoPresent { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { present() } }
        }
        #endif
        .modifier(SheetPresentation(presented: $presented, onDismiss: {
            dismissCount += 1
            SheetProbe.shared.dismissCount += 1
        }) {
            SheetContent(detent: detent).modifier(SheetChrome(detent: $detent))
        })
    }

    private func present() {
        #if DEBUG
        if S1Args.events { ZTronRenderCounters.eventCapacity = 400; ZTronRenderCounters.reset() }
        #endif
        SheetProbe.shared.detent = SheetArgs.start
        detent = SheetArgs.start
        SheetProbe.shared.onPullRelease = {
            if detent == "large", SheetArgs.detents.contains("medium") {
                detent = "medium"
                SheetProbe.shared.detent = "medium"
            } else if !SheetArgs.noDismiss {
                presented = false
            }
        }
        presented = true
    }
}

/// SHEET-s4: `-ZTronSheetPresent sheet|cover|popover` (an iPhone popover adapts to a sheet).
private struct SheetPresentation<Presented: View>: ViewModifier {
    @Binding var presented: Bool
    let onDismiss: () -> Void
    @ViewBuilder let presentedContent: () -> Presented

    @ViewBuilder func body(content: Content) -> some View {
        switch SheetArgs.presentation {
        case "cover": content.fullScreenCover(isPresented: $presented, onDismiss: onDismiss, content: presentedContent)
        case "popover": content.popover(isPresented: $presented) { presentedContent().onDisappear(perform: onDismiss) }
        default: content.sheet(isPresented: $presented, onDismiss: onDismiss, content: presentedContent)
        }
    }
}
