"""UIKit-like release model: pan v_n = (x_n - x_k)/(t_n - t_k), k = oldest sample within `span` before n;
v0 = mean of the last `m` pan v (at the last m moves). Compare with the measured native fit."""
import json, os, sys, importlib.util
spec = importlib.util.spec_from_file_location('an', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'analyze.py'))
an = importlib.util.module_from_spec(spec); spec.loader.exec_module(an)

def panv(ss, n, span=0.050):
    tn, xn = ss[n]
    k = n
    while k - 1 >= 0 and tn - ss[k - 1][0] <= span + 0.001:
        k -= 1
    if k == n:
        k = n - 1
    tk, xk = ss[k]
    return (xn - xk) / (tn - tk) if tn > tk else 0.0

def v0(ss, m=3, span=0.050):
    vs = [panv(ss, n, span) for n in range(max(1, len(ss) - m), len(ss))]
    return sum(vs) / len(vs) if vs else 0.0

def sweep(path):
    for line in open(path):
        if not line.startswith('BDS lane=native') or '\\(' in line:
            continue
        r = an.analyze(line.strip(), True)
        n = r['_n']
        ss = [(t, x) for p, t, x, _ in n['touches'] if p in 'bm']
        pans = [p[2] for p in n['pans'] if p[0] in 'bc']
        model_pan_last = panv(ss, len(ss) - 1)
        print(f"{r['start']:6} {r['speed']:7} h={r['hold']:<4} fit={r.get('decel_fit') or 0:5.0f} model={-v0(ss):5.0f} "
              f"avg3={-(r.get('pan_avg3') or 0):5.0f} panEnd={-(r.get('pan_end_v') or 0):5.0f} modelPanEnd={-model_pan_last:5.0f} "
              f"zLast={-(r.get('z_lastmotion') or 0):5.0f} dec={int('dec=1' in r.get('pan_end_extra',''))}")

def cal(d):
    for nme in sorted(os.listdir(d)):
        if not nme.startswith('native') or not nme.endswith('.json'): continue
        j = json.load(open(os.path.join(d, nme)))
        f = j['fingers']
        ss = []
        for t, y, p in f:
            if p != 0: continue
            if ss and t == ss[-1][0]: ss[-1] = (t, y)
            else: ss.append((t, y))
        if len(ss) < 3: continue
        print(f"{nme:26} model={v0(ss):6.0f} lsqNewest={an.ztron_velocity(ss, ss[-1][0]):6.0f}")

if __name__ == '__main__':
    if sys.argv[1] == 'cal': cal(sys.argv[2])
    else:
        for p in sys.argv[1:]: print('==', os.path.basename(p)); sweep(p)

def interp(ss, t):
    if t <= ss[0][0]: return ss[0][1]
    for (t1, x1), (t2, x2) in zip(ss, ss[1:]):
        if t1 <= t <= t2: return x1 + (x2 - x1) * ((t - t1) / (t2 - t1) if t2 > t1 else 0)
    return ss[-1][1]

def gate50(ss, span=0.050):
    tn, xn = ss[-1]
    return (xn - interp(ss, tn - span)) / span

def native_rows(S, tags):
    for tag in tags:
        for line in open(os.path.join(S, tag + '.bds')):
            if not line.startswith('BDS lane=native') or '\\(' in line: continue
            r = an.analyze(line.strip(), True); n = r['_n']
            ss = []
            for ph, t, x, _ in n['touches']:
                if ph not in 'bm': continue
                if ss and t == ss[-1][0]: ss[-1] = (t, x)
                else: ss.append((t, x))
            yield tag, r, n, ss
