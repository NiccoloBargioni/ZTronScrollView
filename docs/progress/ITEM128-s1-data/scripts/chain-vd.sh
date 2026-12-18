#!/bin/bash
# ITEM128/129 diag: vertical drag from the slider, native / ZTron today / spike v4, 4 OSes.
S=/private/tmp/claude-501/s/412111794035/scratchpad
P=$S/logs/chain-vd.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests/UIKitControlsUITests
T=(-only-testing:$U/testDiagSliderVerticalPlain -only-testing:$U/testDiagSliderVerticalPager)
for os in 27 265 175 185; do
  TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronSliderProbe" "$S/uilane.sh" "$S/wt-sp2" "vdN-$os" "$(id $os)" "$S/dd-sp2" --native "${T[@]}"; echo "vdN-$os done" >> "$P"
  TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronSliderProbe" "$S/uilane.sh" "$S/wt-sp2" "vdZ-$os" "$(id $os)" "$S/dd-sp2" "${T[@]}"; echo "vdZ-$os done" >> "$P"
  TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronSliderSpike -ZTronSliderProbe" "$S/uilane.sh" "$S/wt-sp2" "vdS-$os" "$(id $os)" "$S/dd-sp2" "${T[@]}"; echo "vdS-$os done" >> "$P"
done
echo ALLDONE >> "$P"
