import SwiftUI
import BottomSheet
import ZTronScrollView
#if canImport(UIKit)
import UIKit
#endif

/// BS-s1 (docs/design/BOTTOMSHEET-spike.md): a vertical scroll view as the main content of lucaszischka/BottomSheet (a
/// pure-SwiftUI sheet: its own DragGesture on the drag indicator / header and, with `enableContentDrag`, a
/// `highPriorityGesture` on the main content), ours or SwiftUI's own (`-ZTronBSNative`) for the A/B. Launch args:
/// `-ZTronBSStart bottom|middle|top` (initial position), `-ZTronBSContentDrag` (`enableContentDrag()`),
/// `-ZTronBSContentDragNotTop` (`enableContentDrag(position != top)`: the content drag only below the top position),
/// `-ZTronBSYield none|ztronNotTop|nativeNotTop` (the scroll view switched off, with `.ztronScrollDisabled` / SwiftUI's
/// `.scrollDisabled`, while the sheet is not in its top position: the recipe for the library's "apple scroll behaviour"),
/// `-ZTronBSApple` (`enableAppleScrollBehavior()` with plain rows: the library's own UIScrollView wrapper, the reference),
/// `-ZTronBSSizeAnchor top` (`defaultScrollAnchor(.top, for: .sizeChanges)`: the sheet resizing keeps the top row, not the visible centre).
/// Like SHEET-s1 every reading comes from the app: the main content's top sampled per display frame (window coordinates)
/// and the content offset, so a sheet that moved during a drag and came back is visible.
enum BSArgs {
    private static var args: [String] { ProcessInfo.processInfo.arguments }
    private static func value(_ flag: String) -> String? {
        guard let i = args.firstIndex(of: flag), i + 1 < args.count else { return nil }
        return args[i + 1]
    }
    static var native: Bool { args.contains("-ZTronBSNative") }
    static var start: String { value("-ZTronBSStart") ?? "middle" }
    static var contentDrag: Bool { args.contains("-ZTronBSContentDrag") }
    static var contentDragNotTop: Bool { args.contains("-ZTronBSContentDragNotTop") }
    static var yield: String { value("-ZTronBSYield") ?? "none" }
    static var apple: Bool { args.contains("-ZTronBSApple") }
    static var sizeAnchorTop: Bool { value("-ZTronBSSizeAnchor") == "top" }

    static var positions: [(name: String, value: BottomSheetPosition)] {
        [("bottom", .relativeBottom(0.125)), ("middle", .relative(0.4)), ("top", .relativeTop(0.75))]
    }
    static func position(_ name: String) -> BottomSheetPosition { positions.first { $0.name == name }?.value ?? .relative(0.4) }
    static func name(_ p: BottomSheetPosition) -> String { positions.first { $0.value == p }?.name ?? "other" }
}

@MainActor
final class BSProbe: ZTronScrollViewDelegate {
    static let shared = BSProbe()

    var pos = BSArgs.start
    var visited = [BSArgs.start]
    var top: CGFloat = 0, topMin: CGFloat = .greatestFiniteMagnitude, topMax: CGFloat = -.greatestFiniteMagnitude
    var height: CGFloat = 0
    var offset: CGFloat = 0, offMin: CGFloat = .greatestFiniteMagnitude, offMax: CGFloat = -.greatestFiniteMagnitude
    /// Display-link samples in which only the sheet moved, only the content offset moved, and both moved (> 0.5 pt).
    var sheetOnly = 0, offsetOnly = 0, both = 0
    var tracking = 0, dragBegan = 0, dragEnded = 0
    var nativeOffset: CGFloat = 0
    private var lastTop: CGFloat?, lastOffset: CGFloat?

    func scrollViewDidScroll(_ state: ZTronScrollState) {}
    func scrollViewWillBeginDragging(_ state: ZTronScrollState) { dragBegan += 1 }
    func scrollViewDidEndDragging(_ state: ZTronScrollState, willDecelerate decelerate: Bool) { dragEnded += 1 }
    func noteNative(_ y: CGFloat) { nativeOffset = y }

    func moved(to p: BottomSheetPosition) {
        let n = BSArgs.name(p)
        guard n != pos else { return }
        pos = n
        visited.append(n)
    }

    func reset() {
        topMin = top; topMax = top; offMin = offset; offMax = offset
        sheetOnly = 0; offsetOnly = 0; both = 0; tracking = 0; dragBegan = 0; dragEnded = 0
        visited = [pos]
        #if DEBUG
        ZTronRenderCounters.reset()
        #endif
    }

    func sample(top newTop: CGFloat, height newHeight: CGFloat, offset newOffset: CGFloat, isTracking: Bool) {
        top = newTop; height = newHeight; offset = newOffset
        topMin = min(topMin, newTop); topMax = max(topMax, newTop)
        offMin = min(offMin, newOffset); offMax = max(offMax, newOffset)
        if isTracking { tracking += 1 }
        if let lt = lastTop, let lo = lastOffset {
            let sheetMoved = abs(newTop - lt) > 0.5, offsetMoved = abs(newOffset - lo) > 0.5
            if sheetMoved && offsetMoved { both += 1 } else if sheetMoved { sheetOnly += 1 } else if offsetMoved { offsetOnly += 1 }
        }
        lastTop = newTop; lastOffset = newOffset
    }

