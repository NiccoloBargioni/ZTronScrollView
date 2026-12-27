#!/usr/bin/env python3
"""roots.py <kit dir> <out dir of a sampled run> <lane> <phase> <gestures, e.g. 2,3> <cell,cell,...> [top [root | all [i,j]]]

Where a phase's main-thread INSTRUCTIONS go, read WITHOUT SwiftUI's own function names (design 2.12). The iOS 17.5
simulator runtime ships SwiftUI with its local symbols redacted (`<redacted function N>`), so attrw.py's categories, which
match those names, do not work on that lane. This reads what can still be named there: each sample is weighted as in
attrw.py (its frame's instructions shared equally among the samples taken in the frame) and goes to

- ONE run-loop root, the first that some frame of its stack names: `event` (UIKit's event dispatch), `dlink` (a display
  link's callback), `commit` (the CoreAnimation commit observer: on 17.5 SwiftUI renders inside its layout pass), `cycle`
  (the rest of UIKit's update cycle, 26 and later), `observer` (another run-loop observer: on 17.5 SwiftUI's transaction
  flush), `mainq`, `blocks`, else `other`;
- every FLAG whose names appear on its stack, also per root (`has ag @commit`): `ag` an AttributeGraph update, `layout` a
  layer layout pass, `layerset` a layer property set, `gesture` UIKit's gesture recognizers, `scroll` UIKit's scroll view,
  `conform` Swift conformance lookups and casts, `alloc` allocation and release, `ax` accessibility (frames of the
  accessibility images; its override of `sendEvent:`, which wraps every event once XCUI is attached, is left out);
- the image of its leaf frame.

Printed per page in M instructions per occurrence of the phase (per frame for early / late / hold / after / decel / idle /
clock; per touch-down, start or lift otherwise: ALL the frames phases.py selects for it, where its tables give the
largest frame). With `top`: the heaviest leaf symbols. With a root's name or `all` after it: the inclusive weight of
every NAMED frame over the samples of that root (a frame counted once per sample; the app's own functions are always
named, its dSYM being ours), sorted by the largest value, or with `i,j` by cell j minus cell i (0-based).

Reads <out dir>/raw/<lane>*-b0.busy.log, the .samples directory beside each and <out dir>/names-<lane>.json (the names
attribute.py resolved in that run; nothing else is symbolicated, so the apps and the frameworks are not needed)."""
import sys, os, glob, collections, bisect
kit, out, lane, ph = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
gs, cells = [int(x) - 1 for x in sys.argv[5].split(',')], sys.argv[6].split(',')
top = int(sys.argv[7]) if len(sys.argv) > 7 else 0
only = sys.argv[8] if len(sys.argv) > 8 else None
diff = [int(x) for x in sys.argv[9].split(',')] if len(sys.argv) > 9 else None
sys.path.insert(0, kit)
import phases, attribute
S0 = os.path.dirname(os.path.abspath(out.rstrip('/')))
namer = attribute.Namer(os.path.join(S0, 'apps'), os.path.join(S0, 'dsc'), os.path.join(out, 'names-%s.json' % lane), False)
PER_FRAME = ('early', 'late', 'hold', 'after', 'decel', 'idle', 'clock')
ROOTS = [
 ('event', ('__dispatchPreprocessedEventFromEventQueue', '__processEventQueue')),
 ('dlink', ('CA::Display::DisplayLink::dispatch_items', 'DisplayLink::dispatch')),
 ('commit', ('CA::Transaction::commit()', 'CA::Transaction::flush_as_runloop_observer')),
 ('cycle', ('_UIUpdateSequenceRun',)),
 ('observer', ('__CFRunLoopDoObservers',)),
 ('mainq', ('_dispatch_main_queue', '__CFRUNLOOP_IS_SERVICING_THE_MAIN_DISPATCH_QUEUE__')),
 ('blocks', ('__CFRunLoopDoBlocks',)),
]
FLAGS = [
 ('ag', ('AG::Graph::UpdateStack::update', 'AG::Subgraph::update', 'AG::Graph::update_attribute')),
 ('layout', ('CA::Layer::layout_if_needed', 'layoutSublayersOfLayer')),
 ('layerset', ('setPosition', 'setFrame', 'setCenter', 'setBounds', 'setTransform', 'CA::Layer::set', 'CA::Layer::mutate', 'CA::Layer::begin_change',
               'CA::Layer::end_change', 'setAffineTransform', 'setSublayerTransform', 'setOpacity', 'setHidden')),
 ('ax', ('Accessib', 'AXRuntime', '_AX', 'UIAX', 'AXBinary')),
 ('gesture', ('UIGestureRecognizer', '_UIGestureEnvironment', 'UIGestureEnvironment', 'UITouchesEvent')),
 ('scroll', ('UIScrollView', '_UIScrollView', 'UIPanGestureRecognizer')),
 ('conform', ('swift_conformsToProtocol', 'swift_dynamicCast', 'tryCast', '_conformsToProtocols')),
 ('alloc', ('malloc', 'free', 'swift_allocObject', 'swift_slowAlloc', 'swift_deallocClassInstance', '_xzm', 'szone', 'nanov2', 'swift_release_dealloc',
            'swift_deallocObject')),
]

