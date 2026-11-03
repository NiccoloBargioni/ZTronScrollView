import SwiftUI

// Virtualizing lazy containers: the geometry model (design M9 §2, §4). One model per container, a reference type that is
// never observed: the container's body depends on the cold `LazyWindow` and the layout `version` only (S4), and the
// placement reads the committed positions computed here. Lengths are on the main axis in unscaled content points.

// MARK: - Window

/// The materialization window: bucket indices on the main axis and the snapped cross length the lanes resolve from.
/// Every field is 8 bytes wide, so the value has no padding and SwiftUI's byte compare of a first-seen value is exact (D43).
struct LazyWindow: Equatable {
    var firstBucket: Int
    var lastBucket: Int
    /// The bucket length in content points; `.infinity` materializes every line (no enclosing `ZTronScrollView`: a native
    /// lazy stack outside a scroll view loads every child), 0 materializes none.
    var bucketLength: CGFloat
    var crossLength: CGFloat

    static let empty = LazyWindow(firstBucket: 0, lastBucket: 0, bucketLength: 0, crossLength: 0)
    static func everything(crossLength: CGFloat) -> LazyWindow {
        LazyWindow(firstBucket: 0, lastBucket: 0, bucketLength: .infinity, crossLength: crossLength)
    }
}

/// What the window probe needs besides the hot geometry: all cold (layout and environment changes only).
struct LazyProbeInput: Equatable {
    var axis: Axis
    /// The container's origin in the content space (A10: siblings before it, padding).
    var origin: CGPoint
    var crossLength: CGFloat
    var overscan: CGFloat
    var bucket: CGFloat
}

extension LazyLayoutModel {
    /// Snaps a cross length so sub-point layout noise never changes the window or the measurement key.
    nonisolated static func snapCross(_ length: CGFloat) -> CGFloat {
        guard length.isFinite, length > 0 else { return 0 }
        return (length * 2).rounded() / 2
    }

    /// The window for the whole visible rect (A2: insets, holds and the header never enter it). `u` is the viewport length
    /// over the zoom octave, `2^⌊log₂ zoom⌋`, so it changes only on a resize or when the zoom crosses a power of two.
    /// `first = ⌊(top − overscan·u) / bucketLen⌋`, and `last` follows from `first` and the span (fixed while scrolling), so
    /// both edges move together: one window change per bucket length scrolled (design §4 snapped each edge on its own,
    /// which changed the window twice per bucket).
    nonisolated static func window(visible: CGRect, viewportLength: CGFloat, zoom: CGFloat, input: LazyProbeInput) -> LazyWindow {
        let cross = snapCross(input.crossLength)
        guard viewportLength.isFinite, viewportLength > 0, zoom.isFinite, zoom > 0,
              visible.minX.isFinite, visible.minY.isFinite else {
            return LazyWindow(firstBucket: 0, lastBucket: 0, bucketLength: 0, crossLength: cross)
        }
        let octave = CGFloat(pow(2, (log2(Double(zoom))).rounded(.down)))
        let u = viewportLength / octave
        let bucketLength = input.bucket * u
        let overscan = input.overscan * u
        let top: CGFloat, span: CGFloat
        switch input.axis {
        case .vertical: top = visible.minY - input.origin.y; span = visible.height
        case .horizontal: top = visible.minX - input.origin.x; span = visible.width
        }
        let first = Int(((top - overscan) / bucketLength).rounded(.down))
        let count = Int(((span + 2 * overscan) / bucketLength).rounded(.up))
        return LazyWindow(firstBucket: first, lastBucket: first + 1 + count, bucketLength: bucketLength, crossLength: cross)
    }

    /// The window from a scroll geometry: the viewport length on the main axis and the visible rect.
    static func window(geometry g: ZTronScrollGeometry, input: LazyProbeInput) -> LazyWindow {
        let viewport = input.axis == .vertical ? g.containerSize.height : g.containerSize.width
        return window(visible: g.visibleRect, viewportLength: viewport, zoom: g.zoomScale, input: input)
    }
}

// MARK: - Lines

/// A materializable unit: one data item, or a section's header or footer.
enum LazySlot: Hashable {
    case item(Int)            // flat item index
    case header(Int)          // section index
    case footer(Int)
}

/// The identity of a section's header or footer: private, so a position binding of the data's ID type never accepts it (A9).
struct LazyEdgeKey: Hashable {
    enum Role: Hashable { case header, footer }
    var section: AnyHashable
    var role: Role
}

/// One line on the main axis: a row of lanes (one item in a stack), or a header or footer.
struct LazyLine: Equatable {
    enum Kind: Equatable {
        case items(section: Int, first: Int, count: Int)
        case header(section: Int)
        case footer(section: Int)
    }
    var kind: Kind
    var length: CGFloat
    /// Every view of the line has been measured at the current cross length.
    var isMeasured: Bool
}

