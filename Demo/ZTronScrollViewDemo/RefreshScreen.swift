import SwiftUI
import ZTronScrollView

/// M8b-2: the refresher gallery (docs/design/M8b-refresh-header.md §3). The section comes from
/// `-ZTronRefreshSection system|default|overlay|custom|completion|loadMore|horizontal|refreshable` (default `system`);
/// every section shows `refresh.actions` and `content.body` and has `Info` / `Reset` buttons that write the readout.
struct RefreshScreen: View {
    static var section: String {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-ZTronRefreshSection"), i + 1 < a.count { return a[i + 1] }
        return "system"
    }

    var body: some View {
        RefreshSectionView(section: Self.section)
    }
}

/// A row that counts its own body: nothing in a pull, hold or reset may run it.
struct RefreshRow: View {
    let index: Int
    var body: some View {
        #if DEBUG
        ZTronRenderCounters.increment("content.body")
        #endif
        return Text("Row \(index)")
            .frame(maxWidth: .infinity, minHeight: 44, maxHeight: 44)
            .background(index % 2 == 0 ? Color.blue.opacity(0.15) : Color.green.opacity(0.15))
    }
}

/// The custom indicator of the `custom` section: the whole state as text, so a test can read it.
struct RefreshLoader: View {
    @Binding var state: ZTronRefreshState
    init(_ state: Binding<ZTronRefreshState>) { _state = state }

    var body: some View {
        let mode: String
        switch state.mode {
        case .notRefreshing: mode = "idle"
        case .pulling: mode = "pulling"
        case .refreshing: mode = "refreshing"
        }
        return HStack(spacing: 6) {
            Circle().fill(Color.orange).frame(width: 12 + 16 * state.dragPosition, height: 12 + 16 * state.dragPosition)
            Text(mode).font(.caption2)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("refresh.custom.mode")
        .accessibilityValue(mode)
    }
}

/// How far the native section is pulled past its top (iOS 18+, `onScrollGeometryChange`): one `rf native pull=` event each
/// time the pull grows past another 10 pt, so a test can read the depth of a pull it cannot see.
struct NativePullLog: ViewModifier {
    @MainActor private static var lastStep = 0

    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.onScrollGeometryChange(for: CGFloat.self) { -($0.contentOffset.y + $0.contentInsets.top) } action: { _, pull in
                let step = max(0, Int(pull / 10))
                #if DEBUG
                if step > Self.lastStep { ZTronRenderCounters.event(String(format: "rf native pull=%.1f", pull)) }
                #endif
                Self.lastStep = step
            }
        } else {
            content
        }
    }
}

/// Where the content's first row is drawn in the scroll view (`rf probe y=`, each change of half a point or more), so a test
/// can compare how far a refresh moves short content in ZTron and in SwiftUI's own ScrollView (DBG-s12).
struct RefreshContentProbe: View {
    static let space = "refresh.probe"
    @MainActor private static var last: CGFloat = .nan

    var body: some View {
        GeometryReader { g in
            let y = g.frame(in: .named(Self.space)).minY
            Color.clear
                .onAppear { Self.log(y) }
                .onChange(of: y) { Self.log($0) }
        }
    }

    @MainActor private static func log(_ y: CGFloat) {
        guard !(abs(y - last) < 0.5) else { return }
        last = y
        #if DEBUG
        ZTronRenderCounters.event(String(format: "rf probe y=%.1f", y))
        #endif
    }
}

/// `defaultScrollAnchor(.center, for: .alignment)` on SwiftUI's ScrollView (iOS 18+; earlier it stays top-aligned).
struct CentredAlignment: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.defaultScrollAnchor(.center, for: .alignment)
        } else {
            content
        }
    }
}

struct RefreshSectionView: View {
    let section: String
    @State private var state = ZTronScrollState()
    @State private var info = ""
    @State private var trace = ""
    @State private var snapshot: [String: Int] = [:]
    @State private var rows = 20
    private static let keys = ["refresh.actions", "content.body", "refresh.host.body", "chromeLeaf.body"]

    /// The simulated load: half a second plus the minimum visible time of the configuration.
    private func load() async {
        try? await Task.sleep(nanoseconds: 600_000_000)
    }

