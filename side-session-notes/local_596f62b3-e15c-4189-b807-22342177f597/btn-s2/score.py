"""Score release rules on the native lane's UITouch timelines: predicted fling distance vs native's.
Distance model (ZTron's own decay, measured on the ZTron lane): d = max(0, 0.4995 v - 5)."""
import os, sys, importlib.util
H = os.path.dirname(os.path.abspath(__file__))
def load(n):
    spec = importlib.util.spec_from_file_location(n, os.path.join(H, n + '.py'))
    m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m); return m
an = load('analyze'); mo = load('model')

def interp(ss, t):
    if t <= ss[0][0]: return ss[0][1]
    for (t1, x1), (t2, x2) in zip(ss, ss[1:]):
        if t1 <= t <= t2: return x1 + (x2 - x1) * ((t - t1) / (t2 - t1) if t2 > t1 else 0)
    return ss[-1][1]

def gate50(ss):  # finger displacement over the last 50 ms of moves (UIKit's pan velocity(in:) analogue)
    tn, xn = ss[-1]
    return (xn - interp(ss, tn - 0.050)) / 0.050

def dist(v): return max(0.0, 0.4995 * abs(v) - 5)

RULES = {
  'now':      lambda ss, lift: an.ztron_velocity(ss, lift),
  'newest':   lambda ss, lift: an.ztron_velocity(ss, ss[-1][0], rest_timeout=1e9) if abs(gate50(ss)) > 250 else 0,
  'lift<=+1f':lambda ss, lift: an.ztron_velocity(ss, min(lift, ss[-1][0] + 1/60), rest_timeout=1e9) if abs(gate50(ss)) > 250 else 0,
  'lift<=+20ms':lambda ss, lift: an.ztron_velocity(ss, min(lift, ss[-1][0] + 0.020), rest_timeout=1e9) if abs(gate50(ss)) > 250 else 0,
  'avg3':     lambda ss, lift: mo.v0(ss) if abs(gate50(ss)) > 250 else 0,
}

def main(paths):
    tot = {k: [] for k in RULES}
    gate_errors = {k: 0 for k in RULES}
    print(f"{'case':34} {'gate':>5} {'nat':>5} " + ' '.join(f"{k:>10}" for k in RULES))
    for p in paths:
        tag = os.path.basename(p).replace('.bds', '')
        for line in open(p):
            if not line.startswith('BDS lane=native') or '\\(' in line: continue
            r = an.analyze(line.strip(), True); n = r['_n']
            ss = []
            for ph, t, x, _ in n['touches']:
                if ph not in 'bm': continue
                if ss and t == ss[-1][0]: ss[-1] = (t, x)
                else: ss.append((t, x))
            ends = [t for ph, t, x, _ in n['touches'] if ph in 'ec']
            if len(ss) < 3 or not ends or r.get('rest') is None: continue
            pre = [x for t, x in n['offs'] if t <= ends[0]]
            if not pre: continue
            nd = r['rest'] - pre[-1]
            row = []
            for k, f in RULES.items():
                d = dist(f(ss, ends[0]))
                row.append(d - nd)
                tot[k].append((d - nd, nd))
                if (d > 5) != (nd > 5): gate_errors[k] += 1
            case = f"{tag} {r['start']} {r['speed']} h{r['hold']}"
            if os.environ.get('V'): print(f"{case:34} {gate50(ss):5.0f} {nd:5.0f} " + ' '.join(f"{e:+10.0f}" for e in row))
    print('\nrule: decel/rest decisions wrong, mean |Δd| on flings both decelerate, worst relative error')
    for k in RULES:
        both = [(e, nd) for e, nd in tot[k] if nd > 5 and abs(e + nd) > 5]
        rel = [abs(e) / nd for e, nd in both]
        print(f"  {k:10} wrong={gate_errors[k]:3d}/{len(tot[k])}  mean|Δd|={sum(abs(e) for e, _ in both)/max(1,len(both)):6.1f} pt"
              f"  worst={100*max(rel or [0]):5.1f} %  mean={100*sum(rel)/max(1,len(rel)):5.1f} %")

main(sys.argv[1:])
