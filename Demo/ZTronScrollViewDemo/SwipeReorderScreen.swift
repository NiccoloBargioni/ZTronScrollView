import SwiftUI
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
                Text(info).font(.system(size: 8)).lineLimit(3).accessibilityIdentifier("sr.info").accessibilityValue(info)
            }
            .frame(height: 44)
            content
        }
    }

    private func snapshot() {
        info = "mode=\(Self.mode) log=\(log.joined(separator: ",")) order=\(items.prefix(8).map { "\($0.id)" }.joined(separator: "."))"
            + " y=\(Int(state.contentOffset.y))"
    }

    private func row(_ item: Item) -> some View {
        HStack {
            Text("Row \(item.id)")
            Spacer()
        }
        .padding(.horizontal, 16)
        .frame(height: 60)
        .background(Color(white: item.id % 2 == 0 ? 0.95 : 0.85))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("sr.row.\(item.id)")
    }

    @ViewBuilder private func actions(_ item: Item) -> some View {
        Button(role: .destructive) { log.append("delete\(item.id)") } label: { Text("Delete") }
        Button { log.append("flag\(item.id)") } label: { Text("Flag") }.tint(.orange)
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
        case "nativeScroll":
            if #available(iOS 27, *) {
                ScrollView {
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
