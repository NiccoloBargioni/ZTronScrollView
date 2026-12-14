#!/bin/bash
# UIKit scope gate (SPEC S2 amendment 2026-10-20, S16; D31; design docs/design/UIKIT-touch-observer.md §5, R5).
# usage: scripts/check-uikit-scope.sh      exit 0 = clean, exit 1 = any violation (every hit is printed as file:line).
#  1. `import UIKit` / `UIKit.` / `UIViewRepresentable`, D102's `UIApplication` / `UIScene` / `UIWindowScene` /
#     `UIPopoverPresentationController`, and the sheet drag source's `UIScrollView`,
#     `UIScrollViewDelegate`, `UISheetPresentationController`, `UIPresentationController`, `UIViewController` (D87; design
#     docs/design/SHEET-parity.md §7 C1) appear in code only under Sources/ZTronScrollView/Gesture/UIKit/, and every file
#     there that has such a hit starts (first non-comment line) with `#if canImport(UIKit) && os(iOS)`.
#  2. `UIHostingController`, `NSClassFromString`, `value(forKey`, `Mirror(` appear in code nowhere in Sources or Packages
#     (the MC spike under Packages/ScrollArbitration/Spike is excluded by path).
#  Before the scan, one fixture line per token checks the two patterns themselves (a mismatch fails the gate).
# Comments (// ... and /* ... */) are ignored: prose such as "as in UIKit." is not a use.
cd "$(dirname "$0")/.." || exit 1
python3 -I - <<'EOF'
import os, re, sys

ALLOWED = "Sources/ZTronScrollView/Gesture/UIKit/"
GUARD = "#if canImport(UIKit) && os(iOS)"
SCOPED = re.compile(r"import\s+UIKit|UIKit\.|UIViewRepresentable|UIScrollView|UISheetPresentationController"
                    r"|UIPresentationController|UIViewController"
                    # D60 (UIKIT-pan §6): SwiftUI re-exports UIKit, so UIKit's type names count without the import.
                    r"|\bUI(?:View|Window|Touch|GestureRecognizer\w*|PanGestureRecognizer|Control|Slider|Switch|Responder)\b"
                    # D102 (item 47 route A): the scene walk and the popover adaptation.
                    r"|\bUI(?:Application|Scene|WindowScene|PopoverPresentationController)\b"
                    # D87 (S3): the proxy's refresh control, insets and the touch events its shell reads.
                    r"|\bUI(?:RefreshControl|EdgeInsets|Event)\b")
FORBIDDEN = re.compile(r"UIHostingController|NSClassFromString|value\(forKey|Mirror\(")

# The gate's own check: (fixture code line, expected class). "none" = neither pattern.
FIXTURES = [
    ("import UIKit", "scoped"),
    ("let v = UIKit.UIView()", "scoped"),
    ("struct A: UIViewRepresentable {}", "scoped"),
    ("final class Proxy: UIScrollView {}", "scoped"),
    ("extension Shell: UIScrollViewDelegate {}", "scoped"),
    ("let s = vc.presentationController as? UISheetPresentationController", "scoped"),
    ("let p: UIPresentationController? = nil", "scoped"),
    ("extension UIViewController: SheetPresentationNode {}", "scoped"),
    ("let h = UIHostingController(rootView: v)", "forbidden"),
    ("let c = NSClassFromString(name)", "forbidden"),
    ("let x = o.value(forKey: k)", "forbidden"),
    ("let m = Mirror(reflecting: v)", "forbidden"),
    ("let g = UIPanGestureRecognizer()", "scoped"),
    ("struct P: UIGestureRecognizerRepresentable {}", "scoped"),
    ("extension Shell: UIGestureRecognizerDelegate {}", "scoped"),
    ("guard touch.view is UISlider || touch.view is UISwitch else { return }", "scoped"),
    ("other.view is UIControl", "scoped"),
    ("weak var anchor: UIView?", "scoped"),
    ("let w: UIWindow? = nil", "scoped"),
    ("func f(_ t: UITouch) {}", "scoped"),
    ("var r: UIResponder?", "scoped"),
    ("UIApplication.shared.connectedScenes", "scoped"),
    ("let s = scene as? UIWindowScene", "scoped"),
    ("let a: UIScene.ActivationState = .foregroundActive", "scoped"),
    ("controller is UIPopoverPresentationController", "scoped"),
    ("let r = UIRefreshControl()", "scoped"),
    ("var i: UIEdgeInsets = .zero", "scoped"),
    ("func f(_ e: UIEvent?) {}", "scoped"),
    ("var insets = SheetProxyInsets()", "none"),
    ("var shell: UIKitPanShell?", "none"),
    ("UIKitTouchObserverAnchor(coordinator: c)", "none"),
    ("let presentedViewController = node", "none"),
    ("struct SheetProxyGeometry {}", "none"),
]
fixture_bad = []
for code, want in FIXTURES:
    got = "forbidden" if FORBIDDEN.search(code) else "scoped" if SCOPED.search(code) else "none"
    if got != want: fixture_bad.append(f"fixture `{code}`: {got}, expected {want}")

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
        bad += [f"{path}:{n}: UIKit outside {ALLOWED}: {c}" for n, c in scoped]
    if scoped and path.startswith(ALLOWED):
        first = next((c.strip() for _, c in lines if c.strip()), "")
        if first != GUARD:
            bad.append(f"{path}:1: first code line is `{first}`, expected `{GUARD}`")
    bad += [f"{path}:{n}: forbidden API: {c.strip()}" for n, c in lines if FORBIDDEN.search(c)]

bad = fixture_bad + bad
for b in bad: print(b)
print(f"check-uikit-scope: {len(FIXTURES)} fixtures, {len(files)} files scanned, {len(bad)} violation(s)")
sys.exit(1 if bad else 0)
EOF
