#!/usr/bin/env python3
"""attrw.py <kit dir> <out dir of a sampled run> <lane> <phase> <gestures, e.g. 2,3> <cell,cell,...> [mi | mc | ms]

Where a phase's main-thread INSTRUCTIONS go, per page (design 2.9). attribute.py shares a phase's busy time among its
stack samples, and on this Mac the time of an instruction depends on the kind of core the host ran the frame on (cores.py),
which differs between pages. Here each sample is weighted by the instructions of its own frame: a sample of the kit's
sampler is tagged with the meter row (display frame) it was taken in, and the row's instructions (mi; mc = cycles, ms =
busy time) are shared equally among the samples taken in it. That assumes a frame retires its instructions at an even
rate, which holds for a frame that ran on one kind of core (most do).

Each sample goes to ONE category: the app's own Swift modules by their owner (library, kit page), then the frame nearest
the leaf that matches a specific category (the lists below, matched on the symbol's name), else the nearest generic one
(render, commit, graph, UIKit events). So the graph work a write or a gesture causes counts for that cause. Rows of the
phase without a sample are "unsampled".

Printed per page: the unit per occurrence of the phase (per frame for early / late / hold / after / decel / idle; per
touch-down, start or lift, all its frames, for the others), each category's share of the phase, the meter's total and the
number of occurrences. Reads <out dir>/raw/<lane>*-b0.busy.log, the .samples directory beside each and
<out dir>/names-<lane>.json (the names attribute.py resolved in that run; nothing is symbolicated here that is not in it,
so the apps and the extracted frameworks are not needed)."""
import sys, os, glob, collections, bisect
kit, out, lane, ph, gs, cells = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], [int(x) - 1 for x in sys.argv[5].split(',')], sys.argv[6].split(',')
unit = sys.argv[7] if len(sys.argv) > 7 else 'mi'
# Optional 8th argument `A<B`: also the weight of the samples in which a frame named A was called, directly or not, from a
# frame named B (`A` alone: any sample with a frame named A). `flushTransactions<.setter` = a graph update that SwiftUI ran
# inside an observable write.
under = (sys.argv[8].split('<') + [None])[:2] if len(sys.argv) > 8 else None
UI = {'mi': 7, 'mc': 8, 'ms': 2}[unit]
sys.path.insert(0, kit)
import phases, attribute
S0 = os.path.dirname(os.path.abspath(out.rstrip('/')))
PER_FRAME = ('early', 'late', 'hold', 'after', 'decel', 'idle', 'clock')
SPEC = [
 ('conformance lookups', ('swift_conformsToProtocol', '_conformsToProtocols', 'swift_dynamicCast', 'tryCast', 'DynamicPropertyCache', 'findBridgeWitness', 'bridgeAnythingNonVerbatim')),
 ('observation notify', ('ObservationRegistrar', 'ObservationTracking', 'withMutation', 'willSet', 'ObservationCenter')),
 ('accessibility attachments', ('Accessibility', 'PropertiesTransform')),
 ('environment fan-out', ('ChildEnvironment', 'TrackedDefaultValue', 'TrackedSecondaryLookupValue', 'TrackedDerivedValue', 'TrackerData', 'PropertyList', 'ResolvedTextFilter', 'ShapeStyleResolver',
                          'StyledTextResponderFilter', 'ShapeStyledResponderFilter', 'EnvironmentValues', 'ResolvedStyledText', 'Text.resolve', 'Text.Resolved', 'DerivedEnvironment')),
 ('timeline clock', ('TimelineView', 'TimelineSchedule', 'AnimationTimelineSchedule')),
 ('view bodies, lists, layout', ('DynamicBody', 'updateBody', '.body.getter', 'body(content:)', 'DynamicContainerInfo', 'DynamicViewList', 'ForEach', 'LazyLayout', 'LazySubview', 'StackLayout',
                                 'sizeThatFits', 'placeSubviews', 'LayoutComputer', 'LayoutProxy', 'ViewLayoutEngine')),
 ('gesture machinery', ('GestureGraph', 'EventBindingManager', 'UIGestureEnvironment', 'GesturePhase', 'GestureStatePhase', 'EventListenerPhase', 'CallbacksPhase', 'UIKitGestureRecognizer',
                        'Gestures+', 'UIGestureRecognizer', '_UIGesture', 'GestureResponder', 'EventBindingBridge', 'DragGesture', 'GestureViewModifier', 'ResettableGestureRule', 'Gesture<', '_makeGesture',
                        'DistanceGesture', 'SpatialEvent', 'TouchEvent', 'HitTest', 'hitTest', 'ViewResponder', 'UITouchesEvent', 'gestureRecognizer', 'GestureRecognizer')),
 ('UIKit scroll view', ('UIScrollView', '_UIScrollView', 'UIPanGestureRecognizer', 'ScrollViewAdjustedState', 'ScrollGeometry', 'HostingScrollView', 'UpdatedHostingScrollView', 'ScrollViewNode',
                        'ScrollViewBehavior', 'ScrollViewLayout', 'ScrollPhase', 'SystemScrollView', 'ScrollViewChildTransform', 'ScrollLayout', 'ScrollStateRequest')),
]
GEN = [
 ('display list, render', ('DisplayList', 'renderDisplayList', 'ViewUpdater', 'RenderBox', 'RB::', 'ViewRendererHost', 'render(interval', 'ViewGraphRootValueUpdater')),
 ('layer commit', ('CA::Transaction', 'CA::Context', 'CA::Layer', 'CALayer', 'CATransaction')),
 ('graph update, transactions', ('GraphHost', 'AG::', 'AGGraph', 'ViewGraph', 'Transaction', 'AGSubgraph', 'UpdateStack')),
 ('UIKit update, events', ('sendEvent', '__dispatchPreprocessedEventFromEventQueue', '_UIUpdateSequence', 'updateCycleEntry', 'UIApplication', '_UITouch', 'BackBoard', 'IOHID', 'UIEvent', 'UIWindow', '_UIUpdate')),
]
ORDER = ['library, own code', 'kit page, own code'] + [n for n, _ in SPEC] + [n for n, _ in GEN] + ['other', 'unsampled']

