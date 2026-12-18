#!/bin/bash
# ITEM130 verification 2 (the block holds every routed touch to its end): the 18 slider rows, ZTron default on 4 OSes, native on
# 17.5 / 26.5 / 18.5 (native 27.0 passed 18/18 in vN-27; native lanes do not run the route).
S=/private/tmp/claude-501/s/412111794035/scratchpad
P=$S/logs/chain-v2.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests/UIKitControlsUITests
T=()
for r in PlainSlider NestedSlider PagerSlider PlainSliderAbsorbing NestedSliderAbsorbing PagerSliderAbsorbing \
         PlainSliderPressThenVertical PlainSliderTrackPressThenVertical PagerSliderTrackSwipePages; do T+=(-only-testing:$U/testWheels$r); done
for topo in Plain Nested Pager; do for k in Vertical MostlyVertical TrackVertical; do T+=(-only-testing:$U/testWheels${topo}Slider$k); done; done
"$S/uilane.sh" "$S/wt-v" "v2Z-27" "$(id 27)" "$S/dd-v" "${T[@]}"; echo "v2Z-27 done $(date '+%T')" >> "$P"
for os in 175 265 185; do
  "$S/uilane.sh" "$S/wt-v" "v2Z-$os" "$(id $os)" "$S/dd-v" "${T[@]}"; echo "v2Z-$os done $(date '+%T')" >> "$P"
  "$S/uilane.sh" "$S/wt-v" "v2N-$os" "$(id $os)" "$S/dd-v" --native "${T[@]}"; echo "v2N-$os done $(date '+%T')" >> "$P"
done
echo ALLDONE >> "$P"