occ = collections.Counter(); meter = collections.Counter(); pend = []
for b in sorted(glob.glob(os.path.join(out, 'raw', '*%s*-b0.busy.log' % lane))):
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
        want = set()
        for g in gs:
            v = sel.get((g, ph))
            if not v: continue
            occ[cfg] += len(v) if ph in PER_FRAME else 1
            for y in v: want.add(y); meter[cfg] += y[7] or 0
        per = collections.Counter(row for row, pcs in samples if pcs and 0 <= row < len(rows))
        loads = sorted((x, n) for x, n in images)
        starts = [x for x, _ in loads]
        for row, pcs in samples:
            if not pcs or not (0 <= row < len(rows)) or rows[row] not in want: continue
            w = (rows[row][7] or 0) / per[row]
            fr = []
            for pc in pcs:
                k = bisect.bisect_right(starts, pc) - 1
                if k < 0: fr.append(None); continue
                namer.ask(loads[k][1], pc - loads[k][0]); fr.append((loads[k][1], pc - loads[k][0]))
            pend.append((cfg, w, fr))
namer.resolve()

def name(x):
    v = namer.cache.get('%s+%x' % x) if x else None
    return (v[0], v[1]) if v else ('?', '?')

res = {c: collections.Counter() for c in cells}
leaf = {c: collections.Counter() for c in cells}; sym = {c: collections.Counter() for c in cells}
incl = {c: collections.Counter() for c in cells}
for cfg, w, fr in pend:
    names = [name(x) for x in fr]
    text = [n for n, _ in names]
    root = next((r for r, keys in ROOTS if any(any(k in t for k in keys) for t in text)), 'other')
    res[cfg]['root ' + root] += w
    for flag, keys in FLAGS:
        hit = any(any(k in t for k in keys) for t in text if not (flag == 'ax' and 'sendEvent' in t))
        if hit or (flag == 'ax' and any('Accessib' in i or i.startswith('AX') for _, i in names)):
            res[cfg]['has ' + flag] += w
            res[cfg]['has %s @%s' % (flag, root)] += w
    if only and only != 'all' and root != only: continue
    leaf[cfg][names[0][1]] += w
    sym[cfg][names[0][0] + ' [' + names[0][1] + ']'] += w
    # A frame without a name is printed by attribute.py as image+0xpage: not a function, so not listed.
    for t in set(n + ' [' + i + ']' for n, i in names if not n.startswith(i + '+0x')): incl[cfg][t] += w

per = lambda table, c, k: table[c][k] / max(occ[c], 1)
print('%s g%s, M instructions per %s' % (ph, ','.join(str(g + 1) for g in gs), 'frame' if ph in PER_FRAME else 'occurrence'))
print('%-26s' % '' + ''.join('%14s' % c[4:] for c in cells))
print('%-26s' % 'meter' + ''.join('%14.2f' % (meter[c] / max(occ[c], 1)) for c in cells))
print('%-26s' % 'occurrences' + ''.join('%14d' % occ[c] for c in cells))
keys = sorted({k for c in cells for k in res[c]}, key=lambda k: (0 if k.startswith('root') else 1, -max(per(res, c, k) for c in cells), k))
for k in keys:
    v = [per(res, c, k) for c in cells]
    if max(v) >= 0.02: print('%-26s' % k + ''.join('%14.2f' % x for x in v))
print('leaf image' + (' (root %s)' % only if only else ''))
for k in sorted({k for c in cells for k in leaf[c]}, key=lambda k: (-max(per(leaf, c, k) for c in cells), k))[:16]:
    print('  %-24s' % k[:24] + ''.join('%14.2f' % per(leaf, c, k) for c in cells))
if top:
    print('leaf symbol' + (' (root %s)' % only if only else ''))
    for k in sorted({k for c in cells for k in sym[c]}, key=lambda k: (-max(per(sym, c, k) for c in cells), k))[:top]:
        print('  %-64s' % k[:64] + ''.join('%8.3f' % per(sym, c, k) for c in cells))
if top and only:
    print('inclusive, named frames, root ' + only)
    order = (lambda k: (-(per(incl, cells[diff[1]], k) - per(incl, cells[diff[0]], k)), k)) if diff else (lambda k: (-max(per(incl, c, k) for c in cells), k))
    for k in sorted({k for c in cells for k in incl[c]}, key=order)[:top * 2]:
        print('  %-64s' % k[:64] + ''.join('%8.3f' % per(incl, c, k) for c in cells))