    var summary: String {
        func f(_ v: CGFloat) -> String { v.isFinite && abs(v) < 1e6 ? String(Int(v.rounded())) : "-" }
        var s = "pos=\(pos) path=\(visited.joined(separator: ">")) top=\(f(top)) topMin=\(f(topMin)) topMax=\(f(topMax)) h=\(f(height)) "
        s += "off=\(f(offset)) offMin=\(f(offMin)) offMax=\(f(offMax)) shOnly=\(sheetOnly) offOnly=\(offsetOnly) both=\(both) "
        s += "trk=\(tracking) dragBegan=\(dragBegan) dragEnded=\(dragEnded)"
        #if DEBUG
        let c = ZTronRenderCounters.snapshot
        for k in ["pan.ev.down", "pan.ev.drag", "pan.ev.cancel", "pan.ev.up", "pan.ev.dragEnd"] {
            s += " c.\(k)=\(c[k] ?? 0)"
        }
        #endif
        return s
    }
}

#if canImport(UIKit)
/// Zero-size background view that samples, once per display frame, where the sheet's main content is on screen.
private struct BSSampler: UIViewRepresentable {
    let state: ZTronScrollState?
    func makeUIView(context: Context) -> SamplerView { SamplerView() }
    func updateUIView(_ view: SamplerView, context: Context) { view.state = state }

    final class SamplerView: UIView {
        var state: ZTronScrollState?
        private var link: CADisplayLink?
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
            let r = convert(bounds, to: nil)
            let probe = BSProbe.shared
            let off = state.map { $0.contentOffset.y } ?? probe.nativeOffset
            probe.sample(top: r.minY, height: r.height, offset: off, isTracking: state?.isTracking ?? false)
        }
    }
}
#endif

/// 80 rows of 44 pt.
private struct BSRows: View {
    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<80, id: \.self) { i in
                Text("Row \(i)").frame(maxWidth: .infinity, minHeight: 44, maxHeight: 44)
                    .background(i % 2 == 0 ? Color.blue.opacity(0.15) : Color.green.opacity(0.15))
                    .id("row.\(i)")
            }
        }
    }
}

private struct BSNativeList: View {
    var body: some View {
        ScrollView {
            BSRows().background(GeometryReader { g in
                let _ = BSProbe.shared.noteNative(-g.frame(in: .named("bs.native")).minY)
                Color.clear
            })
        }
        .coordinateSpace(name: "bs.native")
    }
}

/// `-ZTronBSYield`: the scroll view off while the sheet is not in its top position.
private struct BSYield: ViewModifier {
    let notTop: Bool
    @ViewBuilder func body(content: Content) -> some View {
        switch BSArgs.yield {
        case "ztronNotTop": content.ztronScrollDisabled(notTop)
        case "nativeNotTop": if #available(iOS 16, *) { content.scrollDisabled(notTop) } else { content }
        default: content
        }
    }
}

struct BottomSheetScreen: View {
    @State private var position = BSArgs.position(BSArgs.start)
    @State private var info = ""
    @State private var state = ZTronScrollState()

    private var isTop: Bool { BSArgs.name(position) == "top" }

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 14) {
                Button("Snapshot") { info = BSProbe.shared.summary }.accessibilityIdentifier("bs.snapshot")
                Button("Reset") { BSProbe.shared.reset() }.accessibilityIdentifier("bs.reset")
            }
            Text(info).font(.system(size: 9)).lineLimit(4).frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("bs.info").accessibilityValue(info)
            Text(label).font(.caption)
            Spacer()
        }
        .padding(.top, 50)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .bottomSheet(
            bottomSheetPosition: Binding(get: { position }, set: { position = $0; BSProbe.shared.moved(to: $0) }),
            switchablePositions: BSArgs.positions.map(\.value),
            headerContent: { Text("Header").font(.headline).padding(.vertical, 4).accessibilityIdentifier("bs.header") },
            mainContent: { sheetContent }
        )
        .enableContentDrag(BSArgs.contentDrag || (BSArgs.contentDragNotTop && !isTop))
        .enableAppleScrollBehavior(BSArgs.apple)
        .onAppear { BSProbe.shared.moved(to: position) }
    }

    private var label: String {
        (BSArgs.apple ? "apple scroll behaviour (library wrapper)" : BSArgs.native ? "native ScrollView" : "ZTronScrollView")
            + (BSArgs.contentDrag ? " + content drag" : BSArgs.contentDragNotTop ? " + content drag below top" : "") + (BSArgs.yield == "none" ? "" : " + \(BSArgs.yield)")
    }

    @ViewBuilder private var sheetContent: some View {
        Group {
            if BSArgs.apple {
                BSRows()
            } else if BSArgs.native {
                BSNativeList().modifier(BSYield(notTop: !isTop))
            } else {
                ZTronScrollView(.vertical, state: state) { BSRows() }
                    .defaultScrollAnchor(BSArgs.sizeAnchorTop ? .top : nil, for: .sizeChanges)
                    .modifier(BSYield(notTop: !isTop))
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("bs.scroller")
        #if canImport(UIKit)
        .background(BSSampler(state: BSArgs.native || BSArgs.apple ? nil : state))
        #endif
        .onAppear { state.delegate = BSProbe.shared }
    }
}
