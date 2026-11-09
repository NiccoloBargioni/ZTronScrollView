import SwiftUI
import UIKit
import ZTronScrollView

/// M8-6: swipe actions and reorder, ours beside SwiftUI's own (`-ZTronSRMode`): `list` (a `List`, every OS), `nativeScroll`
/// (27+: `swipeActions` / `reorderable` in a native `ScrollView` + `LazyVStack`), `ztronNative` (27+: the same native
/// modifiers inside a `ZTronScrollView`, open question Q4) and `ours` (`ztronSwipeActions` / `ztronReorderable`). The
/// readout `sr.info` (refreshed by `sr.snapshot`) lists the fired action, the presentation callbacks, the order and the offset.
struct SwipeReorderScreen: View {
    struct Item: Identifiable, Hashable { let id: Int }

    @State private var items = (0..<30).map { Item(id: $0) }
    @State private var log: [String] = []
    @State private var info = ""
    @State private var position: Int?
    /// `ztronNativeClose`: bumped when our view starts a user scroll; `-ZTronSRClose id|disabled|fullSwipe` picks how it
    /// reaches the native swipe (Q4 route probe).
    @State private var closeToken = 0
    static var closeRoute: String {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-ZTronSRClose"), i + 1 < a.count { return a[i + 1] }
        return "id"
    }
    private let state = ZTronScrollState()

    static var mode: String {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-ZTronSRMode"), i + 1 < a.count { return a[i + 1] }
        return "ours"
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("snapshot") { snapshot() }.accessibilityIdentifier("sr.snapshot")
                Button("reset") { items = (0..<30).map { Item(id: $0) }; log = [] }.accessibilityIdentifier("sr.reset")
                Button("jump") { jump(animated: true) }.accessibilityIdentifier("sr.jump")
                Button("jump0") { jump(animated: false) }.accessibilityIdentifier("sr.jump0")
                Text(info).font(.system(size: 8)).lineLimit(3).accessibilityIdentifier("sr.info").accessibilityValue(info)
            }
            .frame(height: 44)
            content
        }
    }

    /// Programmatic scroll by 120 pt (native: `scrollPosition`; ours: the state), to tell a phase-driven close from a
    /// touch-driven one.
    private func jump(animated: Bool) {
        if Self.mode.hasPrefix("native") || Self.mode == "noScroll" {
            if animated { withAnimation { position = (position ?? 0) == 0 ? 2 : 0 } } else { position = (position ?? 0) == 0 ? 2 : 0 }
        } else {
            state.setContentOffset(CGPoint(x: 0, y: state.contentOffset.y == 0 ? 120 : 0), animated: animated)
        }
    }

    private func snapshot() {
        info = "mode=\(Self.mode) log=\(log.joined(separator: ",")) order=\(items.prefix(8).map { "\($0.id)" }.joined(separator: "."))"
            + " y=\(Int(state.contentOffset.y))"
    }

    private func row(_ item: Item) -> some View { SRRow(id: item.id) }

    @ViewBuilder private func actions(_ item: Item) -> some View {
        Button(role: .destructive) { log.append("delete\(item.id)") } label: { Text("Delete") }
        Button { log.append("flag\(item.id)") } label: { Text("Flag") }.tint(.orange)
    }

    @available(iOS 27, *)
    @ViewBuilder private func closable(_ item: Item) -> some View {
        let presented: (Bool) -> Void = { log.append("presented\(item.id)=\($0)") }
        switch Self.closeRoute {
        case "disabled":
            SRDisabledPulse(token: closeToken) { row(item).swipeActions { actions(item) } onPresentationChanged: { presented($0) } }
        case "empty":
            SREmptyPulse(token: closeToken) { closing in
                row(item).swipeActions { if !closing { actions(item) } } onPresentationChanged: { presented($0) }
            }
        case "fullSwipe":
            row(item).swipeActions(allowsFullSwipe: closeToken % 2 == 0) { actions(item) } onPresentationChanged: { presented($0) }
        default:
            row(item).swipeActions { actions(item).id(closeToken) } onPresentationChanged: { presented($0) }
        }
    }

    @ViewBuilder private var content: some View {
        switch Self.mode {
        case "list":
            List {
                ForEach(items) { item in
                    row(item)
                        .listRowInsets(EdgeInsets())
                        .swipeActions { actions(item) }
                }
                .onMove { from, to in items.move(fromOffsets: from, toOffset: to); log.append("move\(Array(from))>\(to)") }
            }
            .listStyle(.plain)
        case "nativeScroll", "nativeDisabled":
            if #available(iOS 27, *) {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(items) { item in
                            row(item).swipeActions { actions(item) } onPresentationChanged: { log.append("presented\(item.id)=\($0)") }
                        }
                        .reorderable()
                    }
                    .scrollTargetLayout()
                }
                .scrollPosition(id: $position, anchor: .top)
                .scrollDisabled(Self.mode == "nativeDisabled")
                .onScrollPhaseChange { _, new in log.append("phase=\(new)") }
                .swipeActionsContainer()
                .reorderContainer(for: Item.self) { difference in log.append("reorder\(difference)") }
            }
        case "nativeSibling":
            if #available(iOS 27, *) {
                VStack(spacing: 0) {
                    ForEach(items.prefix(9)) { item in
                        row(item).swipeActions { actions(item) } onPresentationChanged: { log.append("presented\(item.id)=\($0)") }
                    }
                    Group {
                        if ProcessInfo.processInfo.arguments.contains("-ZTronSRUIKitSibling") {
                            SRUIKitScroll()
                        } else {
                            ScrollView { VStack(spacing: 0) { ForEach(0..<20) { i in Color(white: i % 2 == 0 ? 0.6 : 0.4).frame(height: 40) } } }
                        }
                    }
                        .frame(height: 160)
                        .onScrollPhaseChange { _, new in log.append("phase=\(new)") }
                        .accessibilityIdentifier("sr.sib")
                }
                .swipeActionsContainer()
                .frame(maxHeight: .infinity, alignment: .top)
            }
        case "noScroll":
            if #available(iOS 27, *) {
                VStack(spacing: 0) {
                    ForEach(items.prefix(12)) { item in
                        row(item).swipeActions { actions(item) } onPresentationChanged: { log.append("presented\(item.id)=\($0)") }
                    }
                }
                .swipeActionsContainer()
                .frame(maxHeight: .infinity, alignment: .top)
            }
        case "ztronNativeClose":
            if #available(iOS 27, *) {
                ZTronScrollView(state: state) {
                    LazyVStack(spacing: 0) {
                        ForEach(items) { item in closable(item) }
                    }
                }
                .onZTronScrollPhaseChange { (old: ZTronScrollPhase, new: ZTronScrollPhase) in
                    if new == .interacting, old != .interacting { closeToken += 1; log.append("token\(closeToken)") }
                }
                .swipeActionsContainer()
            }
        case "ztronNative":
            if #available(iOS 27, *) {
                ZTronScrollView(state: state) {
                    LazyVStack(spacing: 0) {
                        ForEach(items) { item in
                            row(item).swipeActions { actions(item) } onPresentationChanged: { log.append("presented\(item.id)=\($0)") }
                        }
                        .reorderable()
                    }
                }
                .swipeActionsContainer()
                .reorderContainer(for: Item.self) { difference in log.append("reorder\(difference)") }
            }
        default:
            ZTronScrollView(state: state) {
                LazyVStack(spacing: 0) {
                    ForEach(items) { item in
                        row(item).ztronSwipeActions { actions(item) } onPresentationChanged: { log.append("presented\(item.id)=\($0)") }
                    }
                    .ztronReorderable()
                }
            }
            .ztronSwipeActionsContainer()
            .ztronReorderContainer(for: items.map(\.id)) { from, to in
                items.move(fromOffsets: from, toOffset: to); log.append("move\(Array(from))>\(to)")
            }
        }
    }
}

