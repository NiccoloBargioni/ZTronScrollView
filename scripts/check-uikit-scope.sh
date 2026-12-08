#!/bin/bash
# UIKit scope gate (SPEC S2 amendments 2026-10-20 and 2026-11-__, S14 section 5.3, S16; D31, D76; designs
# docs/design/UIKIT-touch-observer.md §5, R5 and d76-magnified.md §4.8, §5.3).
# usage: scripts/check-uikit-scope.sh      exit 0 = clean, exit 1 = any violation (every hit is printed as file:line).
#  1. `import UIKit` / `UIKit.` / `UIViewRepresentable` appear in code only under Sources/ZTronScrollView/Gesture/UIKit/ and
#     Sources/ZTronScrollView/ScalingHeader/UIKit/, and every file there that has such a hit starts (first non-comment line)
#     with `#if canImport(UIKit) && os(iOS)`.
#  2. `UIScrollView`, `UIHostingController`, `NSClassFromString`, `value(forKey`, `Mirror(` appear in code nowhere in
#     Sources or Packages (the MC spike under Packages/ScrollArbitration/Spike is excluded by path).
#  3. Under ScalingHeader/UIKit/ only: no assignment `.name = value` to any name but contentsScale, magnificationFilter,
#     minificationFilter, contentsRect, contentScaleFactor (the raster properties), `contents = nil` (the 12.9 restore of a
#     layer the 1:1 test refused) and the probes' isUserInteractionEnabled = false, isAccessibilityElement = false,
#     accessibilityElementsHidden = true; and none of UIScreen, .screen (a window's or a view's screen), CADisplayLink,
#     UIGestureRecognizer, hitTest, point(inside, setValue(, perform(, NSStringFromClass, String(describing: type(of,
#     isKind(of, isMember(of. String literals are blanked before the scan.
# `scripts/check-uikit-scope.sh --self-test` plants one violation per rule in a temporary copy of the tree and requires exit 1
# for each (and 0 for the clean tree).
#  4. SPIKE (claude/spike-async-engine, d76-magnified.md 18.6 item 2, third delta): the file(s) named EFFECT_FILES under
#     ScalingHeader/UIKit/ hold everything a GeometryEffect / Animatable member can reach: no UIView / UIKit / UIApplication /
#     UIWindow / UIScreen / UIGestureRecognizer, no main-actor isolation (MainActor, DispatchQueue.main, assumeIsolated), no
#     import other than QuartzCore and Foundation. Only CALayer, and the locked ledger's own state.
# Comments (// ... and /* ... */) are ignored: prose such as "as in UIKit." is not a use.
cd "$(dirname "$0")/.." || exit 1
if [ "$1" = "--self-test" ]; then
  tmp="$(mktemp -d -t uikitscope)" || exit 1
  trap 'rm -rf "$tmp"' EXIT
  mkdir -p "$tmp/scripts" "$tmp/Sources/ZTronScrollView/ScalingHeader/UIKit" "$tmp/Sources/ZTronScrollView/Gesture/UIKit" "$tmp/Packages"
  cp scripts/check-uikit-scope.sh "$tmp/scripts/"
  hdr="$tmp/Sources/ZTronScrollView/ScalingHeader/UIKit/Probe.swift"
  fail=0
  check() {   # check <name> <expected exit> <file body>
    printf '%s\n' "$3" > "$hdr"
    "$tmp/scripts/check-uikit-scope.sh" >/dev/null; rc=$?
    if [ "$rc" -ne "$2" ]; then echo "self-test FAILED: $1 (exit $rc, wanted $2)"; fail=1; else echo "self-test ok: $1"; fi
  }
  G_E='#if canImport(UIKit) && os(iOS)
import QuartzCore'
  G='#if canImport(UIKit) && os(iOS)
import UIKit'
  check "clean" 0 "$G
func f(_ l: CALayer) { l.contentsScale = 2; l.contents = nil; l.isUserInteractionEnabled = false }
#endif"
  check "unguarded import" 1 "import UIKit"
  check "other property" 1 "$G
func f(_ l: CALayer) { l.opacity = 0 }
#endif"
  check "contents not nil" 1 "$G
func f(_ l: CALayer) { l.contents = x }
#endif"
  check "interaction on" 1 "$G
func f(_ v: UIView) { v.isUserInteractionEnabled = true }
#endif"
  for t in 'UIScreen.main' 'w.screen.scale' 'CADisplayLink' 'UIGestureRecognizer' 'v.hitTest(p)' 'v.point(inside: p)' 'o.setValue(1)' \
           'o.perform(s)' 'NSStringFromClass(c)' 'String(describing: type(of: x))' 'x.isKind(of: c)' 'x.isMember(of: c)'; do
    check "token $t" 1 "$G
func f() { _ = $t }
#endif"
  done
  check "comment ignored" 0 "$G
// w.screen.scale and l.opacity = 0 in a comment
let s = \"UIScreen\"
#endif"
  check "UIScrollView" 1 "$G
let v: UIScrollView
#endif"
  rm -f "$hdr"
  eff="$tmp/Sources/ZTronScrollView/ScalingHeader/UIKit/HeaderRasterAsync.swift"
  check_eff() {   # check_eff <name> <expected exit> <file body>
    printf '%s\n' "$3" > "$eff"
    "$tmp/scripts/check-uikit-scope.sh" >/dev/null; rc=$?
    if [ "$rc" -ne "$2" ]; then echo "self-test FAILED: $1 (exit $rc, wanted $2)"; fail=1; else echo "self-test ok: $1"; fi
  }
  check_eff "effect file clean" 0 "$G_E
