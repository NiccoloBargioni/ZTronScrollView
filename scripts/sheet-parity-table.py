#!/usr/bin/env python3
"""SHEET-s4: tabulate `SHEETP` lines (SheetParityUITests) into one row per case, OS and variant.

usage: sheet-parity-table.py <file-with-SHEETP-lines>... [--case A1,B1] [--os 27.0] [--variant native] [--wide] [--fields k,..]
       sheet-parity-table.py <files>... --matrix [--os 17.5,27.0] [--case ..] [--fields k,..]
       (one table per variant: case x OS, compared with native; `--fields` appends those readout fields to every cell)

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


def compact(kv, xcui):
    """`D`, `S 62..415 m` (sheet range, final detent), `C 660..520` (content start..end), `T`, `-`; joined by spaces."""
    v = verdict(kv, xcui)
    parts = []
    if "D" in v:
        parts.append("D")
    if "S" in v:
        parts.append(f"S {int(num(kv.get('topMin')))}..{int(num(kv.get('topMax')))} {kv.get('det', '?')[:1]}")
    if "C" in v:
        start = num(kv.get("offMax")) if num(kv.get("off")) == num(kv.get("offMin")) else num(kv.get("offMin"))
        parts.append(f"C {int(start)}..{int(num(kv.get('off')))} ({int(num(kv.get('offMin')))}/{int(num(kv.get('offMax')))})")
    if "T" in v:
        parts.append("T")
    return " ".join(parts) or "-"


def same(a, b):
    """Two rows match when they have the same verdict letters and their numbers agree within max(15 pt, 10 %), and an S row
    ends at the same detent."""
    ka, xa = a
    kb, xb = b
    if verdict(ka, xa) != verdict(kb, xb):
        return False
    v = verdict(ka, xa)
    for k in ("topMin", "topMax", "offMin", "offMax", "off"):
        va, vb = num(ka.get(k)), num(kb.get(k))
        if va is None or vb is None:
            continue
        if "D" in v and k.startswith("top"):
            continue
        # A content that did not move is compared by its verdict only: the rest offset under a navigation bar is
        # -adjustedContentInset.top for ours (UIKit's meaning, D56) and 0 in the native readout.
        if "C" not in v and k.startswith("off"):
            continue
        if abs(va - vb) > max(15.0, 0.1 * max(abs(va), abs(vb))):
            return False
    if "S" in verdict(ka, xa) and ka.get("det") != kb.get("det"):
        return False
    return True


def fields_of(kv, fields):
    return " [" + " ".join(f"{k}={kv.get(k, '?')}" for k in fields) + "]" if fields else ""


def matrix(rows, oses, fields=None):
    last = {}
    for meta, kv, xcui in rows:
        last[(meta.get("case"), meta.get("os"), meta.get("v"))] = (kv, xcui)
    cases = sorted({k[0] for k in last})
    oses = oses or sorted({k[1] for k in last}, key=lambda o: [int(x) for x in o.split(".")])
    variants = sorted({k[2] for k in last}, key=lambda v: (v != "native", v))
    for v in variants:
        print(f"\n**{v}**" + ("" if v == "native" else " (`=`: as native within max(15 pt, 10 %); else what it did)") + "\n")
        print("| case | " + " | ".join(oses) + " |")
        print("|---|" + "---|" * len(oses))
        for c in cases:
            cells = []
            for o in oses:
                r = last.get((c, o, v))
                n = last.get((c, o, "native"))
                if r is None:
                    cells.append("")
                elif v == "native" or n is None:
                    cells.append(compact(*r) + fields_of(r[0], fields))
                else:
                    cells.append(("=" if same(r, n) else "**" + compact(*r) + "**") + fields_of(r[0], fields))
            print(f"| {c} | " + " | ".join(cells) + " |")


def main(argv):
    flags = {"--wide", "--matrix"}
    files, opts = [], {}
    i = 0
    while i < len(argv):
        a = argv[i]
        if a in flags:
            i += 1
        elif a.startswith("--") and i + 1 < len(argv):
            opts[a[2:]] = argv[i + 1].split(",")
            i += 2
        else:
            files.append(a)
            i += 1
    wide = "--wide" in argv
    if "--matrix" in argv:
        keep = dict(opts)
        oses = keep.pop("os", None)
        fields = keep.pop("fields", None)
        rows = []
        for f in files:
            for line in open(f, errors="replace"):
                if line.startswith("SHEETP "):
                    meta, kv, xcui = parse(line.rstrip("\n"))
                    if "case" in keep and meta.get("case") not in keep["case"]:
                        continue
                    if "variant" in keep and not any(meta.get("v", "").startswith(v) or meta.get("v") == "native" for v in keep["variant"]):
                        continue
                    rows.append((meta, kv, xcui))
        matrix(rows, oses, fields)
        return
    rows = []
    for f in files:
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
        for k in opts.get("fields", []):
            extra.append(f"{k}={kv.get(k, '?')}")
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
