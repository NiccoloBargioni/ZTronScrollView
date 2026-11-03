import SwiftUI

/// Per-row cold size observer (design M9 A6, R2): every OS measures a materialized view here, never through the
/// container's `Layout` (D45: a `Layout` measuring its subview re-ran content bodies on 17.5). The size reaches the model
/// one frame after layout and is committed at the next flush.
///
/// 16+: `onGeometryChange` applied to the row itself. R2 (2026-11-03) measured it against a background leaf holding the
/// same observer: no row body re-runs with either, but the background leaf added about 1.5 ms per window change (Debug,
/// 27.0) where the direct modifier stayed within the noise. 15 / forced: a background `GeometryReader` writing to the model
/// directly (no preference, D30); its closure runs on layout changes only, never on motion (SPEC S4 tier table).
struct LazyRowMeasure: ViewModifier {
    let id: AnyHashable
    let model: LazyLayoutModel
    let usesGeometryChange: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        let id = id, model = model
        if usesGeometryChange, #available(iOS 16, *) {
            content.onGeometryChange(for: CGSize.self, of: { $0.size }, action: { size in
                MainActor.assumeIsolated { model.report(id, size: size) }
            })
        } else {
            content.background(
                GeometryReader { proxy in
                    let _ = MainActor.assumeIsolated { model.report(id, size: proxy.size) }
                    Color.clear
                }
            )
        }
    }
}
