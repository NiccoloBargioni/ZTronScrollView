#!/bin/bash
# read-rowsbg3.sh <phases file> [section...]: the eighth set's reading: notes, m300, m3000, lib, ms, cyc.
P=$1; shift
K=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/d100-item106/scripts/cost
want() { [ $# -eq 0 ] && return 0; local s=$1; shift; for a in "$@"; do [ "$a" = "$s" ] && return 0; done; return 1; }
tab() { local u=$1; shift
  python3 -B $K/phtab.py "$P" "$u" "$@" 2>&1 | grep "^rel\| g[23]" \
    | sed 's/  hold [^ ]* ([^ ]*)//; s/  after [^ ]* ([^ ]*)//; s/  idle [^ ]* ([^ ]*)//; s/  early [^ ]* ([^ ]*)//; s/  down [^ ]* ([^ ]*)//; s/  late95 [^ ]* ([^ ]*)//' | cut -c1-170
}
if want notes "$@"; then
  echo "== notes"
  grep '^note' "$P" | grep 'floor\.drawn\|floor\.inert\|floor\.layout\|floor\.uikit\|floor\.scroller\|floor\.shield\|floor\.hosted\|floor\.library\.mask' | cut -c6-200
  echo "== cells"; grep '^cell' "$P" | cut -c1-150
fi
if want m300 "$@"; then echo "== Mmain, 300 rows, against native"; tab Mmain "vs rel-NTs-nh300"
  echo "== Mmain, 300 rows, against B1z, B1b, B1u, the bare page"; tab Mmain "vs rel-B1z300" "vs rel-B1b300" "vs rel-B1u300" "vs rel-B1r300"; fi
if want m3000 "$@"; then echo "== Mmain, 3000 rows, against native"; tab Mmain "vs rel-NTs-nh3000"
  echo "== Mmain, 3000 rows, against B1z, B1b, B1u, the bare page"; tab Mmain "vs rel-B1z3000" "vs rel-B1b3000" "vs rel-B1u3000" "vs rel-B1r3000"
  echo "== Mev, 3000 rows"; python3 -B $K/phtab.py "$P" Mev "vs rel-NTs-nh3000" 2>&1 | grep "^rel\| g[23]" | cut -c1-150; fi
if want lib "$@"; then echo "== Mmain, the library"; tab Mmain "vs rel-Z-0r300" "vs rel-Zs-0r300" "vs rel-Za-0r300" "vs rel-Za-0r3000"; fi
if want ms "$@"; then echo "== busy ms against native"; tab busy "vs rel-NTs-nh300" "vs rel-NTs-nh3000"; fi
if want cyc "$@"; then echo "== Pcyc against native"; tab Pcyc "vs rel-NTs-nh300" "vs rel-NTs-nh3000"; fi
