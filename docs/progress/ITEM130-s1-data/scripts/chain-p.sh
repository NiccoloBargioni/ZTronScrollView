#!/bin/bash
# ITEM130 touch probe + round 2: hit view, thumb rect, own recognizers' touches; filler diagonal; press then drag. Native and
# ZTron (D118), 27.0 / 26.5 / 17.5 / 18.5.
S=/private/tmp/claude-501/s/412111794035/scratchpad
P=$S/logs/chain-p.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests/UIKitControlsUITests
T=()
for topo in Plain Pager; do for k in VThumb VTrack HTrack; do T+=(-only-testing:$U/testM130$topo$k); done; done
for k in PagerFillerDiagH PlainFillerDiagH PlainPressVThumb PlainPressVTrack PagerPressHTrack; do T+=(-only-testing:$U/testM130$k); done
for os in 27 265 175 185; do
  TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronSliderProbe" "$S/uilane.sh" "$S/wt-p" "pN-$os" "$(id $os)" "$S/dd-p" --native "${T[@]}"; echo "pN-$os done $(date '+%T')" >> "$P"
  TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronSliderProbe" "$S/uilane.sh" "$S/wt-p" "pZ-$os" "$(id $os)" "$S/dd-p" "${T[@]}"; echo "pZ-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
