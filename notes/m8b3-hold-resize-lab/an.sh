#!/bin/bash
# fix-i21b: an.sh <scenario-dir>...  holdgap (lead worktree) for headerless / opengap-base scenarios, fc probe1 for header ones
R=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6
FC=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/fc/tools
for d in "$@"; do
  d=${d%/}; n=$(basename "$d"); lane=$(basename "$(dirname "$d")")
  [ -f "$d/frames.csv" ] || { echo "$lane/$n NO FRAMES"; continue; }
  edge=top
  [[ "$n" == *horizontal* ]] && edge=leading
  [[ "$n" == *hbottom* ]] && edge=bottom
  [[ "$n" == *htrailing* ]] && edge=trailing
  ov=""; [[ "$n" == *hoverlay* ]] && ov="--overlay"
  base=""
  if [[ "$n" != *noheader* ]]; then
    [[ "$n" == fixed-*-opengap* || "$n" == fixed-rest-preserve-width-hold-height04 ]] && base="--base 302,302"
  fi
  if [[ "$n" == *noheader* || -n "$base" ]]; then
    echo "$lane/$n holdgap $(python3 -I $R/scripts/seam/holdgap.py "$d" --edge $edge $ov $base 2>&1 | tail -1 | python3 -I -c '
import json,sys
t=sys.stdin.read()
try:
    s=json.loads(t)
except Exception:
    print("ERR", t[:200]); sys.exit()
if s.get("overlay"):
    print("overlay drawn %d/%d missing %d maxStep %.2f (%.3f of %.0f)" % (s["drawn"], s["judged"], s["missing"], s["maxStep"], s["stepFraction"] or 0, s["travel"]))
else:
    print("%s inPlace %d/%d over %d (tint %d) missing %d off %d maxDev %.2f ghost %d | over %s tint %s missing %s" % (s["edge"], s["inPlace"], s["onScreen"], s["over"], s.get("tintOver",0), s["missing"], s["off"], s["maxDev"] or 0, s["ghost"], s["overFrames"][:6], s.get("tintFrames",[])[:6], s["missingFrames"][:6]))
')"
  fi
  if [[ "$n" != *noheader* ]]; then
    echo "$lane/$n probe1 $(bash $FC/probe1.sh "$d" 2>&1)"
  fi
done
