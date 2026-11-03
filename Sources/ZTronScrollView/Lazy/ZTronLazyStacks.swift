import SwiftUI

// The virtualizing lazy containers (SPEC S8 "Lazy containers", design M9). SwiftUI's lazy stacks and grids are lazy only
// inside SwiftUI's own `ScrollView`; inside a `ZTronScrollView` they load every child. These containers materialize only
// the lines of a window around the visible rect, measure each materialized view (`LazyRowMeasure`) and place it from a
// geometry model that holds a length for every line, measured or estimated (`LazyLayoutModel`).
//
// M9 (a1): the data-driven forms, on every OS. Pinned headers and footers, `scrollTo` refinement and the offset rules of a
// flush arrive with (a2) and (b): `pinnedViews` is accepted and stored, and headers and footers are ordinary lines until
// then. Outside a `ZTronScrollView` (no scroll state in the environment) the containers load every line, as a native lazy
// stack outside a scroll view does.

// MARK: - Public surface

/// A vertical stack that materializes only the rows near the visible part of the enclosing ``ZTronScrollView``.
/// The parameters are those of SwiftUI's `LazyVStack`; the rows come from data.
public struct ZTronLazyVStack<Content: View>: View {
    private let content: Content
    public var body: some View { content }
}

/// A horizontal stack that materializes only the columns near the visible part of the enclosing ``ZTronScrollView``.
public struct ZTronLazyHStack<Content: View>: View {
    private let content: Content
    public var body: some View { content }
}

/// A vertically growing grid (`LazyVGrid`'s column rules) that materializes only the rows near the visible part of the
/// enclosing ``ZTronScrollView``.
public struct ZTronLazyVGrid<Content: View>: View {
    private let content: Content
    public var body: some View { content }
}

/// A horizontally growing grid (`LazyHGrid`'s row rules) that materializes only the columns near the visible part of the
/// enclosing ``ZTronScrollView``.
public struct ZTronLazyHGrid<Content: View>: View {
    private let content: Content
    public var body: some View { content }
}

extension ZTronLazyVStack {
    public init<Data: RandomAccessCollection, ID: Hashable, Row: View>(
        _ data: Data, id: KeyPath<Data.Element, ID>, alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil,
        pinnedViews: PinnedScrollableViews = .init(), @ViewBuilder row: @escaping (Data.Element) -> Row
    ) where Content == ZTronLazyRows<Data, ID, Row> {
        content = ZTronLazyRows(data: data, id: id, spec: .vertical(alignment, spacing, pinnedViews), row: row)
    }

    public init<Data: RandomAccessCollection, Row: View>(
        _ data: Data, alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil,
        pinnedViews: PinnedScrollableViews = .init(), @ViewBuilder row: @escaping (Data.Element) -> Row
    ) where Data.Element: Identifiable, Content == ZTronLazyRows<Data, Data.Element.ID, Row> {
        self.init(data, id: \.id, alignment: alignment, spacing: spacing, pinnedViews: pinnedViews, row: row)
    }

    public init<S: RandomAccessCollection, SID: Hashable, R: RandomAccessCollection, RID: Hashable, Header: View, Footer: View, Row: View>(
        sections: S, id: KeyPath<S.Element, SID>, rows: KeyPath<S.Element, R>, rowID: KeyPath<R.Element, RID>,
        alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = .init(),
        @ViewBuilder header: @escaping (S.Element) -> Header, @ViewBuilder footer: @escaping (S.Element) -> Footer,
        @ViewBuilder row: @escaping (R.Element) -> Row
    ) where Content == ZTronLazySections<S, SID, R, RID, Header, Footer, Row> {
        content = ZTronLazySections(sections: sections, id: id, rows: rows, rowID: rowID,
                                    spec: .vertical(alignment, spacing, pinnedViews), header: header, footer: footer, row: row)
    }