    /// The centred sections' load: long enough for the hold to settle before it ends, so a probe reads where it rests.
    private func slowLoad() async {
        try? await Task.sleep(nanoseconds: 2_500_000_000)
    }

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 8) {
                Button("Reset") { reset() }.accessibilityIdentifier("Reset")
                Button("Info") { readout() }.accessibilityIdentifier("Info")
                Button("Begin") { state.beginRefreshing() }.accessibilityIdentifier("refresh.begin")
                Button("End") { state.endRefreshing() }.accessibilityIdentifier("refresh.end")
            }
            VStack(spacing: 0) {
                ForEach(Self.keys, id: \.self) { CounterRow(key: $0, value: snapshot[$0] ?? 0) }
                Text(info).font(.caption2).accessibilityIdentifier("stateInfo").accessibilityValue(info)
                // The refresher's own DEBUG trace (what it drew and when its state machine moved), read after a gesture.
                Text(trace.isEmpty ? "-" : String(trace.suffix(40))).font(.system(size: 6)).lineLimit(1)
                    .accessibilityIdentifier("refresh.trace").accessibilityValue(trace)
            }
            scroller
                .border(Color.gray)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("refresh.list")
        }
        .font(.caption)
        .padding(6)
        .onAppear {
            #if DEBUG
            ZTronRenderCounters.eventCapacity = 1000
            #endif
        }
    }

    @ViewBuilder private var scroller: some View {
        switch section {
        case "default":
            // The mandatory shape: trailing closure, default loader.
            ZTronScrollView(.vertical, state: state) { column(40) }
                .refresher { await load() }
                .frame(height: 360)
        case "native":
            // Parity reference (`-ZTronRefreshSection native`): SwiftUI's own ScrollView with `.refreshable`. The action counts
            // itself and stamps its start on the system uptime, so a test can tell whether it began under the finger.
            ScrollView { column(40) }
                .refreshable {
                    #if DEBUG
                    ZTronRenderCounters.increment("refresh.actions")
                    ZTronRenderCounters.event(String(format: "rf native action t=%.3f", ProcessInfo.processInfo.systemUptime))
                    #endif
                    await load()
                }
                .modifier(NativePullLog())
                .frame(height: 360)
        case "short":
            // `-ZTronRefreshSection short` (DBG-s12): four rows in a 360 pt viewport, the same refresher on both edges.
            ZTronScrollView(.vertical, state: state) { column(4) }
                .refresher(edges: [.top, .bottom]) { _ in await load() }
                .frame(height: 360)
        case "shortCentred":
            // `-ZTronRefreshSection shortCentred` (DBG-s12): `short` with the content centred; the probe logs where the
            // first row is drawn (`rf probe y=`).
            ZTronScrollView(.vertical, state: state) { column(4).background(RefreshContentProbe()) }
                .defaultScrollAnchor(.center, for: .alignment)
                .refresher(edges: [.top, .bottom]) { _ in await slowLoad() }
                .coordinateSpace(name: RefreshContentProbe.space)
                .frame(height: 360)
        case "nativeCentred":
            // Parity reference for `shortCentred` (iOS 18+ centres content that fits): SwiftUI's ScrollView, `.refreshable`.
            ScrollView { column(4).background(RefreshContentProbe()) }
                .modifier(CentredAlignment())
                .refreshable {
                    #if DEBUG
                    ZTronRenderCounters.increment("refresh.actions")
                    ZTronRenderCounters.event(String(format: "rf native action t=%.3f", ProcessInfo.processInfo.systemUptime))
                    #endif
                    await slowLoad()
                }
                .coordinateSpace(name: RefreshContentProbe.space)
                .frame(height: 360)
        case "overlay":
            ZTronScrollView(.vertical, state: state) {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.indigo, .pink], startPoint: .top, endPoint: .bottom).frame(height: 180)
                    column(40)
                }
            }
            .refresher(overlay: true) { await load() }
            .frame(height: 360)
        case "custom":
            ZTronScrollView(.vertical, state: state) { column(40) }
                .refresher(refreshView: { RefreshLoader($0) }) { await load() }
                .frame(height: 360)
        case "completion":
            ZTronScrollView(.vertical, state: state) { column(40) }
                .refresher { done in
                    DispatchQueue.global().asyncAfter(deadline: .now() + 0.6) { done() }
                }
                .frame(height: 360)
        case "loadMore":
            ZTronScrollView(.vertical, state: state) { column(rows) }
                .refresher { await load(); rows = 20 }
                .refresher(configuration: .loadMore) { await load(); rows += 10 }
                .frame(height: 360)
        case "horizontal":
            ZTronScrollView(.horizontal, state: state) {
                HStack(spacing: 0) {
                    ForEach(0..<20, id: \.self) { i in
                        RefreshRow(index: i).frame(width: 90, height: 120)
                    }
                }
            }
            .refresher { await load() }
            .frame(height: 140)
        case "refreshable":
            // `.refreshable` maps to a `.system` refresher on the top edge.
            ZTronScrollView(.vertical, state: state) { column(40) }
                .refreshable { await load() }
                .frame(height: 360)
        default:
            ZTronScrollView(.vertical, state: state) { column(40) }
                .refresher(style: .system) { await load() }
                .frame(height: 360)
        }
    }

    private func column(_ n: Int) -> some View {
        VStack(spacing: 0) { ForEach(0..<n, id: \.self) { RefreshRow(index: $0) } }
    }

    private func reset() {
        state.stopScrollingAndZooming()
        state.endRefreshing()
        state.setContentOffset(.zero, animated: false)
        rows = 20
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            #if DEBUG
            ZTronRenderCounters.reset()
            #endif
        }
    }

    private func readout() {
        #if DEBUG
        snapshot = ZTronRenderCounters.snapshot
        #endif
        info = String(format: "y=%.1f x=%.1f phase=%d rows=%d", state.contentOffset.y, state.contentOffset.x,
                      state.phase.rawValue, rows)
        #if DEBUG
        trace = ZTronRenderCounters.events.filter { $0.contains(" rf ") }.joined(separator: "\n")
        #endif
    }
}
