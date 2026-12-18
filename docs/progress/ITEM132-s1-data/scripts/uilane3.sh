#!/bin/bash
# usage: uilane3.sh <worktree> <name> <udid> <derivedData> [--native|...] [xcodebuild args...]
# As uilane2.sh, but the lock is taken by getlock.py (2 ms polls); the chain pauses 60 s after each of its lanes so the other
# session's poll gets the next turn: one lane each, never two at once.
W=$1; name=$2; id=$3; dd=$4; shift 4
D=/private/tmp/claude-501/s/856592541423/scratchpad
L=/Users/admin/Documents/ZTronScrollView/.git/ztron-ui-lane.lock
python3 "$D/scripts/getlock.py" "$L" || exit 1
trap 'rm -rf "$L"' EXIT
printf 'session ITEM132-s1 (item 132, diagonal drag offsets)\nlane %s\nstart %s\npid %s\n' "$name" "$(date '+%F %T')" "$$" > "$L/owner"
xcrun simctl boot "$id" 2>/dev/null; xcrun simctl bootstatus "$id" -b >/dev/null 2>&1
cd "$W" && scripts/test-demo-ui.sh "platform=iOS Simulator,id=$id" "$@" -derivedDataPath "$dd" -collect-test-diagnostics never > "$D/logs/ui-$name.log" 2>&1
echo "exit=$?" >> "$D/logs/ui-$name.log"
xcrun simctl shutdown "$id" 2>/dev/null
