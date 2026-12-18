#!/bin/bash
# ITEM128 / ITEM129 spike v2 (-ZTronSliderSpike -ZTronSliderProbe), ZTron default lane, 4 OSes (26+ first).
S=/private/tmp/claude-501/s/412111794035/scratchpad
P=$S/logs/chain-sp2.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests/UIKitControlsUITests
T=(-only-testing:$U/testWheelsPlainSlider -only-testing:$U/testWheelsNestedSlider
   -only-testing:$U/testWheelsPagerSlider -only-testing:$U/testWheelsPagerSliderAbsorbing
   -only-testing:$U/testWheelsPagerFillerSwipePages -only-testing:$U/testWheelsPagerHorizontalSwipeOnTheWheelMeasure
   -only-testing:$U/testWheelsPagerPicker -only-testing:$U/testWheelsPagerDatePicker
   -only-testing:$U/testWheelsPlainPicker -only-testing:$U/testWheelsPlainDatePicker)
export TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronSliderSpike -ZTronSliderProbe"
for os in 27 265 175 185; do
  "$S/uilane.sh" "$S/wt-sp2" "v2-$os" "$(id $os)" "$S/dd-sp2" "${T[@]}"; echo "v2-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
