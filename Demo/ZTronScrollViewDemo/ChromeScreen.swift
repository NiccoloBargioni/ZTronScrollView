import SwiftUI
import ZTronScrollView

/// M8-7: system chrome beside native (`-ZTronChromeMode native|ours`). A `TabView` (tab bar minimizing on scroll down,
/// 26+) holding a `NavigationStack` with a large title over 40 rows; the toolbar flashes the indicators, toggles clip and
/// margins, and scrolls to the top. `chrome.info` (refreshed by `chrome.snapshot`) lists the `onZTronScrollChromeChange`
/// hooks and the offset; the UI tests read the navigation and tab bars' frames from XCUI.
struct ChromeScreen: View {
    static var mode: String {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-ZTronChromeMode"), i + 1 < a.count { return a[i + 1] }
        return "ours"
    }

    var body: some View {
        let tabs = TabView {
            ChromeTab().tabItem { Label("Chrome", systemImage: "list.bullet") }
            Text("Other").tabItem { Label("Other", systemImage: "circle") }
        }
        if #available(iOS 26, *) {
            tabs.tabBarMinimizeBehavior(.onScrollDown)
        } else {
            tabs
        }
    }
}

private struct ChromeTab: View {
    @State private var hooks = ZTronScrollChromeHooks()
    @State private var hookCount = 0
    @State private var flash = 0
    @State private var clip = false
    @State private var margins = false
    @State private var info = ""
    private let state = ZTronScrollState()

    var body: some View {
        navigation {
            scroller
                .onZTronScrollChromeChange { hooks = $0; hookCount += 1 }
                .navigationTitle("Chrome")
                .navigationBarTitleDisplayMode(.large)
                .toolbar {
                    ToolbarItemGroup(placement: .navigationBarTrailing) {
                        Button("flash") { flash += 1 }.accessibilityIdentifier("chrome.flash")
                        Button("clip") { clip.toggle() }.accessibilityIdentifier("chrome.clip")
                        Button("margins") { margins.toggle() }.accessibilityIdentifier("chrome.margins")
                        Button("top") { _ = state.scrollToTop(animated: true) }.accessibilityIdentifier("chrome.top")
                        Button("snapshot") { snapshot() }.accessibilityIdentifier("chrome.snapshot")
                    }
                }
                .safeAreaInset(edge: .bottom) {
                    Text(info).font(.system(size: 9)).frame(maxWidth: .infinity, minHeight: 20).background(.bar)
                        .accessibilityIdentifier("chrome.info").accessibilityValue(info)
                }
        }
    }

    @ViewBuilder private func navigation<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        if #available(iOS 16, *) {
            NavigationStack { content() }
        } else {
            NavigationView { content() }.navigationViewStyle(.stack)
        }
    }

    private func snapshot() {
        info = "mode=\(ChromeScreen.mode) atTop=\(hooks.isAtTop) dir=\(hooks.scrollDirection) over=\(Int(hooks.topOvershoot))"
            + " hooks=\(hookCount) y=\(Int(state.contentOffset.y)) inset=\(Int(state.adjustedContentInset.top))"
    }

    private var rows: some View {
        LazyVStack(spacing: 0) {
            ForEach(0..<40) { i in
                Text("Row \(i)").frame(maxWidth: .infinity, minHeight: 50).background(Color(white: i % 2 == 0 ? 0.95 : 0.85))
                    .accessibilityIdentifier("chrome.row.\(i)")
            }
        }
    }

    @ViewBuilder private var scroller: some View {
        if ChromeScreen.mode == "native" {
            nativeScroller
        } else {
            ZTronScrollView(state: state) { rows }
                .scrollIndicatorsFlash(trigger: flash)
                .scrollClipDisabled(clip)
                .contentMargins(.horizontal, margins ? 24 : 0, for: .scrollContent)
        }
    }

    @ViewBuilder private var nativeScroller: some View {
        if #available(iOS 17, *) {
            ScrollView { rows }
                .scrollIndicatorsFlash(trigger: flash)
                .scrollClipDisabled(clip)
                .contentMargins(.horizontal, margins ? 24 : 0, for: .scrollContent)
        } else {
            ScrollView { rows }
        }
    }
}