    public init<S: RandomAccessCollection, SID: Hashable, R: RandomAccessCollection, RID: Hashable, Header: View, Row: View>(
        sections: S, id: KeyPath<S.Element, SID>, rows: KeyPath<S.Element, R>, rowID: KeyPath<R.Element, RID>,
        alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = .init(),
        @ViewBuilder header: @escaping (S.Element) -> Header, @ViewBuilder row: @escaping (R.Element) -> Row
    ) where Content == ZTronLazySections<S, SID, R, RID, Header, EmptyView, Row> {
        self.init(sections: sections, id: id, rows: rows, rowID: rowID, alignment: alignment, spacing: spacing,
                  pinnedViews: pinnedViews, header: header, footer: { _ in EmptyView() }, row: row)
    }
}

extension ZTronLazyHStack {
    public init<Data: RandomAccessCollection, ID: Hashable, Row: View>(
        _ data: Data, id: KeyPath<Data.Element, ID>, alignment: VerticalAlignment = .center, spacing: CGFloat? = nil,
        pinnedViews: PinnedScrollableViews = .init(), @ViewBuilder row: @escaping (Data.Element) -> Row
    ) where Content == ZTronLazyRows<Data, ID, Row> {
        content = ZTronLazyRows(data: data, id: id, spec: .horizontal(alignment, spacing, pinnedViews), row: row)
    }

    public init<Data: RandomAccessCollection, Row: View>(
        _ data: Data, alignment: VerticalAlignment = .center, spacing: CGFloat? = nil,
        pinnedViews: PinnedScrollableViews = .init(), @ViewBuilder row: @escaping (Data.Element) -> Row
    ) where Data.Element: Identifiable, Content == ZTronLazyRows<Data, Data.Element.ID, Row> {
        self.init(data, id: \.id, alignment: alignment, spacing: spacing, pinnedViews: pinnedViews, row: row)
    }

    public init<S: RandomAccessCollection, SID: Hashable, R: RandomAccessCollection, RID: Hashable, Header: View, Footer: View, Row: View>(
        sections: S, id: KeyPath<S.Element, SID>, rows: KeyPath<S.Element, R>, rowID: KeyPath<R.Element, RID>,
        alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = .init(),
        @ViewBuilder header: @escaping (S.Element) -> Header, @ViewBuilder footer: @escaping (S.Element) -> Footer,
        @ViewBuilder row: @escaping (R.Element) -> Row
    ) where Content == ZTronLazySections<S, SID, R, RID, Header, Footer, Row> {
        content = ZTronLazySections(sections: sections, id: id, rows: rows, rowID: rowID,
                                    spec: .horizontal(alignment, spacing, pinnedViews), header: header, footer: footer, row: row)
    }

    public init<S: RandomAccessCollection, SID: Hashable, R: RandomAccessCollection, RID: Hashable, Header: View, Row: View>(
        sections: S, id: KeyPath<S.Element, SID>, rows: KeyPath<S.Element, R>, rowID: KeyPath<R.Element, RID>,
        alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = .init(),
        @ViewBuilder header: @escaping (S.Element) -> Header, @ViewBuilder row: @escaping (R.Element) -> Row
    ) where Content == ZTronLazySections<S, SID, R, RID, Header, EmptyView, Row> {
        self.init(sections: sections, id: id, rows: rows, rowID: rowID, alignment: alignment, spacing: spacing,
                  pinnedViews: pinnedViews, header: header, footer: { _ in EmptyView() }, row: row)
    }
}

extension ZTronLazyVGrid {
    public init<Data: RandomAccessCollection, ID: Hashable, Row: View>(
        columns: [GridItem], _ data: Data, id: KeyPath<Data.Element, ID>, alignment: HorizontalAlignment = .center,
        spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = .init(), @ViewBuilder row: @escaping (Data.Element) -> Row
    ) where Content == ZTronLazyRows<Data, ID, Row> {
        content = ZTronLazyRows(data: data, id: id, spec: .verticalGrid(columns, alignment, spacing, pinnedViews), row: row)
    }

    public init<Data: RandomAccessCollection, Row: View>(
        columns: [GridItem], _ data: Data, alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil,
        pinnedViews: PinnedScrollableViews = .init(), @ViewBuilder row: @escaping (Data.Element) -> Row
    ) where Data.Element: Identifiable, Content == ZTronLazyRows<Data, Data.Element.ID, Row> {
        self.init(columns: columns, data, id: \.id, alignment: alignment, spacing: spacing, pinnedViews: pinnedViews, row: row)
    }

