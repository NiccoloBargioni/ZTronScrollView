import SwiftUI

// Stage 0 SCRATCH (the cost kit's overlay; docs/design/COST-native-parity.md 5.0, item 9: the size sweep).
// `-ZTronCostRowControls 1` gives every row of the short-content pages (ZTron and native) a Button and a Toggle, so the
// sweep can tell a page of 3000 text rows from a page of 3000 rows with controls. The drag of the cost runs starts at the
// row's middle, on its empty part.
enum CostRows {
    static let controls = HeaderDemo.argument("-ZTronCostRowControls", "0") == "1"
}

struct CostControlRow: View {
    let index: Int
    var height: CGFloat = 50
    @State private var on = false

    var body: some View {
        HStack(spacing: 12) {
            Text("Row \(index)")
            Spacer(minLength: 0)
            Button("Tap") { on.toggle() }
            Toggle("", isOn: $on).labelsHidden()
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
        .background(index % 2 == 0 ? Color.blue.opacity(0.12) : Color.green.opacity(0.12))
    }
}