final class L { func f(_ l: CALayer) { l.contentsScale = 2 } }
#endif"
  check_eff "effect file UIView" 1 "$G_E
final class L { func f(_ v: UIView) { } }
#endif"
  check_eff "effect file MainActor" 1 "$G_E
@MainActor final class L { }
#endif"
  check_eff "effect file DispatchQueue.main" 1 "$G_E
func f() { DispatchQueue.main.async { } }
#endif"
  check_eff "effect file assumeIsolated" 1 "$G_E
func f() { MainActor.assumeIsolated { } }
#endif"
  rm -f "$eff"
  printf 'import UIKit\n' > "$tmp/Sources/ZTronScrollView/Other.swift"
  "$tmp/scripts/check-uikit-scope.sh" >/dev/null; rc=$?
  if [ "$rc" -ne 1 ]; then echo "self-test FAILED: UIKit outside both directories (exit $rc)"; fail=1; else echo "self-test ok: UIKit outside both directories"; fi
  exit $fail
fi
python3 -I - <<'EOF'
import os, re, sys

ALLOWED = ("Sources/ZTronScrollView/Gesture/UIKit/", "Sources/ZTronScrollView/ScalingHeader/UIKit/")
HEADER = "Sources/ZTronScrollView/ScalingHeader/UIKit/"
GUARD = "#if canImport(UIKit) && os(iOS)"
SCOPED = re.compile(r"import\s+UIKit|UIKit\.|UIViewRepresentable")
FORBIDDEN = re.compile(r"UIScrollView|UIHostingController|NSClassFromString|value\(forKey|Mirror\(")
# ScalingHeader/UIKit/ only (SPEC S14 section 5.3, extended by D76).
RASTER_ALLOW = {"contentsScale", "magnificationFilter", "minificationFilter", "contentsRect", "contentScaleFactor"}
PROBE_FLAGS = {("isUserInteractionEnabled", "false"), ("isAccessibilityElement", "false"), ("accessibilityElementsHidden", "true")}
EFFECT_FILES = ("Sources/ZTronScrollView/ScalingHeader/UIKit/HeaderRasterAsync.swift",)
EFFECT_TOKENS = re.compile(r"\bUI[A-Z]\w*|\bMainActor\b|DispatchQueue\.main|assumeIsolated|import\s+(?!QuartzCore\b|Foundation\b)\w+")
HEADER_TOKENS = re.compile(r"UIScreen|\.screen\b|CADisplayLink|UIGestureRecognizer|hitTest|point\(inside|setValue\(|perform\(|"
                           r"NSStringFromClass|String\(describing: type\(of|isKind\(of|isMember\(of")
ASSIGN = re.compile(r"\.(\w+)\s*=(?!=)\s*([^\n;]*)")
STRING = re.compile(r'"(?:\\.|[^"\\])*"')

def code_lines(path):
    """(line number, code with comments removed) for every line of the file."""
    in_block = False
    for n, raw in enumerate(open(path, encoding="utf-8"), 1):
        line, out, i = raw.rstrip("\n"), "", 0
        while i < len(line):
            if in_block:
                j = line.find("*/", i)
                if j < 0: i = len(line)
                else: in_block, i = False, j + 2
            elif line.startswith("/*", i): in_block, i = True, i + 2
            elif line.startswith("//", i): i = len(line)
            else: out, i = out + line[i], i + 1
        yield n, out

files = []
for root in ("Sources", "Packages"):
    for d, dirs, names in os.walk(root):
        dirs[:] = [x for x in dirs if x != ".build" and not (d + "/" + x).startswith("Packages/ScrollArbitration/Spike")]
        files += [os.path.join(d, n) for n in names if n.endswith(".swift")]

bad = []
for path in sorted(files):
    lines = list(code_lines(path))
    scoped = [(n, c.strip()) for n, c in lines if SCOPED.search(c)]
    if scoped and not path.startswith(ALLOWED):
        bad += [f"{path}:{n}: UIKit outside {', '.join(ALLOWED)}: {c}" for n, c in scoped]
    if scoped and path.startswith(ALLOWED):
        first = next((c.strip() for _, c in lines if c.strip()), "")
        if first != GUARD:
            bad.append(f"{path}:1: first code line is `{first}`, expected `{GUARD}`")
    bad += [f"{path}:{n}: forbidden API: {c.strip()}" for n, c in lines if FORBIDDEN.search(c)]
    if path in EFFECT_FILES:
        bad += [f"{path}:{n}: effect-reachable code touches {m.group(0)}: {c.strip()}" for n, c in lines for m in EFFECT_TOKENS.finditer(STRING.sub('""', c.replace(GUARD, "")))]
    if path.startswith(HEADER):
        for n, c in lines:
            c = STRING.sub('""', c)
            for m in ASSIGN.finditer(c):
                name, val = m.group(1), m.group(2).strip()
                if name in RASTER_ALLOW or (name == "contents" and val.startswith("nil")):
                    continue
                if (name, val.split()[0] if val else "") in PROBE_FLAGS:
                    continue
                bad.append(f"{path}:{n}: assignment to .{name} (only the raster properties may be written): {c.strip()}")
            bad += [f"{path}:{n}: forbidden token {t}: {c.strip()}" for t in sorted(set(HEADER_TOKENS.findall(c)))]

for b in bad: print(b)
print(f"check-uikit-scope: {len(files)} files scanned, {len(bad)} violation(s)")
sys.exit(1 if bad else 0)
EOF
