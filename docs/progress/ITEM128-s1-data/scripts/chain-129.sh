#!/bin/bash
# ITEM129 diag: testWheelsPlainSlider with the slider event probe; variants: ZTron plain, a plain stack under an ancestor
# DragGesture, native, native under an ancestor DragGesture; 26.5 and 27.0 first, then 17.5 / 18.5.
S=/private/tmp/claude-501/s/412111794035/scratchpad
P=$S/logs/chain-129.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests/UIKitControlsUITests
T=(-only-testing:$U/testWheelsPlainSlider -only-testing:$U/testWheelsPagerSlider)
for os in 27 265 175 185; do
  TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronSliderProbe" "$S/uilane.sh" "$S/wt-diag" "e1-$os" "$(id $os)" "$S/dd-diag" "${T[@]}"; echo "e1-$os done $(date '+%T')" >> "$P"
  TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronSliderProbe -ZTronDiagVariant gesture" "$S/uilane.sh" "$S/wt-diag" "e2-$os" "$(id $os)" "$S/dd-diag" -only-testing:$U/testWheelsPlainSlider; echo "e2-$os done $(date '+%T')" >> "$P"
  TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronSliderProbe" "$S/uilane.sh" "$S/wt-diag" "e3-$os" "$(id $os)" "$S/dd-diag" --native "${T[@]}"; echo "e3-$os done $(date '+%T')" >> "$P"
  TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronSliderProbe -ZTronDiagVariant nativeGesture" "$S/uilane.sh" "$S/wt-diag" "e4-$os" "$(id $os)" "$S/dd-diag" --native -only-testing:$U/testWheelsPlainSlider; echo "e4-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
