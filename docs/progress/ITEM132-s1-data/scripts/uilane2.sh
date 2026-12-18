#!/bin/bash
# usage: uilane2.sh <worktree> <name> <udid> <derivedData> [--native|...] [xcodebuild args...]
# As uilane.sh (one demo UI run under the machine-wide lock, on a private clone), but it polls the lock every 0.2 s so it can take
# a turn between another session's back-to-back lanes; the chain pauses 60 s after each of its own lanes so the other session's
# 30 s poll gets the next turn (alternation, never two lanes at once).
W=$1; name=$2; id=$3; dd=$4; shift 4
D=/private/tmp/claude-501/s/856592541423/scratchpad
L=/Users/admin/Documents/ZTronScrollView/.git/ztron-ui-lane.lock
until mkdir "$L" 2>/dev/null; do sleep 0.2; done
trap 'rm -rf "$L"' EXIT
printf 'session ITEM132-s1 (item 132, diagonal drag offsets)\nlane %s\nstart %s\npid %s\n' "$name" "$(date '+%F %T')" "$$" > "$L/owner"
xcrun simctl boot "$id" 2>/dev/null; xcrun simctl bootstatus "$id" -b >/dev/null 2>&1
cd "$W" && scripts/test-demo-ui.sh "platform=iOS Simulator,id=$id" "$@" -derivedDataPath "$dd" -collect-test-diagnostics never > "$D/logs/ui-$name.log" 2>&1
echo "exit=$?" >> "$D/logs/ui-$name.log"
xcrun simctl shutdown "$id" 2>/dev/null
