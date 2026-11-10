#if canImport(UIKit) && os(iOS)
import SwiftUI
import UIKit

// D76 engine, rebased onto 0d796b1 by d76-cost6 cost6-E (M8b-s9 material; scratch flags kept for the A/B harness;
// privwarm, the drawsAsynchronously write, the self-raster path, gap-A's UIKit tokens, D77' group probe and class-name prints
// removed: SPEC S14 section 5.3 gate clean). Origin: SPIKE d76:uikit: `.stretch` + `.keepTextMagnified` (D69's magnified look) made crisp by
// re-rasterizing the header's DRAWN layers at their on-screen density, `contentsScale = native · s`, while pulled.
//
// - A zero-size probe (`HeaderRasterProbe`, a UIViewRepresentable) sits in the magnified stack (inside the stretch effect,
//   below everything), so SwiftUI puts its host layer among the header's own layers.
// - The header's layer subtree = the nearest ancestor of the probe that clips (`masksToBounds`): the layer SwiftUI makes
//   for `.clipShape(HeaderStretchClip)` (public properties only, no class names).
// - Per frame, `HeaderRasterTick` (an identity GeometryEffect with the stretch effect's animatable data and size) calls the
//   engine with `s = (h + g) / h`, the scale the stretch effect draws in the same update.
// - Drawn layer (public properties only): has a delegate (the delegate draws it) and `contents` is set and is not a
//   `CGImage` (a backing store produced by `display`). Images (`CGImage` contents), color / shape-less layers, delegate-less
//   layers (RenderBox queue layers) are never touched.
//
// Flags: `-ZTronSpikeRaster off|probe|exact|fixed|quant` (off: no probe = D69 as built; probe: probe only, no re-raster),
// `-ZTronSpikeRasterK <k>` (fixed: density native·k for any s > 1), `-ZTronSpikeRasterStep <q>` (quant: ceil(s/q)·q),
// `-ZTronSpikeRasterLog 1` (per-apply + post-commit layer-state log), `-ZTronSpikeRasterCost 1` (display synchronously in
// the hook and time it), `-ZTronSpikeRasterViews 1` (also UIView-backed platform layers: set the view's
// contentScaleFactor), `-ZTronSpikeRasterRB 1` (also RenderBox drawing layers: delegate + a delegate-less child with
// non-image contents), `-ZTronSpikeRasterFind clip|up<N>`.
enum SpikeRaster {
    static let mode: String = arg("-ZTronSpikeRaster") ?? "off"
    static let k: CGFloat = arg("-ZTronSpikeRasterK").flatMap { Double($0) }.map { CGFloat($0) } ?? 2
    static let step: CGFloat = arg("-ZTronSpikeRasterStep").flatMap { Double($0) }.map { CGFloat($0) } ?? 0.25
    static let log: Bool = arg("-ZTronSpikeRasterLog").map { $0 != "0" } ?? false
    /// `-ZTronSpikeRasterLog 2`: also every layout pass / sublayer notification that changed nothing.
    static let logAll: Bool = arg("-ZTronSpikeRasterLog") == "2"
    /// `-ZTronSpikeRasterPlace background|overlay` (Q3): where the probe sits in the magnified stack.
    static let place: String = arg("-ZTronSpikeRasterPlace") ?? "background"
    /// `-ZTronSpikeRasterWatch 1` (Q3): KVO on the containers' `sublayers`: a layer SwiftUI inserts mid-pull is re-rasterized
    /// in the same transaction.
    static let watch: Bool = arg("-ZTronSpikeRasterWatch") == "1"
    /// `-ZTronSpikeRasterPending 0|1` (Q3, default 1): count a contents-less layer that needs display as drawn.
    static let pending: Bool = arg("-ZTronSpikeRasterPending") != "0"
    /// `-ZTronSpikeRasterForeign skip|touch` (Q2, default skip): leave platform views' layers native.
    static let foreign: String = arg("-ZTronSpikeRasterForeign") ?? "skip"
    /// `-ZTronSpikeRasterGravity 0|1` (Q2, default 1): skip layers whose contents are stretched to the bounds.
    static let gravity: Bool = arg("-ZTronSpikeRasterGravity") != "0"
    static let cost: Bool = arg("-ZTronSpikeRasterCost") == "1"
    /// d76:verify: `-ZTronVerifyDesignRules 1`: the design's §4.3/§4.4 rules the prototype lacks: stop at `CAMetalLayer` /
    /// `drawsAsynchronously` subtrees; platform nearest + tie bias only on non-`CGImage`, non-`.resize` contents; filters and
    /// tie bias only where the store maps 1:1 on screen (`isOneToOne`, within 1 %).
    static let design: Bool = arg("-ZTronVerifyDesignRules") == "1"
    /// d76:verify: `-ZTronVerifyDesignGravity 0` drops only the platform row's "gravity not .resize" condition.
    static let designGravity: Bool = arg("-ZTronVerifyDesignGravity") != "0"
    /// d76:verify: `-ZTronVerifyRatioLog 1`: the store/screen ratio of every drawn and platform layer at every apply.
    static let ratioLog: Bool = arg("-ZTronVerifyRatioLog") == "1"
    static let rb: Bool = arg("-ZTronSpikeRasterRB") == "1"
    static let find: String = arg("-ZTronSpikeRasterFind") ?? "clip"
    /// d76:design: `-ZTronSpikeRasterBound clip|outer`: install the outer boundary probe (after HeaderLayerGroup) and, with
    /// `outer`, accept the nearest clipping ancestor only if it is not an ancestor of the boundary probe too.
    static let bound: String? = arg("-ZTronSpikeRasterBound")
    /// `-ZTronSpikeRasterHow scale|disp|nil` (E1/E5/E3; `self` removed by cost6-E): how a drawn layer is re-rasterized.
    static let how: String = arg("-ZTronSpikeRasterHow") ?? "scale"
    /// `-ZTronSpikeRasterEnv 1` (E6): the environment's displayScale follows the density too.
    static let env: Bool = arg("-ZTronSpikeRasterEnv") == "1"
    /// `-ZTronSpikeRasterPhase tick|layout|both` (Q3): apply in the effect's evaluation (update phase), in the probe's
    /// `layoutSubviews` (the CA commit's layout phase, after SwiftUI's render), or both (default).
    static let phase: String = arg("-ZTronSpikeRasterPhase") ?? "both"
    /// `-ZTronSpikeRasterKVO 0|log|fix` (Q3): KVO on the touched layers' contentsScale: log resets by others / re-apply.
    static let kvo: String = arg("-ZTronSpikeRasterKVO") ?? "fix"
    /// d76:verify r3 `-ZTronVerifyPlatWatch 1`: KVO on the sublayers of every platform-subtree layer while pulled, so a
    /// UIKit-side insertion (a representable replacing a subview mid-hold) re-applies at once (candidate fix, measured).
    /// `1`: re-apply synchronously inside the KVO callback; `2`: request a layout pass of the probe instead (the write lands in
    /// the commit's layout phase, after UIKit finished the insertion, e.g. the new view's window move).
    static let platWatchMode: String = arg("-ZTronVerifyPlatWatch") ?? "0"
    static var platWatch: Bool { platWatchMode == "1" || platWatchMode == "2" }
    static let platNeedsDisplay: Bool = arg("-ZTronVerifyPlatNeedsDisplay") == "1"
    /// d76:verify r3 `-ZTronVerifyProbeA11yHidden 1`: SwiftUI's `.accessibilityHidden(true)` on both probes (candidate fix:
    /// the UIView flags alone leave two zero-size "Other" elements in the XCUI tree).
    static let probeA11yHidden: Bool = arg("-ZTronVerifyProbeA11yHidden") == "1"
    static let probeA11yMode: String = arg("-ZTronVerifyProbeA11yHidden") ?? "0"
    /// r3 `-ZTronVerifyPlatSkipImageCSF 1`: no contentScaleFactor write on a platform view whose layer holds a CGImage
    /// (a UIImageView): its contentsScale sets the image's on-screen size under a non-scaling gravity (`.center`).
    static let platSkipImageCSF: Bool = arg("-ZTronVerifyPlatSkipImageCSF") == "1"
    /// `-ZTronSpikeRasterFilter nearest|linear` (Q2): the drawn layers' magnification / minification filter while pulled
    /// (restored at rest). At density native · s the store maps 1:1 onto screen pixels, offset by the layer's sub-pixel
    /// phase: `linear` resamples that phase (blur), `nearest` copies the pixels (≤ ½ px shift).
    static let filter: String = arg("-ZTronSpikeRasterFilter") ?? "linear"
    /// `-ZTronSpikeRasterMul <m>` (Q2): exact mode supersampled, density native · s · m.
    static let mul: CGFloat = arg("-ZTronSpikeRasterMul").flatMap { Double($0) }.map { CGFloat($0) } ?? 1
    /// `-ZTronSpikeRasterSnap 1|0` (Q2): shift each drawn layer's store by its on-screen sub-pixel phase (`contentsRect`
    /// origin, rounded to the nearest pixel) so the 1:1 store lands on the screen's pixel grid: linear sampling then copies
    /// the pixels (no resampling blur, no nearest-filter ties). Default on.
    static let snapMode: String = arg("-ZTronSpikeRasterSnap") ?? "tie"
    /// `1`: full phase snap with the linear filter; `tie` (default): nearest filter, contents shifted by ¼ px only when a
    /// phase is within 0.05 px of a sampling tie (½ px); `0`: neither.
    static var snap: Bool { snapMode == "1" || snapMode == "tie" }
    /// `-ZTronSpikeRasterYMode normal|none|remA|remB` (Q2 diagnosis of the vertical phase).
    static let ymode: String = arg("-ZTronSpikeRasterYMode") ?? "normal"
    /// gap-B (text phase outliers, scratch): `-ZTronGapBTie <w>`: the tie-bias window in px (default 0.05; 0.5 = always ¼ px).
    static let tieWindow: CGFloat = arg("-ZTronGapBTie").flatMap { Double($0) }.map { CGFloat($0) } ?? 0.05
    /// gap-B: `-ZTronGapBShift <px>`: an extra `contentsRect` x shift of the store, in store pixels (h1: snapping experiments).
    static let gapBShift: CGFloat = arg("-ZTronGapBShift").flatMap { Double($0) }.map { CGFloat($0) } ?? 0
    /// gap-B: `-ZTronGapBRound 1`: each drawn layer's density rounded so that `bounds.width × density` is whole pixels.
    static let gapBRound: Bool = arg("-ZTronGapBRound") == "1"
    // MARK: gap-C (redraw cost and 17.5 rest identity, scratch)
    /// `-ZTronGapCCost 1`: per-apply cost records kept in memory (no print in the timed region), printed after the restore
    /// or at `-ZTronGapCFlushAt <s>`; `2`: also force the display of every layer the apply re-rasterized (SwiftUI's drawn
    /// layers and the platform views) inside the apply and time it apart (the redraw the engine causes).
    static let gcCost: String = arg("-ZTronGapCCost") ?? "0"
    /// cost-K K2 `-ZTronCostFast 1`: one 1:1 test per layer and pass, no store accounting outside cost/log runs, the
    /// container's boundary check without a set (same decisions, less work).
    static let costFast: Bool = arg("-ZTronCostFast") == "1"
    static let gcFlushAt: Double? = arg("-ZTronGapCFlushAt").flatMap { Double($0) }
    /// `-ZTronGapCQuant <rel>`: hysteresis: a raised layer keeps its density while |exact / kept − 1| ≤ rel; a settle
    /// (50 ms without a new scale) writes the exact density.
    static let gcQuant: CGFloat = arg("-ZTronGapCQuant").flatMap { Double($0) }.map { CGFloat($0) } ?? 0
    /// `-ZTronGapCBias <rel>`: every raised SwiftUI layer drawn at exact × (1 + rel) (static look of a quantized frame).
    static let gcBias: CGFloat = arg("-ZTronGapCBias").flatMap { Double($0) }.map { CGFloat($0) } ?? 0
    /// `-ZTronGapCFilter nearest|linear|auto` (default auto: the design's isOneToOne rule) for the raised SwiftUI layers.
    static let gcFilter: String = arg("-ZTronGapCFilter") ?? "auto"
    /// `-ZTronGapCCull 1`: a drawn layer entirely outside the container's bounds (+ `-ZTronGapCCullMargin` pt) is not raised.
    static let gcCull: Bool = arg("-ZTronGapCCull") == "1"
    static let gcCullMargin: CGFloat = arg("-ZTronGapCCullMargin").flatMap { Double($0) }.map { CGFloat($0) } ?? 8
    /// `-ZTronGapCLeaveRefused 1`: a drawn layer `isOneToOne` refuses (an extra user transform) keeps its own density.
    static let gcLeaveRefused: Bool = arg("-ZTronGapCLeaveRefused") == "1"
    /// `-ZTronGapCRefLog 1`: the state of every refused layer at its raise and after its restore.
    static let gcRefLog: Bool = arg("-ZTronGapCRefLog") == "1"
    /// `-ZTronGapCRedrawAt <s>`: at rest, s seconds after the probe reaches the window, `setNeedsDisplay` on every drawn
    /// layer of the header (no scale change): does SwiftUI's own redraw reproduce the original bitmap?
    static let gcRedrawAt: Double? = arg("-ZTronGapCRedrawAt").flatMap { Double($0) }
    /// `-ZTronGapCScaleAt <s>,<k>[,<hold>]`: at rest: contentsScale × k on the header's drawn layers (`-ZTronGapCScaleOnly
    /// refused|all`, default refused), restored `hold` s later (default 1): the raise / restore cycle without any pull.
    static let gcScaleAt: [Double] = (arg("-ZTronGapCScaleAt") ?? "").split(separator: ",").compactMap { Double($0) }
    static let gcScaleOnly: String = arg("-ZTronGapCScaleOnly") ?? "refused"
    /// `-ZTronGapCRestoreMode redraw|keep|reassert`: how a refused layer is put back (default redraw = the design).
    static let gcRestoreMode: String = arg("-ZTronGapCRestoreMode") ?? "redraw"
    /// `-ZTronGapCRefusedMode redraw1`: a refused layer keeps its density but is redrawn once at its first raise and again
    /// at the restore (does any redraw, without a density change, leave the 17.5 difference?).
    static let gcRefusedMode: String = arg("-ZTronGapCRefusedMode") ?? "raise"
    /// `-ZTronGapCRestoreNil 1` (diagnostic, outside the rule text): a refused layer's contents set to nil before its
    /// restore redraw (a fresh store instead of the reused one).
    static let gcRestoreNil: Bool = arg("-ZTronGapCRestoreNil") == "1"
    /// `-ZTronGapCNilCheck 1`: a refused layer's contents / needsDisplay printed at its restore (before and after the
    /// writes) and after the commit, without `render(in:)` (which would display the layer itself).
    static let gcNilCheck: Bool = arg("-ZTronGapCNilCheck") == "1"
    /// `-ZTronGapCDispTwice 1` (with cost 2): after the timed display, a second display at the same density, timed apart
    /// (the redraw without a store-size change: what the store allocation costs).
    static let gcDispTwice: Bool = arg("-ZTronGapCDispTwice") == "1"
    /// `-ZTronGapCWarm 1`: once per process, when the first probe reaches a window, observe a throwaway `CALayer`'s
    /// `contentsScale` and invalidate it (KVO's one-time setup off the first pulled frame); timed, printed `GAPC warm`.
    static let gcWarm: Bool = arg("-ZTronGapCWarm") == "1"
    /// `-ZTronGapCWarm 2`: 0.5 s after the probe reaches a window (rest), the first SwiftUI drawn layer under the probe's
    /// superlayer is observed once and the observation invalidated (the KVO subclass of SwiftUI's drawing-layer class is
    /// created then, not at the first raise); timed, printed `GAPC warm2`.
    static let gcWarm2: Bool = arg("-ZTronGapCWarm") == "2"
    /// gap-V `-ZTronGVWarmScope 1`: after the warm-up, report where its walk went (container, boundary, frames).
    static let gvWarmScope: Bool = arg("-ZTronGVWarmScope") == "1"
    nonisolated(unsafe) static var gcWarmed = false
    static func setWarmed() { gcWarmed = true }
    /// cost6-E: gap-A's log flag kept for the A8 container tally (`GAPA summary` lines); gap-A's recipes are gone.
    static let gapALog: Bool = arg("-ZTronGapALog") == "1"
    static func setMarkBudget(_ n: Int) { e5MarkBudget = n }
    static func gcWarmKVO() {
        guard gcWarm, !gcWarmed else { return }
        gcWarmed = true
        let t0 = CACurrentMediaTime()
        let layer = CALayer()
        var o: NSKeyValueObservation? = layer.observe(\.contentsScale, options: [.old, .new]) { _, _ in }
        o?.invalidate()
        o = nil
        print(String(format: "GAPC warm kvo=%.4f", (CACurrentMediaTime() - t0) * 1000))
    }
    /// cost2-P (scratch diagnostics): `-ZTronP2Log 1`: per platform write (origin, s, density, the layer's MODEL on-screen
    /// scale at the write) and an after-commit run-loop observer logging the committed scale / density of every platform
    /// layer and of the largest SwiftUI drawn layer. `-ZTronP2Dec 1`: the visit's per-layer decision, printed on change.
    static let p2Log: Bool = arg("-ZTronP2Log") == "1"
    static let p2Dec: Bool = arg("-ZTronP2Dec") == "1"
    /// cost2-P `-ZTronP2Plat layout|model`: platform views' contentScaleFactor is not written in the tick (the update phase,
    /// before SwiftUI's render moved the transform) but only in later passes (layout, sublayers, KVO); `model`: the density
    /// is native x the view layer's own on-screen scale in the model tree at the write (the transform this commit carries).
    static let p2Plat: String = arg("-ZTronP2Plat") ?? "0"
    /// cost2-P `-ZTronP2Gate 1`: the engine writes (raise, re-raise, restore) only in a pass whose model tree already carries
    /// this update's stretch transform (the inner probe's drawn scale under the header's clip equals `s`); a pass that runs
    /// before SwiftUI's render moved the transform (17.5: an update outside the display cycle with platform views in the
    /// header) changes nothing, so no commit carries a density without its transform.
    // (see p2GateMode)
    static let p2GateMode: String = arg("-ZTronP2Gate") ?? "0"
    static var p2Gate: Bool { p2GateMode != "0" }
    /// `-ZTronP2Gate 2` (adaptive): the tick still writes `s` before SwiftUI's render (one display, the prototype's timing)
    /// unless a pass found the model tree without its update's transform in the last 0.5 s (an update outside the display
    /// cycle); every other pass that finds the model tree without `s` puts back the density of the transform it carries.
    /// cost2-P `-ZTronP2RB skip|raise|raisef`: a contents-less layer with sublayers (17.5's RenderBox drawing layer of Canvas and
    /// drawingGroup) is never selected by the needs-display rule (skip; a raised one that gains sublayers is put back), or
    /// always selected when a delegate-less child holds non-image contents (raise; raisef: + the engine's filter and tie
    /// bias on that child).
    static let p2RB: String = arg("-ZTronP2RB") ?? "0"
    /// cost3-E `-ZTronE3 <tokens>` (scratch): the engine's own increment.
    ///   lean  the probes as one representable type with the fixed gap-A recipe (`.frame(0, 0).accessibilityRepresentation
    ///         { EmptyView() }`), no conditional modifier trees (the shipped chain; the scratch `GapAProbeA11y` /
    ///         `ProbeA11yModifier` switches cost first-use conformance lookups at appear)
    ///   gate  gate 2 without its walks on a tick when no update outside the display cycle was seen in the last 0.5 s
    ///         (the tick writes then whatever the walks find: same decisions)
    static let e3: Set<String> = Set((arg("-ZTronE3") ?? "").split(separator: ",").map(String.init))
    static let e3Lean = e3.contains("lean")
    static let e3Gate = e3.contains("gate")
    static let e3T2L = e3.contains("t2l")
    static let e3NDFirst = e3.contains("ndfirst")
    static let e3ObjcKVO = e3.contains("objckvo")
    /// cost4-E `-ZTronE4 <tokens>` (scratch): the engine's first raise, fast-pull p95 and appear.
    ///   fast      one iterative walk with the shipped flag set resolved once (no per-layer flag strings, one delegate cast,
    ///             no closure): the same decisions as the flagged visit for the C3 configuration
    ///   restskip  a tick of an engine at rest (nothing raised) does not walk: the layout pass of the same commit raises
    ///             (the tick's walk finds the text outside the stretch clip at the first pulled update and raises nothing)
    ///   log       per-apply walk counts in the GAPC records
    static let e4: Set<String> = Set((arg("-ZTronE4") ?? "").split(separator: ",").map(String.init))
    static let e4Fast = e4.contains("fast")
    static let e4RestSkip = e4.contains("restskip")
    /// `trace`: every tick / layout pass / KVO callback / probe move, timestamped with its duration, kept in memory and printed
    /// at `-ZTronGapCFlushAt` (E4T lines; nothing printed in the timed region).
    static let e4Trace = e4.contains("trace")
    /// `tickcache`: a tick of a raised engine writes the density on the layers and views it raised (each checked to be still
    /// under the container) without the walk; the layout pass of the same commit walks as before (new layers, filters, tie
    /// bias on the rendered geometry). The tick's own walk ran on the model tree before SwiftUI's render (its geometry is the
    /// previous frame's), so only its density writes matter: those still land before the render.
    static let e4TickCache = e4.contains("tickcache")
    /// cost5-E `noset` (diagnostic, never shipped): the raise does everything but the `contentsScale` write (no redraw), to
    /// attribute the first raise's redraw share.
    static let e5NoSet = e4.contains("noset")
    static let e5DryWarm = e4.contains("drywarm")
    /// cost6-E `nosnd` (candidate): the density write on a drawn layer is not followed by `setNeedsDisplay` (Core Animation
    /// and RenderBox redraw a layer whose `contentsScale` changed; the explicit call may draw it a second time).
    static let e6NoSND = e4.contains("nosnd")
    /// `bridgewarm`: warm2 (at rest, 0.5 s after the probe reaches its window) also casts an `NSString` to
    /// `NSKeyValueChangeKey` once: the `_ObjectiveCBridgeable` conformance lookup the observer's `observeValue` thunk
    /// otherwise misses at the first notified `contentsScale` write (lldb: the one main-thread miss of the pull, 17.5).
    static let e4BridgeWarm = e4.contains("bridgewarm")
    /// cost5-E `fwarm`: a warm inside §5.2 / §5.3 as written (no UIKit or Core Animation object is created or written): one
    /// notified Foundation KVO write on a private `NSObject` (the observer's own class, nil context: the `observeValue` thunk
    /// and the change-dictionary bridge run, the handler returns), and the 1:1 test and the snap math read once on the
    /// SwiftUI-drawn layer warm2 already found (read-only).
    static let e5FWarm = e4.contains("fwarm")
    @MainActor static func e5WarmFoundation(read layer: CALayer?, window: CALayer?) {
        let t0 = CACurrentMediaTime()
        let o = HeaderRasterKVOObserver()
        let x = HeaderRasterWarmValue()
        x.addObserver(o, forKeyPath: "contentsScale", options: [], context: nil)
        x.contentsScale += 1
        x.removeObserver(o, forKeyPath: "contentsScale", context: nil)
        var ok = 0
        if let layer, let window {
            let d = layer.contentsScale * 1.01
            if HeaderRasterEngine.isOneToOne(layer, density: d, native: layer.contentsScale, window: window) { ok = 1 }
            _ = HeaderRasterEngine.snapRect(layer, density: d, native: layer.contentsScale, window: window)
        }
        print(String(format: "E5 fwarm %.4f ms read=%d", (CACurrentMediaTime() - t0) * 1000, layer == nil ? 0 : 1 + ok))
    }
    /// `-ZTronE4LateProbe <s>`: the probes are installed s seconds after the slot appears (at rest), not in the appear frame.
    static let e4LateProbe: Double? = arg("-ZTronE4LateProbe").flatMap { Double($0) }
    static func e4WarmBridge() {
        let t0 = CACurrentMediaTime()
        let key: AnyObject = NSString(string: "kind")
        let k = key as? NSKeyValueChangeKey
        let d = NSDictionary(object: NSNumber(value: 1), forKey: NSString(string: "kind")) as? [NSKeyValueChangeKey: Any]
        print(String(format: "E4 bridgewarm %.4f ms %d %d", (CACurrentMediaTime() - t0) * 1000, k == nil ? 0 : 1, d?.count ?? -1))
    }
    nonisolated(unsafe) static var e4Log: [(t: Double, kind: String, s: CGFloat, dur: Double, cpu: Double)] = []
    /// cost5-E: the main thread's own CPU time (ms), so the trace attributes under host load (wall time inflates with preemption).
    /// cost5-E diagnostic: cpu marks inside the first raises (printed at the flush as E5P lines).
    nonisolated(unsafe) static var e5Marks: [(String, Double)] = []
    nonisolated(unsafe) static var e5MarkBudget = 0
    static func e5Mark(_ label: @autoclosure () -> String) {
        guard e4Trace, e5MarkBudget > 0 else { return }
        e5Marks.append((label(), cpuNow()))
    }
    static func cpuNow() -> Double { e4Trace ? Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)) / 1e6 : 0 }
    static func e4Note(_ kind: String, _ s: CGFloat, _ t0: Double, _ c0: Double = -1) {
        guard e4Trace else { return }
        e4Log.append((t0, kind, s, (CACurrentMediaTime() - t0) * 1000, c0 < 0 ? -1 : cpuNow() - c0))
    }
    /// The flag set `fast` specializes (C3 = ALL + KF + P2 + E3): anything else takes the flagged visit.
    static let e4FastOK: Bool = foreign == "allviewsf" && design && !designGravity && platWatchMode == "2" && platNeedsDisplay
        && platSkipImageCSF && p2RB == "raise" && p2Plat == "0" && gravity && pending && !watch && !rb && how == "scale"
        && snapMode == "tie" && gcFilter == "auto" && !gcCull && !gcLeaveRefused && gcRefusedMode == "raise"
        && !gapBRound && gcBias == 0 && gcQuant == 0 && !cost && gcCost != "2" && !p2Dec && !ratioLog && !log && !e3T2L
        && !e3NDFirst && filter == "linear" && kvo != "0"
    static var probeOn: Bool { mode != "off" }
    static var active: Bool { mode == "exact" || mode == "fixed" || mode == "quant" }

    /// The raster density factor for the drawn scale `s` (1 at rest).
    static func factor(_ s: CGFloat) -> CGFloat {
        guard s.isFinite, s > 1.000_01 else { return 1 }
        switch mode {
        case "fixed": return k
        case "quant": return step > 0 ? (s / step).rounded(.up) * step : s
        default: return s * mul
        }
    }

    /// cost5-E (harness): the launch arguments bridged ONCE (each scratch flag used to bridge the whole argument array at its
    /// first read, inside the measured frames of the engine's first raise and appear: costs the shipped engine, which has
    /// no flags, never pays).
    nonisolated(unsafe) static let argv: [String] = ProcessInfo.processInfo.arguments
    static func arg(_ name: String) -> String? {
        let a = argv
        guard let i = a.firstIndex(of: name), i + 1 < a.count else { return nil }
        return a[i + 1]
    }
}

