#!/bin/bash
# ITEM130 gate (worktree wt-g = the commit): UIKitControlsUITests in the --picker, --forced and --uikit lanes on 4 OSes; the nine
# suites in the default lane on 4 OSes (UIKitControls included); then the UIKit coverage gate.
S=/private/tmp/claude-501/s/412111794035/scratchpad; R=$S/wt-g
P=$S/logs/chain-g.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests
CTL=(-only-testing:$U/UIKitControlsUITests)
NINE=(); for s in UIKitControls MixedTopology NestedPager Pager Pan ButtonDrag UIKitPan Header ControlClaim; do NINE+=(-only-testing:$U/${s}UITests); done
lane() { "$S/uilane.sh" "$R" "$@"; echo "$1 done $(date '+%T')" >> "$P"; }
for os in 27 175 185 265; do
  lane "gd-nine-$os" "$(id $os)" "$S/dd-g" "${NINE[@]}"
done
for os in 27 175 185 265; do
  lane "gp-ctl-$os" "$(id $os)" "$S/dd-gp" --picker "${CTL[@]}"
  lane "gf-ctl-$os" "$(id $os)" "$S/dd-g" --forced "${CTL[@]}"
  lane "gk-ctl-$os" "$(id $os)" "$S/dd-g" --uikit "${CTL[@]}"
done
"$S/covlane.sh" g1; echo "cov-g1 done $(date '+%T') $(tail -1 $S/logs/cov-g1.log)" >> "$P"
echo ALLDONE >> "$P"
