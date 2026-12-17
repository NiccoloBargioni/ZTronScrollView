#!/bin/bash
# ITEM128 diag: the slider rows with the drag trace, native and default, 4 OSes (27.0 first).
S=/private/tmp/claude-501/s/412111794035/scratchpad
P=$S/logs/chain-diag.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
T=(-only-testing:ZTronScrollViewDemoUITests/UIKitControlsUITests/testWheelsPagerSlider
   -only-testing:ZTronScrollViewDemoUITests/UIKitControlsUITests/testWheelsPagerSliderAbsorbing
   -only-testing:ZTronScrollViewDemoUITests/UIKitControlsUITests/testWheelsPlainSlider
   -only-testing:ZTronScrollViewDemoUITests/UIKitControlsUITests/testWheelsNestedSlider)
for os in 27 175 185 265; do
  "$S/uilane.sh" "$S/wt-diag" "dg-d-$os" "$(id $os)" "$S/dd-diag" "${T[@]}"; echo "dg-d-$os done $(date '+%T')" >> "$P"
  "$S/uilane.sh" "$S/wt-diag" "dg-n-$os" "$(id $os)" "$S/dd-diag" --native "${T[@]}"; echo "dg-n-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
