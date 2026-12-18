#!/bin/bash
# usage: uilane.sh <worktree> <name> <udid> <derivedData> [--forced|--uikit|--native|--picker ...] [xcodebuild args...]
# One demo UI run under the machine-wide lock (user rule 2026-11-01). Extra launch args: export TEST_RUNNER_ZS_EXTRA_ARGS first.
W=$1; name=$2; id=$3; dd=$4; shift 4
D=/private/tmp/claude-501/s/640982767942/scratchpad
L=/Users/admin/Documents/ZTronScrollView/.git/ztron-ui-lane.lock
until mkdir "$L" 2>/dev/null; do sleep 30; done
trap 'rm -rf "$L"' EXIT
printf 'session ITEM131-s1 (item 131, pager diagonals; worktree hungry-rosalind-94fcbd)\nlane %s\nstart %s\npid %s\n' "$name" "$(date '+%F %T')" "$$" > "$L/owner"
xcrun simctl boot "$id" 2>/dev/null; xcrun simctl bootstatus "$id" -b >/dev/null 2>&1
cd "$W" && scripts/test-demo-ui.sh "platform=iOS Simulator,id=$id" "$@" -derivedDataPath "$dd" -collect-test-diagnostics never > "$D/logs/ui-$name.log" 2>&1
echo "exit=$?" >> "$D/logs/ui-$name.log"
xcrun simctl shutdown "$id" 2>/dev/null
