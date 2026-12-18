#!/bin/bash
# The coordinator's build check (after the gate): every ZTron drag callback and native scroll phase in the trace, around the 18
# slider rows, on 28a527d + the demo trace (wt-t), ZTron and native, 27.0 and 26.5.
S=/private/tmp/claude-501/s/412111794035/scratchpad
P=$S/logs/chain-t.progress; : > "$P"
until grep -q ALLDONE "$S/logs/chain-g.progress" 2>/dev/null; do sleep 60; done
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests/UIKitControlsUITests
T=()
for r in PlainSlider NestedSlider PagerSlider PlainSliderAbsorbing NestedSliderAbsorbing PagerSliderAbsorbing \
         PlainSliderPressThenVertical PlainSliderTrackPressThenVertical PagerSliderTrackSwipePages; do T+=(-only-testing:$U/testWheels$r); done
for topo in Plain Nested Pager; do for k in Vertical MostlyVertical TrackVertical; do T+=(-only-testing:$U/testWheels${topo}Slider$k); done; done
for os in 27 265; do
  TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronSliderProbe" "$S/uilane.sh" "$S/wt-t" "tZ-$os" "$(id $os)" "$S/dd-t" "${T[@]}"; echo "tZ-$os done $(date '+%T')" >> "$P"
  TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronSliderProbe" "$S/uilane.sh" "$S/wt-t" "tN-$os" "$(id $os)" "$S/dd-t" --native "${T[@]}"; echo "tN-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