busy = sorted(glob.glob(os.path.join(out, 'raw', '*%s*-b0.busy.log' % lane)))
namer = attribute.Namer(os.path.join(S0, 'apps'), os.path.join(S0, 'dsc'), os.path.join(out, 'names-%s.json' % lane), False)
res = {c: collections.Counter() for c in cells}; occ = collections.Counter(); meter = collections.Counter(); pend = []
und = collections.Counter(); undby = {c: collections.Counter() for c in cells}
for b in busy:
    logs = {r['label']: r for r in phases.read_busy([b]).values()}
    for f in sorted(glob.glob(b.replace('.busy.log', '.samples') + '/*.zsmp*')):
        head, images, samples = attribute.read_zsmp(f)
        label = head.get('LABEL', ''); m = phases.LABEL.match(label)
        if not m: continue
        cfg, prog, rep = m.group(1), m.group(2), int(m.group(3))
        if cfg not in cells or rep % 100 == 0 or label not in logs: continue
        r = logs[label]
        if phases.analyse(r, prog)['void']: continue
        rows = r['rows']
        sel, _ = phases.phase_rows(sorted(set(rows)), r['touch'], prog)
        want = {}
        for g in gs:
            v = sel.get((g, ph))
            if not v: continue
            occ[cfg] += len(v) if ph in PER_FRAME else 1
            for y in v: want[y] = True; meter[cfg] += y[UI] or 0
        per = collections.Counter(row for row, pcs in samples if pcs and 0 <= row < len(rows))
        loads = [x for x, _ in images]
        seen = set()
        for row, pcs in samples:
            if not pcs or not (0 <= row < len(rows)) or rows[row] not in want: continue
            seen.add(rows[row])
            st = []
            for d, pc in enumerate(pcs):
                x = pc if d == 0 else pc - 1
                k = bisect.bisect_right(loads, x) - 1
                st.append(('?', x) if k < 0 else (images[k][1], x - images[k][0]))
                if k >= 0: namer.ask(*st[-1])
            pend.append((cfg, st, (rows[row][UI] or 0) / per[row]))
        for y in want:
            if y not in seen: res[cfg]['unsampled'] += y[UI] or 0
namer.resolve()
for cfg, st, w in pend:
    cat = None
    named = [namer.name(fr) for fr in st]            # leaf first
    if under:
        ia = next((i for i, n in enumerate(named) if under[0] in n[0]), None)
        ib = None if ia is None or under[1] is None else next((i for i in range(ia + 1, len(named)) if under[1] in named[i][0]), None)
        if ia is not None and (under[1] is None or ib is not None):
            und[cfg] += w; undby[cfg][named[ib if ib is not None else ia][0][:70]] += w
    for sym, image, own in named:
        if own in attribute.LIBRARY: cat = 'library, own code'; break
        if own == 'demo page + kit': cat = 'kit page, own code'; break
        m = next((n for n, keys in SPEC if any(q in sym for q in keys)), None)
        if m: cat = m; break
    if cat is None:
        for sym, image, own in named:
            m = next((n for n, keys in GEN if any(q in sym for q in keys)), None)
            if m: cat = m; break
    res[cfg][cat or 'other'] += w
U = {'mi': 'M instructions', 'mc': 'M cycles', 'ms': 'busy ms'}[unit]
print('%s g%s: %s per %s' % (ph, sys.argv[5], U, 'frame' if ph in PER_FRAME else 'occurrence (all its frames)'))
print('  %-28s' % '' + ''.join('%15s' % c.replace('rel-', '') for c in cells))
for name in ORDER:
    if not any(res[c][name] for c in cells): continue
    print('  %-28s' % name + ''.join('%9.2f %3.0f%% ' % (res[c][name] / max(1, occ[c]), 100.0 * res[c][name] / max(1e-9, meter[c])) for c in cells))
print('  %-28s' % 'all (the meter)' + ''.join('%9.2f      ' % (meter[c] / max(1, occ[c])) for c in cells))
print('  %-28s' % 'occurrences' + ''.join('%9d      ' % occ[c] for c in cells))
if under:
    print('  %-28s' % ('%s%s' % (under[0], ' under ' + under[1] if under[1] else ''))[:28] + ''.join('%9.2f %3.0f%% ' % (und[c] / max(1, occ[c]), 100.0 * und[c] / max(1e-9, meter[c])) for c in cells))
    for c in cells:
        for nm, w in undby[c].most_common(4): print('      %-14s %7.2f  %s' % (c.replace('rel-', ''), w / max(1, occ[c]), nm))
