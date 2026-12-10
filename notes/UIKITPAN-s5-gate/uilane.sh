#!/bin/bash
# usage: uilane.sh <worktree> <name> <udid> [--forced|--uikit|--native] [xcodebuild args...]   one demo UI run under the lock
D="$(dirname "$0")"; W=$1; name=$2; id=$3; shift 3
L=/Users/admin/Documents/ZTronScrollView/.git/ztron-ui-lane.lock
until mkdir "$L" 2>/dev/null; do sleep 60; done
trap 'rm -rf "$L"' EXIT
printf 'session UIKITPAN-s5 (item 47 option B)\nlane %s\nstart %s\npid %s\n' "$name" "$(date '+%F %T')" "$$" > "$L/owner"
xcrun simctl boot "$id" 2>/dev/null; xcrun simctl bootstatus "$id" -b >/dev/null 2>&1
t0=$(date '+%Y-%m-%d %H:%M:%S')
cd "$W" && scripts/test-demo-ui.sh "platform=iOS Simulator,id=$id" "$@" -collect-test-diagnostics never > "$D/ui-$name.log" 2>&1
echo "exit=$?" >> "$D/ui-$name.log"
xcrun simctl spawn "$id" log show --start "$t0" --predicate 'eventMessage CONTAINS "ZTRONCLAIM"' --style compact > "$D/claimlog-$name.txt" 2>&1
xcrun simctl shutdown "$id" 2>/dev/null
