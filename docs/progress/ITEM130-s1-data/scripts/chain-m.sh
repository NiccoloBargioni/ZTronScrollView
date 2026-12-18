#!/bin/bash
# ITEM130 measurement: the m130 rows, native and ZTron default (D118), with the slider probe, 4 OSes (27.0 first).
S=/private/tmp/claude-501/s/412111794035/scratchpad
P=$S/logs/chain-m.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests/UIKitControlsUITests
T=()
for topo in Plain Nested Pager; do for k in VThumb VTrack HTrack DiagV DiagH; do T+=(-only-testing:$U/testM130$topo$k); done; done
for os in 27 265 175 185; do
  TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronSliderProbe" "$S/uilane.sh" "$S/wt-m" "mN-$os" "$(id $os)" "$S/dd-m" --native "${T[@]}"; echo "mN-$os done $(date '+%T')" >> "$P"
  TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronSliderProbe" "$S/uilane.sh" "$S/wt-m" "mZ-$os" "$(id $os)" "$S/dd-m" "${T[@]}"; echo "mZ-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
