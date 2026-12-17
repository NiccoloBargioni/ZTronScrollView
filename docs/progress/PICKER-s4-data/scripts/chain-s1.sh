#!/bin/bash
# S1 verification, UI part (PICKER-default-on.md §5 S1 + an S2 subset): usage chain-s1.sh <commit>
# From a detached worktree (wt-s1) so the session's worktree stays free. One UI lane at a time (uilane.sh's lock).
#  1. flip simulated: default build + DEBUG -ZTronPickerProbeDefault on (unset -> .onNoAnchor), 4 OSes   [S2: E2/E3 subset]
#  2. modifier on everywhere: --picker (DemoApp's ZTRON_DEMO_PICKERS_ABSORB -> .on), 4 OSes             [E0 again on S1]
#  3. default (unset -> off, D88 unchanged): 17.5 and 27.0
S=/private/tmp/claude-501/s/817649778206/scratchpad/p4
R=/Users/admin/Documents/ZTronScrollView
C=$1
P=$S/logs/chain-s1.progress; : > "$P"
id() { grep "^$1 " "$S/devices-ui.txt" | cut -d' ' -f2; }
[ -d "$S/wt-s1" ] && git -C "$R" worktree remove --force "$S/wt-s1" >> "$P" 2>&1
git -C "$R" worktree add --detach "$S/wt-s1" "$C" >> "$P" 2>&1 || { echo "wt-s1 failed" >> "$P"; exit 1; }
SU=()
for s in UIKitControls MixedTopology NestedPager Pager Pan ButtonDrag UIKitPan Header ControlClaim; do
  SU+=(-only-testing:ZTronScrollViewDemoUITests/${s}UITests)
done
export TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronPickerProbeDefault on"
for os in 27 185 265 175; do
  "$S/uilane.sh" "$S/wt-s1" "s1f-$os" "$(id $os)" "$S/dd-s1" "${SU[@]}"; echo "s1f-$os done $(date '+%T')" >> "$P"
done
unset TEST_RUNNER_ZS_EXTRA_ARGS
for os in 27 185 265 175; do
  "$S/uilane.sh" "$S/wt-s1" "s1p-$os" "$(id $os)" "$S/dd-s1p" --picker "${SU[@]}"; echo "s1p-$os done $(date '+%T')" >> "$P"
done
for os in 27 175; do
  "$S/uilane.sh" "$S/wt-s1" "s1d-$os" "$(id $os)" "$S/dd-s1" "${SU[@]}"; echo "s1d-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
