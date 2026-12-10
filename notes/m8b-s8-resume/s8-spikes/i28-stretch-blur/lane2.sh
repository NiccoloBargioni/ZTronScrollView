#!/bin/bash
# i28 seam-lab lane: lane.sh <label> <udid> <forced 0|1> <scenario...>
# Takes the session's seam lock, then the machine-wide UI lock; releases both on exit (trap), never between scenarios.
S8=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8
D=$S8/i28-stretch-blur
W=$D/wt
label="$1"; udid="$2"; forced="$3"; shift 3
sc=()
for x in "$@"; do if [ "$forced" = 1 ]; then sc+=("$x-forced"); else sc+=("$x"); fi; done
LS=$S8/seam.lock
LU="$(git -C /Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6 rev-parse --git-common-dir)/ztron-ui-lane.lock"
cleanup() { if [ -n "$LU_HELD$LS_HELD" ]; then rm -rf "$LU_HELD" "$LS_HELD"; echo "[i28-stretch-blur] $(date '+%F %T') lane $label released the locks" >> $S8/PROGRESS.md; fi; }
LS_HELD=""; LU_HELD=""
trap cleanup EXIT; trap 'exit 130' INT TERM
until mkdir "$LS" 2>/dev/null; do sleep 75; done
LS_HELD="$LS"
printf 'i28-stretch-blur (M8b-s8 designer, session d65ceda0)\nlane %s\nstart %s\npid %s\n' "$label" "$(date '+%F %T')" "$$" > "$LS/owner"
until mkdir "$LU" 2>/dev/null; do sleep 75; done
LU_HELD="$LU"
printf 'i28-stretch-blur (M8b-s8 designer, session d65ceda0)\nlane %s\nstart %s\npid %s\ndd %s\n' "$label" "$(date '+%F %T')" "$$" "$D/udd" > "$LU/owner"
echo "[i28-stretch-blur] $(date '+%F %T') lane $label took the seam + UI locks (load: $(uptime | sed 's/.*averages: //'))" >> $S8/PROGRESS.md
out=$D/seam/$label; mkdir -p "$out"
for s in "${sc[@]}"; do
  echo "$s $(date +%T) load $(uptime | sed 's/.*averages: //')" >> "$out/loads.txt"
  ZS_SEAM_DD=$D/udd "$W/scripts/seam/baseline.sh" "$udid" "$out" "$s" < /dev/null
done
echo "LANE DONE $label $(date +%T)"
