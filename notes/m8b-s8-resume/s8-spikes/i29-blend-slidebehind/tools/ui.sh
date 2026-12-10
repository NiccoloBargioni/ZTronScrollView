#!/bin/bash
# usage: ui.sh <label> <udid> [--forced] <xcodebuild args...>  (seam lock, then the machine-wide UI lock; derived data dd)
label="$1"; udid="$2"; shift 2
S=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8
I=$S/i29-blend-slidebehind
SL=$S/seam.lock
UL="$(git -C /Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6 rev-parse --git-common-dir)/ztron-ui-lane.lock"
log=$I/$label.log
echo "$(date '+%H:%M:%S') waiting for locks (load $(uptime | sed 's/.*averages: //'))" > $log
until mkdir "$SL" 2>/dev/null; do sleep 75; done
held_ui=0
cleanup() { [ $held_ui = 1 ] && rm -rf "$UL"; rm -rf "$SL"; }
trap cleanup EXIT
trap 'cleanup; exit 130' INT TERM
printf 'i29-blend-slidebehind (M8b-s8 designer)\nlane %s\nstart %s\npid %s\n' "$label" "$(date '+%F %T')" "$$" > "$SL/owner"
until mkdir "$UL" 2>/dev/null; do sleep 75; done
held_ui=1
printf 'i29-blend-slidebehind (M8b-s8 designer, session d65ceda0)\nlane %s (UI tests)\nstart %s\npid %s\ndd %s\n' "$label" "$(date '+%F %T')" "$$" "$I/dd" > "$UL/owner"
echo "$(date '+%H:%M') i29: UI run $label took the seam + UI locks (load $(uptime | sed 's/.*averages: //'))" >> $S/PROGRESS.md
"$I/wt/scripts/test-demo-ui.sh" "id=$udid" "$@" -derivedDataPath "$I/dd" < /dev/null >> $log 2>&1
echo "rc=$? $(date '+%H:%M:%S') (load $(uptime | sed 's/.*averages: //'))" >> $log
echo "$(date '+%H:%M') i29: UI run $label done, locks released" >> $S/PROGRESS.md
