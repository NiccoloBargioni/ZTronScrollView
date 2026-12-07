import SwiftUI
import AppKit

// Does a flexible frame with an ideal width propose that ideal width to its child under an unspecified (ideal) query,
// while a concrete proposal lays the child out at the proposal? (i28 x i15b: measure at W while laid out at W*s.)
let long = "Lorem ipsum dolor sit amet consectetur adipiscing elit sed do eiusmod tempor incididunt ut labore"
@MainActor var laid: [String: CGSize] = [:]

struct Rep: ViewModifier {
    let key: String
    func body(content: Content) -> some View {
        content.background(GeometryReader { g in
            Color.clear.preference(key: K.self, value: [key: g.size])
        })
    }
}
struct K: PreferenceKey {
    static let defaultValue: [String: CGSize] = [:]
    static func reduce(value: inout [String: CGSize], nextValue: () -> [String: CGSize]) { value.merge(nextValue()) { $1 } }
}

@MainActor func fitting<V: View>(_ v: V) -> CGSize { NSHostingView(rootView: v).fittingSize }
@MainActor func layout<V: View>(_ v: V, _ size: CGSize) -> [String: CGSize] {
    var got: [String: CGSize] = [:]
    let h = NSHostingView(rootView: v.onPreferenceChange(K.self) { p in MainActor.assumeIsolated { got = p } })
    h.frame = CGRect(origin: .zero, size: size)
    h.layoutSubtreeIfNeeded()
    RunLoop.main.run(until: Date().addingTimeInterval(0.2))
    h.layoutSubtreeIfNeeded()
    return got
}

@MainActor func run() {
    let t = Text(long).font(.system(size: 13))
    print("text ideal (nil,nil):", fitting(t))
    print("text fixed width 100:", fitting(t.frame(width: 100)))
    print("text fixed width 150:", fitting(t.frame(width: 150)))
    // 1. ideal query through a flex frame with idealWidth 100
    print("flex(ideal 100) fitting:", fitting(t.frame(minWidth: 0, idealWidth: 100, maxWidth: .infinity)))
    // 2. same frame under a concrete proposal 150 wide: the text's laid-out size
    let v2 = t.modifier(Rep(key: "text")).frame(minWidth: 0, idealWidth: 100, maxWidth: .infinity).modifier(Rep(key: "frame"))
        .frame(width: 150).fixedSize(horizontal: false, vertical: true)
    print("flex(ideal 100) in a 150 proposal, vertical fixedSize:", layout(v2, CGSize(width: 400, height: 400)))
    // 3. aspectRatio(nil, .fit) over the flex frame: the box ratio from the ideal size
    let v3 = t.modifier(Rep(key: "text")).frame(minWidth: 0, idealWidth: 100, maxWidth: .infinity)
        .aspectRatio(nil, contentMode: .fit).modifier(Rep(key: "box"))
    print("aspectRatio(nil,.fit) over flex(ideal 100), slot 300x400:", layout(v3, CGSize(width: 300, height: 400)))
    // 4. the decoupled box: outer fixed proposal W*s = 150 to a flex(ideal W = 100); vertical fixedSize asks (150, nil)
    let v4 = t.modifier(Rep(key: "text")).frame(minWidth: 0, idealWidth: 100, maxWidth: .infinity)
        .fixedSize(horizontal: true, vertical: true).modifier(Rep(key: "fixedBoth"))
    print("fixedSize(both) over flex(ideal 100):", layout(v4, CGSize(width: 300, height: 400)))
}
@main struct Main { @MainActor static func main() { _ = NSApplication.shared; run() } }
