#!/bin/bash
# i15b lane: lane.sh <label> <udid> <dd> <src-worktree> <scenario...>
# Takes the session seam lock, then the machine-wide UI lock; releases both on exit (trap).
ME=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/i15b-15path-resize
S8="$(dirname "$ME")"
label="$1"; udid="$2"; dd="$3"; src="$4"; shift 4
out="$ME/seam/$label"; mkdir -p "$out"
SL="$S8/seam.lock"
UL="$(git -C /Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6 rev-parse --git-common-dir)/ztron-ui-lane.lock"
held_ul=0; held_sl=0
cleanup() { [ "$held_ul" = 1 ] && rm -rf "$UL"; [ "$held_sl" = 1 ] && rm -rf "$SL"; }
trap cleanup EXIT INT TERM
echo "LANE WAIT $(date '+%T') $label (seam lock)"
until mkdir "$SL" 2>/dev/null; do sleep 75; done
held_sl=1
printf 'i15b-15path-resize (M8b-s8 designer)\nlane %s\nstart %s\npid %s\n' "$label" "$(date '+%F %T')" "$$" > "$SL/owner"
echo "LANE WAIT $(date '+%T') $label (UI lock)"
until mkdir "$UL" 2>/dev/null; do sleep 75; done
held_ul=1
printf 'i15b-15path-resize (M8b-s8 designer, session d65ceda0)\nlane %s\nstart %s\npid %s\ndd %s\n' "$label" "$(date '+%F %T')" "$$" "$dd" > "$UL/owner"
echo "[i15b] $(date '+%F %T') lane $label took the seam + UI locks (load: $(uptime | sed 's/.*averages: //'))" >> "$S8/PROGRESS.md"
echo "LANE START $(date '+%T') $label load $(uptime | sed 's/.*averages: //')"
ZS_SEAM_DD="$dd" "$src/scripts/seam/baseline.sh" "$udid" "$out" "$@"
echo "LANE DONE $(date '+%T') $label load $(uptime | sed 's/.*averages: //')"
echo "[i15b] $(date '+%F %T') lane $label done, locks released" >> "$S8/PROGRESS.md"
