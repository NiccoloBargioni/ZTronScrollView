#!/bin/bash
# ITEM132 gate (wt-g = 37099d2) with the remaining measurements, alternating with other sessions' lanes (uilane2.sh + 60 s pause):
# vZ-27 (D121 against every m132 row, wt-f), round 2 natives on 26.5 / 17.5 / 18.5 (wt-m2), the nine suites (default lane) on
# 27.0 / 17.5 / 18.5 / 26.5, the diagonal and mostly vertical slider rows natively on 4 OSes and in the --forced / --uikit lanes
# on 27.0 and 17.5.
S=/private/tmp/claude-501/s/856592541423/scratchpad; G=$S/wt-g
P=$S/logs/chain-g.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests
C=$U/UIKitControlsUITests
R2=(); for r in W60 W62 W65 W67 W70 W75 W80 W65m G60 G62 G65 G67 G70 VN34 VN56 VN18 B18m B34m V9flick; do R2+=(-only-testing:$C/testM132$r); done
V=()
for r in V90 V56 V45 V34 V18 V9 V34m H0 H34 H56 H72 N56 N34 P56 P34 C34 C56 B45 B34 B18 B9 \
         W60 W62 W65 W67 W70 W75 W80 W65m G60 G62 G65 G67 G70 VN34 VN56 VN18 B18m B34m V9flick; do V+=(-only-testing:$C/testM132$r); done
for r in VerticalMostlyVertical Vertical45Degrees VerticalMostlyHorizontal VerticalMostlyHorizontalAt600 VerticalNeverReachesTheHysteresis \
         HorizontalMostlyHorizontal HorizontalMostlyVertical CarouselInAVerticalView PagerPageMostlyVertical TwoAxis45Degrees \
         TwoAxisMostlyHorizontal TwoAxisShallow TwoAxis18Degrees VerticalInAVerticalView VerticalShallowFlickDoesNotScroll \
         Vertical65DegreesOffItsAxis Vertical72DegreesOffItsAxis Horizontal72DegreesOffItsAxis; do V+=(-only-testing:$C/testDiagonal$r); done
D=(); for t in $(grep -o 'func testDiagonal[A-Za-z0-9]*' $G/Demo/$U/UIKitControlsUITests.swift | cut -d' ' -f2); do D+=(-only-testing:$C/$t); done
for r in PlainSliderMostlyVertical NestedSliderMostlyVertical PagerSliderMostlyVertical; do D+=(-only-testing:$C/testWheels$r); V+=(-only-testing:$C/testWheels$r); done
NINE=(); for s in UIKitControls MixedTopology NestedPager Pager Pan ButtonDrag UIKitPan Header ControlClaim; do NINE+=(-only-testing:$U/${s}UITests); done
echo "diagonal+slider rows ${#D[@]}" >> "$P"
lane() { "$S/scripts/uilane2.sh" "$@"; echo "$2 done $(date '+%T') $(tail -1 $S/logs/ui-$2.log)" >> "$P"; sleep 60; }
lane "$S/wt-f" vZ-27 "$(id 27)" "$S/dd-f" "${V[@]}"
lane "$S/wt-m2" m2N-265 "$(id 265)" "$S/dd-m2" --native "${R2[@]}"
lane "$G" gd-27 "$(id 27)" "$S/dd-g" "${NINE[@]}"
lane "$S/wt-m2" m2N-175 "$(id 175)" "$S/dd-m2" --native "${R2[@]}"
lane "$G" gd-175 "$(id 175)" "$S/dd-g" "${NINE[@]}"
lane "$S/wt-m2" m2N-185 "$(id 185)" "$S/dd-m2" --native "${R2[@]}"
lane "$G" gd-185 "$(id 185)" "$S/dd-g" "${NINE[@]}"
lane "$G" gd-265 "$(id 265)" "$S/dd-g" "${NINE[@]}"
for os in 27 175 185 265; do lane "$G" gn-$os "$(id $os)" "$S/dd-g" --native "${D[@]}"; done
for os in 27 175; do
  lane "$G" gf-$os "$(id $os)" "$S/dd-g" --forced "${D[@]}"
  lane "$G" gk-$os "$(id $os)" "$S/dd-g" --uikit "${D[@]}"
done
echo ALLDONE >> "$P"