/// cost5-E (harness, scratch only): every scratch flag of the engine read once at launch (the demo app's init, every
/// configuration alike), so no measured frame parses a flag.
@MainActor public enum ZTronSpikeDebug {
    public static func primeFlags() {
        let t0 = CACurrentMediaTime()
        var n = 0
        func t(_ b: Bool) { if b { n += 1 } }
        t(SpikeRaster.e4FastOK); t(SpikeRaster.probeOn); t(SpikeRaster.active); t(SpikeRaster.k > 0); t(SpikeRaster.step > 0)
        t(SpikeRaster.logAll); t(SpikeRaster.place == ""); t(SpikeRaster.bound == nil); t(SpikeRaster.find == ""); t(SpikeRaster.env)
        t(SpikeRaster.phase == ""); t(SpikeRaster.platWatch); t(SpikeRaster.probeA11yHidden); t(SpikeRaster.probeA11yMode == "")
        t(SpikeRaster.snap); t(SpikeRaster.ymode == ""); t(SpikeRaster.tieWindow > 0); t(SpikeRaster.gapBShift > 0)
        t(SpikeRaster.costFast); t(SpikeRaster.gcFlushAt == nil); t(SpikeRaster.gcCullMargin > 0); t(SpikeRaster.gcRefLog)
        t(SpikeRaster.gcRedrawAt == nil); t(SpikeRaster.gcScaleAt.isEmpty); t(SpikeRaster.gcScaleOnly == ""); t(SpikeRaster.gcRestoreMode == "")
        t(SpikeRaster.gcRestoreNil); t(SpikeRaster.gcNilCheck); t(SpikeRaster.gcDispTwice); t(SpikeRaster.gcWarm); t(SpikeRaster.gcWarm2)
        t(SpikeRaster.gvWarmScope); t(SpikeRaster.p2Log); t(SpikeRaster.p2Gate); t(SpikeRaster.e3Lean); t(SpikeRaster.e3Gate)
        t(SpikeRaster.e3ObjcKVO); t(SpikeRaster.e4Fast); t(SpikeRaster.e4RestSkip); t(SpikeRaster.e4Trace); t(SpikeRaster.e4TickCache)
        t(SpikeRaster.e5NoSet); t(SpikeRaster.e6NoSND); t(SpikeRaster.e5DryWarm); t(SpikeRaster.e4BridgeWarm)
        t(SpikeRaster.e5FWarm); t(SpikeRaster.e4LateProbe == nil); t(SpikeRaster.kvo == ""); t(SpikeRaster.platSkipImageCSF)
        t(SpikeRaster.platNeedsDisplay); t(SpikeRaster.watch); t(SpikeRaster.rb)
        t(SpikeRaster.gapALog)
        t(costNoFade)
        print(String(format: "E5 primeFlags %.4f ms n=%d", (CACurrentMediaTime() - t0) * 1000, n))
    }
}

