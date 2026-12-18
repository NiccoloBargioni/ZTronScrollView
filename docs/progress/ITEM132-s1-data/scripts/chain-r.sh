#!/bin/bash
# ITEM132: round 2 native (the cutoff, a vertical inner, 2D at 600, a flick) on 27.0 / 26.5 / 17.5 / 18.5, and one ZTron
# verification lane (D121, provisional cutoff) on 27.0. Alternates with other sessions' lanes (uilane2.sh).
S=/private/tmp/claude-501/s/856592541423/scratchpad
P=$S/logs/chain-r.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests/UIKitControlsUITests
R2=()
for r in W60 W62 W65 W67 W70 W75 W80 W65m G60 G62 G65 G67 G70 VN34 VN56 VN18 B18m B34m V9flick; do R2+=(-only-testing:$U/testM132$r); done
V=()
for r in V90 V56 V45 V34 V18 V9 V34m H0 H34 H56 H72 N56 N34 P56 P34 C34 C56 B45 B34 B18 B9 \
         W60 W62 W65 W67 W70 W75 W80 W65m G60 G62 G65 G67 G70 VN34 VN56 VN18 B18m B34m V9flick; do V+=(-only-testing:$U/testM132$r); done
for r in VerticalMostlyVertical Vertical45Degrees VerticalMostlyHorizontal VerticalMostlyHorizontalAt600 VerticalNeverReachesTheHysteresis \
         HorizontalMostlyHorizontal HorizontalMostlyVertical CarouselInAVerticalView PagerPageMostlyVertical TwoAxis45Degrees \
         TwoAxisMostlyHorizontal TwoAxisShallow; do V+=(-only-testing:$U/testDiagonal$r); done
for r in PlainSliderMostlyVertical NestedSliderMostlyVertical PagerSliderMostlyVertical; do V+=(-only-testing:$U/testWheels$r); done
lane() { "$S/scripts/uilane2.sh" "$@"; echo "$2 done $(date '+%T') $(tail -1 $S/logs/ui-$2.log)" >> "$P"; sleep 60; }
lane "$S/wt-m2" m2N-27 "$(id 27)" "$S/dd-m2" --native "${R2[@]}"
lane "$S/wt-f" vZ-27 "$(id 27)" "$S/dd-f" "${V[@]}"
lane "$S/wt-m2" m2N-265 "$(id 265)" "$S/dd-m2" --native "${R2[@]}"
lane "$S/wt-m2" m2N-175 "$(id 175)" "$S/dd-m2" --native "${R2[@]}"
lane "$S/wt-m2" m2N-185 "$(id 185)" "$S/dd-m2" --native "${R2[@]}"
echo ALLDONE >> "$P"