    public init<S: RandomAccessCollection, SID: Hashable, R: RandomAccessCollection, RID: Hashable, Header: View, Footer: View, Row: View>(
        columns: [GridItem], sections: S, id: KeyPath<S.Element, SID>, rows: KeyPath<S.Element, R>, rowID: KeyPath<R.Element, RID>,
        alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = .init(),
        @ViewBuilder header: @escaping (S.Element) -> Header, @ViewBuilder footer: @escaping (S.Element) -> Footer,
        @ViewBuilder row: @escaping (R.Element) -> Row
    ) where Content == ZTronLazySections<S, SID, R, RID, Header, Footer, Row> {
        content = ZTronLazySections(sections: sections, id: id, rows: rows, rowID: rowID,
                                    spec: .verticalGrid(columns, alignment, spacing, pinnedViews), header: header, footer: footer, row: row)
    }

    public init<S: RandomAccessCollection, SID: Hashable, R: RandomAccessCollection, RID: Hashable, Header: View, Row: View>(
        columns: [GridItem], sections: S, id: KeyPath<S.Element, SID>, rows: KeyPath<S.Element, R>, rowID: KeyPath<R.Element, RID>,
        alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = .init(),
        @ViewBuilder header: @escaping (S.Element) -> Header, @ViewBuilder row: @escaping (R.Element) -> Row
    ) where Content == ZTronLazySections<S, SID, R, RID, Header, EmptyView, Row> {
        self.init(columns: columns, sections: sections, id: id, rows: rows, rowID: rowID, alignment: alignment, spacing: spacing,
                  pinnedViews: pinnedViews, header: header, footer: { _ in EmptyView() }, row: row)
    }
}

extension ZTronLazyHGrid {
    public init<Data: RandomAccessCollection, ID: Hashable, Row: View>(
        rows: [GridItem], _ data: Data, id: KeyPath<Data.Element, ID>, alignment: VerticalAlignment = .center,
        spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = .init(), @ViewBuilder row: @escaping (Data.Element) -> Row
    ) where Content == ZTronLazyRows<Data, ID, Row> {
        content = ZTronLazyRows(data: data, id: id, spec: .horizontalGrid(rows, alignment, spacing, pinnedViews), row: row)
    }

    public init<Data: RandomAccessCollection, Row: View>(
        rows: [GridItem], _ data: Data, alignment: VerticalAlignment = .center, spacing: CGFloat? = nil,
        pinnedViews: PinnedScrollableViews = .init(), @ViewBuilder row: @escaping (Data.Element) -> Row
    ) where Data.Element: Identifiable, Content == ZTronLazyRows<Data, Data.Element.ID, Row> {
        self.init(rows: rows, data, id: \.id, alignment: alignment, spacing: spacing, pinnedViews: pinnedViews, row: row)
    }
}

// MARK: - Content types

/// The rows of a data-driven lazy container (the `Content` of its data-driven inits).
public struct ZTronLazyRows<Data: RandomAccessCollection, ID: Hashable, Row: View>: View {
    let data: Data
    let id: KeyPath<Data.Element, ID>
    let spec: LazySpec
    let row: (Data.Element) -> Row
    @StateObject private var holder = LazyModelHolder()
    @Environment(\.ztronLazyConfiguration) private var config

    init(data: Data, id: KeyPath<Data.Element, ID>, spec: LazySpec, row: @escaping (Data.Element) -> Row) {
        self.data = data
        self.id = id
        self.spec = spec
        self.row = row
    }

    /// Runs when the parent rebuilds this value (the data may have changed): syncs the model's shape. The window and
    /// flushes re-run only the inner container (its own `@State`), never this body.
    public var body: some View {
        let model = holder.model(for: spec.axis)
        let data = data, id = id, row = row
        let start = data.startIndex
        model.sync(count: data.count) { AnyHashable(data[data.index(start, offsetBy: $0)][keyPath: id]) }
        spec.configure(model, config: config)
        return LazyContainer(model: model, alignment: spec.alignment, config: config) { slot in
            if case .item(let i) = slot { row(data[data.index(start, offsetBy: i)]) }
        }
    }
}

