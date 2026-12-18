#!/bin/bash
# usage: covlane.sh <name>   the UIKit coverage gate (scripts/coverage-uikit.sh --run) on the 27.0 clone, also-dest 17.5, under the lock.
S=/private/tmp/claude-501/s/412111794035/scratchpad; R=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/distracted-hofstadter-30bf67; name=$1
L=/Users/admin/Documents/ZTronScrollView/.git/ztron-ui-lane.lock
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
until mkdir "$L" 2>/dev/null; do sleep 30; done
trap 'rm -rf "$L"' EXIT
printf 'session ITEM128-s1 (item 128, pager slider)\nlane coverage-uikit %s\nstart %s\npid %s\n' "$name" "$(date '+%F %T')" "$$" > "$L/owner"
for u in "$(id 27)" "$(id 175)"; do xcrun simctl boot "$u" 2>/dev/null; xcrun simctl bootstatus "$u" -b >/dev/null 2>&1; done
cd "$R" && scripts/coverage-uikit.sh --run --dest "platform=iOS Simulator,id=$(id 27)" --also-dest "platform=iOS Simulator,id=$(id 175)" --out "$S/cov-$name" > "$S/logs/cov-$name.log" 2>&1
echo "exit=$?" >> "$S/logs/cov-$name.log"
for u in "$(id 27)" "$(id 175)"; do xcrun simctl shutdown "$u" 2>/dev/null; done
