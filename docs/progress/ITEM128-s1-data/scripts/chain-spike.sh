#!/bin/bash
# ITEM128 demo spike (-ZTronSliderSpike): the pager rows with the drag trace, ZTron default lane, 4 OSes.
S=/private/tmp/claude-501/s/412111794035/scratchpad
P=$S/logs/chain-spike.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests/UIKitControlsUITests
T=(-only-testing:$U/testWheelsPagerSlider -only-testing:$U/testWheelsPagerSliderAbsorbing
   -only-testing:$U/testWheelsPagerFillerSwipePages -only-testing:$U/testWheelsPagerHorizontalSwipeOnTheWheelMeasure
   -only-testing:$U/testWheelsPagerPicker -only-testing:$U/testWheelsPagerDatePicker -only-testing:$U/testWheelsPlainSlider)
export TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronSliderSpike"
for os in 27 175 185 265; do
  "$S/uilane.sh" "$S/wt-diag" "sp-$os" "$(id $os)" "$S/dd-diag" "${T[@]}"; echo "sp-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