/// The shape of one section of the data (the data-driven inits flatten to this once per rebuild).
struct LazySectionShape: Equatable {
    var items: Int
    var hasHeader: Bool
    var hasFooter: Bool
}

/// A view to materialize: its identity (`ForEach` id, the scroll-target id), its slot and where it goes.
struct LazyCell: Identifiable {
    var id: AnyHashable
    var slot: LazySlot
    var line: Int
    var lane: Int
}

/// Where the placement puts one cell, in container coordinates (computed in the container body from the committed model,
/// so the layout is a pure value: it changes exactly when a placement changes).
struct LazyPlacement: Equatable {
    /// The cell's top-leading corner on the main and cross axes.
    var main: CGFloat
    var cross: CGFloat
    /// The cell's extent on the cross axis: a grid lane's length; `nil` for a header, footer or stack row, which take the
    /// container's whole cross length (the layout's bounds).
    var crossLength: CGFloat?
}

/// A resize anchor for lazy content (A7): a line's id and a unit within the line.
struct LazyAnchor: Equatable {
    var id: AnyHashable
    var unit: CGFloat
}

// MARK: - Lanes (GridItem resolution)

/// `GridItem` as an equatable value (the model compares lane specs to detect a change).
struct LazyLaneSpec: Equatable {
    enum Size: Equatable {
        case fixed(CGFloat)
        case flexible(minimum: CGFloat, maximum: CGFloat)
        case adaptive(minimum: CGFloat, maximum: CGFloat)
    }
    var size: Size
    var spacing: CGFloat?
    var alignment: Alignment?

    init(size: Size, spacing: CGFloat? = nil, alignment: Alignment? = nil) {
        self.size = size
        self.spacing = spacing
        self.alignment = alignment
    }

    init(_ item: GridItem) {
        switch item.size {
        case .fixed(let v): size = .fixed(v)
        case .flexible(let lo, let hi): size = .flexible(minimum: lo, maximum: hi)
        case .adaptive(let lo, let hi): size = .adaptive(minimum: lo, maximum: hi)
        @unknown default: size = .flexible(minimum: 10, maximum: .infinity)
        }
        spacing = item.spacing
        alignment = item.alignment
    }
}

/// The resolved lanes on the cross axis: offsets from the container's cross origin and lengths, with each lane's
/// alignment (`nil`: the container's).
struct LazyLanes: Equatable {
    var offsets: [CGFloat]
    var lengths: [CGFloat]
    var alignments: [Alignment?]
    var count: Int { offsets.count }

    /// A stack: one lane across the whole cross length.
    static func single(_ length: CGFloat) -> LazyLanes {
        LazyLanes(offsets: [0], lengths: [max(0, length)], alignments: [nil])
    }

    /// `LazyVGrid`'s column sizing (the same for `LazyHGrid` rows), for `available` points on the cross axis:
    /// spacing between items first (an item's spacing is to its next item, `nil` = `defaultSpacing`), fixed items their
    /// size, then each flexible or adaptive item in order takes the remainder over the items still to size, clamped to its
    /// bounds; an adaptive item fits as many lanes of at least its minimum as its share allows. Lanes narrower than
    /// `available` in total are placed by `alignment` (the container's).
    static func resolve(_ specs: [LazyLaneSpec], available: CGFloat, defaultSpacing: CGFloat,
                        alignment: CGFloat = 0.5) -> LazyLanes {
        guard !specs.isEmpty else { return .single(available) }
        let avail = available.isFinite ? max(0, available) : 0
        func gap(_ i: Int) -> CGFloat { max(0, specs[i].spacing ?? defaultSpacing) }
        var remaining = avail
        for i in 0..<(specs.count - 1) { remaining -= gap(i) }
        for s in specs { if case .fixed(let v) = s.size { remaining -= max(0, v) } }
        var flexibleLeft = specs.filter { if case .fixed = $0.size { return false } else { return true } }.count
        // Per spec: the lane lengths it expands into.
        var expanded: [[CGFloat]] = []
        for (i, s) in specs.enumerated() {
            switch s.size {
            case .fixed(let v):
                expanded.append([max(0, v)])
            case .flexible(let lo, let hi):
                let share = flexibleLeft > 0 ? remaining / CGFloat(flexibleLeft) : 0
                let w = min(max(share, lo), max(lo, hi))
                expanded.append([w])
                remaining -= w
                flexibleLeft -= 1
            case .adaptive(let lo, let hi):
                let share = flexibleLeft > 0 ? remaining / CGFloat(flexibleLeft) : 0
                let s = gap(i)
                let minimum = max(lo, 1)
                let n = max(1, Int(((share + s) / (minimum + s)).rounded(.down)))
                let each = min(max((share - CGFloat(n - 1) * s) / CGFloat(n), lo), max(lo, hi))
                expanded.append(Array(repeating: each, count: n))
                remaining -= CGFloat(n) * each + CGFloat(n - 1) * s
                flexibleLeft -= 1
            }
        }
        var offsets: [CGFloat] = [], lengths: [CGFloat] = [], alignments: [Alignment?] = []
        var x: CGFloat = 0
        for (i, lanes) in expanded.enumerated() {
            for (k, w) in lanes.enumerated() {
                offsets.append(x); lengths.append(w); alignments.append(specs[i].alignment)
                x += w
                if k < lanes.count - 1 { x += gap(i) }
            }
            if i < expanded.count - 1 { x += gap(i) }
        }
        let slack = avail - x
        if slack > 0 { offsets = offsets.map { $0 + slack * alignment } }
        return LazyLanes(offsets: offsets, lengths: lengths, alignments: alignments)
    }
}

