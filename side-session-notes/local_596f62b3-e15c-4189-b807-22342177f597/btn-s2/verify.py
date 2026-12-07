import sys, os, importlib.util, collections
S = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location('model', os.path.join(S, 'model.py'))
mo = importlib.util.module_from_spec(spec); spec.loader.exec_module(mo)
tags = sys.argv[1:]
n = same = gate_bad = 0; spread = collections.defaultdict(list); bad = []
for tag, r, nn, ss in mo.native_rows(S, tags):
    n += 1
    pc = [p for p in nn['pans'] if p[0] in 'bc']; pe = [p for p in nn['pans'] if p[0] in 'ex']
    if pc and pe and pc[-1][2] == pe[0][2]: same += 1
    dec = 'dec=1' in r.get('pan_end_extra', '')
    v = abs(pe[0][2]) if pe else 0
    if (v >= 250) != dec: gate_bad += 1; bad.append((tag, r['start'], r['speed'], r['hold'], v, dec))
    spread[(tag.split('-')[0], tag, r['start'], r['speed'])].append(r['rest'])
print(f"native drags={n} pan .ended == last .changed: {same}; gate(250) misclassified: {gate_bad} {bad}")
for k, v in sorted(spread.items()):
    if len(v) > 1 and max(v) > 120:
        print(f"  {k}: rest {min(v)}–{max(v)} ({100*(max(v)-min(v))/max(1,max(v)-110):.1f} % of the fling)")