/// Zero-size, non-interactive, accessibility-hidden view whose layer SwiftUI places among the header's layers.
final class HeaderRasterProbeView: UIView {
    weak var engine: HeaderRasterEngine?
    func attach(_ e: HeaderRasterEngine) { engine = e; e.attach(probe: self) }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        SpikeRaster.e4Note(window != nil ? "probe-in" : "probe-out", 0, CACurrentMediaTime())
        if SpikeRaster.log { print("RASTER probe moved to window \(window != nil)") }
        if window != nil { engine?.gcScheduleRestDiagnostics(); SpikeRaster.gcWarmKVO() }
        if window != nil && SpikeRaster.gcWarm2 && !SpikeRaster.gcWarmed {
            SpikeRaster.setWarmed()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                MainActor.assumeIsolated {
                    guard var root = self?.layer.superlayer else { print("GAPC warm2 no superlayer"); return }
                    let t0 = CACurrentMediaTime()
                    var found: CALayer?
                    var n = 0, up = 0
                    while true {
                        HeaderRasterEngine.visit(root, skip: self?.layer) { l in
                            n += 1
                            if found == nil, n < 400, !HeaderRasterEngine.isForeign(l), HeaderRasterEngine.isDrawn(l) { found = l }
                        }
                        guard found == nil, up < 4, n < 400, let next = root.superlayer else { break }
                        root = next; up += 1
                    }
                    let t1 = CACurrentMediaTime()
                    if SpikeRaster.e3.contains("log") {
                        HeaderRasterEngine.visit(root, skip: self?.layer) { l in
                            if !HeaderRasterEngine.isForeign(l), HeaderRasterEngine.isDrawn(l) { HeaderRasterEngine.e3WarmIDs.insert(ObjectIdentifier(l)) }
                        }
                        print("E3 warm drawn ids=" + HeaderRasterEngine.e3WarmIDs.map { String(format: "%06x", $0.hashValue & 0xffffff) }.joined(separator: ","))
                    }
                    if let l = found {
                        var o: NSKeyValueObservation? = l.observe(\.contentsScale, options: SpikeRaster.costFast ? [] : [.old, .new]) { _, _ in }
                        if SpikeRaster.e3.contains("kvowarm") {
                            // cost3-E: one notification through the observation (the first one costs 0.4-1.2 ms in the first
                            // pulled tick otherwise): the drawn layer's own value written back, unchanged.
                            l.contentsScale = l.contentsScale
                        }
                        if SpikeRaster.e3.contains("kvowarmd"), let cls = type(of: l) as? NSObject.Type, let d = cls.init() as? CALayer {
                            // cost3-E: a detached instance of the same class (never in a tree) gets one notified write.
                            let od = d.observe(\.contentsScale, options: SpikeRaster.costFast ? [] : [.old, .new]) { _, _ in }
                            d.contentsScale = d.contentsScale + 1
                            od.invalidate()
                        }
                        o?.invalidate()
                        o = nil
                    }
                    if SpikeRaster.e4BridgeWarm { SpikeRaster.e4WarmBridge() }
                    if SpikeRaster.e5FWarm { SpikeRaster.e5WarmFoundation(read: found, window: self?.window?.layer) }
                    if SpikeRaster.e5DryWarm, let me = self, let w = me.window, let e = me.engine {
                        let tD = CACurrentMediaTime()
                        let r = e.dryRaise(root: root, skip: me.layer, native: w.screen.scale, window: w.layer)
                        print(String(format: "E5 drywarm %.4f ms walked=%d drawn=%d", (CACurrentMediaTime() - tD) * 1000, r.walked, r.drawn))
                    }
                    print(String(format: "GAPC warm2 visit=%.4f kvo=%.4f found=%d n=%d up=%d", (t1 - t0) * 1000, (CACurrentMediaTime() - t1) * 1000, found != nil ? 1 : 0, n, up))
                    if SpikeRaster.gvWarmScope, let me = self {
                        func holds(_ anc: CALayer?, _ x: CALayer?) -> Bool {
                            guard let anc else { return false }
                            var a = x
                            while let l = a { if l === anc { return true }; a = l.superlayer }
                            return false
                        }
                        let cont = HeaderRasterEngine.containerChecked(of: me, boundary: me.engine?.boundary)
                        let w = me.window?.layer
                        func fr(_ l: CALayer?) -> String { guard let l, let w else { return "-" }; return NSCoder.string(for: l.convert(l.bounds, to: w)) }
                        var subs = 0
                        if let c = cont.layer { HeaderRasterEngine.visit(c, skip: me.layer) { _ in subs += 1 } }
                        print("GV warmscope up=\(up) n=\(n) found=\(found != nil) foundInContainer=\(holds(cont.layer, found)) rootAboveContainer=\(cont.layer != nil && root !== cont.layer && holds(root, cont.layer)) rootHoldsBoundary=\(holds(root, me.engine?.boundary?.layer)) contHops=\(cont.hops) contHolds=\(cont.holdsBoundary) contSubtree=\(subs) foundFrame=\(fr(found)) contFrame=\(fr(cont.layer)) rootFrame=\(fr(root)) foundAboveProbe=\(holds(found, me.layer))")
                        // gap-V: does the walk's root reach layers below the header (content rows)? Order of the first such drawn layer.
                        if let w {
                            let hb = cont.layer.map { $0.convert($0.bounds, to: w).maxY } ?? .infinity
                            var idx = 0, total = 0, below = 0, belowDrawn = 0, firstBelowDrawn = -1, foundIdx = -1
                            HeaderRasterEngine.visit(root, skip: me.layer) { l in
                                idx += 1; total += 1
                                if l === found { foundIdx = idx }
                                if l.convert(l.bounds, to: w).minY >= hb - 0.5 {
                                    below += 1
                                    if !HeaderRasterEngine.isForeign(l), HeaderRasterEngine.isDrawn(l) { belowDrawn += 1; if firstBelowDrawn < 0 { firstBelowDrawn = idx } }
                                }
                            }
                            print("GV warmscope2 boundarySet=\(me.engine?.boundary != nil) rootSubtree=\(total) below=\(below) belowDrawn=\(belowDrawn) firstBelowDrawnIdx=\(firstBelowDrawn) foundIdx=\(foundIdx) rootParentHoldsBoundary=\(holds(root.superlayer, me.engine?.boundary?.layer)) headerBottom=\(hb)")
                        }
                    }
                }
            }
        }
    }

        override func didMoveToSuperview() {
        super.didMoveToSuperview()
        SpikeRaster.e4Note(superview != nil ? "probe-sup" : "probe-unsup", 0, CACurrentMediaTime())
    }

    /// The CA commit's layout phase: runs after SwiftUI's render of this update (the hosting view lays out first).
    override func layoutSubviews() {
        super.layoutSubviews()
        engine?.layoutCount += 1
        engine?.layoutPass()
    }
}

struct HeaderRasterProbe: UIViewRepresentable {
    let engine: HeaderRasterEngine

    func makeUIView(context: Context) -> HeaderRasterProbeView {
        let view = HeaderRasterProbeView(frame: .zero)
        HeaderRasterProbeConfig.apply(view)
        view.attach(engine)
        return view
    }

    func updateUIView(_ view: HeaderRasterProbeView, context: Context) {}

    static func dismantleUIView(_ view: HeaderRasterProbeView, coordinator: ()) { view.engine?.restore(reason: "dismantle") }
}

/// The probes' UIKit flags (gap-A's recipe: non-interactive, not an accessibility element, children hidden; the SwiftUI side
/// is the slot's `.accessibilityRepresentation { EmptyView() }`).
enum HeaderRasterProbeConfig {
    @MainActor static func apply(_ view: UIView) {
        view.isUserInteractionEnabled = false
        view.isAccessibilityElement = false
        view.accessibilityElementsHidden = true
    }
}

/// cost5-E `fwarm`: a plain Foundation object with an observable `contentsScale` (no UIKit, no Core Animation).
final class HeaderRasterWarmValue: NSObject {
    @objc dynamic var contentsScale: CGFloat = 1
}

/// cost3-E `objckvo`: the engine's `contentsScale` observer (the observed layer arrives as the context pointer).
/// It owns its registrations: its deinit removes itself from every live observed layer, so an engine that goes away
/// without `restore` never leaves a layer notifying a freed observer (the block API's observation does the same).
final class HeaderRasterKVOObserver: NSObject {
    nonisolated(unsafe) weak var engine: HeaderRasterEngine?
    init(engine e: HeaderRasterEngine? = nil) { engine = e; super.init() }
    nonisolated(unsafe) let observed = NSHashTable<CALayer>.weakObjects()
    func add(_ layer: CALayer) {
        guard !observed.contains(layer) else { return }
        layer.addObserver(self, forKeyPath: "contentsScale", options: [], context: Unmanaged.passUnretained(layer).toOpaque())
        observed.add(layer)
    }
    func remove(_ layer: CALayer) {
        guard observed.contains(layer) else { return }
        layer.removeObserver(self, forKeyPath: "contentsScale", context: Unmanaged.passUnretained(layer).toOpaque())
        observed.remove(layer)
    }
    func removeAll() {
        for l in observed.allObjects { l.removeObserver(self, forKeyPath: "contentsScale", context: Unmanaged.passUnretained(l).toOpaque()) }
        observed.removeAllObjects()
    }
    deinit { removeAll() }
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        guard let context else { return }
        nonisolated(unsafe) let layer = Unmanaged<CALayer>.fromOpaque(context).takeUnretainedValue()
        nonisolated(unsafe) let engine = engine
        MainActor.assumeIsolated { engine?.kvoChanged(layer) }
    }
}

/// cost3-E `lean`: both probes as ONE representable type (inner = the raster probe, outer = the boundary probe), with the
/// fixed gap-A recipe and no conditional modifier trees: the chain the library ships.
struct HeaderRasterLeanProbe: UIViewRepresentable {
    let engine: HeaderRasterEngine
    let inner: Bool
    func makeUIView(context: Context) -> UIView {
        if inner {
            let view = HeaderRasterProbeView(frame: .zero)
            HeaderRasterProbeConfig.apply(view)
            view.attach(engine)
            return view
        }
        let view = HeaderRasterBoundaryView(frame: .zero)
        HeaderRasterProbeConfig.apply(view)
        engine.attach(boundary: view)
        return view
    }
    func updateUIView(_ view: UIView, context: Context) {}
    static func dismantleUIView(_ view: UIView, coordinator: ()) { (view as? HeaderRasterProbeView)?.engine?.restore(reason: "dismantle") }
}

struct HeaderRasterLeanSlot: View {
    let engine: HeaderRasterEngine
    let inner: Bool
    var body: some View {
        HeaderRasterLeanProbe(engine: engine, inner: inner).frame(width: 0, height: 0).accessibilityRepresentation { EmptyView() }
    }
}

/// d76:design: the outer boundary probe, a sibling of the header's layer group (outside the stretch clip).
final class HeaderRasterBoundaryView: UIView {
    override func didMoveToWindow() {
        super.didMoveToWindow()
        SpikeRaster.e4Note(window != nil ? "bound-in" : "bound-out", 0, CACurrentMediaTime())
    }
    override func didMoveToSuperview() {
        super.didMoveToSuperview()
        SpikeRaster.e4Note(superview != nil ? "bound-sup" : "bound-unsup", 0, CACurrentMediaTime())
    }
}

struct HeaderRasterBoundaryProbe: UIViewRepresentable {
    let engine: HeaderRasterEngine
    func makeUIView(context: Context) -> HeaderRasterBoundaryView {
        let view = HeaderRasterBoundaryView(frame: .zero)
        HeaderRasterProbeConfig.apply(view)
        engine.attach(boundary: view)
        return view
    }
    func updateUIView(_ view: HeaderRasterBoundaryView, context: Context) {}
}