// MARK: - Provider and sink (implemented by the model; the state and the registry conform in M9 (a2))

/// A source of scroll-target frames for lines that may not be materialized (A9): the target registry merges providers with
/// its explicit frames. Frames are in the content space (the container's origin added), estimates included.
@MainActor
protocol LazyFrameProvider: AnyObject {
    var providerAxis: Axis { get }
    /// Bumped by every flush that changes positions.
    var version: Int { get }
    var isTargetLayout: Bool { get }
    func frame(of id: AnyHashable) -> (rect: CGRect, isEstimate: Bool)?
    /// The items whose frames intersect `rect` (headers and footers are not targets).
    func frames(in rect: CGRect) -> [(id: AnyHashable, rect: CGRect)]
    func nearest(to point: CGPoint) -> (id: AnyHashable, rect: CGRect)?
    /// The content point (main axis) of a resize anchor (A7), `nil` when its id is gone.
    func contentPoint(of anchor: LazyAnchor) -> CGFloat?
    func anchor(at point: CGFloat) -> LazyAnchor?
}

/// What a flush hands the scroll state (A4): the change above the anchor line and of the total, both unscaled.
struct LazyFlushResult: Equatable {
    var axis: Axis
    /// `δ = Σ_{i<anchor} (L_new − L_old)`: what keeps the anchor line still on screen (rule 5).
    var delta: CGFloat
    /// The change of the container's main-axis length: the expected content-size change (`lazyExpectedGrowth`).
    var totalDelta: CGFloat
    var anchorLine: Int
}

/// The scroll state's side of a lazy container (M9 (a2) conforms `ZTronScrollState`): provider registration with the
/// target registry and the offset rules of a flush.
@MainActor
protocol LazyFlushSink: AnyObject {
    func addLazyProvider(_ provider: LazyFrameProvider)
    func removeLazyProvider(_ provider: LazyFrameProvider)
    /// Applies the first matching rule of `LazyOffsetRule.decide` for this flush.
    func lazyProviderDidFlush(_ provider: LazyFrameProvider, _ result: LazyFlushResult)
}

/// The flush offset rules (design §4, A4), first match wins; the state supplies the inputs.
enum LazyOffsetRule: Equatable {
    /// 1. A resize is open or the D19 settle window runs: the resize intent owns the anchor (A7). No shift.
    case resizeOwnsAnchor
    /// 2. The content fits the unobscured length before or after the flush: the alignment rule places it. No shift.
    case fitted
    /// 3. Idle with a held `.initialOffset` anchor: re-anchor it against the new bounds, on every OS (Q5).
    case initialAnchor
    /// 4. Idle at the `.sizeChanges` anchored position (±0.5): re-anchor against the new bounds.
    case sizeChangesAnchor
    /// 5. Otherwise shift the target by δ (also while dragging, decelerating or pinching, A8).
    case shift

    struct Inputs: Equatable {
        var resizeOpenOrSettling = false
        var fitsBefore = false
        var fitsAfter = false
        var isIdle = true
        var initialAnchorHeld = false
        var atSizeChangesAnchor = false
    }

    static func decide(_ i: Inputs) -> LazyOffsetRule {
        if i.resizeOpenOrSettling { return .resizeOwnsAnchor }
        if i.fitsBefore || i.fitsAfter { return .fitted }
        if i.isIdle && i.initialAnchorHeld { return .initialAnchor }
        if i.isIdle && i.atSizeChangesAnchor { return .sizeChangesAnchor }
        return .shift
    }
}

// MARK: - Measurements

/// Measured main-axis lengths by id, for the two most recent snapped cross lengths (A7: a rotation back restores the
/// exact lengths).
struct LazyMeasureStore {
    private(set) var keys: [CGFloat] = []
    private var tables: [[AnyHashable: CGFloat]] = []

    var currentKey: CGFloat? { keys.first }

