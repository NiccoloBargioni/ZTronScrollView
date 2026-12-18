#!/bin/bash
# ITEM130 diag: the route's scratch trace (st=) on the fix, ZTron 27.0 and 17.5: press rows, vertical rows, the pager's track drag.
S=/private/tmp/claude-501/s/412111794035/scratchpad
P=$S/logs/chain-d.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests/UIKitControlsUITests
T=()
for k in PlainPressVTrack PlainPressVThumb PlainVTrack PlainVThumb PagerHTrack PagerPressHTrack; do T+=(-only-testing:$U/testM130$k); done
for os in 27 175; do
  TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronSliderProbe" "$S/uilane.sh" "$S/wt-p" "dZ-$os" "$(id $os)" "$S/dd-p" "${T[@]}"; echo "dZ-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
