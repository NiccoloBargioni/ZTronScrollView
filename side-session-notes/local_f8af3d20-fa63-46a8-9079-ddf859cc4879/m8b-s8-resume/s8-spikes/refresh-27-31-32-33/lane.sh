#!/bin/bash
# usage: lane.sh <label> <udid> <dd> <outroot> <scenario>...   (seam lock, then the machine-wide UI lock; released on exit)
S=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8
W=$S/refresh-27-31-32-33/wt
label=$1; udid=$2; dd=$3; out=$4; shift 4
mkdir -p "$out"
SL=$S/seam.lock
UL="$(git -C /Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6 rev-parse --git-common-dir)/ztron-ui-lane.lock"
held=()
release() { for l in "${held[@]}"; do rm -rf "$l"; done; }
trap release EXIT INT TERM
until mkdir "$SL" 2>/dev/null; do sleep 75; done; held+=("$SL")
printf 'refresh-27-31-32-33 (M8b-s8 designer)\nlane %s\nstart %s\npid %s\n' "$label" "$(date '+%F %T')" "$$" > "$SL/owner"
until mkdir "$UL" 2>/dev/null; do sleep 75; done; held+=("$UL")
printf 'refresh-27-31-32-33 (M8b-s8 designer, session d65ceda0)\nlane %s\nstart %s\npid %s\ndd %s\n' "$label" "$(date '+%F %T')" "$$" "$dd" > "$UL/owner"
echo "$(date '+%H:%M:%S') refresh-27-31-32-33: lane $label took the locks (load $(uptime | sed 's/.*averages: //'))" >> $S/PROGRESS.md
for sc in "$@"; do
  t0=$(date '+%Y-%m-%d %H:%M:%S')
  echo "=== $sc  start $t0  load $(uptime | sed 's/.*averages: //')"
  ZS_SEAM_DD="$dd" "$W/scripts/seam/mybaseline.sh" "$udid" "$out" "$sc"
  if [[ "$sc" == *spikelog* ]]; then
    xcrun simctl spawn "$udid" log show --start "$t0" --predicate 'eventMessage CONTAINS "ZSPK"' --style compact > "$out/$sc/zspk.log" 2>&1
    echo "log lines: $(wc -l < "$out/$sc/zspk.log")"
  fi
  echo "=== $sc  end $(date '+%H:%M:%S')  load $(uptime | sed 's/.*averages: //')"
done
echo "$(date '+%H:%M:%S') refresh-27-31-32-33: lane $label done, locks released" >> $S/PROGRESS.md
