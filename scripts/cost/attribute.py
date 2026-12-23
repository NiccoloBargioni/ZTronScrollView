#!/usr/bin/env python3
"""Stage 0 item 7 of docs/design/COST-native-parity.md: where a phase's main-thread time goes.

attribute.py [--apps DIR] [--dsc DIR] [--pairs "ref:cfg ..."] [--top N] [--folded DIR] [--cache FILE] [--only CFG,CFG..]
             [--void] [--no-extract] { [--busy FILE] <samples dir or .zsmp[.gz] file>... }...

Reads the stack samples of the kit's in-process sampler (harness/overlay CostSampler.swift, `-ZTronCostSample <hz>`: one
.zsmp per run, the main thread's call stack <hz> times a second while the run loop is awake, each sample tagged with the
meter row it was taken in) and, with --busy, the meter's log of the same runs (lane.sh's <lane>-b<k>.busy.log; a --busy
applies to the sample paths after it, so several batches can be given). A sample belongs to the phases its frame row belongs
to (phases.py's phase_rows: the same rows the per-phase verdict reads); without --busy every sample is one phase, "all".
The runs of a cell (<cfg>, <program>) are added up; rep 0 (the launch after the boot) and void runs are left out, as in
phases.py (--void keeps the void runs, WARM=1 keeps rep 0).

Addresses are named with `atos` against the images' files on this Mac. The app: the copy in --apps DIR (<name>.app, and
<name>.app.dSYM beside it), because the installed copy is deleted with the device. System images: the simulator runtime's own
files, and for the runtimes that keep their frameworks only in the dyld shared cache (iOS 27.0), a copy extracted once into
--dsc DIR by dsc-extract.sh (several GB, minutes; --no-extract leaves such frames named by image and page).
--cache FILE keeps the names between calls.

Per cell and phase, in ms per frame = the meter's mean busy time of the phase's rows x the share of the phase's samples
(the header also gives the coverage: the samples' own time over the meter's; far from 1 = a starved sampler thread):
  roots    by the run-loop activity the stack hangs from (events, display link, observers = layout and commit, performed
           blocks, timers, the main queue) and the first landmark below it
  self     by the owner of the leaf: the system image, and in the app's binary the Swift module of the function
           (library = ZTronScrollView, physics, arbitration, demo page + kit, generic code of another module compiled
           into the app, functions the linker folded into one)
  under    by the outermost library function on the stack (each sample once: the parts add up to the whole)
  library  the library's functions by inclusive time (a function counts once per sample it is on the stack of)
  all      every function by inclusive time
--pairs "ref:cfg ..." adds, per phase, the cells side by side with their difference (where the gap sits).
--folded DIR writes <cell>.<gesture>.<phase>.folded (one line per distinct stack, outermost first, and its samples).
A frame without a frame record hides its caller (the sampler walks frame pointers), so inclusive times of the direct callers
of leaf functions read a little low; a function inlined into its caller is named as the caller."""
import sys, os, re, json, glob, gzip, struct, bisect, hashlib, plistlib, subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import phases

ROOTS = [('__CFRunLoopDoSource0', 'events'), ('__CFRunLoopDoSource1', 'port sources'), ('__CFRunLoopDoObservers', 'observers'),
         ('__CFRunLoopDoBlocks', 'performed blocks'), ('__CFRunLoopDoTimers', 'timers'),
         ('__CFRUNLOOP_IS_SERVICING_THE_MAIN_DISPATCH_QUEUE__', 'main queue'), ('_dispatch_main_queue_callback_4CF', 'main queue')]
LANDMARKS = [('CA::Transaction::commit', 'CA commit'), ('CA::Display::DisplayLink::dispatch', 'display link'),
             ('_UIUpdateSequenceRun', 'UIKit update'), ('UIApplication sendEvent', 'sendEvent'),
             ('__handleEventQueueInternal', 'event queue'), ('__processEventQueue', 'event queue'),
             ('_UIGestureEnvironmentUpdate', 'UIKit gestures'), ('-[UIGestureEnvironment', 'UIKit gestures')]
PLUMBING = ('start', 'main', 'UIApplicationMain', 'CFRunLoopRunSpecific', '__CFRunLoopRun', 'GSEventRunModal', '-[UIApplication _run]')
PACKAGES = {'ZTronScrollView': 'library', 'ZTronScrollPhysics': 'physics', 'ScrollArbitration': 'arbitration',
            'ZTronScrollViewDemo': 'demo page + kit'}
