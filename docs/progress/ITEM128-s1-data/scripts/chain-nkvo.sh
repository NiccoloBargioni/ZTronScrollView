#!/bin/bash
# ITEM128 diag: native pager x from UIKit KVO during the slider drag, 4 OSes.
S=/private/tmp/claude-501/s/412111794035/scratchpad
P=$S/logs/chain-nkvo.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests/UIKitControlsUITests
T=(-only-testing:$U/testWheelsPagerSlider -only-testing:$U/testWheelsPagerSliderAbsorbing -only-testing:$U/testWheelsPagerFillerSwipePages)
for os in 27 175 185 265; do
  "$S/uilane.sh" "$S/wt-diag" "nk-$os" "$(id $os)" "$S/dd-diag" --native "${T[@]}"; echo "nk-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