/// The per-header re-raster engine (one per header instance, a `@StateObject` of the frame modifier).
@MainActor final class HeaderRasterEngine: ObservableObject {
    weak var probe: HeaderRasterProbeView?
    weak var boundary: HeaderRasterBoundaryView?
    /// gap-A: the inner probe's layoutSubviews count, and the container lookups' tally (hops, misses, boundary refusals).
    var layoutCount = 0
    var lookups = 0, misses = 0, refusals = 0, noWindow = 0
    var hopsSeen: [Int: Int] = [:]
    var lastSize: CGSize = .zero
    static let all = NSHashTable<HeaderRasterEngine>.weakObjects()
    init() { Self.all.add(self) }
    func attach(probe p: HeaderRasterProbeView) { probe = p }
    func attach(boundary b: HeaderRasterBoundaryView) { boundary = b }
    /// A8's tally (cost6-E: gap-A's probe descriptions dropped, the container counts kept).
    func gapASummary(_ tag: String) -> String {
        let hops = hopsSeen.sorted { $0.key < $1.key }.map { "\($0.key):\($0.value)" }.joined(separator: ",")
        return "GAPA summary \(tag) layouts=\(layoutCount) lookups=\(lookups) hops={\(hops)} misses=\(misses) refusals=\(refusals) noWindow=\(noWindow) factor=\(factor) probe=\(probe != nil ? 1 : 0) boundary=\(boundary != nil ? 1 : 0)"
    }
    private var logApplies = 0
    /// Layers this engine changed (restored at rest).
    private let touched = NSHashTable<CALayer>.weakObjects()
    private(set) var factor: CGFloat = 1
    private var calls = 0
    private var commitLogPending = false

    private var pending: CGFloat = 1
    private var applying = false
    private var observations: [ObjectIdentifier: NSKeyValueObservation] = [:]
    private var lastDensity: CGFloat = 0
    /// gap-B `-ZTronGapBRound 1`: each raised layer's own target density (the KVO re-applies it).
    private var layerTarget: [ObjectIdentifier: CGFloat] = [:]
    /// Each raised layer's state before the first raise (restored at rest).
    private var originalState: [ObjectIdentifier: (scale: CGFloat, mag: CALayerContentsFilter, min: CALayerContentsFilter, rect: CGRect)] = [:]

    // MARK: gap-C state (scratch)
    struct GCRec { var t: Double; var origin: String; var s: CGFloat; var visit: Double; var disp: Double; var changed: Int
                   var drawn: Int; var bytes: Int; var plat: Int; var kept: Int; var culled: Int
                   var disp2: Double = 0; var kvo: Double = 0; var find: Double = 0; var gate: Double = 0
                   var wr: Double = 0; var snap: Double = 0; var handler: Double = 0; var set: Double = 0; var walked: Int = -1
                   var dispc: Double = 0; var px: Int = 0
                   mutating func setGate(_ g: Double) { gate = g } }
    private var gcRecs: [GCRec] = []
    private var e4DispCPU: Double = 0
    private var e4DispPx = 0
    private var gcRestoreDisp: Double = 0
    private var gcForceExact = false
    private var gcSettleToken = 0
    private var gcSettles = 0
    private var gcKVOFixes = 0
    private var gcDiagScheduled = false
    /// Layers `isOneToOne` refused at their first raise (an extra user transform).
    private var refusedIDs = Set<ObjectIdentifier>()

    func gcFlush() {
        guard !gcRecs.isEmpty || !SpikeRaster.e4Log.isEmpty else { return }
        var out = ""
        for r in gcRecs {
            out += String(format: "GAPC apply %@ t=%.4f s=%.5f visit=%.4f disp=%.4f changed=%d drawn=%d plat=%d bytes=%d kept=%d culled=%d disp2=%.4f kvo=%.4f find=%.4f gate=%.4f\n",
                          r.origin, r.t, r.s, r.visit, r.disp, r.changed, r.drawn, r.plat, r.bytes, r.kept, r.culled, r.disp2, r.kvo, r.find, r.gate)
            out += String(format: "GAPC apply+ %@ t=%.4f wr=%.4f set=%.4f snap=%.4f handler=%.4f walked=%d dispc=%.4f px=%d\n", r.origin, r.t, r.wr, r.set, r.snap, r.handler, r.walked, r.dispc, r.px)
        }
        for e in SpikeRaster.e4Log { out += String(format: "E4T %@ t=%.4f s=%.5f dur=%.4f cpu=%.4f\n", e.kind, e.t, e.s, e.dur, e.cpu) }
        SpikeRaster.e4Log.removeAll()
        var prev = -1.0
        for (l, c) in SpikeRaster.e5Marks { out += String(format: "E5P %@ +%.4f\n", l, prev < 0 || l.hasPrefix("A0") ? 0 : c - prev); prev = c }
        SpikeRaster.e5Marks.removeAll()
        out += String(format: "GAPC flush n=%d settles=%d kvofixes=%d foreignMiss=%.4f/%d\n", gcRecs.count, gcSettles, gcKVOFixes, Self.e3ForeignMiss * 1000, Self.e3ForeignMisses)
        print(out, terminator: "")
        gcRecs.removeAll()
    }

