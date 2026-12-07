#!/bin/bash
# usage: unit.sh <label> <udid> <dd> [extra test args]   (d75-short-content; unit lock, own sim, own dd)
S8=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8
D=$S8/d75-short-content; W=$D/wt
label=$1; udid=$2; dd=$3; shift 3
mkdir -p "$D/logs/$label"
L=$S8/unit.lock
until mkdir "$L" 2>/dev/null; do sleep 75; done
trap 'rm -rf "$L"' EXIT INT TERM
printf 'd75-short-content (M8b-s8 designer)\nlane %s\nstart %s\npid %s\ndd %s\n' "$label" "$(date '+%F %T')" "$$" "$dd" > "$L/owner"
echo "[d75] $(date '+%F %H:%M:%S') unit $label took the unit lock (load $(uptime | sed 's/.*averages: //'))" >> "$S8/PROGRESS.md"
out="$D/logs/$label.out"
ZS_DEST="platform=iOS Simulator,id=$udid" TMPDIR="$D/logs/$label/" "$W/scripts/test.sh" -derivedDataPath "$dd" "$@" > "$out" 2>&1
rc=$?
full=$(grep -o 'full log: .*' "$out" | tail -1 | sed 's/full log: //')
[ -f "$full" ] && cp "$full" "$D/logs/$label.full.log"
echo "[d75] $(date '+%F %H:%M:%S') unit $label done rc=$rc (load $(uptime | sed 's/.*averages: //'))" >> "$S8/PROGRESS.md"
exit $rc