    /// Makes `key` current; a third key evicts the least recent one.
    mutating func select(_ key: CGFloat) {
        if let i = keys.firstIndex(of: key) {
            guard i != 0 else { return }
            keys.insert(keys.remove(at: i), at: 0)
            tables.insert(tables.remove(at: i), at: 0)
        } else {
            keys.insert(key, at: 0)
            tables.insert([:], at: 0)
            if keys.count > 2 { keys.removeLast(); tables.removeLast() }
        }
    }

    func current(_ id: AnyHashable) -> CGFloat? { tables.first?[id] }
    func other(_ id: AnyHashable) -> CGFloat? { tables.count > 1 ? tables[1][id] : nil }

    mutating func set(_ id: AnyHashable, _ length: CGFloat) {
        if tables.isEmpty { select(0) }
        tables[0][id] = length
    }

    mutating func removeAll() { keys.removeAll(); tables.removeAll() }
}

// MARK: - Model

@MainActor
final class LazyLayoutModel: LazyFrameProvider {
    nonisolated static let defaultEstimate: CGFloat = 44

    let axis: Axis
    var providerAxis: Axis { axis }

    // Shape (rebuilt on a data change).
    private(set) var sections: [LazySectionShape] = []
    private(set) var sectionIDs: [AnyHashable] = []
    private(set) var ids: [AnyHashable] = []
    private var indexOfID: [AnyHashable: Int] = [:]
    private var sectionFirstItem: [Int] = []
    private var sectionFirstLine: [Int] = []
    private var shapeToken: Int?

    // Lanes and spacing.
    private(set) var spacing: CGFloat = 0
    private(set) var laneSpecs: [LazyLaneSpec]?
    private(set) var laneSpacing: CGFloat = 8
    private(set) var laneAlignment: CGFloat = 0.5
    private(set) var lanes = LazyLanes.single(0)
    private(set) var crossLength: CGFloat = 0

    // Lines.
    private(set) var lines: [LazyLine] = []
    /// Prefix sums including spacing: `positions.count == lines.count + 1`, `total == positions.last`.
    private(set) var positions: [CGFloat] = [0]
    private var itemLine: [Int] = []

    // Measurements.
    private(set) var measured = LazyMeasureStore()
    private var pending: [(id: AnyHashable, size: CGSize)] = []
    private var flushScheduled = false
    private var estimateOverride: CGFloat?
    private(set) var estimate: CGFloat = LazyLayoutModel.defaultEstimate
    /// The mean measured item-line length at the previous cross length (the estimate while the current one has none).
    private var fallbackMean: CGFloat?
    private var itemSum: CGFloat = 0, itemCount = 0, edgeSum: CGFloat = 0, edgeCount = 0
    /// The widest measured view on the cross axis: the container's cross length under a nil proposal (two-axis scroll
    /// view), monotone per data identity (A10).
    private(set) var maxMeasuredCross: CGFloat = 0

    // Context.
    private(set) var version = 0
    /// The container's origin in the content space (A10).
    var origin: CGPoint = .zero
    /// The visible rect and the unobscured top on the main axis, both in content units; read at flush for the anchor line.
    var visibleSource: (() -> (visible: CGRect, unobscuredMin: CGFloat)?)?
    private(set) var anchorLine = 0
    /// Ids kept materialized outside the window (A13: a lifted reorder row).
    var retained: Set<AnyHashable> = []
    var isTargetLayout = false
    weak var sink: LazyFlushSink?
    /// The container's version bump (its `@State`), called after every flush that changes positions.
    var onFlush: (() -> Void)?
    /// Test hook: flushes run only when called (no run-loop scheduling).
    var schedulesFlush = true

    init(axis: Axis) {
        self.axis = axis
    }

    var total: CGFloat { positions.last ?? 0 }
    var lineCount: Int { lines.count }

    // MARK: Configuration

    /// Applies the spacing, lane specs and estimate; re-derives the lines when any of them changes the lines.
    func configure(spacing: CGFloat, lanes specs: [LazyLaneSpec]?, laneSpacing: CGFloat = 8, laneAlignment: CGFloat = 0.5,
                   estimate: CGFloat?) {
        var relayout = false, regroup = false
        let spacing = spacing.isFinite ? max(0, spacing) : 0
        if spacing != self.spacing { self.spacing = spacing; relayout = true }
        if specs != laneSpecs || laneSpacing != self.laneSpacing || laneAlignment != self.laneAlignment {
            laneSpecs = specs; self.laneSpacing = laneSpacing; self.laneAlignment = laneAlignment
            regroup = resolveLanes()
            relayout = true
        }
        if estimate != estimateOverride {
            estimateOverride = estimate
            relayout = true
        }
        if relayout { rebuildLines(regroup: regroup) }
    }

    /// The cross length the lanes resolve from (the window's snapped cross length).
    func setCrossLength(_ length: CGFloat) {
        let snapped = Self.snapCross(length)
        guard snapped != crossLength else { return }
        crossLength = snapped
        if snapped > 0 {
            if let mean = currentItemMean { fallbackMean = mean }
            measured.select(snapped)
        }
        let regroup = resolveLanes()
        rebuildLines(regroup: regroup)
    }

