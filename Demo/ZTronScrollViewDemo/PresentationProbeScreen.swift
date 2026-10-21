import SwiftUI

/// `-ZTronScreen presentation` (SHEET-s3, D47): what `EnvironmentValues.isPresented` (iOS 15) and `presentationMode` read in each presentation
/// context a bottom sheet can live in, so a library rule keyed on them can be judged. Each context prints `tag: isPresented=0|1 pm=0|1` into a
/// label `pres.<tag>`; `PresentationUITests` presents them one by one and prints the values.
private struct PresentationReadout: View {
    let tag: String
    @Environment(\.isPresented) private var presented
    @Environment(\.presentationMode) private var mode
    var body: some View {
        Text("\(tag): isPresented=\(presented ? 1 : 0) pm=\(mode.wrappedValue.isPresented ? 1 : 0)")
            .accessibilityIdentifier("pres.\(tag)")
            .padding()
    }
}

struct PresentationProbeScreen: View {
    @State private var sheet = false
    @State private var sheetNav = false
    @State private var cover = false
    @State private var popover = false

    var body: some View {
        NavigationView {
            VStack(spacing: 12) {
                PresentationReadout(tag: "root")
                Button("Sheet") { sheet = true }.accessibilityIdentifier("pres.sheet")
                Button("SheetNav") { sheetNav = true }.accessibilityIdentifier("pres.sheetNav")
                Button("Cover") { cover = true }.accessibilityIdentifier("pres.cover")
                Button("Popover") { popover = true }.accessibilityIdentifier("pres.popover")
                NavigationLink("Push", destination: PresentationReadout(tag: "push")).accessibilityIdentifier("pres.push")
                TabView {
                    PresentationReadout(tag: "tabPage").tabItem { Text("A") }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: 80)
            }
            .navigationTitle("Presentation")
        }
        .navigationViewStyle(.stack)
        .sheet(isPresented: $sheet) { PresentationReadout(tag: "sheet") }
        .sheet(isPresented: $sheetNav) {
            NavigationView {
                VStack {
                    PresentationReadout(tag: "sheetNavRoot")
                    NavigationLink("Push", destination: PresentationReadout(tag: "sheetNavPush")).accessibilityIdentifier("pres.sheetNavPush")
                    TabView {
                        PresentationReadout(tag: "sheetTabPage").tabItem { Text("A") }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .frame(height: 80)
                }
            }
            .navigationViewStyle(.stack)
        }
        .fullScreenCover(isPresented: $cover) {
            VStack {
                PresentationReadout(tag: "cover")
                Button("Close") { cover = false }
            }
        }
        .popover(isPresented: $popover) { PresentationReadout(tag: "popover") }
    }
}