/// A row with its own `@State` (a random seed in its accessibility value): a close route must keep it.
private struct SRRow: View {
    let id: Int
    @State private var seed = Int.random(in: 1000...9999)
    var body: some View {
        HStack {
            Text("Row \(id)")
            Spacer()
        }
        .padding(.horizontal, 16)
        .frame(height: 60)
        .background(Color(white: id % 2 == 0 ? 0.95 : 0.85))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("sr.row.\(id)")
        .accessibilityValue("seed\(seed)")
    }
}

/// Disables its content for one run-loop turn after each `token` change.
@available(iOS 27, *)
private struct SRDisabledPulse<C: View>: View {
    let token: Int
    @ViewBuilder let content: () -> C
    @State private var off = false
    var body: some View {
        content().disabled(off).onChange(of: token) { _, _ in
            off = true
            DispatchQueue.main.async { off = false }
        }
    }
}

/// Empties the actions for one run-loop turn after each `token` change.
@available(iOS 27, *)
private struct SREmptyPulse<C: View>: View {
    let token: Int
    @ViewBuilder let content: (Bool) -> C
    @State private var closing = false
    var body: some View {
        content(closing).onChange(of: token) { _, _ in
            closing = true
            DispatchQueue.main.async { closing = false }
        }
    }
}

/// A plain UIKit scroll view (Q4 probe: does a UIKit pan reach the swipe container?).
private struct SRUIKitScroll: UIViewRepresentable {
    func makeUIView(context: Context) -> UIScrollView {
        let v = UIScrollView()
        v.backgroundColor = .gray
        v.contentSize = CGSize(width: 10, height: 800)
        v.alwaysBounceVertical = true
        return v
    }
    func updateUIView(_ v: UIScrollView, context: Context) {}
}
