import SwiftUI
import ZTronScrollView

/// `-ZTronScreen mixed` (DBG-s5): `ZTronScrollView`s inside SwiftUI's own vertical `ScrollView` (docs/design/NESTED-arbitration.md
/// §6 row B): a horizontal carousel and a vertical list between native bands. `Info` prints the two inner offsets; how far the
/// page itself scrolled is read from the carousel's accessibility frame by `MixedTopologyUITests`.
///
/// `-ZTronMixedPager` (SHEET-s3, D47): a vertical ZTron list inside SwiftUI's own horizontal pager (`TabView` with the page style)
/// instead; `Info` then also prints `tab=` (the pager's selection), which a horizontal swipe over the list changes or not.
/// `-ZTronMixedNav`: a navigation stack whose pushed screen is a full-screen vertical ZTron list (the interactive back swipe starts
/// at the left edge, over the list); with `-ZTronMixedNativeNav` the pushed screen is SwiftUI's own `ScrollView` (the baseline).
struct MixedTopologyScreen: View {
    @State private var carousel = ZTronScrollState()
    @State private var list = ZTronScrollState()
    @State private var info = ""
    @State private var tab = 0
    private let pager = ProcessInfo.processInfo.arguments.contains("-ZTronMixedPager")
    private let nav = ProcessInfo.processInfo.arguments.contains("-ZTronMixedNav")
    private let nativeNav = ProcessInfo.processInfo.arguments.contains("-ZTronMixedNativeNav")

    var body: some View {
        VStack(spacing: 4) {
            Button("Info") {
                info = "cx=\(Int(carousel.contentOffset.x.rounded())) ly=\(Int(list.contentOffset.y.rounded())) tab=\(tab)"
            }
            .accessibilityIdentifier("Info")
            Text(info).font(.caption2).accessibilityIdentifier("mixedInfo").accessibilityValue(info)
            if nav || nativeNav { navBody } else if pager { pagerBody } else { pageBody }
        }
        .padding(8)
    }

    private var rows: some View {
        VStack(spacing: 0) {
            ForEach(0..<40, id: \.self) { Text("Row \($0)").frame(maxWidth: .infinity).padding(.vertical, 10) }
        }
    }

    private var pageBody: some View {
        ScrollView(.vertical) {
            VStack(spacing: 0) {
                Color.red.frame(height: 120)
                ZTronScrollView(.horizontal, state: carousel) {
                    HStack(spacing: 8) {
                        ForEach(0..<20, id: \.self) { i in
                            Text("Card \(i)").frame(width: 120, height: 100).background(Color.blue.opacity(0.3))
                        }
                    }
                }
                .frame(height: 100)
                .accessibilityIdentifier("mixed.carousel")
                Color.green.frame(height: 120)
                ZTronScrollView(.vertical, state: list) { rows }
                    .frame(height: 220)
                    .accessibilityIdentifier("mixed.list")
                Color.orange.frame(height: 900)
            }
        }
        .border(Color.gray)
    }

    @ViewBuilder
    private var pushed: some View {
        if nativeNav {
            ScrollView(.vertical) { rows }.accessibilityIdentifier("mixed.list")
        } else {
            ZTronScrollView(.vertical, state: list) { rows }.accessibilityIdentifier("mixed.list")
        }
    }

    private var navBody: some View {
        NavigationView {
            NavigationLink("Push", destination: pushed.navigationBarTitleDisplayMode(.inline))
                .accessibilityIdentifier("mixed.push")
        }
        .navigationViewStyle(.stack)
    }

    private var pagerBody: some View {
        VStack(spacing: 0) {
            TabView(selection: $tab) {
                ZTronScrollView(.vertical, state: list) { rows }
                    .accessibilityIdentifier("mixed.list")
                    .tag(0)
                Text("Page 2").frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.orange.opacity(0.3)).tag(1)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 360)
            .border(Color.gray)
            Spacer()
        }
    }
}
