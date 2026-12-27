import SwiftUI
import ZTronScrollView

// Stage 0 SCRATCH (the cost kit's overlay, never in the demo's own tree): the LIBRARY in the floor pages' frame, with its
// optional parts switched by a launch-argument mask. The floor pages (`CostFloorScreens.swift`) build the library's
// structure from below with no library code; this page takes the library from above, through its public API only (no
// library file changes), so that a part's cost is the difference between two cells of one build:
//   -ZTronShortHost floorZ -ZTronCostZMask <bits>     (design, appendix B; suite `floor5`)
//   bit 0 (1)    the scroll indicators (off: `showsIndicators: false`)
//   bit 1 (2)    `defaultScrollAnchor(.center, for: .alignment)`, as the demo's page has it
//   bit 2 (4)    the refresher (`refresher(style: .system)`), as the demo's page has it
//   bit 4 (16)   rows whose background does not read the safe area (`FloorPlainRow`, as floor page B1e)
// Mask 0 is the smallest configuration the library has. Mask 7 is the demo's page without a header and without its
// chrome (cell `rel-D-nh`) in the floor pages' frame. The page's content is `FloorRows`, whose body counts itself
// (`floor.rows`): it runs once however far the page is dragged (SPEC S4).
struct CostLibraryPage: View {
    let rows: Int
    static let mask = Int(HeaderDemo.argument("-ZTronCostZMask", "0")) ?? 0

    var body: some View {
        let _ = CostNotes.set("floor.library.mask", String(Self.mask))
        let rows = rows, mask = Self.mask
        var view = ZTronScrollView(.vertical, showsIndicators: mask & 1 != 0) {
            FloorRows(count: rows, plain: mask & 16 != 0)
        }
        if mask & 2 != 0 { view = view.defaultScrollAnchor(.center, for: .alignment) }
        if mask & 4 != 0 { view = view.refresher(style: .system) { await HeaderDemo.load() } }
        return view
    }
}