    /// gap-C quant: 50 ms without a new scale (the motion stopped): write the exact density once.
    private func gcScheduleSettle() {
        gcSettleToken += 1
        let token = gcSettleToken, s = pending
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            MainActor.assumeIsolated {
                guard let self, token == self.gcSettleToken, self.pending == s, self.factor != 1 else { return }
                self.settleExact()
            }
        }
    }

    private func settleExact() { gcForceExact = true; gcSettles += 1; probe?.setNeedsLayout() }

    /// gap-C: one layer put back (cull, leave-refused).
    private func restoreOne(_ layer: CALayer) {
        let lid = ObjectIdentifier(layer)
        let wasApplying = applying
        applying = true
        defer { applying = wasApplying }
        if let before = originalState.removeValue(forKey: lid) {
            layer.contentsScale = before.scale
            layer.magnificationFilter = before.mag
            layer.minificationFilter = before.min
            layer.contentsRect = before.rect
        }
        layer.setNeedsDisplay()
        touched.remove(layer)
        unobserve(layer)
        layerTarget[lid] = nil
        refusedIDs.remove(lid)
    }

    /// gap-C `-ZTronGapCRefLog 1`: a layer's raster state and a checksum of its store (drawn with `render(in:)` at 3×, so
    /// two checksums differ only if the store's pixels differ).
    func gcLogLayer(_ layer: CALayer, phase: String, window: CALayer) {
        let r = layer.convert(layer.bounds, to: window)
        let b = layer.bounds
        var sum: UInt64 = 0, hash: UInt64 = 1469598103934665603, nz = 0
        let w = max(1, Int((b.width * 3).rounded(.up))), h = max(1, Int((b.height * 3).rounded(.up)))
        if let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
                               bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue), let data = ctx.data {
            ctx.scaleBy(x: 3, y: 3)
            ctx.translateBy(x: -b.minX, y: -b.minY)
            layer.render(in: ctx)
            let p = data.bindMemory(to: UInt8.self, capacity: w * h * 4)
            for i in 0..<(w * h * 4) { let v = UInt64(p[i]); sum &+= v; hash = (hash ^ v) &* 1099511628211; if v != 0 { nz += 1 } }
        }
        let cid = layer.contents.map { ObjectIdentifier($0 as AnyObject).hashValue & 0xffffff } ?? 0
        print(String(format: "GAPC ref %@ t=%.4f lid=%06x cid=%06x cs=%.4f b=(%.3f,%.3f,%.3f,%.3f) fr=(%.3f,%.3f,%.3f,%.3f) nd=%d mag=%@ min=%@ cr=(%.4f,%.4f,%.4f,%.4f) fmt=%@ async=%d aa=%d edge=%d grav=%@ T=(%.4f,%.4f,%.4f,%.4f,%.3f,%.3f) sum=%llu hash=%016llx nz=%d",
                     phase, CACurrentMediaTime(), ObjectIdentifier(layer).hashValue & 0xffffff, cid, layer.contentsScale, b.minX, b.minY, b.width, b.height,
                     r.minX, r.minY, r.width, r.height, layer.needsDisplay() ? 1 : 0, layer.magnificationFilter.rawValue, layer.minificationFilter.rawValue,
                     layer.contentsRect.minX, layer.contentsRect.minY, layer.contentsRect.width, layer.contentsRect.height, layer.contentsFormat.rawValue,
                     layer.drawsAsynchronously ? 1 : 0, layer.allowsEdgeAntialiasing ? 1 : 0, Int(layer.edgeAntialiasingMask.rawValue),
                     layer.contentsGravity.rawValue, layer.transform.m11, layer.transform.m12, layer.transform.m21, layer.transform.m22,
                     layer.transform.m41, layer.transform.m42, sum, hash, nz))
    }

    /// gap-C rest diagnostics (`-ZTronGapCRedrawAt`, `-ZTronGapCScaleAt`), scheduled once when the probe reaches its window.
    func gcScheduleRestDiagnostics() {
        guard !gcDiagScheduled else { return }
        gcDiagScheduled = true
        if let t = SpikeRaster.gcFlushAt {
            DispatchQueue.main.asyncAfter(deadline: .now() + t) { [weak self] in MainActor.assumeIsolated { self?.gcFlush() } }
        }
        if let t = SpikeRaster.gcRedrawAt {
            DispatchQueue.main.asyncAfter(deadline: .now() + t) { [weak self] in MainActor.assumeIsolated { self?.gcRestVisit(scale: 1, tag: "redraw") } }
        }
        if SpikeRaster.gcScaleAt.count >= 2 {
            let t = SpikeRaster.gcScaleAt[0], k = CGFloat(SpikeRaster.gcScaleAt[1])
            let hold = SpikeRaster.gcScaleAt.count >= 3 ? SpikeRaster.gcScaleAt[2] : 1
            DispatchQueue.main.asyncAfter(deadline: .now() + t) { [weak self] in MainActor.assumeIsolated { self?.gcRestVisit(scale: k, tag: "scale") } }
            DispatchQueue.main.asyncAfter(deadline: .now() + t + hold) { [weak self] in MainActor.assumeIsolated { self?.gcRestVisit(scale: 1, tag: "unscale") } }
        }
    }

    private var gcRestScaled: [ObjectIdentifier: (layer: CALayer, scale: CGFloat)] = [:]
    private func gcRestVisit(scale k: CGFloat, tag: String) {
        guard let probe, let window = probe.window else { print("GAPC rest \(tag) no window"); return }
        let native = window.screen.scale
        let found = SpikeRaster.costFast ? Self.containerFast(of: probe, boundary: boundary) : Self.containerChecked(of: probe, boundary: boundary)
        guard let root = found.layer, !found.holdsBoundary else { print("GAPC rest \(tag) no rest container (holdsBoundary=\(found.holdsBoundary))"); return }
        var n = 0
        if tag == "unscale" {
            for (_, rec) in gcRestScaled {
                rec.layer.contentsScale = rec.scale; rec.layer.setNeedsDisplay(); n += 1
                if SpikeRaster.gcRefLog { gcLogLayer(rec.layer, phase: "unscaled", window: window.layer) }
                let l = rec.layer
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self, weak l] in
                    MainActor.assumeIsolated { if let self, let l, let w = self.probe?.window?.layer, SpikeRaster.gcRefLog { self.gcLogLayer(l, phase: "unscaled-after", window: w) } }
                }
            }
            gcRestScaled.removeAll()
            print("GAPC rest unscale n=\(n)")
            return
        }
        Self.visit(root, skip: probe.layer) { layer in
            guard !Self.isForeign(layer), Self.isDrawn(layer) else { return }
            let refused = !Self.isOneToOne(layer, density: native, native: native, window: window.layer)
            guard SpikeRaster.gcScaleOnly == "all" || refused else { return }
            if SpikeRaster.gcRefLog { self.gcLogLayer(layer, phase: tag + "-before", window: window.layer) }
            if tag == "scale" {
                self.gcRestScaled[ObjectIdentifier(layer)] = (layer, layer.contentsScale)
                layer.contentsScale = layer.contentsScale * k
            }
            layer.setNeedsDisplay()
            n += 1
            if tag == "redraw" {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self, weak layer] in
                    MainActor.assumeIsolated { if let self, let layer, let w = self.probe?.window?.layer, SpikeRaster.gcRefLog { self.gcLogLayer(layer, phase: "redraw-after", window: w) } }
                }
            }
        }
        print("GAPC rest \(tag) n=\(n) hops=\(found.hops)")
    }

    /// The per-frame entry point (`HeaderRasterTick`): `s` is the stretch scale drawn in this update.
    func tick(scale s: CGFloat, size: CGSize) {
        lastSize = size
        let tT = CACurrentMediaTime()
        let cT = SpikeRaster.cpuNow()
        defer { SpikeRaster.e4Note("tick", s, tT, cT) }
        pending = s
        if SpikeRaster.phase != "layout" { apply(scale: s, origin: "tick") }
        if SpikeRaster.phase != "tick", SpikeRaster.active, SpikeRaster.factor(s) != 1 || factor != 1 { probe?.setNeedsLayout() }
    }

    func layoutPass() {
        let tT = CACurrentMediaTime()
        let cT = SpikeRaster.cpuNow()
        defer { SpikeRaster.e4Note("layout", pending, tT, cT) }
        guard SpikeRaster.phase != "tick" else { return }
        apply(scale: pending, origin: "layout")
    }

    private var gcKVOTime: Double = 0
    private var e5Marked = false
    /// cost3-E `objckvo`: one observer object for every raised layer (`addObserver(_:forKeyPath:options:context:)`), the
    /// layer as the context: no Swift generic helper and no dynamic cast per notification (the block API's first
    /// notification on a layer cost 0.4-1.2 ms, every later one a `swift_dynamicCast`).
    private lazy var kvoObserver: HeaderRasterKVOObserver = HeaderRasterKVOObserver(engine: self)
    func kvoChanged(_ layer: CALayer) {
        let tH = CACurrentMediaTime()
        let cH = SpikeRaster.cpuNow()
        defer { SpikeRaster.e4Note("kvo", layer.contentsScale, tH, cH) }
        defer { e3Handler += CACurrentMediaTime() - tH }
        guard !applying, factor != 1, abs(layer.contentsScale - (layerTarget[ObjectIdentifier(layer)] ?? lastDensity)) > 0.000_1 else { return }
        print(String(format: "RASTER kvo reset t=%.4f -> %.3f (ours %.3f)", CACurrentMediaTime(), layer.contentsScale, lastDensity))
        if SpikeRaster.kvo == "fix" {
            gcKVOFixes += 1
            applying = true
            layer.contentsScale = layerTarget[ObjectIdentifier(layer)] ?? lastDensity
            layer.setNeedsDisplay()
            applying = false
            probe?.setNeedsLayout()
        }
    }
    private func observe(_ layer: CALayer) {
        if SpikeRaster.e3ObjcKVO {
            guard SpikeRaster.kvo != "0" else { return }
            let tK = CACurrentMediaTime()
            kvoObserver.add(layer)
            gcKVOTime += CACurrentMediaTime() - tK
            return
        }
        guard SpikeRaster.kvo != "0", observations[ObjectIdentifier(layer)] == nil else { return }
        let tK = CACurrentMediaTime()
        defer { gcKVOTime += CACurrentMediaTime() - tK }
        // cost-K K6 (with `-ZTronCostFast 1`): no old / new values in the change (Foundation reads and bridges them on every
        // write, ours included); the observer reads the layer's value itself, after the write.
        let opts: NSKeyValueObservingOptions = SpikeRaster.costFast ? [] : [.old, .new]
        observations[ObjectIdentifier(layer)] = layer.observe(\.contentsScale, options: opts) { [weak self] observed, change in
            nonisolated(unsafe) let layer = observed
            let tH = CACurrentMediaTime()
            MainActor.assumeIsolated {
                guard let self else { return }
                defer { self.e3Handler += CACurrentMediaTime() - tH }
                _ = change
                self.kvoChanged(layer)
            }
        }
    }

    private func unobserve(_ layer: CALayer) {
        if SpikeRaster.e3ObjcKVO { kvoObserver.remove(layer) }
        observations[ObjectIdentifier(layer)] = nil
    }
    private func unobserveAll() {
        if SpikeRaster.e3ObjcKVO { kvoObserver.removeAll() }
        observations.removeAll()
    }

    /// Q3 `-ZTronSpikeRasterWatch 1`: a container's sublayers changed (SwiftUI inserted or removed a layer): re-apply now.
    private var sublayerWatch: [ObjectIdentifier: NSKeyValueObservation] = [:]
    private func watchSublayers(_ layer: CALayer) {
        guard sublayerWatch[ObjectIdentifier(layer)] == nil else { return }
        sublayerWatch[ObjectIdentifier(layer)] = layer.observe(\.sublayers, options: []) { [weak self] _, _ in
            MainActor.assumeIsolated {
                guard let self, !self.applying, self.factor != 1 else { return }
                if SpikeRaster.log { print(String(format: "RASTER sublayers changed t=%.4f", CACurrentMediaTime())) }
                if SpikeRaster.platWatchMode == "2" { self.probe?.setNeedsLayout(); return }
                self.apply(scale: self.pending, origin: "sublayers")
            }
        }
    }
    private func unwatchAll() { sublayerWatch.removeAll() }

    func apply(scale s: CGFloat, origin: String = "tick") {
        calls += 1
        applying = true
        defer { applying = false }
        guard SpikeRaster.active else { return }
        if SpikeRaster.e4Trace, SpikeRaster.factor(s) != 1, SpikeRaster.e5MarkBudget == 0, !e5Marked { e5Marked = true; SpikeRaster.setMarkBudget(4) }
        SpikeRaster.e5Mark("A0 \(origin)")
        defer { SpikeRaster.e5Mark("Aend \(origin)"); if SpikeRaster.e5MarkBudget > 0, SpikeRaster.factor(s) != 1, origin != "tick" || factor != 1 { SpikeRaster.e5MarkBudget -= 1 } }
        let tA = CACurrentMediaTime()
        let f = SpikeRaster.factor(s)
        // At rest and not raised: nothing to do (zero UIKit work at rest and during collapse).
        if f == 1 && factor == 1 && touched.count == 0 && foreignViews.isEmpty { return }
        // cost4-E `restskip`: an engine at rest raises in the layout pass of this commit (the tick asked for it), not here.
        if SpikeRaster.e4RestSkip && origin == "tick" && factor == 1 && touched.count == 0 && foreignViews.isEmpty {
            if SpikeRaster.gcCost != "0" {
                gcRecs.append(GCRec(t: tA, origin: "tickskip", s: s, visit: (CACurrentMediaTime() - tA) * 1000, disp: 0, changed: 0, drawn: 0,
                                    bytes: 0, plat: 0, kept: 0, culled: 0, walked: 0))
            }
            return
        }
        SpikeRaster.e5Mark("A1 pre-gate")
        let tG = CACurrentMediaTime()
        defer { if SpikeRaster.gcCost != "0", let i = gcRecs.indices.last, gcRecs[i].t == tA { gcRecs[i].setGate(e3GateTime * 1000) } }
        e3GateTime = 0
        if SpikeRaster.p2Gate, !(SpikeRaster.e3Gate && SpikeRaster.p2GateMode == "2" && origin == "tick" && tG - p2LastOOC > 0.5),
           let probe, let gateRoot = Self.container(of: probe) {
            defer { e3GateTime = CACurrentMediaTime() - tG }
            let m = max(Self.drawnScale(of: probe.layer, in: gateRoot), 1)   // collapse (< 1) counts as rest
            let want = max(s, 1)
            if abs(m - want) > 0.001 * want {
                let now = CACurrentMediaTime()
                if SpikeRaster.p2GateMode == "2" && origin == "tick" && now - p2LastOOC > 0.5 {
                    // adaptive: no update outside the display cycle lately: SwiftUI renders this update in this commit
                } else {
                    p2Deferred += 1
                    if SpikeRaster.p2Log { P2.out(String(format: "P2G t=%.4f %@ deferred s=%.5f model=%.5f", now, origin, s, m)) }
                    if SpikeRaster.p2GateMode == "2" && origin != "tick" && origin != "fix" {
                        p2LastOOC = now
                        // a tick of this update already wrote `s`: back to the committed transform's density (same commit)
                        if abs(factor - SpikeRaster.factor(m)) > 0.000_1 {
                            p2Fixes += 1
                            if SpikeRaster.p2Log { P2.out(String(format: "P2G t=%.4f fix s=%.5f model=%.5f", now, s, m)) }
                            apply(scale: m, origin: "fix")
                        }
                    }
                    return
                }
            }
        }
        // Back at rest: put every raised layer back from its own record, without a visit (SwiftUI may have moved the
        // leaves out of the clip container by now).
        if f == 1 {
            gcRestoreDisp = 0
            let n = touched.count + foreignViews.count
            restore(reason: origin)
            if SpikeRaster.gcCost != "0" {
                gcRecs.append(GCRec(t: tA, origin: "rest-" + origin, s: s, visit: (CACurrentMediaTime() - tA - gcRestoreDisp) * 1000,
                                    disp: gcRestoreDisp * 1000, changed: n, drawn: 0, bytes: 0, plat: 0, kept: 0, culled: 0))
                DispatchQueue.main.async { [weak self] in MainActor.assumeIsolated { self?.gcFlush() } }
            }
            return
        }
        guard let probe, let window = probe.window else {
            noWindow += 1
            if SpikeRaster.log { print("RASTER apply s=\(s) no probe/window") }
            return
        }
        SpikeRaster.e5Mark("A2 post-gate")
        let native = window.screen.scale
        let density = native * f
        let tF = CACurrentMediaTime()
        let found = SpikeRaster.costFast ? Self.containerFast(of: probe, boundary: boundary) : Self.containerChecked(of: probe, boundary: boundary)
        let findTime = CACurrentMediaTime() - tF
        lookups += 1
        if found.layer == nil { misses += 1 }
        if found.holdsBoundary { refusals += 1 }
        hopsSeen[found.hops, default: 0] += 1
        if SpikeRaster.gapALog, lookups <= 3 || found.layer == nil || found.holdsBoundary {
            let l = found.layer
            print(String(format: "GAPA lookup %@ n=%d hops=%d holds=%d bounds=%@ mask=%@ masks=%d tickSize=%@", origin, lookups, found.hops,
                         found.holdsBoundary ? 1 : 0, l.map { NSCoder.string(for: $0.bounds) } ?? "-",
                         l?.mask.map { NSCoder.string(for: $0.frame) } ?? "-", l?.masksToBounds == true ? 1 : 0, NSCoder.string(for: lastSize)))
        }
        if SpikeRaster.log && logApplies < 40 {
            print(String(format: "RASTER container %@ t=%.4f s=%.4f hops=%d holdsBoundary=%d rule=%@ bounds=(%.2f,%.2f)", origin, CACurrentMediaTime(), s,
                         found.hops, found.holdsBoundary ? 1 : 0, SpikeRaster.bound ?? "-", found.layer?.bounds.width ?? -1, found.layer?.bounds.height ?? -1))
        }
        guard let root = found.layer, !(SpikeRaster.bound == "outer" && found.holdsBoundary) else {
            if SpikeRaster.log { print("RASTER apply \(origin) s=\(s) NO CONTAINER (holdsBoundary=\(found.holdsBoundary))") }
            return
        }
        if SpikeRaster.e4TickCache && SpikeRaster.e4FastOK && origin == "tick" && factor != 1 && f != 1,
           let r = tickFromCache(root: root, density: density) {
            factor = f
            lastDensity = density
            logApplies += 1
            if SpikeRaster.gcCost != "0" {
                gcRecs.append(GCRec(t: tA, origin: "tickc", s: s, visit: (CACurrentMediaTime() - tA) * 1000, disp: 0, changed: r.changed, drawn: r.drawn,
                                    bytes: r.bytes, plat: r.plat, kept: 0, culled: 0, find: findTime * 1000, set: e3Set * 1000, walked: 0))
            }
            return
        }
        let t0 = CACurrentMediaTime()
        var changed = 0, drawn = 0, bytes = 0, displayTime = 0.0
        var platChanged = 0, culled = 0, refusedLeft = 0, quantKept = 0
        var disp2Time = 0.0
        gcKVOTime = 0
        e3Wr = 0; e3Snap = 0; e3Set = 0
        if SpikeRaster.watch && f != 1 { watchSublayers(root) }
        if SpikeRaster.p2Log { P2.installCommitObserver(engine: self, s: s) }
        var walked = -1
        SpikeRaster.e5Mark("A3 pre-raise")
        if SpikeRaster.e4Fast && SpikeRaster.e4FastOK && f != 1 {
            let r = fastRaise(root: root, skip: probe.layer, density: density, native: native, window: window.layer)
            SpikeRaster.e5Mark("A4 post-raise")
            changed = r.changed; drawn = r.drawn; platChanged = r.plat; walked = r.walked; bytes = r.bytes
        } else {
        Self.visit(root, skip: probe.layer) { layer in
            if SpikeRaster.p2Dec && f != 1 {
                let foreign = SpikeRaster.foreign.hasPrefix("allviews") && Self.isForeign(layer) && layer.delegate is UIView
                P2.decision(layer, foreign ? "plat" : Self.isDrawn(layer) ? (Self.isOneToOne(layer, density: density, native: native, window: window.layer) ? "raise" : "raise-refused") : "skip",
                            window: window.layer, native: native, density: density)
            }
            if SpikeRaster.foreign.hasPrefix("allviews"), Self.isForeign(layer), let v = layer.delegate as? UIView {
                if SpikeRaster.ratioLog, f != 1, layer.contents != nil {
                    let b = layer.bounds, r = layer.convert(b, to: window.layer)
                    print(String(format: "VERIFY plat %@ t=%.4f s=%.5f sx/d=%.6f sy/d=%.6f gravity=%@ cgimage=%d w=%.2f y=%.2f view=%@", origin, CACurrentMediaTime(), f,
                                 b.width > 0 ? r.width / b.width * native / density : -1, b.height > 0 ? r.height / b.height * native / density : -1,
                                 layer.contentsGravity.rawValue, CFGetTypeID(layer.contents! as CFTypeRef) == CGImage.typeID ? 1 : 0, b.width, r.minY,
                                 String(UInt(bitPattern: ObjectIdentifier(v).hashValue), radix: 16)))
                }
                // r3 `-ZTronVerifyPlatNeedsDisplay 1`: the needs-display rule for platform layers too (a layer UIKit just inserted
                // has no contents yet; it gets the filter and tie bias now, before it draws in this commit's display phase).
                if SpikeRaster.foreign == "allviewsf", f != 1,
                   layer.contents != nil || SpikeRaster.platNeedsDisplay && layer.needsDisplay(),
                   !SpikeRaster.design || ((layer.contents == nil || CFGetTypeID(layer.contents! as CFTypeRef) != CGImage.typeID)
                                           && (!SpikeRaster.designGravity || layer.contentsGravity != .resize)
                                           && Self.isOneToOne(layer, density: density, native: native, window: window.layer)) {
                    // d76:design: the drawn platform layer also gets the engine's nearest filter + tie bias (recorded, restored).
                    let lid = ObjectIdentifier(layer)
                    if self.originalState[lid] == nil {
                        self.originalState[lid] = (layer.contentsScale, layer.magnificationFilter, layer.minificationFilter, layer.contentsRect)
                    }
                    let rect = Self.snapRect(layer, density: density, native: native, window: window.layer)
                    if layer.contentsRect != rect { layer.contentsRect = rect }
                    if layer.magnificationFilter != .nearest { layer.magnificationFilter = .nearest }
                    if layer.minificationFilter != .nearest { layer.minificationFilter = .nearest }
                    self.touched.add(layer)
                }
                // d76:design: every platform view's UIView gets contentScaleFactor = density (public), drawn or not.
                if f != 1, !(SpikeRaster.p2Plat != "0" && origin == "tick"),
                   !(SpikeRaster.platSkipImageCSF && layer.contents.map { CFGetTypeID($0 as CFTypeRef) == CGImage.typeID } == true) {
                    var density = density
                    if SpikeRaster.p2Plat == "model" {
                        let b = v.layer.bounds
                        if b.width > 0 { density = native * v.layer.convert(b, to: window.layer).width / b.width }
                    }
                    if self.foreignViews[ObjectIdentifier(v)] == nil { self.foreignViews[ObjectIdentifier(v)] = (v, v.contentScaleFactor) }
                    if SpikeRaster.p2Log { P2.platWrite(v, origin: origin, s: s, density: density, native: native, window: window.layer) }
                    if abs(v.contentScaleFactor - density) > 0.000_1 {
                        v.contentScaleFactor = density; v.setNeedsDisplay()
                        platChanged += 1
                        if SpikeRaster.gcCost == "2" {
                            let d0 = CACurrentMediaTime()
                            v.layer.displayIfNeeded()
                            displayTime += CACurrentMediaTime() - d0
                        }
                    }
                }
                if SpikeRaster.platWatch && f != 1 { self.watchSublayers(layer) }
                return
            }
            if SpikeRaster.watch && f != 1 && !Self.isDrawn(layer) && layer !== root { self.watchSublayers(layer) }
            if SpikeRaster.p2RB == "skip", f != 1, layer.contents == nil, !(layer.sublayers ?? []).isEmpty, self.touched.contains(layer) {
                self.restoreOne(layer)
                return
            }
            if SpikeRaster.p2RB == "raisef", f != 1, layer.delegate == nil, let c = layer.contents, CFGetTypeID(c as CFTypeRef) != CGImage.typeID,
               let parent = layer.superlayer, self.touched.contains(parent) {
                let lid = ObjectIdentifier(layer)
                if self.p2Kids[lid] == nil { self.p2Kids[lid] = (layer, layer.magnificationFilter, layer.minificationFilter, layer.contentsRect) }
                if Self.isOneToOne(layer, density: layer.contentsScale, native: native, window: window.layer) {
                    let rect = Self.snapRect(layer, density: layer.contentsScale, native: native, window: window.layer)
                    if layer.contentsRect != rect { layer.contentsRect = rect }
                    if layer.magnificationFilter != .nearest { layer.magnificationFilter = .nearest }
                    if layer.minificationFilter != .nearest { layer.minificationFilter = .nearest }
                }
                return
            }
            guard Self.isDrawn(layer) else { return }
            // At rest only the layers this engine raised are put back, each to the scale it had before (SwiftUI's own).
            if f == 1 && !self.touched.contains(layer) { return }
            let lid = ObjectIdentifier(layer)
            // gap-C `-ZTronGapCCull 1`: a layer entirely outside the header's clip is not raised (put back if it was).
            if SpikeRaster.gcCull && f != 1 {
                let r = layer.convert(layer.bounds, to: root)
                if !r.intersects(root.bounds.insetBy(dx: -SpikeRaster.gcCullMargin, dy: -SpikeRaster.gcCullMargin)) {
                    if self.touched.contains(layer) { self.restoreOne(layer) }
                    culled += 1
                    return
                }
            }
            // gap-C: the design's 1:1 test against the exact density, before any write (refused = an extra user transform).
            // cost-K K2: computed once and reused for the filter decision below (the density is not modified in between).
            let oto: Bool? = SpikeRaster.costFast && f != 1 ? Self.isOneToOne(layer, density: density, native: native, window: window.layer) : nil
            let refused = SpikeRaster.design && f != 1 && !(oto ?? Self.isOneToOne(layer, density: density, native: native, window: window.layer))
            if refused && SpikeRaster.gcLeaveRefused {
                if self.touched.contains(layer) { self.restoreOne(layer) }
                refusedLeft += 1
                return
            }
            if f != 1 && self.originalState[lid] == nil {
                if SpikeRaster.e3.contains("log") {
                    print(String(format: "E3 first-raise %@ t=%.4f lid=%06x contents=%d nd=%d cs=%.3f sub=%d warm=%d", origin, CACurrentMediaTime(),
                                 lid.hashValue & 0xffffff, layer.contents != nil ? 1 : 0, layer.needsDisplay() ? 1 : 0, layer.contentsScale,
                                 layer.sublayers?.count ?? 0, HeaderRasterEngine.e3WarmIDs.contains(lid) ? 1 : 0))
                }
                self.originalState[lid] = (layer.contentsScale, layer.magnificationFilter, layer.minificationFilter, layer.contentsRect)
                if refused { self.refusedIDs.insert(lid) }
                if SpikeRaster.gcRefLog && refused { self.gcLogLayer(layer, phase: "raise", window: window.layer) }
                if refused && SpikeRaster.gcRefusedMode == "redraw1" { layer.setNeedsDisplay(); self.touched.add(layer) }
            }
            if refused && SpikeRaster.gcRefusedMode == "redraw1" { refusedLeft += 1; return }
            let before = f == 1 ? self.originalState.removeValue(forKey: lid) : nil
            var density = before?.scale ?? (SpikeRaster.gapBRound && f != 1 && layer.bounds.width > 0
                ? (layer.bounds.width * density).rounded(.up) / layer.bounds.width : density)
            if f != 1 && SpikeRaster.gcBias != 0 { density *= 1 + SpikeRaster.gcBias }
            // gap-C `-ZTronGapCQuant <rel>`: keep the written density while the exact one stays within rel of it.
            if f != 1, SpikeRaster.gcQuant > 0, !self.gcForceExact, let kept = self.layerTarget[lid], kept > 0,
               abs(density / kept - 1) <= SpikeRaster.gcQuant {
                if abs(density - kept) > 0.000_1 { quantKept += 1 }
                density = kept
            }
            if f != 1 { self.layerTarget[lid] = density } else { self.layerTarget[lid] = nil }
            drawn += 1
            let e3SkipTick = SpikeRaster.e3T2L && origin == "tick" && f != 1 && (self.e3Writes[lid] ?? 0) < 2
            if !e3SkipTick, abs(layer.contentsScale - density) > 0.000_1 {
                if f != 1 { self.e3Writes[lid, default: 0] += 1 }
                let tW = CACurrentMediaTime()
                if SpikeRaster.e3NDFirst { layer.setNeedsDisplay() }
                layer.contentsScale = density
                self.e3Set += CACurrentMediaTime() - tW
                switch SpikeRaster.how {
                case "disp": layer.setNeedsDisplay(); layer.displayIfNeeded()
                case "nil": layer.contents = nil; layer.setNeedsDisplay()
                default: layer.setNeedsDisplay()
                }
                self.e3Wr += CACurrentMediaTime() - tW
                changed += 1
                if SpikeRaster.cost || SpikeRaster.gcCost == "2" {
                    let d0 = CACurrentMediaTime()
                    let c0 = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
                    layer.displayIfNeeded()
                    displayTime += CACurrentMediaTime() - d0
                    self.e4DispCPU += Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - c0) / 1e9
                    self.e4DispPx += Int((layer.bounds.width * layer.contentsScale).rounded(.up) * (layer.bounds.height * layer.contentsScale).rounded(.up))
                    if SpikeRaster.gcDispTwice {
                        let d1 = CACurrentMediaTime()
                        layer.setNeedsDisplay(); layer.displayIfNeeded()
                        disp2Time += CACurrentMediaTime() - d1
                    }
                }
            }
            let oneToOne: Bool
            switch SpikeRaster.gcFilter {
            case "nearest": oneToOne = !refused
            case "linear": oneToOne = f == 1
            default: oneToOne = !SpikeRaster.design || f == 1 || (oto != nil && !SpikeRaster.gapBRound && SpikeRaster.gcBias == 0 && SpikeRaster.gcQuant == 0
                                                                  ? oto! : Self.isOneToOne(layer, density: density, native: native, window: window.layer))
            }
            if SpikeRaster.design && (SpikeRaster.ratioLog || SpikeRaster.log && self.logApplies < 40) && f != 1 {
                // d76:verify R2: the store's density vs the layer's on-screen scale (convert against the window's layer).
                let b = layer.bounds, r = layer.convert(b, to: window.layer)
                if b.width > 0, b.height > 0 {
                    let px = r.minX * native, py = r.minY * native
                    print(String(format: "VERIFY ratio %@ t=%.4f s=%.5f sx/d=%.6f sy/d=%.6f w=%.2f y=%.2f x=%.4f fx=%.4f fy=%.4f d=%.5f cr=(%.5f,%.5f) mag=%@", origin, CACurrentMediaTime(), f, r.width / b.width * native / density,
                                 r.height / b.height * native / density, b.width, r.minY, r.minX, px - px.rounded(.down), py - py.rounded(.down), density,
                                 layer.contentsRect.minX, layer.contentsRect.minY, layer.magnificationFilter.rawValue))
                }
            }
            if SpikeRaster.design && f != 1 && !oneToOne {
                // d76:verify §4.4: not 1:1 on screen (an extra user transform): keep the layer's own filters and rect.
                let o = self.originalState[lid]
                if let o, layer.contentsRect != o.rect { layer.contentsRect = o.rect }
                if let o, layer.magnificationFilter != o.mag { layer.magnificationFilter = o.mag }
                if let o, layer.minificationFilter != o.min { layer.minificationFilter = o.min }
                if SpikeRaster.log { print(String(format: "VERIFY notOneToOne t=%.4f y=%.1f", CACurrentMediaTime(), layer.convert(layer.bounds, to: window.layer).minY)) }
            } else if SpikeRaster.snap {
                let tS = CACurrentMediaTime(); defer { self.e3Snap += CACurrentMediaTime() - tS }
                let rect = f == 1 ? (before?.rect ?? CGRect(x: 0, y: 0, width: 1, height: 1)) : Self.snapRect(layer, density: density, native: native, window: window.layer)
                if layer.contentsRect != rect { layer.contentsRect = rect }
            }
            if (SpikeRaster.filter != "linear" || SpikeRaster.snapMode == "tie") && oneToOne {
                let name = SpikeRaster.snapMode == "tie" ? "nearest" : SpikeRaster.filter
                let want: CALayerContentsFilter = f == 1 ? (before?.mag ?? .linear) : (name == "nearest" ? .nearest : name == "trilinear" ? .trilinear : .linear)
                if layer.magnificationFilter != want { layer.magnificationFilter = want }
                let wantMin: CALayerContentsFilter = f == 1 ? (before?.min ?? .linear) : want
                if layer.minificationFilter != wantMin { layer.minificationFilter = wantMin }
            }
            if f == 1 { self.touched.remove(layer); self.unobserve(layer) } else { self.touched.add(layer); self.observe(layer) }
            if SpikeRaster.log && f != 1 && self.logApplies < 40 {
                let r = layer.convert(layer.bounds, to: window.layer)
                print(String(format: "RASTER raised %@ y=%.1f..%.1f x=%.1f..%.1f cs=%.3f", origin, r.minY, r.maxY, r.minX, r.maxX, layer.contentsScale))
            }
            if !SpikeRaster.costFast || SpikeRaster.gcCost != "0" || SpikeRaster.log {
                bytes += Int((layer.bounds.width * density).rounded(.up) * (layer.bounds.height * density).rounded(.up)) * 4
            }
        }
        }
        factor = f
        lastDensity = density
        logApplies += 1
        if f == 1 { unwatchAll() }
        if SpikeRaster.gcQuant > 0 {
            gcForceExact = false
            if quantKept > 0 { gcScheduleSettle() }
        }
        if SpikeRaster.gcCost != "0" {
            gcRecs.append(GCRec(t: tA, origin: origin, s: s, visit: (CACurrentMediaTime() - tA - displayTime - disp2Time) * 1000, disp: displayTime * 1000,
                                changed: changed, drawn: drawn, bytes: bytes, plat: platChanged, kept: quantKept, culled: culled,
                                disp2: disp2Time * 1000, kvo: gcKVOTime * 1000, find: findTime * 1000,
                                wr: e3Wr * 1000, snap: e3Snap * 1000, handler: e3Handler * 1000, set: e3Set * 1000, walked: walked,
                                dispc: e4DispCPU * 1000, px: e4DispPx))
            e4DispCPU = 0; e4DispPx = 0
            e3Handler = 0
        }
        if SpikeRaster.log && (changed > 0 || origin == "tick" || SpikeRaster.logAll) {
            print(String(format: "RASTER apply %@ t=%.4f s=%.4f f=%.4f d=%.3f drawn=%d changed=%d bytes=%d visit=%.3fms disp=%.3fms",
                         "\(origin)", t0, s, f, density, drawn, changed, bytes, (CACurrentMediaTime() - t0) * 1000, displayTime * 1000))
            scheduleCommitLog(root: root, native: native)
        }
    }

    /// cost4-E `tickcache`: the density on the raised drawn layers and platform views, no walk; nil (walk) when a raised layer
    /// left the container (SwiftUI moved or dropped it) or nothing is recorded.
    private func tickFromCache(root: CALayer, density: CGFloat) -> (changed: Int, drawn: Int, plat: Int, bytes: Int)? {
        let layers = touched.allObjects
        var any = false
        for l in layers where layerTarget[ObjectIdentifier(l)] != nil {
            any = true
            var a: CALayer? = l.superlayer, hops = 0
            while let x = a, x !== root, hops < 64 { a = x.superlayer; hops += 1 }
            if a !== root { return nil }
        }
        guard any else { return nil }
        var changed = 0, drawn = 0, plat = 0, bytes = 0
        let rec = SpikeRaster.gcCost != "0"   // cost5-E: (d) store bytes on this path too (diagnostic record only)
        e3Set = 0
        for l in layers {
            let lid = ObjectIdentifier(l)
            guard layerTarget[lid] != nil else { continue }
            layerTarget[lid] = density
            drawn += 1
            if rec { bytes += Int((l.bounds.width * density).rounded(.up) * (l.bounds.height * density).rounded(.up)) * 4 }
            if !SpikeRaster.e5NoSet, abs(l.contentsScale - density) > 0.000_1 {
                let tW = CACurrentMediaTime()
                l.contentsScale = density
                e3Set += CACurrentMediaTime() - tW
                if !SpikeRaster.e6NoSND { l.setNeedsDisplay() }
                changed += 1
            }
        }
        let imageID = CGImage.typeID
        for (_, rec) in foreignViews {
            if rec.view.layer.contents.map({ CFGetTypeID($0 as CFTypeRef) == imageID }) == true { continue }
            if abs(rec.view.contentScaleFactor - density) > 0.000_1 { rec.view.contentScaleFactor = density; rec.view.setNeedsDisplay(); plat += 1 }
        }
        return (changed, drawn, plat, bytes)
    }

    /// cost5-E `drywarm`: once per process, at rest (warm2, inside 12.9's read-only walk): the raise's own code run over the
    /// read-only walk's subtree with every write, record and observation skipped, so the first pulled frame does not pay
    /// the raise's first execution.
    func dryRaise(root: CALayer, skip: CALayer, native: CGFloat, window: CALayer) -> (walked: Int, drawn: Int) {
        let r = fastRaise(root: root, skip: skip, density: native * 1.01, native: native, window: window, dry: true)
        return (r.walked, r.drawn)
    }

    /// cost4-E `fast`: the visit + raise of `apply` for the C3 flag set (`SpikeRaster.e4FastOK`), pulled (`f != 1`) only.
    /// Same layers in the same pre-order, same decisions and writes: the platform row (allviewsf, design rules without the
    /// gravity condition, needs-display rule, no CSF on a CGImage view, sublayer watch mode 2), the RB raise rule, the drawn
    /// row with the 1:1 test computed once, tie bias and nearest filters on 1:1 stores, the originals recorded first.
    private func fastRaise(root: CALayer, skip: CALayer, density: CGFloat, native: CGFloat, window: CALayer, dry: Bool = false)
        -> (changed: Int, drawn: Int, plat: Int, walked: Int, bytes: Int) {
        var changed = 0, drawn = 0, plat = 0, walked = 0, bytes = 0
        let rec = SpikeRaster.gcCost != "0"   // cost5-E: (d) store bytes on the fast path too (diagnostic record only)
        let imageID = CGImage.typeID
        var stack: [CALayer] = [root]
        stack.reserveCapacity(48)
        while let layer = stack.popLast() {
            if layer === skip { continue }
            if layer is CAMetalLayer || layer.drawsAsynchronously { continue }   // §4.3 stop row: the subtree keeps D69's rendering
            walked += 1
            SpikeRaster.e5Mark("F layer")
            let subs = layer.sublayers
            if let subs { var i = subs.count; while i > 0 { i -= 1; stack.append(subs[i]) } }
            guard let delegate = layer.delegate else { continue }   // neither a platform view's layer nor a drawn layer
            if let v = delegate as? UIView, Self.isForeignClass(type(of: v)) {
                let contents = layer.contents
                let isImage = contents.map { CFGetTypeID($0 as CFTypeRef) == imageID } ?? false
                if (contents != nil || layer.needsDisplay()) && !isImage && Self.isOneToOne(layer, density: density, native: native, window: window) {
                    let lid = ObjectIdentifier(layer)
                    if dry { _ = Self.snapRect(layer, density: density, native: native, window: window); _ = originalState[lid]; continue }
                    if originalState[lid] == nil {
                        originalState[lid] = (layer.contentsScale, layer.magnificationFilter, layer.minificationFilter, layer.contentsRect)
                    }
                    let rect = Self.snapRect(layer, density: density, native: native, window: window)
                    if layer.contentsRect != rect { layer.contentsRect = rect }
                    if layer.magnificationFilter != .nearest { layer.magnificationFilter = .nearest }
                    if layer.minificationFilter != .nearest { layer.minificationFilter = .nearest }
                    touched.add(layer)
                }
                if dry { continue }
                if !isImage {
                    if foreignViews[ObjectIdentifier(v)] == nil { foreignViews[ObjectIdentifier(v)] = (v, v.contentScaleFactor) }
                    if abs(v.contentScaleFactor - density) > 0.000_1 { v.contentScaleFactor = density; v.setNeedsDisplay(); plat += 1 }
                }
                watchSublayers(layer)
                continue
            }
            // isDrawn for the C3 flags (delegate set): not `.resize`; a backing store; or the RB / needs-display rules.
            if layer.contentsGravity == .resize { continue }
            if let c = layer.contents {
                if CFGetTypeID(c as CFTypeRef) == imageID { continue }
            } else if let subs, !subs.isEmpty {
                if !subs.contains(where: { $0.delegate == nil && $0.contents.map { CFGetTypeID($0 as CFTypeRef) != imageID } == true }) { continue }
            } else if !layer.needsDisplay() {
                continue
            }
            let lid = ObjectIdentifier(layer)
            let oto = Self.isOneToOne(layer, density: density, native: native, window: window)
            SpikeRaster.e5Mark("F drawn-decide")
            if dry {
                // cost5-E `drywarm`: the same reads and math as the raise (no write, no record, no observation).
                _ = originalState[lid]; _ = layerTarget[lid]; _ = refusedIDs.contains(lid)
                _ = Self.snapRect(layer, density: density, native: native, window: window)
                drawn += 1
                continue
            }
            if originalState[lid] == nil {
                originalState[lid] = (layer.contentsScale, layer.magnificationFilter, layer.minificationFilter, layer.contentsRect)
                if !oto { refusedIDs.insert(lid) }
            }
            layerTarget[lid] = density
            drawn += 1
            if !SpikeRaster.e5NoSet, abs(layer.contentsScale - density) > 0.000_1 {
                let tW = CACurrentMediaTime()
                layer.contentsScale = density
                e3Set += CACurrentMediaTime() - tW
                if !SpikeRaster.e6NoSND { layer.setNeedsDisplay() }
                e3Wr += CACurrentMediaTime() - tW
                changed += 1
            }
            if !oto {
                if let o = originalState[lid] {
                    if layer.contentsRect != o.rect { layer.contentsRect = o.rect }
                    if layer.magnificationFilter != o.mag { layer.magnificationFilter = o.mag }
                    if layer.minificationFilter != o.min { layer.minificationFilter = o.min }
                }
            } else {
                let tS = CACurrentMediaTime()
                let rect = Self.snapRect(layer, density: density, native: native, window: window)
                if layer.contentsRect != rect { layer.contentsRect = rect }
                e3Snap += CACurrentMediaTime() - tS
                if layer.magnificationFilter != .nearest { layer.magnificationFilter = .nearest }
                if layer.minificationFilter != .nearest { layer.minificationFilter = .nearest }
            }
            SpikeRaster.e5Mark("F drawn-writes")
            touched.add(layer)
            observe(layer)
            SpikeRaster.e5Mark("F observe")
            if rec { bytes += Int((layer.bounds.width * density).rounded(.up) * (layer.bounds.height * density).rounded(.up)) * 4 }
        }
        return (changed, drawn, plat, walked, bytes)
    }

    /// Back to the native density (dismantle, or a forced reset).
    /// d76:design `-ZTronSpikeRasterForeign allviews`: platform views' original contentScaleFactor.
    private var foreignViews: [ObjectIdentifier: (view: UIView, scale: CGFloat)] = [:]
    var p2Deferred = 0
    var p2Fixes = 0
    private var p2LastOOC: CFTimeInterval = -1
    private var e3GateTime: CFTimeInterval = 0
    private var e3Writes: [ObjectIdentifier: Int] = [:]
    private var e3Wr: CFTimeInterval = 0, e3Snap: CFTimeInterval = 0, e3Handler: CFTimeInterval = 0, e3Set: CFTimeInterval = 0
    private var p2Kids: [ObjectIdentifier: (layer: CALayer, mag: CALayerContentsFilter, min: CALayerContentsFilter, rect: CGRect)] = [:]
    func restore(reason: String) {
        for (_, k) in p2Kids { k.layer.magnificationFilter = k.mag; k.layer.minificationFilter = k.min; k.layer.contentsRect = k.rect }
        p2Kids.removeAll()
        for (_, rec) in foreignViews {
            rec.view.contentScaleFactor = rec.scale; rec.view.setNeedsDisplay()
            if SpikeRaster.gcCost == "2" { let d0 = CACurrentMediaTime(); rec.view.layer.displayIfNeeded(); gcRestoreDisp += CACurrentMediaTime() - d0 }
        }
        if SpikeRaster.log { print("RASTER restore views n=\(foreignViews.count)") }
        foreignViews.removeAll()
        let wasApplying = applying
        applying = true   // our own writes are not SwiftUI resets (KVO)
        defer { applying = wasApplying }
        let layers = touched.allObjects
        for layer in layers {
            let native = probe?.window?.screen.scale ?? layer.contentsScale / max(factor, 1)
            let lid = ObjectIdentifier(layer)
            let before = originalState.removeValue(forKey: lid)
            layer.contentsScale = before?.scale ?? native
            layer.magnificationFilter = before?.mag ?? .linear
            layer.minificationFilter = before?.min ?? .linear
            layer.contentsRect = before?.rect ?? CGRect(x: 0, y: 0, width: 1, height: 1)
            let gcPre = SpikeRaster.gcNilCheck && refusedIDs.contains(lid)
                ? String(format: "pre contents=%d nd=%d", layer.contents != nil ? 1 : 0, layer.needsDisplay() ? 1 : 0) : ""
            if SpikeRaster.gcRestoreNil && refusedIDs.contains(lid) { layer.contents = nil }
            layer.setNeedsDisplay()
            if SpikeRaster.gcNilCheck && refusedIDs.contains(lid) {
                let t0 = CACurrentMediaTime()
                print(String(format: "GAPC nilcheck2 restore t=%.4f %@ now contents=%d nd=%d", t0, gcPre, layer.contents != nil ? 1 : 0, layer.needsDisplay() ? 1 : 0))
                CATransaction.begin()
                CATransaction.setCompletionBlock { [weak layer] in
                    print(String(format: "GAPC nilcheck2 commit t=%.4f +%.1f ms contents=%d nd=%d", t0, (CACurrentMediaTime() - t0) * 1000,
                                 layer?.contents != nil ? 1 : 0, layer?.needsDisplay() == true ? 1 : 0))
                }
                CATransaction.commit()
            }
            if SpikeRaster.gcRestoreNil && refusedIDs.contains(lid) && SpikeRaster.gcRefLog {
                // Post-commit check: the commit that carries the restore must also carry the new store (no blank frame).
                let t0 = CACurrentMediaTime()
                CATransaction.begin()
                CATransaction.setCompletionBlock { [weak layer] in
                    print(String(format: "GAPC nilcheck restore t=%.4f +%.1f ms contents=%d nd=%d", t0, (CACurrentMediaTime() - t0) * 1000,
                                 layer?.contents != nil ? 1 : 0, layer?.needsDisplay() == true ? 1 : 0))
                }
                CATransaction.commit()
            }
            if SpikeRaster.gcCost == "2" { let d0 = CACurrentMediaTime(); layer.displayIfNeeded(); gcRestoreDisp += CACurrentMediaTime() - d0 }
            if refusedIDs.contains(lid) {
                if SpikeRaster.gcRefLog, let w = probe?.window?.layer {
                    gcLogLayer(layer, phase: "restored", window: w)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self, weak layer] in
                        MainActor.assumeIsolated { if let self, let layer, let w = self.probe?.window?.layer { self.gcLogLayer(layer, phase: "after", window: w) } }
                    }
                }
                if SpikeRaster.gcRestoreMode == "reassert" {
                    let scale = layer.contentsScale
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak layer] in
                        MainActor.assumeIsolated { layer?.contentsScale = scale; layer?.setNeedsDisplay() }
                    }
                }
            }
        }
        refusedIDs.removeAll()
        e3Writes.removeAll()
        originalState.removeAll()
        touched.removeAllObjects()
        unwatchAll()
        unobserveAll()
        layerTarget.removeAll()
        factor = 1
        if SpikeRaster.log { print("RASTER restore \(reason) n=\(layers.count)") }
    }

    private func commitLogDone() { commitLogPending = false }

    /// Post-commit check (diagnostics): every drawn layer's density against its own transform's scale.
    private func scheduleCommitLog(root: CALayer, native: CGFloat) {
        guard !commitLogPending else { return }
        commitLogPending = true
        CATransaction.setCompletionBlock { [weak self, weak root] in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.commitLogDone()
                guard let root else { return }
                var parts: [String] = []
                Self.visit(root, skip: self.probe?.layer) { layer in
                    guard Self.isDrawn(layer) else { return }
                    let m = Self.drawnScale(of: layer, in: root)
                    let cs = layer.contentsScale / native
                    let stale = abs(cs - SpikeRaster.factor(m)) > 0.001 && SpikeRaster.mode == "exact"
                    let o = layer.convert(layer.bounds.origin, to: self.probe?.window?.layer ?? root)
                    let cr = layer.contentsRect
                    parts.append(String(format: "m=%.4f cs=%.4f nd=%d px=(%.3f,%.3f) cr=(%.5f,%.5f)%@", m, cs, layer.needsDisplay() ? 1 : 0,
                                        o.x * native, o.y * native, cr.minX, cr.minY, stale ? " STALE" : ""))
                }
                print(String(format: "RASTER commit t=%.4f ", CACurrentMediaTime()) + parts.joined(separator: " | "))
            }
        }
    }

    /// The contents rect that puts a 1:1 store (density = on-screen px per pt) on the screen's pixel grid: its origin is the
    /// layer's on-screen sub-pixel phase, rounded to the nearest pixel (shift ≤ ½ px), in unit coordinates of the store.
    static func snapRect(_ layer: CALayer, density: CGFloat, native: CGFloat, window: CALayer) -> CGRect {
        let o = layer.convert(layer.bounds.origin, to: window)
        func shift(_ v: CGFloat) -> CGFloat {
            let px = v * native
            let phase = px - px.rounded(.down)
            if SpikeRaster.snapMode == "tie" { return abs(phase - 0.5) < SpikeRaster.tieWindow ? 0.25 : 0 }
            return phase <= 0.5 ? phase : phase - 1   // > 0: crop left (content moves left); < 0: moves right
        }
        let wPx = max(1, (layer.bounds.width * density).rounded(.up))
        let hPx = max(1, (layer.bounds.height * density).rounded(.up))
        // Measured on 27.0: a drawn layer reports `contentsAreFlipped()` and a +y contents origin then moves its text DOWN
        // (the store's unit space is inverted in y): the y shift's sign follows the flip.
        let ySign: CGFloat = layer.contentsAreFlipped() ? -1 : 1
        let r = hPx - layer.bounds.height * density   // the store's extra height (ceil remainder)
        var sy = shift(o.y)
        switch SpikeRaster.ymode {
        case "none": sy = 0
        case "remA": sy = shift(o.y * native + r) / 1   // phase including the remainder (px)
        case "remB": sy = shift(o.y * native - r)
        default: break
        }
        if SpikeRaster.ymode == "remA" || SpikeRaster.ymode == "remB" {
            // shift() takes points: undo its scaling for the px-domain variants
            let v = SpikeRaster.ymode == "remA" ? o.y * native + r : o.y * native - r
            let ph = v - v.rounded(.down); sy = ph <= 0.5 ? ph : ph - 1
        }
        return CGRect(x: (shift(o.x) + SpikeRaster.gapBShift) / wPx, y: ySign * sy / hPx, width: 1, height: 1)
    }

    /// The scale a layer is drawn at relative to the container (product of the transforms' x scales up to `root`).
    static func drawnScale(of layer: CALayer, in root: CALayer) -> CGFloat {
        var s: CGFloat = 1
        var l: CALayer? = layer
        while let c = l, c !== root {
            s *= abs(c.transform.m11)
            l = c.superlayer
        }
        return s
    }

    /// The header's layer subtree root: the nearest clipping ancestor of the probe's host (`.clipShape(HeaderStretchClip)`).
    static func container(of probe: UIView) -> CALayer? {
        var layer = probe.layer.superlayer   // the probe's host
        if SpikeRaster.find.hasPrefix("up"), let n = Int(SpikeRaster.find.dropFirst(2)) {
            var l: CALayer? = probe.layer
            for _ in 0..<n { l = l?.superlayer }
            return l
        }
        while let l = layer {
            if l.masksToBounds || l.mask != nil { return l }
            layer = l.superlayer
        }
        return nil
    }

    /// d76:design: the nearest clipping ancestor of the probe's host, its hop count, and whether it also holds the
    /// outer boundary probe (then it is not the header's own stretch clip).
    static func containerChecked(of probe: UIView, boundary: UIView?) -> (layer: CALayer?, hops: Int, holdsBoundary: Bool) {
        var above = Set<ObjectIdentifier>()
        var b = boundary?.layer.superlayer
        while let l = b { above.insert(ObjectIdentifier(l)); b = l.superlayer }
        var layer = probe.layer.superlayer
        var hops = 1
        while let l = layer {
            if l.masksToBounds || l.mask != nil { return (l, hops, above.contains(ObjectIdentifier(l))) }
            layer = l.superlayer
            hops += 1
        }
        return (nil, hops, false)
    }

    /// cost-K K2: `containerChecked` without the ancestor set: the same clip, hops and boundary decision.
    static func containerFast(of probe: UIView, boundary: UIView?) -> (layer: CALayer?, hops: Int, holdsBoundary: Bool) {
        var layer = probe.layer.superlayer
        var hops = 1
        while let l = layer {
            if l.masksToBounds || l.mask != nil {
                var b = boundary?.layer.superlayer
                while let a = b { if a === l { return (l, hops, true) }; b = a.superlayer }
                return (l, hops, false)
            }
            layer = l.superlayer
            hops += 1
        }
        return (nil, hops, false)
    }

    static func visit(_ layer: CALayer, skip: CALayer?, _ body: (CALayer) -> Void) {
        if layer === skip { return }
        if SpikeRaster.foreign == "skip", isForeign(layer) { return }
        if SpikeRaster.design, layer is CAMetalLayer || layer.drawsAsynchronously {   // d76:verify §4.3 stop row
            if SpikeRaster.p2Dec { P2.decision(layer, "stop") }
            return
        }
        body(layer)
        for sub in layer.sublayers ?? [] { visit(sub, skip: skip, body) }
    }

    /// Q2: a platform view (UIKit's own controls, the app's representables) is left native: the visit stops at a layer whose
    /// delegate is a view whose class does not come from SwiftUI's own framework bundles (`Bundle(for:)`, public; SwiftUI's
    /// renderer views, 17.5's drawing views and the platform-view hosts come from them).
    private static var foreignByClass: [ObjectIdentifier: Bool] = [:]
    static var e3WarmIDs = Set<ObjectIdentifier>()
    static var e3ForeignMiss: CFTimeInterval = 0
    static var e3ForeignMisses = 0
    static func isForeign(_ layer: CALayer) -> Bool {
        guard let view = layer.delegate as? UIView else { return false }
        return isForeignClass(type(of: view))
    }
    static func isForeignClass(_ cls: AnyClass) -> Bool {
        if let known = foreignByClass[ObjectIdentifier(cls)] { return known }
        let tB = CACurrentMediaTime()
        defer { e3ForeignMiss += CACurrentMediaTime() - tB; e3ForeignMisses += 1; SpikeRaster.e4Note("fmiss", 0, tB) }
        let id = Bundle(for: cls).bundleIdentifier ?? ""
        let foreign = !id.hasPrefix("com.apple.SwiftUI")
        foreignByClass[ObjectIdentifier(cls)] = foreign
        if SpikeRaster.log { print("RASTER class bundle \(id) foreign=\(foreign)") }
        return foreign
    }

    /// d76:verify §4.4 `isOneToOne`: the store's density vs the layer's on-screen scale (`convert` against the window's
    /// layer), both axes within 1 %. A rotation or an extra scale fails it (the bounding box no longer matches).
    static func isOneToOne(_ layer: CALayer, density: CGFloat, native: CGFloat, window: CALayer) -> Bool {
        let b = layer.bounds
        guard b.width > 0, b.height > 0 else { return false }
        let r = layer.convert(b, to: window)
        let sx = r.width / b.width * native, sy = r.height / b.height * native
        return abs(sx / density - 1) < 0.01 && abs(sy / density - 1) < 0.01
    }

    /// A layer whose content is drawn by its delegate into a backing store (public properties only).
    static func isDrawn(_ layer: CALayer) -> Bool {
        guard layer.delegate != nil else { return false }
        // Q2: contents stretched to the bounds (`.resize`, e.g. SwiftUI's image layers) do not depend on contentsScale.
        if SpikeRaster.gravity && layer.contentsGravity == .resize { return false }
        if let c = layer.contents {
            return CFGetTypeID(c as CFTypeRef) != CGImage.typeID
        }
        // Q3: a layer SwiftUI inserted in this transaction has no contents until the commit's display phase: one that needs
        // display draws at the density set now (same commit).
        if SpikeRaster.p2RB.hasPrefix("raise"), !(layer.sublayers ?? []).isEmpty {
            return (layer.sublayers ?? []).contains { $0.delegate == nil && $0.contents.map { CFGetTypeID($0 as CFTypeRef) != CGImage.typeID } == true }
        }
        if SpikeRaster.pending && layer.needsDisplay() && (SpikeRaster.p2RB != "skip" || (layer.sublayers ?? []).isEmpty) { return true }
        if SpikeRaster.rb {
            // RenderBox: the delegate-owned layer draws into a delegate-less child that holds non-image contents.
            return (layer.sublayers ?? []).contains { $0.delegate == nil && $0.contents.map { CFGetTypeID($0 as CFTypeRef) != CGImage.typeID } == true }
        }
        return false
    }
}

