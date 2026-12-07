#!/bin/bash
# usage: step.sh <label> <kind unit|ui|uiforced|uionly|uiforcedonly|unitonly> <udid> <dd> [extra args]
S=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/fu/suites
W=${ZW:-/Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6}
label=$1; kind=$2; udid=$3; dd=$4; shift 4
mkdir -p "$S/logs/$label"
P="$S/../PROGRESS.md"
echo "[suites-c5f] $(date +%H:%M) $label ($kind @ $(basename "$W")) started; out $S/logs/$label.out" >> "$P"
case $kind in ui*)
  # one demo UI suite at a time on this Mac, across sessions (orchestrator rule, 2026-11-01)
  L="$(git -C "$W" rev-parse --git-common-dir)/ztron-ui-lane.lock"
  until mkdir "$L" 2>/dev/null; do sleep 75; done
  trap 'rm -rf "$L"' EXIT INT TERM
  printf 'session M8b-3 (local_48582b, suites agent)\nlane %s\nstart %s\npid %s\n' "$label" "$(date '+%F %T')" "$$" > "$L/owner"
  echo "[suites-c5f] $(date +%H:%M) $label took the UI lane lock" >> "$P" ;;
esac
dest="platform=iOS Simulator,id=$udid"
out="$S/logs/$label.out"
export TMPDIR="$S/logs/$label/"
case $kind in
  unit) ZS_DEST="$dest" "$W/scripts/test.sh" -derivedDataPath "$dd" -only-testing:ZTronScrollViewTests "$@" > "$out" 2>&1 ;;
  ui) "$W/scripts/test-demo-ui.sh" "$dest" -derivedDataPath "$dd" -skip-testing:ZTronScrollViewDemoUITests/SeamLabUITests "$@" > "$out" 2>&1 ;;
  uiforced) "$W/scripts/test-demo-ui.sh" "$dest" --forced -derivedDataPath "$dd" -skip-testing:ZTronScrollViewDemoUITests/SeamLabUITests "$@" > "$out" 2>&1 ;;
  uionly) "$W/scripts/test-demo-ui.sh" "$dest" -derivedDataPath "$dd" "$@" > "$out" 2>&1 ;;
  uiforcedonly) "$W/scripts/test-demo-ui.sh" "$dest" --forced -derivedDataPath "$dd" "$@" > "$out" 2>&1 ;;
  unitonly) ZS_DEST="$dest" "$W/scripts/test.sh" -derivedDataPath "$dd" "$@" > "$out" 2>&1 ;;
esac
rc=$?
ex=$(grep -E 'Executed [0-9]+ tests?|Test run with' "$out" | tail -2 | tr '\n' ' ')
full=$(grep -o 'full log: .*' "$out" | tail -1 | sed 's/full log: //')
[ -f "$full" ] && cp "$full" "$S/logs/$label.full.log"
echo "[suites-c5f] $(date +%H:%M) $label done rc=$rc $ex" >> "$P"
exit $rc