/// The sections of a data-driven lazy container: per section an optional header, its rows and an optional footer
/// (`EmptyView` means none).
public struct ZTronLazySections<S: RandomAccessCollection, SID: Hashable, R: RandomAccessCollection, RID: Hashable,
                                Header: View, Footer: View, Row: View>: View {
    let sections: S
    let id: KeyPath<S.Element, SID>
    let rows: KeyPath<S.Element, R>
    let rowID: KeyPath<R.Element, RID>
    let spec: LazySpec
    let header: (S.Element) -> Header
    let footer: (S.Element) -> Footer
    let row: (R.Element) -> Row
    @StateObject private var holder = LazyModelHolder()
    @Environment(\.ztronLazyConfiguration) private var config

    init(sections: S, id: KeyPath<S.Element, SID>, rows: KeyPath<S.Element, R>, rowID: KeyPath<R.Element, RID>,
         spec: LazySpec, header: @escaping (S.Element) -> Header, footer: @escaping (S.Element) -> Footer,
         row: @escaping (R.Element) -> Row) {
        self.sections = sections
        self.id = id
        self.rows = rows
        self.rowID = rowID
        self.spec = spec
        self.header = header
        self.footer = footer
        self.row = row
    }

    public var body: some View {
        let model = holder.model(for: spec.axis)
        let sections = Array(sections)
        let rowCollections = sections.map { $0[keyPath: rows] }
        var starts: [Int] = [], total = 0
        for r in rowCollections { starts.append(total); total += r.count }
        let hasHeader = Header.self != EmptyView.self, hasFooter = Footer.self != EmptyView.self
        let rowID = rowID, header = header, footer = footer, row = row
        // The section and the row within it of a flat item index (binary search on the section starts).
        let locate: (Int) -> (Int, R.Element) = { flat in
            var lo = 0, hi = starts.count - 1
            while lo < hi { let mid = (lo + hi + 1) / 2; if starts[mid] <= flat { lo = mid } else { hi = mid - 1 } }
            let rs = rowCollections[lo]
            return (lo, rs[rs.index(rs.startIndex, offsetBy: flat - starts[lo])])
        }
        model.sync(sections: rowCollections.map { LazySectionShape(items: $0.count, hasHeader: hasHeader, hasFooter: hasFooter) },
                   sectionIDs: sections.map { AnyHashable($0[keyPath: id]) }, itemCount: total) {
            AnyHashable(locate($0).1[keyPath: rowID])
        }
        spec.configure(model, config: config)
        return LazyContainer(model: model, alignment: spec.alignment, config: config) { slot in
            switch slot {
            case .header(let s): header(sections[s])
            case .footer(let s): footer(sections[s])
            case .item(let i): row(locate(i).1)
            }
        }
    }
}

// MARK: - Engine

/// Holds the container's model for the lifetime of its view (never observed: no `@Published`).
@MainActor
final class LazyModelHolder: ObservableObject {
    private var model: LazyLayoutModel?

    func model(for axis: Axis) -> LazyLayoutModel {
        if let model, model.axis == axis { return model }
        let m = LazyLayoutModel(axis: axis)
        model = m
        return m
    }
}

/// What a container's parameters say about its lines: axis, cross-axis alignment, spacing and lanes.
struct LazySpec {
    /// SwiftUI's spacing for `spacing: nil` between lazy stack rows and grid lines (and grid lanes, `GridItem.spacing`).
    static let defaultSpacing: CGFloat = 8

    var axis: Axis
    /// The cells' alignment (a stack's cross-axis alignment; a grid's default cell alignment, centred on the main axis).
    var alignment: Alignment
    var spacing: CGFloat?
    var lanes: [LazyLaneSpec]?
    /// Stored for M9 (b) (pinned headers and footers); not applied in (a1).
    var pinnedViews: PinnedScrollableViews