/// The per-frame hook: an identity geometry effect with the stretch effect's animatable data (`o′`) and the same size, so
/// SwiftUI evaluates it in every update the stretch effect is evaluated in (finger, clock and transaction-driven frames).
nonisolated struct HeaderRasterTick: GeometryEffect {
    var live: HeaderLiveInput
    let engine: HeaderRasterEngine

    /// The stretch effect's animatable data (tip 0d796b1: `HeaderLiveInput.effectData`, (o', m) and the lift).
    var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, CGFloat> {
        get { live.effectData }
        set { live = live.withEffectData(newValue) }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        // `HeaderStretchEffect`'s own `s` in this update (same pin key: a D79 catch pin resolves identically, idempotently).
        let s = HeaderMath.stretchScale(layoutHeight: size.height, stretch: live.pinned(.headerStretch).scaleStretch)
        let engine = engine
        if Thread.isMainThread {
            MainActor.assumeIsolated { engine.tick(scale: s, size: size) }
        } else if SpikeRaster.log {
            print("RASTER tick OFF MAIN s=\(s)")
        }
        return ProjectionTransform()
    }
}
/// The demo's read-out of the engines' container tally (was gap-A's `ZTronGapADebug`, kept for the A8 harness).
@MainActor public enum ZTronGapADebug {
    public static func summaries(_ tag: String) -> [String] {
        HeaderRasterEngine.all.allObjects.enumerated().map { $0.element.gapASummary("\(tag) #\($0.offset)") }
    }
}

