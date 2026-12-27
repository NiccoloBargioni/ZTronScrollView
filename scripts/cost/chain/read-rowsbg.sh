#!/bin/bash
# read-rowsbg.sh <phases file> [section...]: the seventh set's reading, in order: notes, 300 rows, 3000 rows, per event, ms.
P=$1; shift
K=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/d100-item106/scripts/cost
want() { [ $# -eq 0 ] && return 0; local s=$1; shift; for a in "$@"; do [ "$a" = "$s" ] && return 0; done; return 1; }
tab() { # unit, then pair substrings; second and third drag; start, late, lift
  local u=$1; shift
  python3 -B $K/phtab.py "$P" "$u" "$@" 2>&1 | grep "^rel\| g[23]" \
    | sed 's/  hold [^ ]* ([^ ]*)//; s/  after [^ ]* ([^ ]*)//; s/  idle [^ ]* ([^ ]*)//; s/  early [^ ]* ([^ ]*)//; s/  down [^ ]* ([^ ]*)//; s/  late95 [^ ]* ([^ ]*)//' | cut -c1-170
}
if want notes "$@"; then
  echo "== notes: where the rows were drawn after each lift, and what each page says it is"
  grep '^note' "$P" | grep 'floor\.drawn\|floor\.scroll\.\(y\|range\|driver\|found\)\|floor\.inert\|floor\.safearea\|floor\.layout\|floor\.library' | cut -c6-200
  echo "== cells"; grep '^cell' "$P" | cut -c1-150
fi
if want m300 "$@"; then
  echo "== Mmain, 300 rows, against native"; tab Mmain "vs rel-NTs-nh300"
  echo "== Mmain, 300 rows, against the bare page"; tab Mmain "vs rel-B1r300"
  echo "== Mmain, the library by mask"; tab Mmain "vs rel-Z-0r300" "vs rel-Z-64r300" "vs rel-Z-16r300"
fi
if want m3000 "$@"; then
  echo "== Mmain, 3000 rows, against native"; tab Mmain "vs rel-NTs-nh3000"
  echo "== Mmain, 3000 rows, against the bare page"; tab Mmain "vs rel-B1r3000"
  echo "== Mev, 3000 rows"; python3 -B $K/phtab.py "$P" Mev "vs rel-NTs-nh3000" "vs rel-B1r3000" 2>&1 | grep "^rel\| g[23]" | cut -c1-150
fi
if want m30 "$@"; then echo "== Mmain, 30 rows"; tab Mmain "vs rel-NTs-nh " "vs rel-B1 "; fi
if want ms "$@"; then
  echo "== busy ms, 300 rows, against native"; tab busy "vs rel-NTs-nh300"
  echo "== busy ms, 3000 rows, against native"; tab busy "vs rel-NTs-nh3000"
fi
