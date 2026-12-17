#!/bin/bash
# S0 fix round 2 (7a0f1fc): the pager slider rows' per-OS native oracle, native and default lanes on 4 OSes.
S=/private/tmp/claude-501/s/817649778206/scratchpad/p4
P=$S/logs/chain-s0fix.progress; : > "$P"
id() { grep "^$1 " "$S/devices-ui.txt" | cut -d' ' -f2; }
T=(-only-testing:ZTronScrollViewDemoUITests/UIKitControlsUITests/testWheelsPagerSlider
   -only-testing:ZTronScrollViewDemoUITests/UIKitControlsUITests/testWheelsPagerSliderAbsorbing
   -only-testing:ZTronScrollViewDemoUITests/UIKitControlsUITests/testWheelsPlainSlider)
for os in 175 185 265 27; do
  "$S/uilane.sh" "$S/wt-s0fix" "s0fn-$os" "$(id $os)" "$S/dd-s0fix" --native "${T[@]}"; echo "s0fn-$os done $(date '+%T')" >> "$P"
  "$S/uilane.sh" "$S/wt-s0fix" "s0fd-$os" "$(id $os)" "$S/dd-s0fix" "${T[@]}"; echo "s0fd-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
