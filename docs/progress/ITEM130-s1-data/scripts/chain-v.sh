#!/bin/bash
# ITEM130 verification: the slider rows (D118's six and item 130's twelve), native and default, 4 OSes, on the fix snapshot.
S=/private/tmp/claude-501/s/412111794035/scratchpad
P=$S/logs/chain-v.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests/UIKitControlsUITests
T=()
for r in PlainSlider NestedSlider PagerSlider PlainSliderAbsorbing NestedSliderAbsorbing PagerSliderAbsorbing \
         PlainSliderPressThenVertical PlainSliderTrackPressThenVertical PagerSliderTrackSwipePages; do T+=(-only-testing:$U/testWheels$r); done
for topo in Plain Nested Pager; do for k in Vertical MostlyVertical TrackVertical; do T+=(-only-testing:$U/testWheels${topo}Slider$k); done; done
for os in 27 175 265 185; do
  "$S/uilane.sh" "$S/wt-v" "vZ-$os" "$(id $os)" "$S/dd-v" "${T[@]}"; echo "vZ-$os done $(date '+%T')" >> "$P"
  "$S/uilane.sh" "$S/wt-v" "vN-$os" "$(id $os)" "$S/dd-v" --native "${T[@]}"; echo "vN-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
