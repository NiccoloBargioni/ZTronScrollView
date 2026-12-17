#!/bin/bash
# G spike lanes (PICKER-default-on.md §5 G): usage chain-g.sh <commit> [pulse frames]
# Default lane with the DEBUG knob -ZTronGatePulse: (a) UIKitControlsUITests (the wheel rows with the modifier off: does the pick
# survive? the strict requiredFix turns a fixed pick into an "unexpected pass" failure, which is the signal), (b) PanUITests and
# ButtonDragUITests (a drag that starts on a Button must still not fire it). 17.5 / 18.5 / 26.5 / 27.0, one UI lane at a time
# (uilane.sh's lock), from a detached worktree so the session's worktree stays free.
S=/private/tmp/claude-501/s/817649778206/scratchpad/p4
R=/Users/admin/Documents/ZTronScrollView
C=$1; FR=${2:-}
P=$S/logs/chain-g.progress; : > "$P"
id() { grep "^$1 " "$S/devices-ui.txt" | cut -d' ' -f2; }
[ -d "$S/wt-g" ] && git -C "$R" worktree remove --force "$S/wt-g" >> "$P" 2>&1
git -C "$R" worktree add --detach "$S/wt-g" "$C" >> "$P" 2>&1 || { echo "wt-g failed" >> "$P"; exit 1; }
export TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronGatePulse${FR:+ $FR}"
echo "extra args: $TEST_RUNNER_ZS_EXTRA_ARGS" >> "$P"
for os in 185 27 265 175; do
  "$S/uilane.sh" "$S/wt-g" "ga-$os" "$(id $os)" "$S/dd-g" -only-testing:ZTronScrollViewDemoUITests/UIKitControlsUITests
  echo "ga-$os done $(date '+%T')" >> "$P"
  "$S/uilane.sh" "$S/wt-g" "gb-$os" "$(id $os)" "$S/dd-g" -only-testing:ZTronScrollViewDemoUITests/PanUITests \
    -only-testing:ZTronScrollViewDemoUITests/ButtonDragUITests
  echo "gb-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