    static func vertical(_ a: HorizontalAlignment, _ spacing: CGFloat?, _ pinned: PinnedScrollableViews) -> LazySpec {
        LazySpec(axis: .vertical, alignment: Alignment(horizontal: a, vertical: .top), spacing: spacing, lanes: nil, pinnedViews: pinned)
    }
    static func horizontal(_ a: VerticalAlignment, _ spacing: CGFloat?, _ pinned: PinnedScrollableViews) -> LazySpec {
        LazySpec(axis: .horizontal, alignment: Alignment(horizontal: .leading, vertical: a), spacing: spacing, lanes: nil, pinnedViews: pinned)
    }
    static func verticalGrid(_ columns: [GridItem], _ a: HorizontalAlignment, _ spacing: CGFloat?,
                             _ pinned: PinnedScrollableViews) -> LazySpec {
        LazySpec(axis: .vertical, alignment: Alignment(horizontal: a, vertical: .center), spacing: spacing,
                 lanes: columns.map(LazyLaneSpec.init), pinnedViews: pinned)
    }
    static func horizontalGrid(_ rows: [GridItem], _ a: VerticalAlignment, _ spacing: CGFloat?,
                               _ pinned: PinnedScrollableViews) -> LazySpec {
        LazySpec(axis: .horizontal, alignment: Alignment(horizontal: .center, vertical: a), spacing: spacing,
                 lanes: rows.map(LazyLaneSpec.init), pinnedViews: pinned)
    }

    @MainActor
    func configure(_ model: LazyLayoutModel, config: ZTronLazyConfiguration) {
        model.configure(spacing: spacing ?? Self.defaultSpacing, lanes: lanes, laneSpacing: Self.defaultSpacing,
                        laneAlignment: 0.5, estimate: config.resolvedEstimate)
    }
}

/// The container: its body depends on the window, the layout version and its own frame only (all cold), builds the cells
/// of the window and places them (`VirtualLayout` on 16+, `LazyFallbackLayout` on 15 / forced). Rows are built here,
/// never in a per-frame leaf (D42), and an unchanged row value is not re-evaluated when this body re-runs (R2).
struct LazyContainer<Cell: View>: View {
    let model: LazyLayoutModel
    let alignment: Alignment
    let config: ZTronLazyConfiguration
    let cell: (LazySlot) -> Cell
    @Environment(\.ztronScrollState) private var state
    @State private var window: LazyWindow?
    @State private var version = 0
    @State private var frame: LazyContainerFrame?

    init(model: LazyLayoutModel, alignment: Alignment, config: ZTronLazyConfiguration,
         @ViewBuilder cell: @escaping (LazySlot) -> Cell) {
        self.model = model
        self.alignment = alignment
        self.config = config
        self.cell = cell
    }

    var body: some View {
        #if DEBUG
        ZTronRenderCounters.increment("lazy.containerBody")
        #endif
        _ = version
        let scrollState = state
        if let frame { model.origin = frame.origin }
        let usesGeometryChange = scrollState?.usesGeometryChange ?? ZTronAvailability.isAvailable(.geometryChange)
        let usesLayout = scrollState?.usesLayoutProtocol ?? ZTronAvailability.isAvailable(.layoutProtocol)
        _ = window
        let w = currentWindow(scrollState)
        model.setCrossLength(w.crossLength)
        let cells = model.cells(in: w)
        return placed(cells, usesGeometryChange: usesGeometryChange, usesLayout: usesLayout)
            .modifier(LazyContainerFrameObserver(axis: model.axis, usesGeometryChange: usesGeometryChange) { new in
                if new != frame { frame = new }
            })
            .background(probe(scrollState))
            .onAppear { attach(scrollState) }
            .onDisappear { detach() }
    }

    /// The window for this body: the probe's formula on the current geometry (peeked, untracked) with the current cold
    /// inputs. The `@State` window the probe writes is only the trigger, so a probe value delivered late (the `onAppear`
    /// of a first body, computed before the container's frame was known) can never stick, and the first body has rows.
    /// Without a scroll state, every line.
    private func currentWindow(_ s: ZTronScrollState?) -> LazyWindow {
        guard let s else { return .everything(crossLength: frame?.crossLength ?? 0) }
        return LazyLayoutModel.window(geometry: s.peekGeometry(), input: probeInput(s))
    }