LIBRARY = ('library', 'physics', 'arbitration')
APPIMG = re.compile(os.environ.get('ATTR_APP') or r'/[^/]+\.app/[^/]+$')


def read_zsmp(path):
    """-> (head, images sorted by load address, samples [(frame row index, pcs)])."""
    b = (gzip.open(path, 'rb') if path.endswith('.gz') else open(path, 'rb')).read()
    pos, head, images, n = 0, {}, [], 0
    while True:
        e = b.index(b'\n', pos)
        line = b[pos:e].decode('utf-8', 'replace'); pos = e + 1
        w = line.split(' ', 2)
        if w[0] == 'IMAGE' and len(w) == 3: images.append((int(w[1], 16), w[2]))
        elif w[0] == 'DATA': n = int(w[1]); break
        elif len(w) > 1: head[w[0]] = line[len(w[0]) + 1:]
    n = min(n, (len(b) - pos) // 8)
    words = struct.unpack_from('<%dQ' % n, b, pos)
    samples, i = [], 0
    while i + 2 <= n:
        k = words[i + 1] & 0xffffffff
        row = words[i + 1] >> 32
        samples.append((row - (1 << 32) if row >= 1 << 31 else row, words[i + 2:i + 2 + k]))
        i += 2 + k
    return head, sorted(images), samples


def mangled_owner(names):
    """The Swift module of the function at an address, from its mangled names (code the linker folded shares an address)."""
    owners = set()
    for m in names:
        s = m.lstrip('_')
        if s[:2] not in ('$s', '$S'):
            owners.add('app: not Swift'); continue
        k = re.match(r'\$[sS](\d+)', s)
        mod = s[k.end():k.end() + int(k.group(1))] if k else {'So': 'C', 'S': 'Swift'}.get(s[2:4], {'S': 'Swift'}.get(s[2:3], ''))
        ext = re.search(r'\d+(ZTronScrollViewDemo|ZTronScrollView|ZTronScrollPhysics|ScrollArbitration)E', s)
        if ext and mod not in PACKAGES: mod = ext.group(1)          # an extension the package declares on another module's type
        owners.add(PACKAGES.get(mod, 'app: generic code of ' + mod if mod else 'app: thunks'))
    return owners.pop() if len(owners) == 1 else 'app: folded functions'


def runtime_tag(root):
    """The directory name of a runtime's extracted shared cache: its version and build (iOS_27_0_24A434)."""
    try:
        v = plistlib.load(open(os.path.join(root, 'System/Library/CoreServices/SystemVersion.plist'), 'rb'))
        return 'iOS_' + re.sub(r'\W', '_', '%s_%s' % (v['ProductVersion'], v['ProductBuildVersion']))
    except Exception:
        return 'runtime_' + hashlib.md5(root.encode()).hexdigest()[:8]


def run(cmd, text=None, timeout=3600):
    try:
        return subprocess.run(cmd, input=text, capture_output=True, text=True, timeout=timeout).stdout
    except Exception as e:
        print('%s failed: %s' % (cmd[0:3], e), file=sys.stderr)
        return ''


class Namer:
    """(image, offset) -> [symbol, image basename, owner or None]; owner = the Swift module for the app's frames."""

    def __init__(self, apps, dsc, cache, extract):
        self.apps, self.dsc, self.path, self.extract = apps, dsc, cache, extract
        self.cache = json.load(open(cache)) if cache and os.path.exists(cache) else {}
        self.want = {}
        self.tried = set()

    def files(self, image):
        """-> (the file atos reads, the file nm reads or None, is the app's)."""
        if APPIMG.search(image):
            m = re.search(r'/([^/]+\.app)/([^/]+)$', image)
            if m and self.apps:
                binary = os.path.join(self.apps, m.group(1), m.group(2))
                dsym = os.path.join(self.apps, m.group(1) + '.dSYM', 'Contents', 'Resources', 'DWARF', m.group(2))
                if os.path.exists(binary): return (dsym if os.path.exists(dsym) else binary), binary, True
                if os.path.exists(dsym): return dsym, dsym, True
            return (image, image, True) if os.path.exists(image) else (None, None, True)
        if os.path.exists(image): return image, None, False
        if self.dsc and '/RuntimeRoot/' in image:
            root, sub = image.split('/RuntimeRoot/', 1)
            out = os.path.join(self.dsc, runtime_tag(root + '/RuntimeRoot'))
            if self.extract and out not in self.tried and not os.path.exists(os.path.join(out, '.extracted')):
                self.tried.add(out)
                print('attribute: extracting the shared cache of %s into %s (once)' % (root, out), file=sys.stderr)
                subprocess.run(['bash', os.path.join(HERE, 'dsc-extract.sh'), root + '/RuntimeRoot', out])
            f = os.path.join(out, sub)
            if os.path.exists(f): return f, None, False
        return None, None, False

    def ask(self, image, off):
        if '%s+%x' % (image, off) not in self.cache: self.want.setdefault(image, set()).add(off)

    def resolve(self):
        base = 0x100000000
        for image, offs in sorted(self.want.items()):
            f, nmfile, app = self.files(image)
            offs = sorted(offs)
            name = os.path.basename(image)
            out = run(['xcrun', 'atos', '-o', f, '-arch', 'arm64', '-l', hex(base)],
                      '\n'.join(hex(base + o) for o in offs) + '\n').split('\n') if f else []
            addrs, table = [], {}
            if app and nmfile:   # the app's own symbol table: mangled names (the module), and every name at a folded address
                vm = 0
                m = re.search(r'segname __TEXT\n\s+vmaddr (0x[0-9a-f]+)', run(['xcrun', 'otool', '-arch', 'arm64', '-l', nmfile]))
                if m: vm = int(m.group(1), 16)
                for line in run(['xcrun', 'nm', '-n', '-arch', 'arm64', nmfile]).split('\n'):
                    w = line.split(None, 2)
                    if len(w) == 3 and w[1] in ('t', 'T'): table.setdefault(int(w[0], 16) - vm, []).append(w[2])
                addrs = sorted(table)
            unnamed = {}
            size = None
            for i, o in enumerate(offs):
                line = out[i].strip() if i < len(out) else ''
                m = re.match(r'^(.*?) \(in (.+?)\)(?: \((.+?):(\d+)\))?(?: \+ \d+)?$', line)
                sym = m.group(1) if m and not m.group(1).startswith('0x') and m.group(1) != '<deduplicated_symbol>' else None
                # The images are found by load address alone: an address past the end of its image's __TEXT belongs to none
                # of the listed images (dyld and dyld_sim, at the root of every stack, are not in the process's image list).
                if sym is None and f and not app:
                    if size is None:
                        t = re.search(r'segname __TEXT\n\s+vmaddr 0x[0-9a-f]+\n\s+vmsize (0x[0-9a-f]+)',
                                      run(['xcrun', 'otool', '-arch', 'arm64', '-l', f]))
                        size = int(t.group(1), 16) if t else 1 << 62
                    if o >= size:
                        self.cache['%s+%x' % (image, o)] = ['(outside the listed images)', '?', None]; continue
                owner = None
                if app:
                    k = bisect.bisect_right(addrs, o) - 1
                    names = table[addrs[k]] if k >= 0 else []
                    owner = mangled_owner(names) if names else 'app: unnamed'
                    if sym and sym.startswith('DYLD-STUB'): owner = 'app: stubs'      # past the last function: a call into a dylib
                    if sym is None and names: unnamed[o] = names[0]
                self.cache['%s+%x' % (image, o)] = [sym or '%s+0x%x' % (name, o & ~0xfff), name, owner]   # unnamed: by page
            if unnamed:
                order = sorted(unnamed)
                dem = run(['xcrun', 'swift-demangle', '--simplified'], '\n'.join(unnamed[o] for o in order) + '\n').split('\n')
                for i, o in enumerate(order):
                    if i < len(dem) and dem[i].strip(): self.cache['%s+%x' % (image, o)][0] = dem[i].strip()
        if self.want and self.path: json.dump(self.cache, open(self.path, 'w'))
        self.want = {}

    def name(self, frame):
        if frame[0] == '?': return ['?', '?', None]
        return self.cache.get('%s+%x' % frame, ['?', os.path.basename(frame[0]), None])


def main():
    opt = {'--top': '12'}
    args = sys.argv[1:]
    inputs, busy = [], None
    while args:
        a = args.pop(0)
        if a == '--busy': busy = args.pop(0)
        elif a in ('--apps', '--dsc', '--pairs', '--top', '--folded', '--cache', '--only'): opt[a] = args.pop(0)
        elif a in ('--void', '--no-extract'): opt[a] = True
        else: inputs += [(f, busy) for f in (sorted(glob.glob(os.path.join(a, '*.zsmp')) + glob.glob(os.path.join(a, '*.zsmp.gz')))
                                             if os.path.isdir(a) else [a])]
    if not inputs:
        print(__doc__); sys.exit(2)
    top_n = int(opt['--top'])
    logs = {}
    for _, b in inputs:
        if b and b not in logs: logs[b] = {r['label']: r for r in phases.read_busy([b]).values()}
    namer = Namer(opt.get('--apps'), opt.get('--dsc'), opt.get('--cache'), '--no-extract' not in opt)
    only = set(opt['--only'].split(',')) if '--only' in opt else None

    cells = {}    # (cfg, prog) -> phase key -> dict(frames=, meter=, hz=, stacks={frames tuple: samples})
    notes = {}    # (cfg, prog) -> dict(runs=, cover=[], dropped=, skipped=[])
    for f, b in inputs:
        head, images, samples = read_zsmp(f)
        label = head.get('LABEL', os.path.basename(f))
        hz = float(head.get('HZ', 1000))
        m = phases.LABEL.match(label)
        cfg, prog, rep = (m.group(1), m.group(2), int(m.group(3))) if m else (label, 'n', 1)
        if only and cfg not in only: continue
        note = notes.setdefault((cfg, prog), dict(runs=0, cover=[], dropped=0, skipped=[]))
        if rep % 100 == 0 and not os.environ.get('WARM'):
            note['skipped'].append('%d:warm' % rep); continue
        where, rows = None, []
        if b:
            r = logs[b].get(label)
            if r is None:
                note['skipped'].append('%d:nolog' % rep); continue
            a = phases.analyse(r, prog)
            if a['void'] and (a['void'] in ('nomark', 'norows') or '--void' not in opt):
                note['skipped'].append('%d:%s' % (rep, a['void'])); continue
            rows = r['rows']
            sel, _ = phases.phase_rows(sorted(set(rows)), r['touch'], prog)
            where = {}
            for pk, v in sel.items():
                if phases.TOP.get(pk[1]) is not None: continue           # late95, decel95, clock95: the rows of late, decel, clock
                c = cells.setdefault((cfg, prog), {}).setdefault(pk, dict(frames=0, meter=0.0, hz=hz, stacks={}))
                c['frames'] += len(v); c['meter'] += sum(y[2] for y in v)
                for y in v: where.setdefault(y, []).append(pk)
        else:
            c = cells.setdefault((cfg, prog), {}).setdefault((0, 'all'), dict(frames=0, meter=0.0, hz=hz, stacks={}))
            c['frames'] += max(1, round((len(samples) + int(head.get('IDLE', 0))) / hz * 60))   # per 1/60 s of the recording
        note['runs'] += 1
        note['dropped'] += int(head.get('DROPPED', 0))
        loads = [x for x, _ in images]
        inside = 0
        for row, pcs in samples:
            if not pcs: continue
            if where is None: hit = [(0, 'all')]
            elif 0 <= row < len(rows):
                inside += 1
                hit = where.get(rows[row])
                if not hit: continue
            else: continue
            stack = []
            for d, pc in enumerate(pcs):
                x = pc if d == 0 else pc - 1          # a return address names the next instruction: step back into the call
                k = bisect.bisect_right(loads, x) - 1
                if k < 0: stack.append(('?', x)); continue
                stack.append((images[k][1], x - images[k][0]))
                namer.ask(*stack[-1])
            stack = tuple(stack)
            for pk in hit:
                s = cells[(cfg, prog)][pk]['stacks']
                s[stack] = s.get(stack, 0) + 1
        if rows:
            total = sum(y[2] for y in rows)
            if total > 0: note['cover'].append(inside * 1000.0 / hz / total)
    namer.resolve()

    def owner(frame):
        sym, image, own = namer.name(frame)
        return own or image

    def summarise(c):
        busy, roots, mods, under, lib, allsym, folded = 0, {}, {}, {}, {}, {}, {}
        for stack, n in c['stacks'].items():
            names = [namer.name(fr)[0] for fr in stack]
            busy += n
            root = next((lab for x in reversed(names) for pat, lab in ROOTS if pat in x), 'other')
            mark = next((lab for x in reversed(names) for pat, lab in LANDMARKS if pat in x), None)
            key = root + (' / ' + mark if mark else '')
            roots[key] = roots.get(key, 0) + n
            own = owner(stack[0])
            mods[own] = mods.get(own, 0) + n
            entry = next((x for fr, x in zip(reversed(stack), reversed(names)) if owner(fr) in LIBRARY), '(no library function)')
            under[entry] = under.get(entry, 0) + n
            seen = set()
            for fr, x in zip(stack, names):
                if x in seen: continue
                seen.add(x)
                allsym[x] = allsym.get(x, 0) + n
                if owner(fr) in LIBRARY: lib[x] = lib.get(x, 0) + n
            path = ';'.join(reversed(names))
            folded[path] = folded.get(path, 0) + n
        return busy, roots, mods, under, lib, allsym, folded

    def scale(c, busy):
        """ms per frame of one sample."""
        if c['meter'] > 0 and busy: return c['meter'] / busy / max(1, c['frames'])
        return 1000.0 / c['hz'] / max(1, c['frames'])

    def table(d, k, n):
        return ' | '.join('%s %.2f' % (name, v * k) for name, v in sorted(d.items(), key=lambda kv: -kv[1])[:n]) or '-'

    for (cfg, prog), note in sorted(notes.items()):
        cv = sorted(note['cover'])
        print('cell %s [%s]: %d runs%s%s%s' % (
            cfg, prog, note['runs'],
            ', coverage median %.2f (%.2f to %.2f)' % (cv[len(cv) // 2], cv[0], cv[-1]) if cv else '',
            ', %d samples lost to a full buffer' % note['dropped'] if note['dropped'] else '',
            ', left out ' + ' '.join(note['skipped']) if note['skipped'] else ''))

    results = {}
    for (cfg, prog), ph in sorted(cells.items()):
        kinds = phases.PROGRAMS.get(prog, ['pull'])
        for pk in sorted(ph, key=lambda k: (k[0], phases.ORDER.index(k[1]) if k[1] in phases.ORDER else 99)):
            c = ph[pk]
            busy, roots, mods, under, lib, allsym, folded = summarise(c)
            k = scale(c, busy)
            results[(cfg, prog, pk)] = (k, busy, roots, mods, under)
            print('== %s [%s] g%d %s %s: %d frames, %.2f ms per frame%s' % (
                cfg, prog, pk[0] + 1, kinds[pk[0]] if pk[0] < len(kinds) else '', pk[1], c['frames'], busy * k,
                ' (the meter\'s mean; %d samples, coverage %.2f)' % (busy, busy * 1000.0 / c['hz'] / c['meter']) if c['meter'] > 0 else
                ' (%d samples)' % busy))
            print('   roots    ' + table(roots, k, 8))
            print('   self     ' + table(mods, k, top_n))
            print('   under    ' + table(under, k, top_n))
            print('   library  ' + table(lib, k, top_n))
            print('   all      ' + table({x: v for x, v in allsym.items() if x not in PLUMBING and not any(p in x for p, _ in ROOTS)},
                                         k, top_n * 2))
            if '--folded' in opt:
                os.makedirs(opt['--folded'], exist_ok=True)
                with open(os.path.join(opt['--folded'], '%s.%s.g%d.%s.folded' % (cfg, prog, pk[0] + 1, pk[1])), 'w') as out:
                    for path, n in sorted(folded.items(), key=lambda kv: -kv[1]): out.write('%s %d\n' % (path, n))

    order = lambda key: (key[1], key[2][0], phases.ORDER.index(key[2][1]) if key[2][1] in phases.ORDER else 99)
    for pair in opt.get('--pairs', '').split():
        ref, cfg = pair.split(':')
        for key in sorted(results, key=order):
            c1, prog, pk = key
            if c1 != cfg or (ref, prog, pk) not in results: continue
            k, busy, roots, mods, under = results[key]
            rk, rbusy, rroots, rmods, _ = results[(ref, prog, pk)]
            print('== %s minus %s [%s] g%d %s: %.2f - %.2f = %+.2f ms per frame' % (
                cfg, ref, prog, pk[0] + 1, pk[1], busy * k, rbusy * rk, busy * k - rbusy * rk))
            for title, a, b in (('roots', roots, rroots), ('self ', mods, rmods)):
                diff = {x: a.get(x, 0) * k - b.get(x, 0) * rk for x in set(a) | set(b)}
                print('   %s    %s' % (title, ' | '.join('%s %+.2f (%.2f - %.2f)' % (x, v, a.get(x, 0) * k, b.get(x, 0) * rk)
                                                         for x, v in sorted(diff.items(), key=lambda kv: -abs(kv[1]))[:top_n])))


if __name__ == '__main__':
    main()
