#!/bin/bash
# Final verification at the fix round's head (usage: chain-s2.sh <commit>), from a detached worktree wt-s2.
# UI lanes one at a time under the machine-wide lock (uilane.sh); the coverage gate takes the same lock itself.
#  0. coverage gate: scripts/coverage-uikit.sh --run (unit suites + UIKitObserverUITests preferred / forced, 27.0; forced on 17.5)
#  1. flip simulated (-ZTronPickerProbeDefault on): the suites on UIKitControlsScreen (now honours the knob), 4 OSes
#  2. modifier on (--picker): the nine suites, 4 OSes; SheetUITests on 17.5 and 18.5 (sheet views now take the root's .on)
#  3. default (unset -> off, D88): the nine suites on 27.0 and 17.5
S=/private/tmp/claude-501/s/817649778206/scratchpad/p4
R=/Users/admin/Documents/ZTronScrollView
L=$R/.git/ztron-ui-lane.lock
C=$1
P=$S/logs/chain-s2.progress; : > "$P"
id() { grep "^$1 " "$S/devices-ui.txt" | cut -d' ' -f2; }
[ -d "$S/wt-s2" ] && git -C "$R" worktree remove --force "$S/wt-s2" >> "$P" 2>&1
git -C "$R" worktree add --detach "$S/wt-s2" "$C" >> "$P" 2>&1 || { echo "wt-s2 failed" >> "$P"; exit 1; }
only() { local out=(); for s in "$@"; do out+=(-only-testing:ZTronScrollViewDemoUITests/${s}UITests); done; echo "${out[@]}"; }
NINE=(UIKitControls MixedTopology NestedPager Pager Pan ButtonDrag UIKitPan Header ControlClaim)
CTL=(UIKitControls UIKitPan ControlClaim)

# 0. coverage gate (holds the lock for its unit + UI runs)
until mkdir "$L" 2>/dev/null; do sleep 20; done
printf 'session PICKER-s4 (wheel picker fixes, items 37-39)\nlane coverage-uikit\nstart %s\npid %s\n' "$(date '+%F %T')" "$$" > "$L/owner"
for u in "$(id 27)" "$(id 175)"; do xcrun simctl boot "$u" 2>/dev/null; xcrun simctl bootstatus "$u" -b >/dev/null 2>&1; done
(cd "$S/wt-s2" && scripts/coverage-uikit.sh --run --dest "platform=iOS Simulator,id=$(id 27)" \
   --also-dest "platform=iOS Simulator,id=$(id 175)" --out "$S/cov-s2" > "$S/logs/cov-s2.log" 2>&1; echo "exit=$?" >> "$S/logs/cov-s2.log")
for u in "$(id 27)" "$(id 175)"; do xcrun simctl shutdown "$u" 2>/dev/null; done
rm -rf "$L"
echo "cov done $(date '+%T')" >> "$P"

export TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronPickerProbeDefault on"
for os in 27 185 265 175; do
  "$S/uilane.sh" "$S/wt-s2" "s2f-$os" "$(id $os)" "$S/dd-s2" $(only "${CTL[@]}"); echo "s2f-$os done $(date '+%T')" >> "$P"
done
unset TEST_RUNNER_ZS_EXTRA_ARGS
for os in 27 185 265 175; do
  "$S/uilane.sh" "$S/wt-s2" "s2p-$os" "$(id $os)" "$S/dd-s2p" --picker $(only "${NINE[@]}"); echo "s2p-$os done $(date '+%T')" >> "$P"
done
for os in 175 185; do
  "$S/uilane.sh" "$S/wt-s2" "s2ps-$os" "$(id $os)" "$S/dd-s2p" --picker $(only Sheet); echo "s2ps-$os done $(date '+%T')" >> "$P"
done
for os in 27 175; do
  "$S/uilane.sh" "$S/wt-s2" "s2d-$os" "$(id $os)" "$S/dd-s2" $(only "${NINE[@]}"); echo "s2d-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