    /// Re-resolves the lanes for the current cross length; returns whether the lane count changed.
    @discardableResult
    private func resolveLanes() -> Bool {
        let old = lanes.count
        if let specs = laneSpecs {
            lanes = LazyLanes.resolve(specs, available: crossLength, defaultSpacing: laneSpacing, alignment: laneAlignment)
        } else {
            lanes = .single(crossLength)
        }
        return lanes.count != old
    }

    // MARK: Data

    /// Replaces the data shape when it changed (count, section shape or ids). Measurements are kept by id; no δ is
    /// produced: rows inserted above leave the offset alone, as in SwiftUI and UIKit (design §4 "Data edits").
    /// Returns whether the shape changed.
    @discardableResult
    func sync(sections shape: [LazySectionShape], sectionIDs: [AnyHashable], itemCount: Int,
              id: (Int) -> AnyHashable) -> Bool {
        var hasher = Hasher()
        hasher.combine(itemCount)
        for s in shape { hasher.combine(s.items); hasher.combine(s.hasHeader); hasher.combine(s.hasFooter) }
        for s in sectionIDs { hasher.combine(s) }
        for i in 0..<itemCount { hasher.combine(id(i)) }
        let token = hasher.finalize()
        guard token != shapeToken else { return false }
        shapeToken = token
        sections = shape
        self.sectionIDs = sectionIDs
        ids = (0..<itemCount).map(id)
        indexOfID = Dictionary(ids.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        maxMeasuredCross = 0
        rebuildLines(regroup: true)
        return true
    }

    /// Single-section convenience (the flat data-driven inits).
    @discardableResult
    func sync(count: Int, id: (Int) -> AnyHashable) -> Bool {
        sync(sections: [LazySectionShape(items: count, hasHeader: false, hasFooter: false)], sectionIDs: [0], itemCount: count,
             id: id)
    }

    // MARK: Lines

    private func edgeKey(_ section: Int, _ role: LazyEdgeKey.Role) -> AnyHashable {
        AnyHashable(LazyEdgeKey(section: section < sectionIDs.count ? sectionIDs[section] : AnyHashable(section), role: role))
    }

    /// Rebuilds lengths (and with `regroup`, the line list) and positions.
    private func rebuildLines(regroup: Bool = false) {
        if regroup || lines.isEmpty && !ids.isEmpty {
            lines.removeAll(keepingCapacity: true)
            itemLine = Array(repeating: 0, count: ids.count)
            sectionFirstItem.removeAll(keepingCapacity: true)
            sectionFirstLine.removeAll(keepingCapacity: true)
            let perLine = max(1, lanes.count)
            var item = 0
            for (s, shape) in sections.enumerated() {
                sectionFirstItem.append(item)
                sectionFirstLine.append(lines.count)
                if shape.hasHeader { lines.append(LazyLine(kind: .header(section: s), length: 0, isMeasured: false)) }
                var k = 0
                while k < shape.items {
                    let c = min(perLine, shape.items - k)
                    for j in 0..<c where item + k + j < itemLine.count { itemLine[item + k + j] = lines.count }
                    lines.append(LazyLine(kind: .items(section: s, first: item + k, count: c), length: 0, isMeasured: false))
                    k += c
                }
                if shape.hasFooter { lines.append(LazyLine(kind: .footer(section: s), length: 0, isMeasured: false)) }
                item += shape.items
            }
        }
        recomputeMeans()
        estimate = currentEstimate()
        for i in lines.indices { (lines[i].length, lines[i].isMeasured) = measuredLength(of: i) }
        // Second pass: the means of what is measured now (rows and headers / footers) for the unmeasured lines.
        recomputeMeans()
        estimate = currentEstimate()
        for i in lines.indices where !lines[i].isMeasured { lines[i].length = measuredLength(of: i).length }
        rebuildPositions()
    }

    private func rebuildPositions() {
        var p = [CGFloat](repeating: 0, count: lines.count + 1)
        var y: CGFloat = 0
        for i in lines.indices {
            p[i] = y
            y += lines[i].length
            if i < lines.count - 1 { y += spacing }
        }
        if !lines.isEmpty { p[lines.count] = y }
        positions = p
    }

    private func lookup(_ id: AnyHashable) -> (length: CGFloat, current: Bool)? {
        if let v = measured.current(id) { return (v, true) }
        if let v = measured.other(id) { return (v, false) }
        return nil
    }

    /// A line's length: measured at the current cross length, else at the previous one, else the estimate; an items
    /// line is as long as its longest lane (a partly measured one at least the estimate). Measured means every view of
    /// the line at the current cross length.
    private func measuredLength(of i: Int) -> (length: CGFloat, isMeasured: Bool) {
        switch lines[i].kind {
        case .header(let s), .footer(let s):
            let role: LazyEdgeKey.Role = { if case .header = lines[i].kind { return .header } else { return .footer } }()
            if let m = lookup(edgeKey(s, role)) { return (m.length, m.current) }
            return (edgeEstimate, false)
        case .items(_, let first, let count):
            var longest: CGFloat = 0, any = false, allKnown = true, allCurrent = true
            for k in first..<min(first + count, ids.count) {
                if let m = lookup(ids[k]) {
                    longest = max(longest, m.length); any = true
                    if !m.current { allCurrent = false }
                } else {
                    allKnown = false; allCurrent = false
                }
            }
            if !any { return (estimate, false) }
            return allKnown ? (longest, allCurrent) : (max(longest, estimate), false)
        }
    }

    private var currentItemMean: CGFloat? { itemCount > 0 ? itemSum / CGFloat(itemCount) : nil }

    private func recomputeMeans() {
        itemSum = 0; itemCount = 0; edgeSum = 0; edgeCount = 0
        for l in lines where l.isMeasured {
            if case .items = l.kind { itemSum += l.length; itemCount += 1 } else { edgeSum += l.length; edgeCount += 1 }
        }
    }

    private func currentEstimate() -> CGFloat {
        estimateOverride ?? currentItemMean ?? fallbackMean ?? Self.defaultEstimate
    }

    private var edgeEstimate: CGFloat { edgeCount > 0 ? edgeSum / CGFloat(edgeCount) : estimate }

    /// The first line with `p_i + L_i > p` (spacing belongs to the line before it), clamped to the lines.
    func line(at p: CGFloat) -> Int {
        guard !lines.isEmpty else { return 0 }
        var lo = 0, hi = lines.count - 1
        while lo < hi {
            let mid = (lo + hi) / 2
            if positions[mid] + lines[mid].length + (mid < lines.count - 1 ? spacing : 0) <= p { lo = mid + 1 } else { hi = mid }
        }
        return lo
    }

    /// The line's rect in container coordinates (the full cross length).
    func frame(ofLine i: Int) -> CGRect {
        guard lines.indices.contains(i) else { return .null }
        return rect(main: positions[i], mainLength: lines[i].length, cross: 0, crossLength: containerCross)
    }

    private var containerCross: CGFloat { crossLength > 0 ? crossLength : maxMeasuredCross }

    private func rect(main: CGFloat, mainLength: CGFloat, cross: CGFloat, crossLength: CGFloat) -> CGRect {
        axis == .vertical ? CGRect(x: cross, y: main, width: crossLength, height: mainLength)
                          : CGRect(x: main, y: cross, width: mainLength, height: crossLength)
    }

    /// The lines the window covers (binary search on positions), clamped to the lines.
    func lines(in w: LazyWindow) -> Range<Int> {
        guard !lines.isEmpty, w.bucketLength > 0 else { return 0..<0 }
        if w.bucketLength == .infinity { return 0..<lines.count }
        let lo = CGFloat(w.firstBucket) * w.bucketLength, hi = CGFloat(w.lastBucket) * w.bucketLength
        guard hi >= 0, lo <= total else { return 0..<0 }
        return line(at: lo)..<(line(at: hi) + 1)
    }

    /// The cells to materialize for a window, in line order, then the retained ids outside it.
    func cells(in w: LazyWindow) -> [LazyCell] {
        let range = lines(in: w)
        var out: [LazyCell] = []
        out.reserveCapacity(range.count * max(1, lanes.count))
        for i in range { appendCells(ofLine: i, to: &out) }
        if !retained.isEmpty {
            for id in retained {
                guard let idx = indexOfID[id], idx < itemLine.count else { continue }
                let l = itemLine[idx]
                if !range.contains(l), case .items(_, let first, _) = lines[l].kind {
                    out.append(LazyCell(id: id, slot: .item(idx), line: l, lane: idx - first))
                }
            }
        }
        return out
    }

    private func appendCells(ofLine i: Int, to out: inout [LazyCell]) {
        switch lines[i].kind {
        case .header(let s): out.append(LazyCell(id: edgeKey(s, .header), slot: .header(s), line: i, lane: 0))
        case .footer(let s): out.append(LazyCell(id: edgeKey(s, .footer), slot: .footer(s), line: i, lane: 0))
        case .items(_, let first, let count):
            for k in 0..<count where first + k < ids.count {
                out.append(LazyCell(id: ids[first + k], slot: .item(first + k), line: i, lane: k))
            }
        }
    }

    /// Where a cell goes, from the committed positions and lanes.
    func placement(of c: LazyCell) -> LazyPlacement {
        guard lines.indices.contains(c.line) else { return LazyPlacement(main: 0, cross: 0, crossLength: nil) }
        if case .items = lines[c.line].kind, laneSpecs != nil, lanes.offsets.indices.contains(c.lane) {
            return LazyPlacement(main: positions[c.line], cross: lanes.offsets[c.lane], crossLength: lanes.lengths[c.lane])
        }
        return LazyPlacement(main: positions[c.line], cross: 0, crossLength: nil)
    }

    /// The cross-axis alignment of a cell (a grid lane's own, else `fallback`).
    func alignment(of c: LazyCell, fallback: Alignment) -> Alignment {
        guard laneSpecs != nil, case .item = c.slot, lanes.alignments.indices.contains(c.lane),
              let a = lanes.alignments[c.lane] else { return fallback }
        return a
    }

    /// For a grid cell shorter than its line: the measured main-axis offset within the line for `unit` (0 = start,
    /// 0.5 = centre, 1 = end). Stacks and unmeasured cells: 0.
    func offsetInLine(of c: LazyCell, unit: CGFloat) -> CGFloat {
        guard laneSpecs != nil, unit != 0, lines.indices.contains(c.line), let m = measured.current(c.id) else { return 0 }
        return max(0, lines[c.line].length - m) * unit
    }

    // MARK: Measurement

    private func mainLength(_ s: CGSize) -> CGFloat { axis == .vertical ? s.height : s.width }
    private func crossExtent(_ s: CGSize) -> CGFloat { axis == .vertical ? s.width : s.height }

    /// A materialized view's size, one frame after its layout (A6). `!=`-guarded against the committed value; committed
    /// at the next flush (one per run-loop turn).
    func report(_ id: AnyHashable, size: CGSize) {
        let main = mainLength(size), cross = crossExtent(size)
        guard main.isFinite, main >= 0 else { return }
        let changedMain = measured.current(id) != main
        let wider = cross.isFinite && cross > maxMeasuredCross
        guard changedMain || wider else { return }
        if let i = pending.lastIndex(where: { $0.id == id }) { pending[i].size = size } else { pending.append((id, size)) }
        scheduleFlush()
    }

    private func scheduleFlush() {
        guard schedulesFlush, !flushScheduled else { return }
        flushScheduled = true
        // A run-loop perform (not a Task / main-queue hop): it also runs in a nested run loop and in tracking mode.
        RunLoop.main.perform(inModes: [.common]) { [weak self] in
            MainActor.assumeIsolated { _ = self?.flush() }
        }
    }

    var hasPendingReports: Bool { !pending.isEmpty }

    /// The anchor line: the first line whose end passes the unobscured top (A1), from the last visible rect.
    private func currentAnchorLine() -> Int {
        guard let v = visibleSource?() else { return anchorLine }
        let top = v.unobscuredMin - (axis == .vertical ? origin.y : origin.x)
        guard top > 0 else { return 0 }
        return line(at: top)
    }

    /// Commits the pending reports (design §4): new lengths, the estimate re-meaned, `δ` above the anchor line, positions,
    /// `version += 1`; then the sink's offset rule and the container's version bump. Returns whether positions changed.
    @discardableResult
    func flush() -> Bool {
        flushScheduled = false
        guard !pending.isEmpty else { return false }
        let a = currentAnchorLine()
        anchorLine = a
        let oldTotal = total
        let oldCross = maxMeasuredCross
        let oldLengths = lines.map(\.length)
        var touched = Set<Int>()
        for r in pending {
            let main = mainLength(r.size), cross = crossExtent(r.size)
            if cross.isFinite { maxMeasuredCross = max(maxMeasuredCross, cross) }
            if measured.currentKey == nil { measured.select(crossLength) }
            measured.set(r.id, main)
            if let l = lineIndex(of: r.id) { touched.insert(l) }
        }
        pending.removeAll()
        let oldEdgeEstimate = edgeEstimate
        for l in touched { (lines[l].length, lines[l].isMeasured) = measuredLength(of: l) }
        recomputeMeans()
        let newEstimate = currentEstimate()
        if newEstimate != estimate || edgeEstimate != oldEdgeEstimate {
            estimate = newEstimate
            for i in lines.indices where !lines[i].isMeasured { lines[i].length = measuredLength(of: i).length }
        }
        var delta: CGFloat = 0
        for i in 0..<min(a, lines.count) where lines[i].length != oldLengths[i] { delta += lines[i].length - oldLengths[i] }
        let changed = lines.indices.contains { lines[$0].length != oldLengths[$0] } || maxMeasuredCross != oldCross
        guard changed else { return false }
        rebuildPositions()
        version &+= 1
        #if DEBUG
        ZTronRenderCounters.increment("lazy.flushes")
        #endif
        sink?.lazyProviderDidFlush(self, LazyFlushResult(axis: axis, delta: delta, totalDelta: total - oldTotal, anchorLine: a))
        onFlush?()
        return changed
    }

    /// The line holding an id (an item's or a header/footer key).
    private func lineIndex(of id: AnyHashable) -> Int? {
        if let i = indexOfID[id], i < itemLine.count { return itemLine[i] }
        if let edge = id.base as? LazyEdgeKey, let s = sectionIDs.firstIndex(of: edge.section), s < sectionFirstLine.count {
            let first = sectionFirstLine[s]
            switch edge.role {
            case .header: return sections[s].hasHeader ? first : nil
            case .footer:
                guard sections[s].hasFooter else { return nil }
                let next = s + 1 < sectionFirstLine.count ? sectionFirstLine[s + 1] : lines.count
                return next - 1
            }
        }
        return nil
    }

    // MARK: LazyFrameProvider

    private func originShift(_ r: CGRect) -> CGRect { r.offsetBy(dx: origin.x, dy: origin.y) }

    private func itemRect(_ index: Int) -> (rect: CGRect, isEstimate: Bool)? {
        guard index < itemLine.count, lines.indices.contains(itemLine[index]) else { return nil }
        let l = itemLine[index]
        guard case .items(_, let first, _) = lines[l].kind else { return nil }
        let lane = index - first
        let p = placement(of: LazyCell(id: ids[index], slot: .item(index), line: l, lane: lane))
        let measuredMain = measured.current(ids[index])
        let length = laneSpecs == nil ? lines[l].length : (measuredMain ?? lines[l].length)
        return (originShift(rect(main: p.main, mainLength: length, cross: p.cross, crossLength: p.crossLength ?? containerCross)),
                measuredMain == nil)
    }

    func frame(of id: AnyHashable) -> (rect: CGRect, isEstimate: Bool)? {
        if let i = indexOfID[id] { return itemRect(i) }
        if let l = lineIndex(of: id) { return (originShift(frame(ofLine: l)), !lines[l].isMeasured) }
        return nil
    }

    func frames(in r: CGRect) -> [(id: AnyHashable, rect: CGRect)] {
        guard !lines.isEmpty else { return [] }
        let local = r.offsetBy(dx: -origin.x, dy: -origin.y)
        let lo = axis == .vertical ? local.minY : local.minX, hi = axis == .vertical ? local.maxY : local.maxX
        guard hi >= 0, lo <= total else { return [] }
        var out: [(id: AnyHashable, rect: CGRect)] = []
        for l in line(at: lo)...line(at: hi) {
            guard case .items(_, let first, let count) = lines[l].kind else { continue }
            for k in first..<min(first + count, ids.count) {
                if let f = itemRect(k), f.rect.intersects(r) { out.append((ids[k], f.rect)) }
            }
        }
        return out
    }

    func nearest(to p: CGPoint) -> (id: AnyHashable, rect: CGRect)? {
        guard !lines.isEmpty else { return nil }
        let local = CGPoint(x: p.x - origin.x, y: p.y - origin.y)
        let main = axis == .vertical ? local.y : local.x
        let start = line(at: max(0, main))
        // The nearest items line at or around `start` (headers and footers are not targets).
        var best: (id: AnyHashable, rect: CGRect, d: CGFloat)?
        for l in [start - 1, start, start + 1, start + 2] where lines.indices.contains(l) {
            guard case .items(_, let first, let count) = lines[l].kind else { continue }
            for k in first..<min(first + count, ids.count) {
                guard let f = itemRect(k)?.rect else { continue }
                let dx = max(f.minX - p.x, 0, p.x - f.maxX), dy = max(f.minY - p.y, 0, p.y - f.maxY)
                let d = dx * dx + dy * dy
                if best == nil || d < best!.d { best = (ids[k], f, d) }
            }
        }
        if best == nil {
            // A run of headers and footers around the point: walk to the closest items line.
            var down = start, up = start
            while down >= 0 || up < lines.count {
                for l in [down, up] where lines.indices.contains(l) {
                    if case .items(_, let first, _) = lines[l].kind, first < ids.count, let f = itemRect(first)?.rect {
                        return (ids[first], f)
                    }
                }
                down -= 1; up += 1
            }
        }
        return best.map { ($0.id, $0.rect) }
    }

    func contentPoint(of anchor: LazyAnchor) -> CGFloat? {
        guard let l = lineIndex(of: anchor.id) else { return nil }
        let base = axis == .vertical ? origin.y : origin.x
        return base + positions[l] + anchor.unit * lines[l].length
    }

    func anchor(at p: CGFloat) -> LazyAnchor? {
        guard !lines.isEmpty else { return nil }
        let local = p - (axis == .vertical ? origin.y : origin.x)
        let l = line(at: local)
        let id: AnyHashable
        switch lines[l].kind {
        case .header(let s): id = edgeKey(s, .header)
        case .footer(let s): id = edgeKey(s, .footer)
        case .items(_, let first, _): guard first < ids.count else { return nil }; id = ids[first]
        }
        let length = lines[l].length
        return LazyAnchor(id: id, unit: length > 0 ? (local - positions[l]) / length : 0)
    }
}
