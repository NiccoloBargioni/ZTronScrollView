#!/bin/bash
# ITEM128-s1 gate chain 1 (worktree R): UIKitControls default 26.5 / 18.5 and native slider rows there; --picker, --forced,
# --uikit UIKitControls on 4 OSes; then the nine suites, default lane, 4 OSes.
S=/private/tmp/claude-501/s/412111794035/scratchpad; R=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/distracted-hofstadter-30bf67
P=$S/logs/chain-g1.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests
CTL=(-only-testing:$U/UIKitControlsUITests)
SL=(-only-testing:$U/UIKitControlsUITests/testWheelsPlainSlider -only-testing:$U/UIKitControlsUITests/testWheelsNestedSlider -only-testing:$U/UIKitControlsUITests/testWheelsPagerSlider -only-testing:$U/UIKitControlsUITests/testWheelsPagerSliderAbsorbing -only-testing:$U/UIKitControlsUITests/testWheelsPlainSliderAbsorbing -only-testing:$U/UIKitControlsUITests/testWheelsNestedSliderAbsorbing)
NINE=(); for s in UIKitControls MixedTopology NestedPager Pager Pan ButtonDrag UIKitPan Header ControlClaim; do NINE+=(-only-testing:$U/${s}UITests); done
lane() { "$S/uilane.sh" "$R" "$@"; echo "$1 done $(date '+%T')" >> "$P"; }
for os in 265 185; do
  lane "gd-ctl-$os" "$(id $os)" "$S/dd-r" "${CTL[@]}"
  lane "gn-sl-$os" "$(id $os)" "$S/dd-r" --native "${SL[@]}"
done
for os in 27 175 185 265; do
  lane "gp-ctl-$os" "$(id $os)" "$S/dd-rp" --picker "${CTL[@]}"
  lane "gf-ctl-$os" "$(id $os)" "$S/dd-r" --forced "${CTL[@]}"
  lane "gk-ctl-$os" "$(id $os)" "$S/dd-r" --uikit "${CTL[@]}"
done
for os in 27 175 185 265; do
  lane "gd-nine-$os" "$(id $os)" "$S/dd-r" "${NINE[@]}"
done
echo ALLDONE >> "$P"