    private func probeInput(_ s: ZTronScrollState) -> LazyProbeInput {
        let cross: CGFloat
        if let frame { cross = frame.crossLength } else {
            let viewport = s.peekGeometry().containerSize
            cross = model.axis == .vertical ? viewport.width : viewport.height
        }
        return LazyProbeInput(axis: model.axis, origin: frame?.origin ?? .zero, crossLength: cross,
                              overscan: config.resolvedOverscan, bucket: config.resolvedBucket)
    }

    /// The probe is only the trigger for hot motion: its window carries no cross length, so the container frame arriving
    /// (a `@State` write that re-runs this body anyway) never fires its `onChange` a second time in the same frame.
    @ViewBuilder
    private func probe(_ s: ZTronScrollState?) -> some View {
        if let s {
            let input = probeInput(s)
            LazyWindowProbe(state: s, input: LazyProbeInput(axis: input.axis, origin: input.origin, crossLength: 0,
                                                            overscan: input.overscan, bucket: input.bucket)) { new in
                guard new != window else { return }
                #if DEBUG
                ZTronRenderCounters.increment("lazy.windowChanges")
                #endif
                window = new
            }
        }
    }

    private func attach(_ s: ZTronScrollState?) {
        model.onFlush = { version &+= 1 }
        let axis = model.axis
        model.visibleSource = { [weak s] in
            guard let g = s?.peekGeometry() else { return nil }
            let u = g.unobscuredRect
            return (g.visibleRect, axis == .vertical ? u.minY : u.minX)
        }
        if let sink = s.flatMap({ ($0 as AnyObject) as? LazyFlushSink }) {
            model.sink = sink
            sink.addLazyProvider(model)
        }
    }

    private func detach() {
        model.sink?.removeLazyProvider(model)
        model.sink = nil
    }

    /// A cell's placement with a grid cell's offset within its line (the cell alignment's main-axis component).
    private func placement(_ c: LazyCell) -> LazyPlacement {
        var p = model.placement(of: c)
        let a = model.alignment(of: c, fallback: alignment)
        let unit: CGFloat
        switch model.axis {
        case .vertical: unit = LazyAlignmentUnit.of(a.vertical) ?? 0.5
        case .horizontal: unit = LazyAlignmentUnit.of(a.horizontal) ?? 0.5
        }
        p.main += model.offsetInLine(of: c, unit: unit)
        return p
    }

    @ViewBuilder
    private func placed(_ cells: [LazyCell], usesGeometryChange: Bool, usesLayout: Bool) -> some View {
        let axis = model.axis, model = model, alignment = alignment
        if usesLayout, #available(iOS 16, *) {
            VirtualLayout(axis: axis, placements: cells.map(placement), total: model.total, crossFallback: model.maxMeasuredCross) {
                ForEach(cells) { c in
                    cell(c.slot)
                        .modifier(LazyRowMeasure(id: c.id, model: model, usesGeometryChange: usesGeometryChange))
                        .modifier(LazyDefaultGuide(alignment: model.alignment(of: c, fallback: alignment), axis: axis))
                        .frame(maxWidth: axis == .vertical ? .infinity : nil, maxHeight: axis == .horizontal ? .infinity : nil,
                               alignment: model.alignment(of: c, fallback: alignment))
                }
            }
        } else {
            LazyFallbackLayout(axis: axis, total: model.total) {
                ForEach(cells) { c in
                    cell(c.slot)
                        .modifier(LazyRowMeasure(id: c.id, model: model, usesGeometryChange: usesGeometryChange))
                        .modifier(LazyDefaultGuide(alignment: model.alignment(of: c, fallback: alignment), axis: axis))
                        .modifier(LazyFallbackCell(axis: axis, placement: placement(c), alignment: model.alignment(of: c, fallback: alignment)))
                }
            }
        }
    }
}