/// cost2-P scratch diagnostics (not design code).
@MainActor enum P2 {
    static var lastS: CGFloat = 1
    static let file: FileHandle? = {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("p2.log")
        FileManager.default.createFile(atPath: url.path, contents: nil)
        return try? FileHandle(forWritingTo: url)
    }()
    static func out(_ line: String) { print(line); file?.write((line + "\n").data(using: .utf8)!) }
    static var seen: [ObjectIdentifier: String] = [:]
    static var observer: CFRunLoopObserver?
    static weak var engine: HeaderRasterEngine?
    static func scale(_ l: CALayer, _ w: CALayer) -> CGFloat {
        let b = l.bounds; guard b.width > 0 else { return -1 }
        return l.convert(b, to: w).width / b.width
    }
    static func contentsKind(_ l: CALayer) -> String {
        guard let c = l.contents else { return "nil" }
        return CFGetTypeID(c as AnyObject) == CGImage.typeID ? "CGImage" : "store"
    }
    static func idString(_ o: AnyObject?) -> String { o.map { String(UInt(bitPattern: ObjectIdentifier($0).hashValue), radix: 16) } ?? "-" }
    static func decision(_ l: CALayer, _ d: String, window: CALayer? = nil, native: CGFloat = 3, density: CGFloat = 0) {
        let del = idString(l.delegate)
        let key = "\(d) del=\(del) async=\(l.drawsAsynchronously ? 1 : 0) contents=\(contentsKind(l)) nd=\(l.needsDisplay() ? 1 : 0) grav=\(l.contentsGravity.rawValue) mag=\(l.magnificationFilter.rawValue) min=\(l.minificationFilter.rawValue) cs=\(String(format: "%.3f", l.contentsScale)) subs=\(l.sublayers?.count ?? 0)"
        let id = ObjectIdentifier(l)
        guard seen[id] != key else { return }
        seen[id] = key
        var fr = "-"
        if let w = window { let r = l.convert(l.bounds, to: w); fr = String(format: "(%.1f,%.1f %.1fx%.1f) sx=%.4f d/n=%.4f", r.minX, r.minY, r.width, r.height, scale(l, w), density / native) }
        out(String(format: "P2DEC t=%.4f id=%@ ", CACurrentMediaTime(), String(UInt(bitPattern: id.hashValue), radix: 16)) + key + " frame=" + fr)
    }
    static func platWrite(_ v: UIView, origin: String, s: CGFloat, density: CGFloat, native: CGFloat, window: CALayer) {
        let m = scale(v.layer, window)
        out(String(format: "P2W t=%.4f %@ s=%.5f d/n=%.5f model=%.5f csf=%.3f v=%@", CACurrentMediaTime(), origin, s, density / native, m, v.contentScaleFactor, idString(v)))
    }
    static func installCommitObserver(engine e: HeaderRasterEngine, s: CGFloat) {
        lastS = s
        engine = e
        guard observer == nil else { return }
        // after CA's commit observer (order 2_000_000), before waiting: the model tree as committed in this transaction.
        let o = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.beforeWaiting.rawValue, true, 2_100_000) { _, _ in
            MainActor.assumeIsolated { commitLog() }
        }
        CFRunLoopAddObserver(CFRunLoopGetMain(), o, .commonModes)
        observer = o
    }
    static var lastLine = ""
    static func commitLog() {
        guard let e = engine, let w = e.probe?.window?.layer, let root = HeaderRasterEngine.container(of: e.probe!) else { return }
        let native = e.probe!.window!.screen.scale
        var big: (CGFloat, CGFloat, CGFloat) = (0, 0, 0)   // area, scale, cs
        var plats: [String] = []
        HeaderRasterEngine.visit(root, skip: e.probe?.layer) { l in
            let r = l.convert(l.bounds, to: w)
            if HeaderRasterEngine.isForeign(l), l.delegate is UIView, l.contents != nil || l.needsDisplay(), l.bounds.width > 0.5 {
                plats.append(String(format: "%.4f/%.4f", scale(l, w), l.contentsScale / native))
            } else if !HeaderRasterEngine.isForeign(l), HeaderRasterEngine.isDrawn(l), r.width * r.height > big.0 {
                big = (r.width * r.height, scale(l, w), l.contentsScale / native)
            }
        }
        let line = String(format: "sw=%.4f/%.4f plat=", big.1, big.2) + plats.joined(separator: ",")
        guard line != lastLine else { return }
        lastLine = line
        out(String(format: "P2C t=%.4f lastS=%.5f ", CACurrentMediaTime(), lastS) + line)
    }
}
#endif
