#!/bin/bash
# The 100 % UIKit coverage gate (scripts/coverage-uikit.sh --run) at S1's commit, from wt-s1, under the machine-wide UI lock
# (its UI runs use a simulator): 27.0 UI clone, plus the forced UIKitObserverUITests run on the 17.5 UI clone.
S=/private/tmp/claude-501/s/817649778206/scratchpad/p4
L=/Users/admin/Documents/ZTronScrollView/.git/ztron-ui-lane.lock
id() { grep "^$1 " "$S/devices-ui.txt" | cut -d' ' -f2; }
until [ -d "$S/wt-s1/Sources" ]; do sleep 10; done
until mkdir "$L" 2>/dev/null; do sleep 30; done
trap 'rm -rf "$L"' EXIT
printf 'session PICKER-s4 (wheel picker fixes, items 37-39)\nlane coverage-uikit\nstart %s\npid %s\n' "$(date '+%F %T')" "$$" > "$L/owner"
for u in "$(id 27)" "$(id 175)"; do xcrun simctl boot "$u" 2>/dev/null; xcrun simctl bootstatus "$u" -b >/dev/null 2>&1; done
cd "$S/wt-s1" && scripts/coverage-uikit.sh --run --dest "platform=iOS Simulator,id=$(id 27)" \
  --also-dest "platform=iOS Simulator,id=$(id 175)" --out "$S/cov-s1" > "$S/logs/cov-s1.log" 2>&1
echo "exit=$?" >> "$S/logs/cov-s1.log"
for u in "$(id 27)" "$(id 175)"; do xcrun simctl shutdown "$u" 2>/dev/null; done
