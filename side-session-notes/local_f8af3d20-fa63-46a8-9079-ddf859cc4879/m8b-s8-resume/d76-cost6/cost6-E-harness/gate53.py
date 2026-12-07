#!/usr/bin/env python3
"""cost5-E gate53.py <file>...: SPEC S14 §5.3 scope rule for ScalingHeader/UIKit/ as written (12.9-amended): every assignment
`.name =` whose name is not in the allow-list, `contents =` other than `contents = nil`, and the forbidden tokens; comments ignored.
Prints file:line: text for every hit."""
import sys, re
ALLOW = {'contentsScale', 'magnificationFilter', 'minificationFilter', 'contentsRect', 'contentScaleFactor'}
PROBE = {('isUserInteractionEnabled', 'false'), ('isAccessibilityElement', 'false'), ('accessibilityElementsHidden', 'true')}
TOK = ['UIScreen', 'CADisplayLink', 'UIGestureRecognizer', 'hitTest', 'point(inside', 'setValue(', 'perform(', 'NSStringFromClass',
       'String(describing: type(of', 'isKind(of', 'isMember(of']
AS = re.compile(r"\.(\w+)\s*=(?!=)\s*([^\n;]*)")
def strip(line, st):
    out, i = '', 0
    while i < len(line):
        if st[0]:
            j = line.find('*/', i)
            if j < 0: return out, st
            st[0] = False; i = j + 2
        elif line.startswith('/*', i): st[0] = True; i += 2
        elif line.startswith('//', i): break
        else: out += line[i]; i += 1
    return out, st
n = 0
for p in sys.argv[1:]:
    st = [False]
    for k, raw in enumerate(open(p), 1):
        c, st = strip(raw.rstrip('\n'), st)
        # drop string literals
        c2 = re.sub(r'"(?:\\.|[^"\\])*"', '""', c)
        for m in AS.finditer(c2):
            name, val = m.group(1), m.group(2).strip()
            if name in ALLOW: continue
            if name == 'contents' and val.startswith('nil'): continue
            if (name, val.split()[0] if val else '') in PROBE: continue
            print('%s:%d: assign .%s = %s' % (p.split('/')[-1], k, name, val[:60])); n += 1
        for t in TOK:
            if t in c2: print('%s:%d: token %s' % (p.split('/')[-1], k, t)); n += 1
print('gate53: %d hit(s)' % n)
