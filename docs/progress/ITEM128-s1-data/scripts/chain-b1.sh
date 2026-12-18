#!/bin/bash
# ITEM128-s1 build check 1: the library route (worktree R), 27.0 and 17.5.
S=/private/tmp/claude-501/s/412111794035/scratchpad; R=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/distracted-hofstadter-30bf67
P=$S/logs/chain-b1.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests/UIKitControlsUITests
SL=(-only-testing:$U/testWheelsPlainSlider -only-testing:$U/testWheelsNestedSlider -only-testing:$U/testWheelsPagerSlider -only-testing:$U/testWheelsPagerSliderAbsorbing -only-testing:$U/testWheelsPlainSliderAbsorbing -only-testing:$U/testWheelsNestedSliderAbsorbing)
for os in 27 175; do
  "$S/uilane.sh" "$R" "b1d-$os" "$(id $os)" "$S/dd-r" -only-testing:$U; echo "b1d-$os done $(date '+%T')" >> "$P"
  "$S/uilane.sh" "$R" "b1n-$os" "$(id $os)" "$S/dd-r" --native "${SL[@]}"; echo "b1n-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
