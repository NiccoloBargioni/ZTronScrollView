#!/usr/bin/env python3
"""SHEET-s4: tabulate `SHEETP` lines (SheetParityUITests) into one row per case, OS and variant.

usage: sheet-parity-table.py <file-with-SHEETP-lines>... [--case A1,B1] [--os 27.0] [--variant native] [--wide]

Per row: the sheet's top range while the finger was down and after (window pt), whether it was dismissed, the detent at the
end, the content offset range and final value, frames in which both moved, the pager tab, and a verdict:
  D = dismissed, S = the sheet moved >= 20 pt (and came back or changed detent), C = the content moved >= 20 pt,
  T = the pager turned, - = nothing moved.
"""
import re
import sys


def parse(line):
    head, _, rest = line.partition(" | ")
    meta = dict(kv.split("=", 1) for kv in head.split()[1:] if "=" in kv)
    body, _, xcui = rest.partition(" | ")
    kv = {}
    for tok in body.split():
        if "=" in tok:
            k, v = tok.split("=", 1)
            kv[k] = v
    return meta, kv, xcui.strip()


def num(v):
    try:
        return float(v)
    except (TypeError, ValueError):
        return None


def verdict(kv, xcui):
    out = []
    dismissed = (num(kv.get("dismissed")) or 0) > 0 or "sheet-gone" in xcui
    tmin, tmax = num(kv.get("topMin")), num(kv.get("topMax"))
    omin, omax = num(kv.get("offMin")), num(kv.get("offMax"))
    if dismissed:
        out.append("D")
    elif tmin is not None and tmax is not None and tmax - tmin >= 20:
        out.append("S")
    if omin is not None and omax is not None and omax - omin >= 20:
        out.append("C")
    if (num(kv.get("tab")) or 0) > 0:
        out.append("T")
    return "".join(out) or "-"


def main(argv):
    files = [a for a in argv if not a.startswith("--")]
    opts = {}
    for i, a in enumerate(argv):
        if a.startswith("--") and i + 1 < len(argv) and not argv[i + 1].startswith("--"):
            opts[a[2:]] = argv[i + 1].split(",")
    wide = "--wide" in argv
    rows = []
    for f in files:
        if f in sum(opts.values(), []):
            continue
        for line in open(f, errors="replace"):
            if not line.startswith("SHEETP "):
                continue
            meta, kv, xcui = parse(line.rstrip("\n"))
            if "case" in opts and meta.get("case") not in opts["case"]:
                continue
            if "os" in opts and meta.get("os") not in opts["os"]:
                continue
            if "variant" in opts and not any(meta.get("v", "").startswith(v) for v in opts["variant"]):
                continue
            rows.append((meta, kv, xcui))
    rows.sort(key=lambda r: (r[0].get("case", ""), r[0].get("os", ""), r[0].get("v", "")))
    print("| case | os | variant | verdict | sheet top min..max (det) | content off min..max -> end | both | tab | extra |")
    print("|---|---|---|---|---|---|---|---|---|")
    for meta, kv, xcui in rows:
        extra = []
        for k in ("uk.b", "uk.acc", "uk.dec", "uk.last", "px.b", "px.sb", "px.host", "c.pan.ev.drag", "pc"):
            if k in kv:
                extra.append(f"{k}={kv[k]}")
        if wide:
            for k in ("uk.rel", "det.sheet", "det.sel", "det.atL", "det.exp", "det.modal", "det.pc", "det.vc", "det.root"):
                if k in kv:
                    extra.append(f"{k}={kv[k]}")
        sheet = f"{kv.get('topMin', '?')}..{kv.get('topMax', '?')} ({kv.get('det', '?')})"
        content = f"{kv.get('offMin', '?')}..{kv.get('offMax', '?')} -> {kv.get('off', '?')}"
        print(f"| {meta.get('case')} | {meta.get('os')} | {meta.get('v')} | {verdict(kv, xcui)} | {sheet} | {content} | "
              f"{kv.get('both', '?')} | {kv.get('tab', '?')} | {' '.join(extra)} |")


if __name__ == "__main__":
    main(sys.argv[1:])
