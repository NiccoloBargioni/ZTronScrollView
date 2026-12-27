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
//   bit 6 (64)   the page's own state object (the `state:` initialiser), the indicators hidden through the modifier:
//                the control for bit 5
//   bit 5 (32)   on that state object, `contentInsetAdjustmentBehavior = .always`: the viewport consumes EVERY
//                safe-area edge where the default consumes the scroll axis' only. In portrait the layout is the same
//                (no horizontal inset); what may differ is whether a row's background still finds a safe area to
//                resolve through the moving transform (suite `rowsbg`, design 2.18). NOTE floor.library.insets
//   -ZTronShortHost floorZa: the same page with the rows hidden from accessibility (suite `edge2`, design 2.16): with an
//   accessibility client attached (XCUI is one) SwiftUI updates every row's accessibility attachment at a drag's start
//   and lift; a hidden row has none, so the difference to floorZ is that work.
// Mask 0 is the smallest configuration the library has. Mask 7 is the demo's page without a header and without its
// chrome (cell `rel-D-nh`) in the floor pages' frame. The page's content is `FloorRows`, whose body counts itself
// (`floor.rows`): it runs once however far the page is dragged (SPEC S4).
enum CostLibraryMask {
    static let value = Int(HeaderDemo.argument("-ZTronCostZMask", "0")) ?? 0
}

/// Bits 5 and 6: one state object for the page's life.
@MainActor enum CostLibraryState {
    static let shared: ZTronScrollState = {
        let state = ZTronScrollState()
        if CostLibraryMask.value & 32 != 0 { state.contentInsetAdjustmentBehavior = .always }
        return state
    }()
}

/// Generic over its content so that floorZ's view tree stays `ZTronScrollView<FloorRows>` while floorZa wraps the rows.
struct CostLibraryPage<Rows: View>: View {
    let content: Rows

    var body: some View {
        let mask = CostLibraryMask.value
        let _ = CostNotes.set("floor.library.mask", String(mask))
        let content = content
        var view: ZTronScrollView<Rows>
        if mask & 96 != 0 {
            CostNotes.set("floor.library.insets", mask & 32 != 0 ? "always" : "automatic")
            view = ZTronScrollView(.vertical, state: CostLibraryState.shared) {
                content
            }
            if mask & 1 == 0 { view = view.scrollIndicators(.hidden) }
        } else {
            view = ZTronScrollView(.vertical, showsIndicators: mask & 1 != 0) {
                content
            }
        }
        if mask & 2 != 0 { view = view.defaultScrollAnchor(.center, for: .alignment) }
        if mask & 4 != 0 { view = view.refresher(style: .system) { await HeaderDemo.load() } }
        return view
    }
}
