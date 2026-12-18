#!/bin/bash
# ITEM132: the new rows (18 testDiagonal + 3 mostly vertical slider rows) natively on 27.0 and 17.5 (the two cutoff regimes; the
# other OSes' natives are rounds 1 / 2), in --forced on 27.0 and in --uikit on 17.5, at 957065c (wt-g). Alternating (uilane3).
S=/private/tmp/claude-501/s/856592541423/scratchpad; G=$S/wt-g
P=$S/logs/chain-g3.progress; : > "$P"
id() { grep "^$1 " "$S/devices.txt" | cut -d' ' -f2; }
U=ZTronScrollViewDemoUITests; C=$U/UIKitControlsUITests
D=(); for t in $(grep -o 'func testDiagonal[A-Za-z0-9]*' $G/Demo/$U/UIKitControlsUITests.swift | cut -d' ' -f2); do D+=(-only-testing:$C/$t); done
for r in PlainSliderMostlyVertical NestedSliderMostlyVertical PagerSliderMostlyVertical; do D+=(-only-testing:$C/testWheels$r); done
lane() { "$S/scripts/uilane3.sh" "$@"; echo "$2 done $(date '+%T') $(tail -1 $S/logs/ui-$2.log)" >> "$P"; sleep 60; }
lane "$G" gn-27 "$(id 27)" "$S/dd-g" --native "${D[@]}"
lane "$G" gn-175 "$(id 175)" "$S/dd-g" --native "${D[@]}"
lane "$G" gk-175 "$(id 175)" "$S/dd-g" --uikit "${D[@]}"
lane "$G" gf-27 "$(id 27)" "$S/dd-g" --forced "${D[@]}"
echo ALLDONE >> "$P"
