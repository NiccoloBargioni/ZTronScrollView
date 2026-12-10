#!/bin/bash
# usage: lane.sh <label> <udid> <spec-file>   spec lines: <name> <test> [--forced] <launch args...>
# Takes the session seam lock, then the machine-wide UI lock; runs each scenario through scripts/seam/measure.sh.
label="$1"; udid="$2"; spec="$3"
W=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/i29-blend-slidebehind/wt
SL=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/seam.lock
UL="$(git -C /Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6 rev-parse --git-common-dir)/ztron-ui-lane.lock"
log=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/i29-blend-slidebehind/seam/$label.log
echo "$(date '+%H:%M:%S') waiting for locks (load $(uptime | sed 's/.*averages: //'))" >> $log
until mkdir "$SL" 2>/dev/null; do sleep 75; done
held_ui=0
cleanup() { [ $held_ui = 1 ] && rm -rf "$UL"; rm -rf "$SL"; }
trap cleanup EXIT
trap 'cleanup; exit 130' INT TERM
printf 'i29-blend-slidebehind (M8b-s8 designer)\nlane %s\nstart %s\npid %s\n' "$label" "$(date '+%F %T')" "$$" > "$SL/owner"
until mkdir "$UL" 2>/dev/null; do sleep 75; done
held_ui=1
printf 'i29-blend-slidebehind (M8b-s8 designer, session d65ceda0)\nlane %s\nstart %s\npid %s\ndd %s\n' "$label" "$(date '+%F %T')" "$$" "/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/i29-blend-slidebehind/dd" > "$UL/owner"
echo "$(date '+%H:%M') i29: lane $label took the seam + UI locks (load $(uptime | sed 's/.*averages: //'))" >> /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/PROGRESS.md
while read -r name test rest <&3; do
  [ -z "$name" ] && continue
  case "$name" in \#*) continue ;; esac
  echo "$(date '+%H:%M:%S') === $name (load $(uptime | sed 's/.*averages: //'))" >> $log
  ZS_SEAM_DD=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/i29-blend-slidebehind/dd "$W/scripts/seam/measure.sh" "$udid" "$test" "/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/i29-blend-slidebehind/seam/$label/$name" -- $rest < /dev/null 2>&1 | grep -E '^\{|^segment|Executed|TEST (SUCCEEDED|FAILED)|hung|warning: the test' >> $log
  echo "$(date '+%H:%M:%S') done $name (load $(uptime | sed 's/.*averages: //'))" >> $log
done 3< "$spec"
echo "$(date '+%H:%M') i29: lane $label done, locks released" >> /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/PROGRESS.md
echo "LANE DONE" >> $log
